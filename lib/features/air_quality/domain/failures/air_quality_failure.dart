enum AirQualityFailureReason {
  secureConnection,
  network,
  timeout,
  unauthorized,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class AirQualityException implements Exception {
  const AirQualityException(this.reason, this.message);
  final AirQualityFailureReason reason;
  final String message;
  @override
  String toString() => 'AirQualityException(${reason.name}): $message';
}

abstract final class AirQualityMessages {
  static const secureConnection =
      'No se pudo establecer una conexión segura con el servicio.';
  static const network = 'Sin conexión. Revisa tu red e inténtalo de nuevo.';
  static const timeout = 'El servicio tardó demasiado. Inténtalo de nuevo.';
  static const unauthorized = 'El servicio rechazó la credencial de acceso.';
  static const notFound = 'No se encontró el recurso solicitado.';
  static const server =
      'El servicio externo no está disponible en este momento.';
  static const invalidResponse =
      'La respuesta del servicio no tiene el formato esperado.';
  static const unknown = 'Ocurrió un error inesperado.';
}
