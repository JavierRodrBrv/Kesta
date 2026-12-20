import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_loading_widgets.dart';
import '../../../../core/widgets/kesta_primitives.dart';
import '../../../../core/widgets/theme_transition_host.dart';
import '../../../../l10n/app_localizations.dart';
import '../bloc/tickets_cubit.dart';

/// S01 — Iniciar Sesión / Registro (Conectado a Supabase Auth real + Google Sign-In con condicionales por SO)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  bool _isForgotPasswordMode = false;
  bool _isRecoveryVerification = false;
  bool _isGoogleAuthenticating = false;
  bool _isAppleAuthenticating = false;
  bool _isResendingEmail = false;
  String? _pendingConfirmationEmail;
  String? _resendSuccessMessage;
  String? _infoBanner;
  String? _localError;
  bool _authSucceeded = false;

  bool get _isAppleSupported => !kIsWeb && Platform.isIOS;
  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  static const String _kGoogleWebClientId =
      '1001542372955-ftkui0lo7d8hsgq98qch7k3g0ho4t1rb.apps.googleusercontent.com';
  static const String _kGoogleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  String _generateRawNonce([int length = 32]) {
    const String charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final Random random = Random.secure();
    return List<String>.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final List<int> bytes = utf8.encode(input);
    final Digest digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _navigateAfterAuth(TicketsCubit cubit) async {
    if (!_isFlutterTest) {
      setState(() => _authSucceeded = true);
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
    }
    final bool showTutorial = await cubit.shouldShowOnboarding();
    if (!mounted) return;
    context.go(showTutorial ? '/onboarding' : '/');
  }

  Future<void> _submitAuth(String provider) async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final AppLocalizations l10n = context.l10n;

    if (provider == 'google') {
      if (cubit.state.isOfflineSimulated) {
        setState(() => _localError = l10n.errAuthOffline);
        return;
      }
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        try {
          setState(() {
            _localError = null;
            _isGoogleAuthenticating = true;
          });
          await GoogleSignIn.instance.initialize(
            clientId: !kIsWeb &&
                    Platform.isIOS &&
                    _kGoogleIosClientId.isNotEmpty
                ? _kGoogleIosClientId
                : null,
            serverClientId: _kGoogleWebClientId,
          );
          final GoogleSignInAccount account =
              await GoogleSignIn.instance.authenticate();
          final String? idToken = account.authentication.idToken;
          await cubit.signIn(
            email: account.email,
            provider: 'google',
            password: idToken ?? 'google_oauth_token',
          );
          if (!mounted) return;
          setState(() => _isGoogleAuthenticating = false);
          if (cubit.state.isAuthenticated) {
            await _navigateAfterAuth(cubit);
          }
          return;
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _isGoogleAuthenticating = false;
            _localError = localizedExceptionMessage(
              e,
              l10n,
              isAuth: true,
            );
          });
          return;
        }
      } else {
        // En web o desktop, llamar al cubit directamente
        await cubit.signIn(
          email: _emailController.text.isNotEmpty
              ? _emailController.text
              : 'usuario@google.com',
          provider: 'google',
        );
        if (!mounted) return;
        if (cubit.state.isAuthenticated) {
          await _navigateAfterAuth(cubit);
        }
        return;
      }
    }

    if (provider == 'apple') {
      if (cubit.state.isOfflineSimulated) {
        setState(() => _localError = l10n.errAuthOffline);
        return;
      }
      if (!kIsWeb && Platform.isIOS) {
        try {
          setState(() {
            _localError = null;
            _isAppleAuthenticating = true;
          });
          final String rawNonce = _generateRawNonce();
          final String hashedNonce = _sha256ofString(rawNonce);
          final AuthorizationCredentialAppleID credential =
              await SignInWithApple.getAppleIDCredential(
            scopes: <AppleIDAuthorizationScopes>[
              AppleIDAuthorizationScopes.email,
              AppleIDAuthorizationScopes.fullName,
            ],
            nonce: hashedNonce,
          );
          final String? idToken = credential.identityToken;
          if (idToken == null || idToken.isEmpty) {
            throw StateError('Apple Sign-In did not return an identity token.');
          }
          final String fullName = <String?>[
            credential.givenName,
            credential.familyName,
          ]
              .where((String? part) => part != null && part.trim().isNotEmpty)
              .map((String? part) => part!.trim())
              .join(' ');
          await cubit.signIn(
            email: credential.email ?? '',
            provider: 'apple',
            password: idToken,
            nonce: rawNonce,
            fullName: fullName.isNotEmpty ? fullName : null,
          );
          if (!mounted) return;
          setState(() => _isAppleAuthenticating = false);
          if (cubit.state.isAuthenticated) {
            await _navigateAfterAuth(cubit);
          }
          return;
        } on SignInWithAppleAuthorizationException catch (e) {
          if (!mounted) return;
          if (e.code == AuthorizationErrorCode.canceled) {
            setState(() => _isAppleAuthenticating = false);
            return;
          }
          setState(() {
            _isAppleAuthenticating = false;
            _localError = localizedExceptionMessage(
              e,
              l10n,
              isAuth: true,
            );
          });
          return;
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _isAppleAuthenticating = false;
            _localError = localizedExceptionMessage(
              e,
              l10n,
              isAuth: true,
            );
          });
          return;
        }
      }
    }

    if (_isRegisterMode) {
      if (_passwordController.text != _confirmPasswordController.text) {
        setState(() => _localError = l10n.authPasswordsDoNotMatch);
        return;
      }
      if (_passwordController.text.length < 6) {
        setState(
          () => _localError = l10n.authPasswordTooShort,
        );
        return;
      }
    }

    setState(() {
      _localError = null;
      _infoBanner = null;
    });

    await cubit.signIn(
      email: _emailController.text,
      provider: provider,
      password: _passwordController.text,
      isSignUp: _isRegisterMode,
      fullName: _nameController.text.trim(),
    );
    if (!mounted) return;
    if (cubit.state.isAuthenticated) {
      await _navigateAfterAuth(cubit);
      return;
    }
    if (_isRegisterMode &&
        cubit.state.failure?.code == AppErrorCode.authConfirmEmail) {
      final String email = _emailController.text.trim();
      cubit.clearAuthError();
      setState(() {
        _pendingConfirmationEmail = email;
        _isRecoveryVerification = false;
        _resendSuccessMessage = null;
        _localError = null;
        _otpController.clear();
        _confirmPasswordController.clear();
      });
    }
  }

  Future<void> _submitForgotPassword() async {
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final AppLocalizations l10n = context.l10n;
    final String email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localError = l10n.errAuthInvalidEmail);
      return;
    }
    setState(() {
      _localError = null;
      _resendSuccessMessage = null;
    });
    final res = await cubit.requestPasswordReset(email);
    if (!mounted) return;
    res.fold(
      (Failure f) {
        setState(
          () => _localError = localizedFailureMessage(f, l10n, isAuth: true),
        );
      },
      (_) {
        setState(() {
          _pendingConfirmationEmail = email;
          _isRecoveryVerification = true;
          _otpController.clear();
        });
      },
    );
  }

  Future<void> _submitVerifyOtp() async {
    final String? email = _pendingConfirmationEmail;
    if (email == null || email.isEmpty) return;
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final AppLocalizations l10n = context.l10n;
    final String code = _otpController.text.trim();
    if (code.length < 6) {
      setState(() => _localError = l10n.errAuthInvalidOtp);
      return;
    }
    setState(() {
      _localError = null;
      _resendSuccessMessage = null;
    });
    final String otpType = _isRecoveryVerification ? 'recovery' : 'signup';
    final res = await cubit.verifyEmailOtp(
      email: email,
      token: code,
      type: otpType,
    );
    if (!mounted) return;
    await res.fold(
      (Failure f) async {
        setState(
          () => _localError = localizedFailureMessage(f, l10n, isAuth: true),
        );
      },
      (_) async {
        if (_isRecoveryVerification) {
          context.go('/reset-password');
        } else {
          await _navigateAfterAuth(cubit);
        }
      },
    );
  }

  Future<void> _resendConfirmation() async {
    final String? email = _pendingConfirmationEmail;
    if (email == null || email.isEmpty || _isResendingEmail) return;
    final TicketsCubit cubit = context.read<TicketsCubit>();
    final AppLocalizations l10n = context.l10n;
    setState(() {
      _isResendingEmail = true;
      _localError = null;
      _resendSuccessMessage = null;
    });
    final res = _isRecoveryVerification
        ? await cubit.requestPasswordReset(email)
        : await cubit.resendConfirmationEmail(email);
    if (!mounted) return;
    res.fold(
      (Failure f) {
        setState(() {
          _isResendingEmail = false;
          _localError = localizedFailureMessage(f, l10n, isAuth: true);
        });
      },
      (_) {
        setState(() {
          _isResendingEmail = false;
          _resendSuccessMessage = l10n.authVerifyResentSuccess;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: BlocConsumer<TicketsCubit, TicketsState>(
        listenWhen: (TicketsState prev, TicketsState curr) =>
            prev.isOfflineSimulated && !curr.isOfflineSimulated,
        listener: (BuildContext context, TicketsState state) {
          if (_localError != null) {
            setState(() => _localError = null);
          }
        },
        builder: (BuildContext context, TicketsState state) {
          final AppLocalizations l10n = context.l10n;
          final bool isAuthenticating =
              state.status == TicketsStatus.loading ||
                  _isGoogleAuthenticating ||
                  _isAppleAuthenticating;
          final String? activeError = state.isOfflineSimulated
              ? l10n.errAuthOffline
              : (_localError ??
                  (state.failure != null
                      ? localizedFailureMessage(
                          state.failure,
                          l10n,
                          isAuth: true,
                        )
                      : (state.errorMessage != null
                          ? localizedRawError(
                              state.errorMessage!,
                              l10n,
                              isAuth: true,
                            )
                          : null)));
          return Stack(
            children: <Widget>[
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppTokens.space24),
                      child: _pendingConfirmationEmail != null
                          ? _buildVerifyEmailView(
                              l10n: l10n,
                              email: _pendingConfirmationEmail!,
                              activeError: activeError,
                            )
                          : _isForgotPasswordMode
                              ? _buildForgotPasswordView(
                                  l10n: l10n,
                                  activeError: activeError,
                                )
                              : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: AppTokens.space12),
                      Center(
                        child: ClipRRect(
                          borderRadius: AppTokens.borderLg,
                          child: Image.asset(
                            'assets/icon/kesta_icon.png',
                            width: 72,
                            height: 72,
                            errorBuilder: (_, _, _) => Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: AppTokens.borderLg,
                              ),
                              child: const Icon(
                                Icons.shopping_basket_rounded,
                                color: AppColors.onAccent,
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.space16),
                      Text(
                        _isRegisterMode
                            ? l10n.authSignUpTitle
                            : l10n.authSignInTitle,
                        style: AppTextStyles.xl,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Text(
                        _isRegisterMode
                            ? l10n.authSubtitleSignUp
                            : l10n.authSubtitleSignIn,
                        style: AppTextStyles.xs,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.space24),
                      _OAuthWhiteButton(
                        icon: Icons.g_mobiledata_rounded,
                        label: l10n.authContinueWithGoogle,
                        onPressed: () => _submitAuth('google'),
                      ),
                      if (_isAppleSupported) ...<Widget>[
                        const SizedBox(height: AppTokens.space12),
                        _OAuthWhiteButton(
                          icon: Icons.apple_rounded,
                          label: l10n.authContinueWithApple,
                          onPressed: () => _submitAuth('apple'),
                        ),
                      ],
                      const SizedBox(height: AppTokens.space20),
                      Row(
                        children: <Widget>[
                          Expanded(child: Divider(color: AppColors.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space12,
                            ),
                            child: Text(
                              l10n.authOrWithEmail,
                              style: AppTextStyles.xs,
                            ),
                          ),
                          Expanded(child: Divider(color: AppColors.border)),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space16),
                      if (_isRegisterMode) ...<Widget>[
                        DarkTextField(
                          label: l10n.authFullNameLabel,
                          controller: _nameController,
                          hintText: l10n.authFullNameHint,
                        ),
                        const SizedBox(height: AppTokens.space16),
                      ],
                      DarkTextField(
                        label: l10n.authEmailLabel,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        hintText: l10n.authEmailHint,
                      ),
                      const SizedBox(height: AppTokens.space16),
                      DarkTextField(
                        label: l10n.authPasswordLabel,
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        hintText: '••••••••',
                        suffixIcon: IconButton(
                          tooltip: l10n.authPasswordLabel,
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      if (!_isRegisterMode) ...<Widget>[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              context.read<TicketsCubit>().clearAuthError();
                              setState(() {
                                _isForgotPasswordMode = true;
                                _localError = null;
                                _infoBanner = null;
                              });
                            },
                            child: Text(
                              l10n.authForgotPasswordLink,
                              style: AppTextStyles.xs.copyWith(
                                color: AppColors.accentText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_isRegisterMode) ...<Widget>[
                        const SizedBox(height: AppTokens.space16),
                        DarkTextField(
                          label: l10n.authConfirmPasswordLabel,
                          controller: _confirmPasswordController,
                          obscureText: _obscurePassword,
                          hintText: '••••••••',
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          l10n.authTermsNotice,
                          style: AppTextStyles.xs.copyWith(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (_infoBanner != null && activeError == null) ...<Widget>[
                        const SizedBox(height: AppTokens.space12),
                        Container(
                          padding: const EdgeInsets.all(AppTokens.space12),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.12),
                            borderRadius: AppTokens.borderMd,
                            border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.mark_email_read_rounded,
                                color: AppColors.success,
                                size: 20,
                              ),
                              const SizedBox(width: AppTokens.space8),
                              Expanded(
                                child: Text(
                                  _infoBanner!,
                                  style: AppTextStyles.xs.copyWith(
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (activeError != null) ...<Widget>[
                        const SizedBox(height: AppTokens.space12),
                        Container(
                          padding: const EdgeInsets.all(AppTokens.space12),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.12),
                            borderRadius: AppTokens.borderMd,
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.danger,
                                size: 20,
                              ),
                              const SizedBox(width: AppTokens.space8),
                              Expanded(
                                child: Text(
                                  activeError,
                                  style: AppTextStyles.xs.copyWith(
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTokens.space20),
                      PrimaryGradientButton(
                        label: _isRegisterMode
                            ? l10n.authSignUpButton
                            : l10n.authSignInButton,
                        isLoading: isAuthenticating && !_authSucceeded,
                        isSuccess: _authSucceeded,
                        onPressed: (isAuthenticating || _authSucceeded)
                            ? null
                            : () => _submitAuth('email'),
                      ),
                      const SizedBox(height: AppTokens.space16),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isRegisterMode = !_isRegisterMode;
                            _localError = null;
                          });
                        },
                        child: Text(
                          _isRegisterMode
                              ? l10n.authSwitchToSignIn
                              : l10n.authSwitchToSignUp,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.smMedium.copyWith(
                            color: AppColors.accentText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (isAuthenticating && !_authSucceeded)
            const Positioned.fill(
              child: KestaAuthLoadingOverlay(),
            ),
        ],
      );
    },
  ),
);
  }

  Widget _buildForgotPasswordView({
    required AppLocalizations l10n,
    required String? activeError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppTokens.space24),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent.withValues(alpha: 0.14),
              border: Border.all(
                color: AppColors.accentText.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.lock_reset_rounded,
              size: 38,
              color: AppColors.accentText,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        Text(
          l10n.authForgotPasswordTitle,
          style: AppTextStyles.xl,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          l10n.authForgotPasswordSubtitle,
          style: AppTextStyles.xs.copyWith(height: 1.45),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.space24),
        DarkTextField(
          label: l10n.authEmailLabel,
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          hintText: l10n.authEmailHint,
        ),
        if (activeError != null) ...<Widget>[
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              borderRadius: AppTokens.borderMd,
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.danger,
                  size: 18,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    activeError,
                    style: AppTextStyles.xs.copyWith(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppTokens.space20),
        PrimaryGradientButton(
          label: l10n.authForgotPasswordButton,
          icon: Icons.send_rounded,
          onPressed: _submitForgotPassword,
        ),
        const SizedBox(height: AppTokens.space12),
        TextButton(
          onPressed: () {
            context.read<TicketsCubit>().clearAuthError();
            setState(() {
              _isForgotPasswordMode = false;
              _localError = null;
            });
          },
          child: Text(
            l10n.authForgotPasswordBackToSignIn,
            style: AppTextStyles.smMedium.copyWith(
              color: AppColors.accentText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyEmailView({
    required AppLocalizations l10n,
    required String email,
    required String? activeError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppTokens.space16),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent.withValues(alpha: 0.14),
              border: Border.all(
                color: AppColors.accentText.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Icon(
              _isRecoveryVerification
                  ? Icons.lock_open_rounded
                  : Icons.mark_email_unread_rounded,
              size: 38,
              color: AppColors.accentText,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space20),
        Text(
          _isRecoveryVerification
              ? l10n.authRecoveryEmailTitle
              : l10n.authVerifyEmailTitle,
          style: AppTextStyles.xl,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          _isRecoveryVerification
              ? l10n.authRecoveryEmailBody(email)
              : l10n.authVerifyEmailBody(email),
          style: AppTextStyles.sm.copyWith(
            color: AppColors.textMuted,
            height: 1.45,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.space16),
        Container(
          padding: const EdgeInsets.all(AppTokens.space16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppTokens.borderLg,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.authVerifyOtpSectionLabel,
                style: AppTextStyles.xs.copyWith(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              DarkTextField(
                label: 'OTP (6)',
                controller: _otpController,
                keyboardType: TextInputType.number,
                hintText: '000000',
              ),
              const SizedBox(height: AppTokens.space12),
              PrimaryGradientButton(
                label: l10n.authVerifyOtpButton,
                icon: Icons.verified_user_rounded,
                onPressed: _submitVerifyOtp,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Container(
          padding: const EdgeInsets.all(AppTokens.space12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppTokens.borderMd,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.accentText,
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  l10n.authVerifyEmailHint,
                  style: AppTextStyles.xs.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
        if (_resendSuccessMessage != null) ...<Widget>[
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: AppTokens.borderMd,
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    _resendSuccessMessage!,
                    style: AppTextStyles.xs.copyWith(color: AppColors.success),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (activeError != null) ...<Widget>[
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              borderRadius: AppTokens.borderMd,
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.danger,
                  size: 18,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    activeError,
                    style: AppTextStyles.xs.copyWith(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppTokens.space16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.text,
            side: BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: 14,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppTokens.borderMd,
            ),
          ),
          onPressed: _isResendingEmail ? null : _resendConfirmation,
          icon: _isResendingEmail
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accentText,
                  ),
                )
              : Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: AppColors.accentText,
                ),
          label: Text(l10n.authVerifyResend),
        ),
        const SizedBox(height: AppTokens.space8),
        TextButton(
          onPressed: () {
            final bool wasRecovery = _isRecoveryVerification;
            context.read<TicketsCubit>().clearAuthError();
            setState(() {
              _isRegisterMode = false;
              _isForgotPasswordMode = false;
              _isRecoveryVerification = false;
              _pendingConfirmationEmail = null;
              _localError = null;
              _resendSuccessMessage = null;
              _infoBanner = wasRecovery ? null : l10n.errAuthConfirmEmail;
            });
          },
          child: Text(
            l10n.authVerifyGoToSignIn,
            style: AppTextStyles.smMedium.copyWith(
              color: AppColors.accentText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Handles deep-link redirects from Supabase confirmation & recovery emails
/// (`kesta://kesta.app/auth-callback#access_token=...&refresh_token=...&type=...`).
class AuthCallbackScreen extends StatefulWidget {
  const AuthCallbackScreen({required this.uri, super.key});

  final Uri uri;

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _processCallback());
  }

  Future<void> _processCallback() async {
    if (!mounted) return;
    final Map<String, String> params = <String, String>{
      ...widget.uri.queryParameters,
      if (widget.uri.fragment.isNotEmpty)
        ...Uri.splitQueryString(widget.uri.fragment),
    };
    final String? accessToken = params['access_token'];
    final String? refreshToken = params['refresh_token'];
    final String type = (params['type'] ?? '').toLowerCase();

    if (accessToken == null || accessToken.isEmpty) {
      context.go('/auth');
      return;
    }

    if (type == 'recovery') {
      context.go(
        '/reset-password',
        extra: <String, String?>{
          'accessToken': accessToken,
          'refreshToken': refreshToken,
        },
      );
      return;
    }

    final TicketsCubit cubit = context.read<TicketsCubit>();
    final bool ok = await cubit.completeAuthCallback(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    if (!mounted) return;
    if (ok && cubit.state.isAuthenticated) {
      final bool showTutorial = await cubit.shouldShowOnboarding();
      if (!mounted) return;
      context.go(showTutorial ? '/onboarding' : '/');
    } else {
      context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: const KestaAuthLoadingOverlay(),
    );
  }
}

/// Screen shown after confirming a recovery link (`type=recovery`) or 6-digit
/// recovery OTP. Saves the new password and signs the user straight into Home.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    this.recoveryAccessToken,
    this.recoveryRefreshToken,
    super.key,
  });

  final String? recoveryAccessToken;
  final String? recoveryRefreshToken;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscure = true;
  String? _localError;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = context.l10n;
    final String pass = _newPasswordController.text;
    if (pass.length < 6) {
      setState(() => _localError = l10n.authPasswordTooShort);
      return;
    }
    if (pass != _confirmPasswordController.text) {
      setState(() => _localError = l10n.authPasswordsDoNotMatch);
      return;
    }
    setState(() => _localError = null);

    final TicketsCubit cubit = context.read<TicketsCubit>();
    final bool ok = await cubit.updatePassword(
      newPassword: pass,
      recoveryAccessToken: widget.recoveryAccessToken,
      recoveryRefreshToken: widget.recoveryRefreshToken,
    );
    if (!mounted) return;
    if (ok && cubit.state.isAuthenticated) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeTransitionHost.watch(context);
    final AppLocalizations l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (BuildContext context, TicketsState state) {
          final bool isLoading = state.status == TicketsStatus.loading;
          final String? activeError = _localError ??
              (state.failure != null
                  ? localizedFailureMessage(state.failure, l10n, isAuth: true)
                  : null);
          return Stack(
            children: <Widget>[
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppTokens.space24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Center(
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.accent.withValues(alpha: 0.14),
                                border: Border.all(
                                  color: AppColors.accentText
                                      .withValues(alpha: 0.45),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.vpn_key_rounded,
                                size: 36,
                                color: AppColors.accentText,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.space20),
                          Text(
                            l10n.authResetPasswordTitle,
                            style: AppTextStyles.xl,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTokens.space8),
                          Text(
                            l10n.authResetPasswordSubtitle,
                            style: AppTextStyles.xs.copyWith(height: 1.45),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTokens.space24),
                          DarkTextField(
                            label: l10n.authResetPasswordNewLabel,
                            controller: _newPasswordController,
                            obscureText: _obscure,
                            hintText: '••••••••',
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppTokens.space16),
                          DarkTextField(
                            label: l10n.authResetPasswordConfirmLabel,
                            controller: _confirmPasswordController,
                            obscureText: _obscure,
                            hintText: '••••••••',
                          ),
                          if (activeError != null) ...<Widget>[
                            const SizedBox(height: AppTokens.space12),
                            Container(
                              padding: const EdgeInsets.all(AppTokens.space12),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withValues(alpha: 0.12),
                                borderRadius: AppTokens.borderMd,
                                border: Border.all(
                                  color:
                                      AppColors.danger.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.danger,
                                    size: 18,
                                  ),
                                  const SizedBox(width: AppTokens.space8),
                                  Expanded(
                                    child: Text(
                                      activeError,
                                      style: AppTextStyles.xs.copyWith(
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppTokens.space24),
                          PrimaryGradientButton(
                            label: l10n.authResetPasswordButton,
                            icon: Icons.check_circle_outline_rounded,
                            isLoading: isLoading,
                            onPressed: isLoading ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isLoading)
                const Positioned.fill(
                  child: KestaAuthLoadingOverlay(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OAuthWhiteButton extends StatelessWidget {
  const _OAuthWhiteButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppTokens.borderMd),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space20,
          vertical: AppTokens.space16,
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 22, color: Colors.black87),
          const SizedBox(width: AppTokens.space12),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.smMedium.copyWith(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}