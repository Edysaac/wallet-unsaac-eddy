enum GithubProfileFailureReason {
  missingToken,
  unauthorized,
  forbidden,
  network,
  timeout,
  secureConnection,
  invalidResponse,
  server,
  unknown,
}

class GithubProfileException implements Exception {
  const GithubProfileException(this.reason, this.message);
  final GithubProfileFailureReason reason;
  final String message;
  @override
  String toString() => 'GithubProfileException(${reason.name}): $message';
}

abstract final class GithubProfileMessages {
  static const missingToken =
      'Falta configurar un token de acceso de GitHub. Consulta las instrucciones del reto 3.';
  static const unauthorized =
      'Token de GitHub inválido, vencido o revocado (401).';
  static const forbidden =
      'Acceso denegado por GitHub (403). Revisa permisos, restricciones o límites de la API.';
  static const network = 'Sin conexión con GitHub. Revisa tu red.';
  static const timeout = 'GitHub tardó demasiado. Inténtalo de nuevo.';
  static const secureConnection =
      'No se pudo establecer una conexión segura con GitHub.';
  static const invalidResponse =
      'El perfil de GitHub no tiene el formato esperado.';
  static const server = 'GitHub no está disponible en este momento.';
  static const unknown = 'No se pudo consultar el perfil de GitHub.';
}
