import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Necesitas conexión a internet para procesar el ticket con IA.',
  ]);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

final class DuplicateReceiptFailure extends Failure {
  const DuplicateReceiptFailure([
    super.message = 'Este ticket ya fue registrado anteriormente.',
  ]);
}

final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'No se pudo leer el ticket con la nitidez requerida.',
  ]);
}
