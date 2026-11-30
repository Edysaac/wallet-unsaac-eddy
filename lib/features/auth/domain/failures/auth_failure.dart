enum AuthFailureReason {
  invalidEmail,
  invalidCredentials,
  userDisabled,
  emailAlreadyInUse,
  weakPassword,
  operationNotAllowed,
  tooManyRequests,
  network,
  unknown,
  invalidDisplayName,
  unauthenticated,
}

class AuthException implements Exception {
  const AuthException(this.reason, this.message);
  final AuthFailureReason reason;
  final String message;

  @override
  String toString() => 'AuthException(${reason.name}): $message';
}

abstract final class AuthMessages {
  static const signedOut = 'Cerraste sesión.';
  static const sessionExpired = 'Tu sesión expiró. Vuelve a iniciar sesión.';
  static String logoutFailed(String detail) =>
      'No se pudo cerrar sesión. $detail';
  static const invalidDisplayName = 'Ingresa un nombre para mostrar.';
  static const unauthenticated = 'Inicia sesión para actualizar tu perfil.';
  static const profileUpdated = 'Nombre actualizado.';
  static const passwordResetSent =
      'Si existe una cuenta con ese correo, recibirás un enlace para restablecer tu contraseña.';
  static const invalidEmail = 'El correo no tiene un formato válido.';
  static const invalidCredentials = 'Correo o contraseña incorrectos.';
  static const userDisabled =
      'Esta cuenta está deshabilitada. Contacta al administrador.';
  static const emailAlreadyInUse = 'Ya existe una cuenta con ese correo.';
  static const weakPassword =
      'La contraseña es demasiado débil. Usa al menos 6 caracteres.';
  static const operationNotAllowed =
      'El acceso con correo y contraseña no está habilitado en Firebase.';
  static const tooManyRequests =
      'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
  static const network = 'No se pudo conectar. Revisa tu conexión a Internet.';
  static const unknown = 'Ocurrió un error inesperado. Inténtalo de nuevo.';

  static String forReason(AuthFailureReason reason) => switch (reason) {
    AuthFailureReason.invalidEmail => invalidEmail,
    AuthFailureReason.invalidCredentials => invalidCredentials,
    AuthFailureReason.userDisabled => userDisabled,
    AuthFailureReason.emailAlreadyInUse => emailAlreadyInUse,
    AuthFailureReason.weakPassword => weakPassword,
    AuthFailureReason.operationNotAllowed => operationNotAllowed,
    AuthFailureReason.tooManyRequests => tooManyRequests,
    AuthFailureReason.network => network,
    AuthFailureReason.unknown => unknown,
    AuthFailureReason.invalidDisplayName => invalidDisplayName,
    AuthFailureReason.unauthenticated => unauthenticated,
  };
}
