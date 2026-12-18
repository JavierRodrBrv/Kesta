import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ticket_entities.dart';
import '../../domain/repositories/ticket_repository.dart';
import 'local_memory_ticket_repository.dart';

/// Hybrid Offline-First + Cloud Supabase Repository (`Kesta`).
/// - Connected by default to the live `Kesta` Supabase project (`jhvdnlqqpxtlopzuelsb`, eu-west-1).
/// - Persists JWT session, user profile, receipts, and budgets on disk via `SharedPreferences`.
/// - Extracts real receipt photos via the Supabase `extract-receipt` Edge Function
///   using the active Gemini cascade (`gemini-flash-lite-latest` -> `gemini-3.5-flash` -> `gemini-3.5-flash-lite`).
final class SupabaseRestTicketRepository implements TicketRepository {
  SupabaseRestTicketRepository({
    required LocalMemoryTicketRepository localCache,
    String? supabaseUrl,
    String? supabaseAnonKey,
    HttpClient? httpClient,
  }) : _localCache = localCache,
       _supabaseUrl =
           supabaseUrl ??
           const String.fromEnvironment(
             'SUPABASE_URL',
             defaultValue: 'https://jhvdnlqqpxtlopzuelsb.supabase.co',
           ),
       _supabaseAnonKey =
           supabaseAnonKey ??
           const String.fromEnvironment(
             'SUPABASE_ANON_KEY',
             defaultValue:
                 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImpodmRubHFxcHh0bG9wenVlbHNiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM2NTMwOTIsImV4cCI6MjEwOTIyOTA5Mn0.p6WpIywYH1uxaHfoWsXBeMO8W2b5iynHEToj6v4IXuU',
           ),
       _http = httpClient ?? HttpClient() {
    _http.connectionTimeout = const Duration(seconds: 8);
  }

  final LocalMemoryTicketRepository _localCache;
  final String _supabaseUrl;
  final String _supabaseAnonKey;
  final HttpClient _http;
  String? _accessToken;
  String? _refreshToken;
  bool _isSyncing = false;
  bool _sessionExpired = false;

  static const String _kJwtPrefsKey = 'kesta_supabase_jwt_v1';
  static const String _kRefreshTokenPrefsKey = 'kesta_supabase_refresh_v1';
  static const String _kAuthCallbackUrl = 'kesta://kesta.app/auth-callback';
  static const Duration _kRequestTimeout = Duration(seconds: 12);
  static const Duration _kAiRequestTimeout = Duration(seconds: 60);

  bool get isCloudConfigured =>
      _supabaseUrl.isNotEmpty &&
      _supabaseAnonKey.isNotEmpty &&
      !_supabaseUrl.contains('your-project-ref');

  Map<String, String> get _headers => <String, String>{
    'apikey': _supabaseAnonKey,
    'Authorization': 'Bearer ${_accessToken ?? _supabaseAnonKey}',
    'Content-Type': 'application/json',
  };

  Future<void> _persistTokens({
    String? accessToken,
    String? refreshToken,
  }) async {
    if (accessToken != null && accessToken.isNotEmpty) {
      _accessToken = accessToken;
      _sessionExpired = false;
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (_accessToken != null && _accessToken!.isNotEmpty) {
        await prefs.setString(_kJwtPrefsKey, _accessToken!);
      }
      if (_refreshToken != null && _refreshToken!.isNotEmpty) {
        await prefs.setString(_kRefreshTokenPrefsKey, _refreshToken!);
      }
    } catch (e) {
      debugPrint('[TicketRepo] Error persistiendo tokens de sesión: $e');
    }
  }

  Future<void> _clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kJwtPrefsKey);
      await prefs.remove(_kRefreshTokenPrefsKey);
    } catch (e) {
      debugPrint('[TicketRepo] Error limpiando tokens de sesión: $e');
    }
  }

  Future<bool> _refreshSession() async {
    final String? rt = _refreshToken;
    if (!isCloudConfigured || rt == null || rt.isEmpty) return false;
    try {
      final Uri uri = Uri.parse(
        '$_supabaseUrl/auth/v1/token?grant_type=refresh_token',
      );
      final Map<String, dynamic>? resp = await _requestJson(
        'POST',
        uri,
        body: <String, dynamic>{'refresh_token': rt},
        allowAuthRetry: false,
      );
      final String? newAccess = resp?['access_token']?.toString();
      final String? newRefresh = resp?['refresh_token']?.toString();
      if (newAccess != null && newAccess.isNotEmpty) {
        await _persistTokens(
          accessToken: newAccess,
          refreshToken: newRefresh,
        );
        return true;
      }
    } catch (e) {
      debugPrint('[TicketRepo] Error refrescando sesión Supabase: $e');
    }
    return false;
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String id) => _uuidRegex.hasMatch(id.trim());

  String? _extractReceiptIdFromRpc(Map<String, dynamic>? rpcResp) {
    if (rpcResp == null) return null;
    final dynamic direct = rpcResp['receipt_id'] ?? rpcResp['id'];
    if (direct is String && direct.isNotEmpty) return direct;
    final dynamic data = rpcResp['data'];
    if (data is String && data.isNotEmpty) return data;
    if (data is Map<String, dynamic>) {
      final dynamic nested = data['receipt_id'] ?? data['id'];
      if (nested is String && nested.isNotEmpty) return nested;
    }
    if (data is List<dynamic> && data.isNotEmpty) {
      final dynamic first = data.first;
      if (first is String && first.isNotEmpty) return first;
      if (first is Map<String, dynamic>) {
        final dynamic nested = first['receipt_id'] ?? first['id'];
        if (nested is String && nested.isNotEmpty) return nested;
      }
    }
    return null;
  }

  String _receiptFingerprint(ReceiptEntity receipt) {
    final String? seriesId = receipt.recurringSeriesId?.trim();
    if (receipt.isRecurring && seriesId != null && seriesId.isNotEmpty) {
      final String month = receipt.purchaseDate.month.toString().padLeft(2, '0');
      return 'recurring_${seriesId}_${receipt.purchaseDate.year}_$month';
    }
    return '${receipt.merchantName.toLowerCase()}_${receipt.isoDate}_${receipt.totalCents}_${receipt.id}';
  }

  Map<String, dynamic> _buildSaveReceiptRpcBody(
    ReceiptEntity receipt, {
    String? imageStoragePathOverride,
    bool includeExistingUuid = true,
  }) {
    final String? seriesId = receipt.recurringSeriesId?.trim();
    return <String, dynamic>{
      'p_merchant_name': receipt.merchantName,
      'p_purchase_date': receipt.isoDate,
      'p_category_id': null,
      'p_currency': receipt.currency,
      'p_total_cents': receipt.totalCents,
      'p_tax_breakdown': receipt.taxBreakdown
          .map((TaxBreakdownLine t) => t.toJson())
          .toList(),
      'p_receipt_fingerprint': _receiptFingerprint(receipt),
      'p_is_deductible': receipt.isDeductible,
      'p_items': receipt.items
          .map((ReceiptLineItem i) => i.toJson())
          .toList(),
      'p_image_storage_path':
          imageStoragePathOverride ?? receipt.imageStoragePath,
      'p_category_slug': canonicalCategorySlug(receipt.categorySlug),
      'p_receipt_id':
          includeExistingUuid && _isUuid(receipt.id) ? receipt.id : null,
      'p_is_recurring': receipt.isRecurring,
      'p_recurring_series_id':
          (seriesId != null && seriesId.isNotEmpty) ? seriesId : null,
      'p_recurring_day': receipt.recurringDay,
      'p_is_recurring_active': receipt.isRecurringActive,
    };
  }

  Future<ReceiptEntity> _uploadReceiptToCloud(
    ReceiptEntity receipt, {
    String? imageStoragePathOverride,
    bool includeExistingUuid = true,
  }) async {
    final Uri rpcUri = Uri.parse(
      '$_supabaseUrl/rest/v1/rpc/save_verified_receipt',
    );
    final Map<String, dynamic>? rpcResp = await _requestJson(
      'POST',
      rpcUri,
      body: _buildSaveReceiptRpcBody(
        receipt,
        imageStoragePathOverride: imageStoragePathOverride,
        includeExistingUuid: includeExistingUuid,
      ),
    );
    final String? cloudId = _extractReceiptIdFromRpc(rpcResp);
    if (cloudId != null && cloudId.isNotEmpty && cloudId != receipt.id) {
      await _localCache.replaceReceiptId(receipt.id, cloudId);
      final Either<Failure, ReceiptEntity> refreshed =
          await _localCache.getReceiptById(cloudId);
      return refreshed.getOrElse((_) => receipt.copyWith(id: cloudId));
    }
    return receipt;
  }

  Future<Map<String, dynamic>?> _requestJson(
    String method,
    Uri uri, {
    Object? body,
    Map<String, String>? extraHeaders,
    bool allowAuthRetry = true,
    Duration timeout = _kRequestTimeout,
  }) async {
    final HttpClientRequest req = await _http
        .openUrl(method, uri)
        .timeout(timeout);
    _headers.forEach(req.headers.set);
    extraHeaders?.forEach(req.headers.set);
    if (body != null) {
      req.add(utf8.encode(jsonEncode(body)));
    }
    final HttpClientResponse resp = await req.close().timeout(timeout);
    final String raw = await resp
        .transform(utf8.decoder)
        .join()
        .timeout(timeout);

    if (resp.statusCode == 401 &&
        allowAuthRetry &&
        !uri.path.contains('/auth/v1/token')) {
      final bool refreshed =
          (_refreshToken != null && _refreshToken!.isNotEmpty)
              ? await _refreshSession()
              : false;
      if (refreshed) {
        return _requestJson(
          method,
          uri,
          body: body,
          extraHeaders: extraHeaders,
          allowAuthRetry: false,
          timeout: timeout,
        );
      }
      _sessionExpired = true;
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      String errMsg = 'HTTP ${resp.statusCode}';
      try {
        final Map<String, dynamic> errJson =
            jsonDecode(raw) as Map<String, dynamic>;
        errMsg =
            (errJson['msg'] ??
                    errJson['error_description'] ??
                    errJson['message'] ??
                    errJson['error'] ??
                    errMsg)
                .toString();
      } catch (_) {}
      throw HttpException(errMsg, uri: uri);
    }
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final dynamic decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'data': decoded};
  }

  Future<void> hydrateSessionAndCache() async {
    await _localCache.hydrateFromDisk();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _accessToken = prefs.getString(_kJwtPrefsKey);
      _refreshToken = prefs.getString(_kRefreshTokenPrefsKey);
      if (_accessToken != null &&
          _accessToken!.isNotEmpty &&
          isCloudConfigured) {
        await _syncReceiptsFromSupabase();
      }
    } catch (e) {
      debugPrint('[TicketRepo] Error hidratando sesión: $e');
    }
  }

  @override
  Future<Either<Failure, void>> syncWithCloud() async {
    if (!isCloudConfigured || _accessToken == null || isOfflineSimulated) {
      return const Right<Failure, void>(null);
    }
    await _syncReceiptsFromSupabase();
    if (_sessionExpired) {
      await _clearTokens();
      await _localCache.signOut();
      return const Left<Failure, void>(
        ValidationFailure(
          'Tu sesión ha caducado. Inicia sesión de nuevo para seguir sincronizando tus tickets.',
          code: AppErrorCode.authSessionExpired,
        ),
      );
    }
    return const Right<Failure, void>(null);
  }

  Future<void> _syncReceiptsFromSupabase() async {
    if (_isSyncing ||
        !isCloudConfigured ||
        _accessToken == null ||
        isOfflineSimulated) {
      return;
    }
    _isSyncing = true;
    try {
      final Uri uri = Uri.parse(
        '$_supabaseUrl/rest/v1/receipts?select=*,receipt_items(*),categories(slug,name_es)&order=purchase_date.desc',
      );
      final Map<String, dynamic>? res = await _requestJson('GET', uri);
      final dynamic listData = res?['data'];
      final List<ReceiptEntity> cloudReceipts = <ReceiptEntity>[];
      if (listData is List<dynamic>) {
        for (final dynamic item in listData) {
          if (item is Map<String, dynamic>) {
            try {
              cloudReceipts.add(ReceiptEntity.fromJson(item));
            } catch (e) {
              debugPrint('[TicketRepo] Error parseando ticket remoto: $e');
            }
          }
        }
      }

      // Upload only truly unsynced local offline receipts (non-UUID IDs).
      // Receipts with a cloud UUID that are absent from `cloudIds` were deleted
      // on another device and should NOT be resurrected.
      final Either<Failure, List<ReceiptEntity>> localRes =
          await _localCache.getReceipts();
      final List<ReceiptEntity> localList =
          localRes.getOrElse((_) => <ReceiptEntity>[]);
      final Set<String> cloudIds =
          cloudReceipts.map((ReceiptEntity r) => r.id).toSet();
      final List<ReceiptEntity> stillUnsynced = <ReceiptEntity>[];

      for (final ReceiptEntity localR in localList) {
        if (!cloudIds.contains(localR.id) && !_isUuid(localR.id)) {
          try {
            final ReceiptEntity uploaded = await _uploadReceiptToCloud(
              localR,
              includeExistingUuid: false,
            );
            final int existingCloudIdx = cloudReceipts.indexWhere(
              (ReceiptEntity r) => r.id == uploaded.id,
            );
            if (existingCloudIdx >= 0) {
              cloudReceipts[existingCloudIdx] = uploaded;
            } else {
              cloudReceipts.add(uploaded);
              cloudIds.add(uploaded.id);
            }
          } catch (e) {
            stillUnsynced.add(localR);
            debugPrint(
              '[TicketRepo] Error subiendo ticket local pendiente a la nube: $e',
            );
          }
        }
      }

      // Replace local cache with authoritative cloud list + any failed offline drafts
      final List<ReceiptEntity> authoritative = <ReceiptEntity>[
        ...cloudReceipts,
        ...stillUnsynced,
      ]..sort(
          (ReceiptEntity a, ReceiptEntity b) =>
              b.purchaseDate.compareTo(a.purchaseDate),
        );
      await _localCache.replaceAllReceiptsFromCloud(authoritative);
      debugPrint(
        '[TicketRepo] Sincronización nube completada. Total tickets: ${authoritative.length}',
      );
    } catch (e) {
      debugPrint('[TicketRepo] Error en _syncReceiptsFromSupabase: $e');
    } finally {
      _isSyncing = false;
    }
  }

  @override
  Future<Either<Failure, UserProfile>> signIn({
    required String email,
    required String provider,
    String? password,
    bool isSignUp = false,
    String? fullName,
    String? nonce,
  }) async {
    final String cleanEmail = email.trim();
    if (cleanEmail.isEmpty && provider == 'email') {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }

    final bool isOAuthIdToken = isCloudConfigured &&
        (provider == 'google' || provider == 'apple') &&
        password != null &&
        password.isNotEmpty &&
        password != 'google_oauth_token' &&
        password != 'apple_oauth_token';

    if (isOAuthIdToken) {
      try {
        final Uri authUri =
            Uri.parse('$_supabaseUrl/auth/v1/token?grant_type=id_token');
        final Map<String, dynamic> authBody = <String, dynamic>{
          'provider': provider,
          'id_token': password.trim(),
        };
        if (nonce != null && nonce.isNotEmpty) {
          authBody['nonce'] = nonce;
        }
        final Map<String, dynamic>? authResp = await _requestJson(
          'POST',
          authUri,
          body: authBody,
        );
        final String? token = authResp?['access_token']?.toString();
        final String? refreshToken = authResp?['refresh_token']?.toString();
        final Map<String, dynamic>? userMap =
            (authResp?['user'] as Map<String, dynamic>?) ?? authResp;
        final String uid = (userMap?['id'] ?? 'usr-$provider').toString();

        if (token != null && token.isNotEmpty) {
          await _persistTokens(
            accessToken: token,
            refreshToken: refreshToken,
          );
        }

        final String fallbackName =
            provider == 'apple' ? 'Usuario Apple' : 'Usuario Google';
        final String fallbackEmail = provider == 'apple'
            ? 'usuario@privaterelay.appleid.com'
            : 'usuario@gmail.com';
        final Map<String, dynamic>? metadata =
            userMap?['user_metadata'] as Map<String, dynamic>?;
        final String providedName = (fullName ?? '').trim();
        final String resolvedEmail = cleanEmail.isNotEmpty
            ? cleanEmail
            : (userMap?['email'] ?? fallbackEmail).toString();
        final String displayName = (providedName.isNotEmpty
                ? providedName
                : (metadata?['full_name'] ??
                    metadata?['name'] ??
                    (resolvedEmail.contains('@')
                        ? resolvedEmail.split('@').first
                        : fallbackName)))
            .toString();

        final UserProfile profile = UserProfile(
          id: uid,
          email: resolvedEmail,
          displayName: displayName.isNotEmpty
              ? displayName[0].toUpperCase() + displayName.substring(1)
              : fallbackName,
          preferredLocale: _localCache.currentLocale,
          defaultCurrency: 'EUR',
          planTier: 'free',
        );
        await _localCache.saveUserSession(profile);
        await _syncReceiptsFromSupabase();
        return Right<Failure, UserProfile>(profile);
      } on HttpException catch (e) {
        return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
      } catch (_) {
        // Fallback to local session if offline
      }
    }

    if (isCloudConfigured && provider == 'email') {
      if (password == null || password.trim().length < 6) {
        return const Left<Failure, UserProfile>(
          ValidationFailure(
            'La contraseña debe tener al menos 6 caracteres.',
            code: AppErrorCode.authPasswordTooShort,
          ),
        );
      }
      try {
        final Uri authUri = isSignUp
            ? Uri.parse(
                '$_supabaseUrl/auth/v1/signup?redirect_to=${Uri.encodeComponent(_kAuthCallbackUrl)}',
              )
            : Uri.parse('$_supabaseUrl/auth/v1/token?grant_type=password');
        final Map<String, dynamic> reqBody = <String, dynamic>{
          'email': cleanEmail,
          'password': password.trim(),
        };
        if (isSignUp && fullName != null && fullName.trim().isNotEmpty) {
          reqBody['data'] = <String, dynamic>{
            'full_name': fullName.trim(),
          };
        }
        final Map<String, dynamic>? authResp = await _requestJson(
          'POST',
          authUri,
          body: reqBody,
        );
        final String? token = authResp?['access_token']?.toString();
        final String? refreshToken = authResp?['refresh_token']?.toString();
        if (isSignUp && (token == null || token.isEmpty)) {
          return const Left<Failure, UserProfile>(
            ValidationFailure(
              'Cuenta creada. Revisa tu correo electrónico para confirmarla antes de iniciar sesión.',
              code: AppErrorCode.authConfirmEmail,
            ),
          );
        }

        final Map<String, dynamic>? userMap =
            (authResp?['user'] as Map<String, dynamic>?) ?? authResp;
        final String uid = (userMap?['id'] ?? 'usr-cloud').toString();

        if (token != null && token.isNotEmpty) {
          await _persistTokens(
            accessToken: token,
            refreshToken: refreshToken,
          );
        }

        final Map<String, dynamic>? metadata =
            userMap?['user_metadata'] as Map<String, dynamic>?;
        final String metaName =
            (metadata?['full_name'] ?? metadata?['name'] ?? '')
                .toString()
                .trim();
        final String namePart = (fullName != null && fullName.trim().isNotEmpty)
            ? fullName.trim()
            : (metaName.isNotEmpty
                ? metaName
                : cleanEmail.split('@').first.replaceAll('.', ' '));
        final UserProfile profile = UserProfile(
          id: uid,
          email: cleanEmail,
          displayName: namePart.isNotEmpty
              ? namePart[0].toUpperCase() + namePart.substring(1)
              : 'Usuario Kesta',
          preferredLocale: _localCache.currentLocale,
          defaultCurrency: 'EUR',
          planTier: 'free',
        );
        await _localCache.saveUserSession(profile);
        await _syncReceiptsFromSupabase();
        return Right<Failure, UserProfile>(profile);
      } on HttpException catch (e) {
        return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
      } catch (e) {
        return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
      }
    }

    return _localCache.signIn(
      email: cleanEmail,
      provider: provider,
      password: password,
      isSignUp: isSignUp,
      fullName: fullName,
    );
  }

  @override
  Future<Either<Failure, UserProfile>> completeAuthCallback({
    required String accessToken,
    String? refreshToken,
  }) async {
    final String cleanToken = accessToken.trim();
    if (cleanToken.isEmpty) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'El enlace de confirmación no es válido o ha caducado.',
          code: AppErrorCode.authGenericFailed,
        ),
      );
    }

    if (!isCloudConfigured) {
      return _localCache.completeAuthCallback(
        accessToken: cleanToken,
        refreshToken: refreshToken,
      );
    }

    try {
      await _persistTokens(
        accessToken: cleanToken,
        refreshToken: refreshToken,
      );
      final Uri userUri = Uri.parse('$_supabaseUrl/auth/v1/user');
      final Map<String, dynamic>? userMap = await _requestJson(
        'GET',
        userUri,
        allowAuthRetry: false,
      );
      final String uid = (userMap?['id'] ?? 'usr-cloud').toString();
      final String email = (userMap?['email'] ?? '').toString();
      final Map<String, dynamic>? metadata =
          userMap?['user_metadata'] as Map<String, dynamic>?;
      final String rawName = (metadata?['full_name'] ??
              metadata?['name'] ??
              (email.contains('@') ? email.split('@').first : 'Usuario Kesta'))
          .toString()
          .trim();

      final UserProfile profile = UserProfile(
        id: uid,
        email: email,
        displayName: rawName.isNotEmpty
            ? rawName[0].toUpperCase() + rawName.substring(1)
            : 'Usuario Kesta',
        preferredLocale: _localCache.currentLocale,
        defaultCurrency: 'EUR',
        planTier: 'free',
      );
      await _localCache.saveUserSession(profile);
      await _syncReceiptsFromSupabase();
      return Right<Failure, UserProfile>(profile);
    } catch (e) {
      await _clearTokens();
      return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
    }
  }

  @override
  Future<Either<Failure, void>> resendConfirmationEmail(String email) async {
    final String cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      return const Left<Failure, void>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    if (!isCloudConfigured) {
      return _localCache.resendConfirmationEmail(cleanEmail);
    }
    try {
      final Uri uri = Uri.parse(
        '$_supabaseUrl/auth/v1/resend?redirect_to=${Uri.encodeComponent(_kAuthCallbackUrl)}',
      );
      await _requestJson(
        'POST',
        uri,
        body: <String, String>{
          'type': 'signup',
          'email': cleanEmail,
        },
        allowAuthRetry: false,
      );
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(mapExceptionToFailure(e, isAuth: true));
    }
  }

  @override
  Future<Either<Failure, void>> requestPasswordReset(String email) async {
    final String cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return const Left<Failure, void>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    if (!isCloudConfigured) {
      return _localCache.requestPasswordReset(cleanEmail);
    }
    try {
      final Uri uri = Uri.parse(
        '$_supabaseUrl/auth/v1/recover?redirect_to=${Uri.encodeComponent(_kAuthCallbackUrl)}',
      );
      await _requestJson(
        'POST',
        uri,
        body: <String, String>{'email': cleanEmail},
        allowAuthRetry: false,
      );
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(mapExceptionToFailure(e, isAuth: true));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> verifyEmailOtp({
    required String email,
    required String token,
    required String type,
  }) async {
    final String cleanEmail = email.trim();
    final String cleanToken = token.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'Introduce un correo electrónico válido.',
          code: AppErrorCode.authInvalidEmail,
        ),
      );
    }
    if (cleanToken.length < 6) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'El código de 6 dígitos no es válido o ha caducado.',
          code: AppErrorCode.authInvalidOtp,
        ),
      );
    }
    if (!isCloudConfigured) {
      return _localCache.verifyEmailOtp(
        email: cleanEmail,
        token: cleanToken,
        type: type,
      );
    }
    try {
      final Uri uri = Uri.parse('$_supabaseUrl/auth/v1/verify');
      final Map<String, dynamic>? resp = await _requestJson(
        'POST',
        uri,
        body: <String, String>{
          'email': cleanEmail,
          'token': cleanToken,
          'type': type,
        },
        allowAuthRetry: false,
      );
      final String? accessToken = resp?['access_token']?.toString();
      final String? refreshToken = resp?['refresh_token']?.toString();
      if (accessToken == null || accessToken.isEmpty) {
        return const Left<Failure, UserProfile>(
          ValidationFailure(
            'El código de 6 dígitos no es válido o ha caducado.',
            code: AppErrorCode.authInvalidOtp,
          ),
        );
      }
      await _persistTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      final Map<String, dynamic>? userMap =
          (resp?['user'] as Map<String, dynamic>?) ?? resp;
      final String uid = (userMap?['id'] ?? 'usr-cloud').toString();
      final String resolvedEmail = (userMap?['email'] ?? cleanEmail).toString();
      final Map<String, dynamic>? metadata =
          userMap?['user_metadata'] as Map<String, dynamic>?;
      final String rawName = (metadata?['full_name'] ??
              metadata?['name'] ??
              (resolvedEmail.contains('@')
                  ? resolvedEmail.split('@').first.replaceAll('.', ' ')
                  : 'Usuario Kesta'))
          .toString()
          .trim();

      final UserProfile profile = UserProfile(
        id: uid,
        email: resolvedEmail,
        displayName: rawName.isNotEmpty
            ? rawName[0].toUpperCase() + rawName.substring(1)
            : 'Usuario Kesta',
        preferredLocale: _localCache.currentLocale,
        defaultCurrency: 'EUR',
        planTier: 'free',
      );
      if (type == 'signup') {
        await _localCache.saveUserSession(profile);
        await _syncReceiptsFromSupabase();
      }
      return Right<Failure, UserProfile>(profile);
    } catch (e) {
      return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updatePassword({
    required String newPassword,
    String? recoveryAccessToken,
    String? recoveryRefreshToken,
  }) async {
    final String cleanPass = newPassword.trim();
    if (cleanPass.length < 6) {
      return const Left<Failure, UserProfile>(
        ValidationFailure(
          'La contraseña debe tener al menos 6 caracteres.',
          code: AppErrorCode.authPasswordTooShort,
        ),
      );
    }
    if (!isCloudConfigured) {
      return _localCache.updatePassword(
        newPassword: cleanPass,
        recoveryAccessToken: recoveryAccessToken,
        recoveryRefreshToken: recoveryRefreshToken,
      );
    }
    try {
      if (recoveryAccessToken != null && recoveryAccessToken.trim().isNotEmpty) {
        await _persistTokens(
          accessToken: recoveryAccessToken.trim(),
          refreshToken: recoveryRefreshToken,
        );
      }
      final Uri uri = Uri.parse('$_supabaseUrl/auth/v1/user');
      final Map<String, dynamic>? userMap = await _requestJson(
        'PUT',
        uri,
        body: <String, String>{'password': cleanPass},
        allowAuthRetry: false,
      );
      final String uid = (userMap?['id'] ?? 'usr-cloud').toString();
      final String resolvedEmail = (userMap?['email'] ?? '').toString();
      final Map<String, dynamic>? metadata =
          userMap?['user_metadata'] as Map<String, dynamic>?;
      final String rawName = (metadata?['full_name'] ??
              metadata?['name'] ??
              (resolvedEmail.contains('@')
                  ? resolvedEmail.split('@').first.replaceAll('.', ' ')
                  : 'Usuario Kesta'))
          .toString()
          .trim();

      final UserProfile profile = UserProfile(
        id: uid,
        email: resolvedEmail,
        displayName: rawName.isNotEmpty
            ? rawName[0].toUpperCase() + rawName.substring(1)
            : 'Usuario Kesta',
        preferredLocale: _localCache.currentLocale,
        defaultCurrency: 'EUR',
        planTier: 'free',
      );
      await _localCache.saveUserSession(profile);
      await _syncReceiptsFromSupabase();
      return Right<Failure, UserProfile>(profile);
    } catch (e) {
      return Left<Failure, UserProfile>(mapExceptionToFailure(e, isAuth: true));
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    await _clearTokens();
    return _localCache.signOut();
  }

  @override
  Future<Either<Failure, UserProfile>> getCurrentUser() =>
      _localCache.getCurrentUser();

  @override
  Future<Either<Failure, UserProfile>> updateLocale(String locale) =>
      _localCache.updateLocale(locale);

  @override
  Future<Either<Failure, UserProfile>> updateCurrency(String currency) =>
      _localCache.updateCurrency(currency);

  @override
  Future<Either<Failure, UserProfile>> updateThemePreference(String theme) =>
      _localCache.updateThemePreference(theme);

  @override
  bool get isOfflineSimulated => _localCache.isOfflineSimulated;

  @override
  Future<void> setOfflineMode(bool isOffline) async {
    await _localCache.setOfflineMode(isOffline);
    if (!isOffline && isCloudConfigured && _accessToken != null) {
      await _syncReceiptsFromSupabase();
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccountAndData() async {
    if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
      try {
        final Uri uri = Uri.parse('$_supabaseUrl/functions/v1/delete-account');
        await _requestJson(
          'POST',
          uri,
          body: <String, String>{'confirm': 'DELETE'},
        );
      } on HttpException catch (e) {
        debugPrint('[TicketRepo] Error eliminando cuenta en servidor: $e');
        return const Left<Failure, void>(
          ServerFailure(
            'No se pudo eliminar la cuenta en el servidor.',
            AppErrorCode.accountDeleteFailed,
          ),
        );
      } catch (e) {
        debugPrint(
          '[TicketRepo] Error de conexión al eliminar cuenta en servidor: $e',
        );
        return Left<Failure, void>(mapExceptionToFailure(e));
      }
    }
    await _clearTokens();
    return _localCache.deleteAccountAndData();
  }

  @override
  Future<Either<Failure, List<ReceiptEntity>>> getReceipts({
    String? searchQuery,
    String? categorySlug,
  }) => _localCache.getReceipts(
    searchQuery: searchQuery,
    categorySlug: categorySlug,
  );

  @override
  Future<Either<Failure, ReceiptEntity>> getReceiptById(String id) =>
      _localCache.getReceiptById(id);

  Future<({Uint8List bytes, String mimeType})> _optimizeImage(
    Uint8List rawBytes,
    String originalMime,
  ) async {
    // Si ya es un JPEG o PDF de tamaño razonable (<= 2.5 MB), conservar formato para no inflar a PNG
    if (originalMime == 'application/pdf' ||
        (originalMime == 'image/jpeg' && rawBytes.lengthInBytes <= 2500000)) {
      return (bytes: rawBytes, mimeType: originalMime);
    }
    // Si pesa menos de 1 MB, no re-escalar
    if (rawBytes.lengthInBytes <= 1000000) {
      return (bytes: rawBytes, mimeType: originalMime);
    }
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(
        rawBytes,
        targetWidth: 1080,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ByteData? data = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data != null && data.lengthInBytes < rawBytes.lengthInBytes) {
        final Uint8List optimized = data.buffer.asUint8List();
        debugPrint(
          '[ImageCompress] Pre-procesamiento 1080px completado: '
          '${(rawBytes.lengthInBytes / 1024).round()} KB -> ${(optimized.lengthInBytes / 1024).round()} KB',
        );
        return (bytes: optimized, mimeType: 'image/png');
      }
    } catch (e) {
      debugPrint('[ImageCompress] No se pudo redimensionar imagen a 1080px: $e');
    }
    return (bytes: rawBytes, mimeType: originalMime);
  }

  @override
  Future<Either<Failure, ReceiptEntity>> extractReceiptWithAi({
    required String presetType,
    required bool isOfflineSimulated,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String? geminiApiKeyOverride,
    String? localImagePath,
  }) async {
    if (isOfflineSimulated) {
      return const Left<Failure, ReceiptEntity>(
        NetworkFailure(
          'Necesitas conexión a internet para procesar el ticket con IA.',
          AppErrorCode.scanOffline,
        ),
      );
    }

    // Backend-First con Deduplicación SHA-256 + Cascada de Respaldo en Edge Function
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final ({Uint8List bytes, String mimeType}) opt = await _optimizeImage(
        imageBytes,
        mimeType,
      );
      final String imageHash = sha256.convert(opt.bytes).toString();
      final String base64Image = base64Encode(opt.bytes);
      final String effectiveMime = opt.mimeType;

      if (isCloudConfigured) {
        try {
          debugPrint(
            '[TicketRepo] Delegando a Edge Function (extract-receipt)... '
            'Huella SHA-256: ${imageHash.substring(0, 12)}...',
          );
          final Uri fnUri = Uri.parse(
            '$_supabaseUrl/functions/v1/extract-receipt',
          );
          final Map<String, dynamic>? resp = await _requestJson(
            'POST',
            fnUri,
            timeout: _kAiRequestTimeout,
            body: <String, dynamic>{
              'image_base64': base64Image,
              'image_hash': imageHash,
              'mime_type': effectiveMime,
              'locale': _localCache.currentLocale,
              if (geminiApiKeyOverride != null &&
                  geminiApiKeyOverride.isNotEmpty)
                'gemini_api_key': geminiApiKeyOverride,
            },
          );
          if (resp != null && resp['error'] == null) {
            final ReceiptEntity extracted = ReceiptEntity.fromJson(resp);
            final bool isCached = resp['cached'] == true;
            debugPrint(
              '[TicketRepo] ¡Extracción completada! '
              'Comercio: ${extracted.merchantName}, Items: ${extracted.items.length}, '
              'Total: ${formatCents(extracted.totalCents)}, '
              'Proveedor: ${resp['ai_provider_used']} '
              '(Cache SHA-256: ${isCached ? "HIT - 0€" : "MISS - IA"})',
            );
            return Right<Failure, ReceiptEntity>(
              extracted.copyWith(imageLocalPath: localImagePath),
            );
          } else if (resp != null && resp['error'] != null) {
            final String msg = resp['message']?.toString() ??
                'No se ha podido leer el ticket con la nitidez requerida.';
            return Left<Failure, ReceiptEntity>(
              ServerFailure(msg, AppErrorCode.scanImageUnreadable),
            );
          }
        } catch (e) {
          debugPrint('[TicketRepo] Error conectando con Supabase Edge Function: $e');
          final Failure mapped = mapExceptionToFailure(e);
          if (mapped is NetworkFailure) {
            return Left<Failure, ReceiptEntity>(mapped);
          }
          return const Left<Failure, ReceiptEntity>(
            ServerFailure(
              'No se ha podido leer el ticket con la nitidez requerida o los modelos están saturados. Acércate a los productos y reintenta.',
              AppErrorCode.scanImageUnreadable,
            ),
          );
        }
      }

      // Si la nube no está configurada, usar caché local
      return _localCache.extractReceiptWithAi(
        presetType: presetType,
        isOfflineSimulated: isOfflineSimulated,
        localImagePath: localImagePath,
      );
    }

    return _localCache.extractReceiptWithAi(
      presetType: presetType,
      isOfflineSimulated: isOfflineSimulated,
      localImagePath: localImagePath,
    );
  }

  Future<String?> uploadReceiptImage({
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    if (!isCloudConfigured || _accessToken == null || _accessToken!.isEmpty) {
      return null;
    }
    try {
      final Either<Failure, UserProfile> userRes =
          await _localCache.getCurrentUser();
      final String userId = userRes.fold(
        (_) => '',
        (UserProfile u) => u.id.trim(),
      );
      if (userId.isEmpty) {
        return null;
      }
      final String objectPath = '$userId/$fileName';
      final Uri uri = Uri.parse(
        '$_supabaseUrl/storage/v1/object/receipt-images/$objectPath',
      );
      final HttpClientRequest req = await _http
          .openUrl('POST', uri)
          .timeout(_kRequestTimeout);
      _headers.forEach(req.headers.set);
      req.headers.set('Content-Type', mimeType);
      req.headers.set('x-upsert', 'true');
      req.add(bytes);
      final HttpClientResponse resp = await req.close().timeout(
        _kRequestTimeout,
      );
      await resp.drain<void>().timeout(_kRequestTimeout);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return objectPath;
      }
      debugPrint(
        '[TicketRepo] Error subiendo imagen a Storage: HTTP ${resp.statusCode}',
      );
    } catch (e) {
      debugPrint('[TicketRepo] Excepción subiendo imagen a Storage: $e');
    }
    return null;
  }

  @override
  Future<Either<Failure, ReceiptEntity>> saveVerifiedReceipt(
    ReceiptEntity draft,
  ) async {
    String? storagePath = draft.imageStoragePath;
    if (storagePath == null &&
        draft.imageLocalPath != null &&
        isCloudConfigured) {
      try {
        final File localFile = File(draft.imageLocalPath!);
        if (await localFile.exists()) {
          final Uint8List bytes = await localFile.readAsBytes();
          final String fileName = '${draft.id}.jpg';
          storagePath = await uploadReceiptImage(
            bytes: bytes,
            fileName: fileName,
          );
        }
      } catch (e) {
        debugPrint('[TicketRepo] Error leyendo imagen local del ticket: $e');
      }
    }

    final ReceiptEntity updatedDraft = draft.copyWith(
      imageStoragePath: storagePath,
    );

    final Either<Failure, ReceiptEntity> localRes = await _localCache
        .saveVerifiedReceipt(updatedDraft);
    if (localRes.isLeft()) {
      return localRes;
    }

    ReceiptEntity saved = localRes.getOrElse((_) => updatedDraft);

    if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
      try {
        saved = await _uploadReceiptToCloud(
          saved,
          imageStoragePathOverride: storagePath,
        );
      } catch (e) {
        debugPrint(
          '[TicketRepo] Error guardando ticket en Supabase (conservado en caché local): $e',
        );
      }
    }
    return Right<Failure, ReceiptEntity>(saved);
  }

  @override
  Future<Either<Failure, void>> deleteReceipt(String id) async {
    if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
      try {
        final Uri uri = Uri.parse(
          '$_supabaseUrl/rest/v1/receipts?id=eq.${Uri.encodeComponent(id)}',
        );
        await _requestJson('DELETE', uri);
      } catch (_) {}
    }
    return _localCache.deleteReceipt(id);
  }

  @override
  Future<Either<Failure, AnalyticsSummary>> getAnalyticsSummary(
    AnalyticsPeriod period, {
    DateTime? referenceDate,
  }) => _localCache.getAnalyticsSummary(period, referenceDate: referenceDate);

  @override
  Future<Either<Failure, ProductPriceHistory>> getProductPriceHistory(
    String normalizedName,
  ) => _localCache.getProductPriceHistory(normalizedName);

  @override
  Future<Either<Failure, ProductPriceHistory>> togglePriceAlert(
    String normalizedName,
  ) => _localCache.togglePriceAlert(normalizedName);

  @override
  Future<Either<Failure, List<BudgetEntity>>> getBudgets() =>
      _localCache.getBudgets();

  @override
  Future<Either<Failure, List<BudgetEntity>>> upsertBudget({
    required String categorySlug,
    required int monthlyLimitCents,
    required int alertThresholdPercent,
  }) => _localCache.upsertBudget(
    categorySlug: categorySlug,
    monthlyLimitCents: monthlyLimitCents,
    alertThresholdPercent: alertThresholdPercent,
  );

  @override
  Future<Either<Failure, String>> exportReceiptsCsv({
    String? categorySlug,
    bool deductibleOnly = false,
  }) => _localCache.exportReceiptsCsv(
    categorySlug: categorySlug,
    deductibleOnly: deductibleOnly,
  );

  @override
  Future<Either<Failure, List<ReceiptEntity>>> loadDemoSampleReceipts() =>
      _localCache.loadDemoSampleReceipts();

  @override
  Future<Either<Failure, List<ReceiptEntity>>> materializeRecurringReceipts({
    DateTime? now,
  }) async {
    final Either<Failure, List<ReceiptEntity>> localRes =
        await _localCache.materializeRecurringReceipts(now: now);
    if (localRes.isLeft()) {
      return localRes;
    }

    final List<ReceiptEntity> generated =
        localRes.getOrElse((_) => <ReceiptEntity>[]);
    if (generated.isEmpty ||
        !isCloudConfigured ||
        _accessToken == null ||
        isOfflineSimulated) {
      return Right<Failure, List<ReceiptEntity>>(generated);
    }

    final List<ReceiptEntity> synced = <ReceiptEntity>[];
    for (final ReceiptEntity receipt in generated) {
      try {
        final ReceiptEntity uploaded = await _uploadReceiptToCloud(
          receipt,
          includeExistingUuid: false,
        );
        synced.add(uploaded);
      } catch (e) {
        synced.add(receipt);
        debugPrint(
          '[TicketRepo] Error subiendo ocurrencia recurrente a Supabase (conservada en local): $e',
        );
      }
    }
    return Right<Failure, List<ReceiptEntity>>(synced);
  }

  @override
  Future<Either<Failure, void>> setRecurringSeriesActive({
    required String seriesId,
    required bool isActive,
  }) async {
    final Either<Failure, void> localRes = await _localCache
        .updateRecurringSeriesActiveLocalOnly(
          seriesId: seriesId,
          isActive: isActive,
        );
    if (localRes.isLeft()) {
      return localRes;
    }

    if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
      try {
        final Uri uri = Uri.parse(
          '$_supabaseUrl/rest/v1/receipts?recurring_series_id=eq.${Uri.encodeQueryComponent(seriesId.trim())}',
        );
        await _requestJson(
          'PATCH',
          uri,
          body: <String, dynamic>{'is_recurring_active': isActive},
          extraHeaders: const <String, String>{'Prefer': 'return=minimal'},
        );
      } catch (e) {
        debugPrint(
          '[TicketRepo] Error actualizando estado recurrente en Supabase (conservado en local): $e',
        );
      }
    }

    if (isActive) {
      await materializeRecurringReceipts();
    }
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, ReceiptEntity>> upsertRecurringExpense({
    String? seriesId,
    required String merchantName,
    required String categorySlug,
    required int amountCents,
    required int dayOfMonth,
    required bool isDeductible,
    DateTime? referenceNow,
  }) async {
    final Either<Failure, ReceiptEntity> localRes = await _localCache
        .upsertRecurringExpense(
          seriesId: seriesId,
          merchantName: merchantName,
          categorySlug: categorySlug,
          amountCents: amountCents,
          dayOfMonth: dayOfMonth,
          isDeductible: isDeductible,
          referenceNow: referenceNow,
        );
    return localRes.fold(
      (Failure failure) async => Left<Failure, ReceiptEntity>(failure),
      (ReceiptEntity localSaved) async {
        ReceiptEntity saved = localSaved;
        if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
          try {
            saved = await _uploadReceiptToCloud(localSaved);
          } catch (e) {
            debugPrint(
              '[TicketRepo] Error sincronizando gasto recurrente en Supabase (conservado en local): $e',
            );
          }
        }
        return Right<Failure, ReceiptEntity>(saved);
      },
    );
  }
}
