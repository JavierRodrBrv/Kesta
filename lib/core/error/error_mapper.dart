import 'dart:async';
import 'dart:io';

import 'failures.dart';

/// Maps any low-level exception (network, timeout, HTTP, OAuth) into a typed
/// [Failure] with a centralized [AppErrorCode], never leaking raw stack/socket
/// details to end users.
Failure mapExceptionToFailure(Object error, {bool isAuth = false}) {
  if (error is Failure) {
    return error;
  }

  final String raw = error.toString().toLowerCase();

  if (error is SocketException ||
      error is HandshakeException ||
      _looksLikeNetworkError(raw)) {
    return NetworkFailure(
      isAuth
          ? 'No se puede iniciar sesión ni crear una cuenta porque no hay conexión a internet.'
          : 'Sin conexión a internet. Comprueba tu red e inténtalo de nuevo.',
      isAuth ? AppErrorCode.authOffline : AppErrorCode.networkOffline,
    );
  }

  if (error is TimeoutException ||
      raw.contains('timeout') ||
      raw.contains('timed out')) {
    return const NetworkFailure(
      'La conexión tardó demasiado en responder. Inténtalo de nuevo.',
      AppErrorCode.serverTimeout,
    );
  }

  if (error is HttpException) {
    final String msg = error.message.toLowerCase();
    if (msg.contains('otp_expired') ||
        msg.contains('token has expired') ||
        msg.contains('invalid token') ||
        msg.contains('invalid otp')) {
      return const ValidationFailure(
        'El código introducido no es válido o ha caducado. Revisa el correo o solicita uno nuevo.',
        code: AppErrorCode.authInvalidOtp,
      );
    }
    if (msg.contains('invalid login') ||
        msg.contains('invalid_credentials') ||
        msg.contains('email not confirmed')) {
      return const ValidationFailure(
        'Credenciales incorrectas o usuario no registrado. Regístrate si aún no tienes cuenta.',
        code: AppErrorCode.authInvalidCredentials,
      );
    }
    if (msg.contains('already registered') ||
        msg.contains('already been registered')) {
      return const ValidationFailure(
        'Este correo ya está registrado en Kesta. Inicia sesión en su lugar.',
        code: AppErrorCode.authEmailAlreadyRegistered,
      );
    }
    if (msg.contains('rate limit') ||
        msg.contains('too many requests') ||
        msg.contains('429')) {
      return const ServerFailure(
        'Demasiados intentos en poco tiempo. Espera unos segundos e inténtalo de nuevo.',
        AppErrorCode.authRateLimited,
      );
    }
    if (isAuth) {
      return ValidationFailure(
        error.message,
        code: AppErrorCode.authGenericFailed,
      );
    }
    return ServerFailure(
      error.message,
      AppErrorCode.serverUnavailable,
    );
  }

  if (isAuth) {
    if (raw.contains('cancel')) {
      return const ValidationFailure(
        'Inicio de sesión con Google cancelado.',
        code: AppErrorCode.authGoogleCancelled,
      );
    }
    if (raw.contains('google')) {
      return const ServerFailure(
        'No se pudo completar el inicio de sesión con Google. Inténtalo de nuevo.',
        AppErrorCode.authGoogleUnavailable,
      );
    }
    return const ServerFailure(
      'No se pudo iniciar sesión en este momento. Inténtalo de nuevo.',
      AppErrorCode.authGenericFailed,
    );
  }

  return const ServerFailure(
    'Ha ocurrido un error inesperado. Inténtalo de nuevo.',
    AppErrorCode.unknown,
  );
}

bool _looksLikeNetworkError(String lowerMessage) {
  return lowerMessage.contains('socketexception') ||
      lowerMessage.contains('clientexception') ||
      lowerMessage.contains('failed host lookup') ||
      lowerMessage.contains('network is unreachable') ||
      lowerMessage.contains('connection refused') ||
      lowerMessage.contains('connection reset') ||
      lowerMessage.contains('no address associated') ||
      lowerMessage.contains('offline') ||
      lowerMessage.contains('network_error') ||
      lowerMessage.contains('err_internet_disconnected');
}
