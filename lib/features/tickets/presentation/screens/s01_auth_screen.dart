import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/kesta_primitives.dart';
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
  bool _obscurePassword = true;
  bool _isRegisterMode = false;
  String? _localError;

  bool get _isAppleSupported => !kIsWeb && Platform.isIOS;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  static const String _kGoogleWebClientId =
      '1001542372955-ftkui0lo7d8hsgq98qch7k3g0ho4t1rb.apps.googleusercontent.com';

  Future<void> _submitAuth(String provider, String locale) async {
    final TicketsCubit cubit = context.read<TicketsCubit>();

    if (provider == 'google') {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        try {
          await GoogleSignIn.instance
              .initialize(serverClientId: _kGoogleWebClientId);
          final GoogleSignInAccount account =
              await GoogleSignIn.instance.authenticate();
          final String? idToken = account.authentication.idToken;
          await cubit.signIn(
            email: account.email,
            provider: 'google',
            password: idToken ?? 'google_oauth_token',
          );
          if (!mounted) return;
          if (cubit.state.isAuthenticated) {
            context.go('/');
          }
          return;
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.surface,
              content: Text(
                'Google Auth: ${e.toString()}',
                style: AppTextStyles.xs.copyWith(color: AppColors.text),
              ),
              duration: const Duration(seconds: 5),
            ),
          );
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
          context.go('/');
        }
        return;
      }
    }

    if (_isRegisterMode) {
      if (_passwordController.text != _confirmPasswordController.text) {
        setState(() => _localError = AppStrings.passwordsDoNotMatch(locale));
        return;
      }
      if (_passwordController.text.length < 6) {
        setState(
          () => _localError = AppStrings.passwordTooShort(locale),
        );
        return;
      }
    }

    setState(() => _localError = null);

    await cubit.signIn(
      email: _emailController.text,
      provider: provider,
      password: _passwordController.text,
      isSignUp: _isRegisterMode,
      fullName: _nameController.text.trim(),
    );
    if (!mounted) return;
    if (cubit.state.isAuthenticated) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: BlocBuilder<TicketsCubit, TicketsState>(
                builder: (BuildContext context, TicketsState state) {
                  final String locale = state.user.preferredLocale;
                  final String? activeError =
                      _localError ?? state.errorMessage;
                  return Column(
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
                            ? AppStrings.signUpTitle(locale)
                            : AppStrings.signInTitle(locale),
                        style: AppTextStyles.xl,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Text(
                        _isRegisterMode
                            ? AppStrings.authSubtitleSignUp(locale)
                            : AppStrings.authSubtitleSignIn(locale),
                        style: AppTextStyles.xs,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTokens.space24),
                      _OAuthWhiteButton(
                        icon: Icons.g_mobiledata_rounded,
                        label: AppStrings.continueWithGoogle(locale),
                        onPressed: () => _submitAuth('google', locale),
                      ),
                      if (_isAppleSupported) ...<Widget>[
                        const SizedBox(height: AppTokens.space12),
                        _OAuthWhiteButton(
                          icon: Icons.apple_rounded,
                          label: AppStrings.continueWithApple(locale),
                          onPressed: () => _submitAuth('apple', locale),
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
                              AppStrings.orWithEmail(locale),
                              style: AppTextStyles.xs,
                            ),
                          ),
                          Expanded(child: Divider(color: AppColors.border)),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space16),
                      if (_isRegisterMode) ...<Widget>[
                        DarkTextField(
                          label: AppStrings.fullNameLabel(locale),
                          controller: _nameController,
                          hintText: AppStrings.fullNameHint(locale),
                        ),
                        const SizedBox(height: AppTokens.space16),
                      ],
                      DarkTextField(
                        label: AppStrings.emailLabel(locale),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        hintText: AppStrings.emailHint(locale),
                      ),
                      const SizedBox(height: AppTokens.space16),
                      DarkTextField(
                        label: AppStrings.passwordLabel(locale),
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        hintText: '••••••••',
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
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
                      if (_isRegisterMode) ...<Widget>[
                        const SizedBox(height: AppTokens.space16),
                        DarkTextField(
                          label: AppStrings.confirmPasswordLabel(locale),
                          controller: _confirmPasswordController,
                          obscureText: _obscurePassword,
                          hintText: '••••••••',
                        ),
                        const SizedBox(height: AppTokens.space12),
                        Text(
                          AppStrings.termsNotice(locale),
                          style: AppTextStyles.xs.copyWith(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                          textAlign: TextAlign.center,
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
                            ? AppStrings.signUpButton(locale)
                            : AppStrings.signInButton(locale),
                        isLoading: state.status == TicketsStatus.loading,
                        onPressed: () => _submitAuth('email', locale),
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
                              ? AppStrings.switchToSignIn(locale)
                              : AppStrings.switchToSignUp(locale),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.smMedium.copyWith(
                            color: AppColors.accentText,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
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