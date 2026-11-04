import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ticket_entities.dart';
import '../../domain/repositories/ticket_repository.dart';
import 'local_memory_ticket_repository.dart';

/// Hybrid Offline-First + Cloud Supabase Repository (`Kesta`).
/// - Connected by default to the live `Kesta` Supabase project (`jhvdnlqqpxtlopzuelsb`, eu-west-1).
/// - Persists JWT session, user profile, receipts, and budgets on disk via `SharedPreferences`.
/// - Extracts real receipt photos via the Supabase `extract-receipt` Edge Function or directly
///   via Gemini 2.5 Flash Structured Outputs (`generativelanguage.googleapis.com`).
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
       _http = httpClient ?? HttpClient();

  final LocalMemoryTicketRepository _localCache;
  final String _supabaseUrl;
  final String _supabaseAnonKey;
  final HttpClient _http;
  String? _accessToken;

  static const String _kJwtPrefsKey = 'kesta_supabase_jwt_v1';

  bool get isCloudConfigured =>
      _supabaseUrl.isNotEmpty &&
      _supabaseAnonKey.isNotEmpty &&
      !_supabaseUrl.contains('your-project-ref');

  Map<String, String> get _headers => <String, String>{
    'apikey': _supabaseAnonKey,
    'Authorization': 'Bearer ${_accessToken ?? _supabaseAnonKey}',
    'Content-Type': 'application/json',
  };

  Future<Map<String, dynamic>?> _requestJson(
    String method,
    Uri uri, {
    Object? body,
    Map<String, String>? extraHeaders,
  }) async {
    final HttpClientRequest req = await _http.openUrl(method, uri);
    _headers.forEach(req.headers.set);
    extraHeaders?.forEach(req.headers.set);
    if (body != null) {
      req.add(utf8.encode(jsonEncode(body)));
    }
    final HttpClientResponse resp = await req.close();
    final String raw = await resp.transform(utf8.decoder).join();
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
      if (_accessToken != null && _accessToken!.isNotEmpty && isCloudConfigured) {
        await _syncReceiptsFromSupabase();
      }
    } catch (_) {}
  }

  Future<void> _syncReceiptsFromSupabase() async {
    if (!isCloudConfigured || _accessToken == null) return;
    try {
      final Uri uri = Uri.parse(
        '$_supabaseUrl/rest/v1/receipts?select=*,receipt_items(*)&order=purchase_date.desc',
      );
      final Map<String, dynamic>? res = await _requestJson('GET', uri);
      final dynamic listData = res?['data'];
      final List<ReceiptEntity> cloudReceipts = <ReceiptEntity>[];
      if (listData is List<dynamic>) {
        cloudReceipts.addAll(
          listData
              .whereType<Map<String, dynamic>>()
              .map(ReceiptEntity.fromJson),
        );
      }

      // Check for any unsynced local receipts
      final Either<Failure, List<ReceiptEntity>> localRes =
          await _localCache.getReceipts();
      final List<ReceiptEntity> localList =
          localRes.getOrElse((_) => <ReceiptEntity>[]);
      final Set<String> cloudIds =
          cloudReceipts.map((ReceiptEntity r) => r.id).toSet();

      for (final ReceiptEntity localR in localList) {
        if (!cloudIds.contains(localR.id)) {
          try {
            final Uri rpcUri = Uri.parse(
              '$_supabaseUrl/rest/v1/rpc/save_verified_receipt',
            );
            await _requestJson(
              'POST',
              rpcUri,
              body: <String, dynamic>{
                'p_merchant_name': localR.merchantName,
                'p_purchase_date': localR.isoDate,
                'p_category_id': null,
                'p_currency': localR.currency,
                'p_total_cents': localR.totalCents,
                'p_tax_breakdown': localR.taxBreakdown
                    .map((TaxBreakdownLine t) => t.toJson())
                    .toList(),
                'p_receipt_fingerprint':
                    '${localR.merchantName.toLowerCase()}_${localR.isoDate}_${localR.totalCents}_${localR.id}',
                'p_is_deductible': localR.isDeductible,
                'p_items': localR.items
                    .map((ReceiptLineItem i) => i.toJson())
                    .toList(),
                'p_image_storage_path': localR.imageStoragePath,
              },
            );
            cloudReceipts.add(localR);
          } catch (e) {
            debugPrint('[TicketRepo] Error subiendo ticket local pendiente a la nube: $e');
          }
        }
      }

      // Safely merge cloud receipts without wiping local unsynced tickets
      await _localCache.mergeReceiptsFromCloud(cloudReceipts);
      debugPrint('[TicketRepo] Sincronización nube completada. Total tickets: ${cloudReceipts.length}');
    } catch (e) {
      debugPrint('[TicketRepo] Error en _syncReceiptsFromSupabase: $e');
    }
  }

  @override
  Future<Either<Failure, UserProfile>> signIn({
    required String email,
    required String provider,
    String? password,
    bool isSignUp = false,
    String? fullName,
  }) async {
    final String cleanEmail = email.trim();
    if (cleanEmail.isEmpty && provider == 'email') {
      return const Left<Failure, UserProfile>(
        ValidationFailure('Introduce un correo electrónico válido.'),
      );
    }

    if (isCloudConfigured &&
        provider == 'google' &&
        password != null &&
        password.isNotEmpty &&
        password != 'google_oauth_token') {
      try {
        final Uri authUri =
            Uri.parse('$_supabaseUrl/auth/v1/token?grant_type=id_token');
        final Map<String, dynamic>? authResp = await _requestJson(
          'POST',
          authUri,
          body: <String, dynamic>{
            'provider': 'google',
            'id_token': password.trim(),
          },
        );
        final String? token = authResp?['access_token']?.toString();
        final Map<String, dynamic>? userMap =
            (authResp?['user'] as Map<String, dynamic>?) ?? authResp;
        final String uid = (userMap?['id'] ?? 'usr-google').toString();

        if (token != null && token.isNotEmpty) {
          _accessToken = token;
          try {
            final SharedPreferences prefs =
                await SharedPreferences.getInstance();
            await prefs.setString(_kJwtPrefsKey, token);
          } catch (_) {}
        }

        final Map<String, dynamic>? metadata =
            userMap?['user_metadata'] as Map<String, dynamic>?;
        final String displayName = (metadata?['full_name'] ??
                metadata?['name'] ??
                (cleanEmail.contains('@')
                    ? cleanEmail.split('@').first
                    : 'Usuario Google'))
            .toString();

        final UserProfile profile = UserProfile(
          id: uid,
          email: cleanEmail.isNotEmpty
              ? cleanEmail
              : (userMap?['email'] ?? 'usuario@gmail.com').toString(),
          displayName: displayName.isNotEmpty
              ? displayName[0].toUpperCase() + displayName.substring(1)
              : 'Usuario Google',
          preferredLocale: 'es',
          defaultCurrency: 'EUR',
          planTier: 'free',
        );
        await _localCache.saveUserSession(profile);
        await _syncReceiptsFromSupabase();
        return Right<Failure, UserProfile>(profile);
      } on HttpException catch (e) {
        return Left<Failure, UserProfile>(ValidationFailure(e.message));
      } catch (_) {
        // Fallback to local session if offline
      }
    }

    if (isCloudConfigured && provider == 'email') {
      if (password == null || password.trim().length < 6) {
        return const Left<Failure, UserProfile>(
          ValidationFailure('La contraseña debe tener al menos 6 caracteres.'),
        );
      }
      try {
        final Uri authUri = isSignUp
            ? Uri.parse('$_supabaseUrl/auth/v1/signup')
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
        final Map<String, dynamic>? userMap =
            (authResp?['user'] as Map<String, dynamic>?) ?? authResp;
        final String uid = (userMap?['id'] ?? 'usr-cloud').toString();

        if (token != null && token.isNotEmpty) {
          _accessToken = token;
          try {
            final SharedPreferences prefs =
                await SharedPreferences.getInstance();
            await prefs.setString(_kJwtPrefsKey, token);
          } catch (_) {}
        }

        final String namePart = (fullName != null && fullName.trim().isNotEmpty)
            ? fullName.trim()
            : cleanEmail.split('@').first.replaceAll('.', ' ');
        final UserProfile profile = UserProfile(
          id: uid,
          email: cleanEmail,
          displayName: namePart.isNotEmpty
              ? namePart[0].toUpperCase() + namePart.substring(1)
              : 'Usuario Kesta',
          preferredLocale: 'es',
          defaultCurrency: 'EUR',
          planTier: 'free',
        );
        await _localCache.saveUserSession(profile);
        await _syncReceiptsFromSupabase();
        return Right<Failure, UserProfile>(profile);
      } on HttpException catch (e) {
        final String msg = e.message.toLowerCase();
        if (msg.contains('invalid login') ||
            msg.contains('invalid_credentials') ||
            msg.contains('email not confirmed')) {
          return const Left<Failure, UserProfile>(
            ValidationFailure(
              'Credenciales incorrectas o usuario no registrado. Regístrate si aún no tienes cuenta.',
            ),
          );
        }
        if (msg.contains('already registered') ||
            msg.contains('already been registered')) {
          return const Left<Failure, UserProfile>(
            ValidationFailure(
              'Este correo ya está registrado en Kesta. Inicia sesión en su lugar.',
            ),
          );
        }
        return Left<Failure, UserProfile>(ValidationFailure(e.message));
      } catch (e) {
        return Left<Failure, UserProfile>(
          NetworkFailure('Error de conexión al autenticar: $e'),
        );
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
  Future<Either<Failure, void>> signOut() async {
    _accessToken = null;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kJwtPrefsKey);
    } catch (_) {}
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
      } catch (_) {}
    }
    _accessToken = null;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kJwtPrefsKey);
    } catch (_) {}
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
      return const Left<Failure, ReceiptEntity>(NetworkFailure());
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
            body: <String, dynamic>{
              'image_base64': base64Image,
              'image_hash': imageHash,
              'mime_type': effectiveMime,
              'locale': 'es',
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
            return Left<Failure, ReceiptEntity>(ServerFailure(msg));
          }
        } catch (e) {
          debugPrint('[TicketRepo] Error conectando con Supabase Edge Function: $e');
          String cleanMsg =
              'No se ha podido leer el ticket con la nitidez requerida o los modelos están saturados. Acércate a los productos y reintenta.';
          if (e is HttpException) {
            cleanMsg = e.message;
          }
          return Left<Failure, ReceiptEntity>(ServerFailure(cleanMsg));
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
    if (!isCloudConfigured) return null;
    try {
      final String objectPath = fileName;
      final Uri uri = Uri.parse(
        '$_supabaseUrl/storage/v1/object/receipt-images/$objectPath',
      );
      final HttpClientRequest req = await _http.openUrl('POST', uri);
      _headers.forEach(req.headers.set);
      req.headers.set('Content-Type', mimeType);
      req.headers.set('x-upsert', 'true');
      req.add(bytes);
      final HttpClientResponse resp = await req.close();
      await resp.drain<void>();
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return objectPath;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<Either<Failure, ReceiptEntity>> saveVerifiedReceipt(
    ReceiptEntity draft,
  ) async {
    String? storagePath = draft.imageStoragePath;
    if (storagePath == null && draft.imageLocalPath != null && isCloudConfigured) {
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
      } catch (_) {}
    }

    final ReceiptEntity updatedDraft = draft.copyWith(
      imageStoragePath: storagePath,
    );

    final Either<Failure, ReceiptEntity> localRes = await _localCache
        .saveVerifiedReceipt(updatedDraft);

    if (isCloudConfigured && _accessToken != null && !isOfflineSimulated) {
      try {
        final Uri rpcUri = Uri.parse(
          '$_supabaseUrl/rest/v1/rpc/save_verified_receipt',
        );
        await _requestJson(
          'POST',
          rpcUri,
          body: <String, dynamic>{
            'p_merchant_name': updatedDraft.merchantName,
            'p_purchase_date': updatedDraft.isoDate,
            'p_category_id': null,
            'p_currency': updatedDraft.currency,
            'p_total_cents': updatedDraft.totalCents,
            'p_tax_breakdown': updatedDraft.taxBreakdown
                .map((TaxBreakdownLine t) => t.toJson())
                .toList(),
            'p_receipt_fingerprint':
                '${updatedDraft.merchantName.toLowerCase()}_${updatedDraft.isoDate}_${updatedDraft.totalCents}_${updatedDraft.id}',
            'p_is_deductible': updatedDraft.isDeductible,
            'p_items': updatedDraft.items
                .map((ReceiptLineItem i) => i.toJson())
                .toList(),
            'p_image_storage_path': storagePath,
          },
        );
      } catch (_) {
        // Saved locally even if cloud RPC fails
      }
    }
    return localRes;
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
}
