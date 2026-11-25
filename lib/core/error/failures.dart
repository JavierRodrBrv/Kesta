import 'package:equatable/equatable.dart';

/// Centralized domain error codes so every failure can be translated
/// consistently into user-friendly, locale-aware messages in the UI.
enum AppErrorCode {
  networkOffline,
  authOffline,
  authGoogleCancelled,
  authGoogleUnavailable,
  authInvalidEmail,
  authPasswordTooShort,
  authConfirmEmail,
  authInvalidCredentials,
  authInvalidOtp,
  authSessionExpired,
  authEmailAlreadyRegistered,
  authRateLimited,
  authGenericFailed,
  scanOffline,
  scanImageUnreadable,
  serverTimeout,
  serverUnavailable,
  accountDeleteFailed,
  merchantRequired,
  itemsRequired,
  budgetLimitInvalid,
  receiptNotFound,
  receiptDuplicate,
  unknown,
}

abstract class Failure extends Equatable {
  const Failure(this.message, {this.code});
  final String message;
  final AppErrorCode? code;

  @override
  List<Object?> get props => <Object?>[message, code];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'Necesitas conexión a internet para procesar el ticket con IA.',
    AppErrorCode? code,
  ]) : super(code: code ?? AppErrorCode.networkOffline);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code});
}

final class DuplicateReceiptFailure extends Failure {
  const DuplicateReceiptFailure([
    super.message = 'Este ticket ya fue registrado anteriormente.',
  ]) : super(code: AppErrorCode.receiptDuplicate);
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'No se pudo leer el ticket con la nitidez requerida.',
    AppErrorCode? code,
  ]) : super(code: code ?? AppErrorCode.serverUnavailable);
}
