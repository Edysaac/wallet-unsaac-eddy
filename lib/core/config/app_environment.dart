import 'package:flutter/services.dart' show appFlavor;

enum AppEnvironment {
  dev,
  prod;

  bool get usesFirebase => this == prod;
  String get title => this == dev ? 'Wallet UNSAAC DEV' : 'Wallet UNSAAC';
}

/// El flavor nativo manda; APP_ENV comprueba que el archivo inyectado coincida.
/// Sin flavor (pruebas host/escritorio) se conserva producción como base histórica.
abstract final class EnvironmentConfig {
  static AppEnvironment get current => resolve(
    flavor: appFlavor,
    declared: const String.fromEnvironment('APP_ENV'),
  );

  static AppEnvironment resolve({String? flavor, String declared = ''}) {
    if (flavor != null && flavor != 'dev' && flavor != 'prod') {
      throw StateError('Flavor no admitido. Usa dev o prod.');
    }
    if (declared.isNotEmpty && declared != 'dev' && declared != 'prod') {
      throw StateError('APP_ENV no admitido. Usa dev o prod.');
    }
    if (flavor != null && declared.isNotEmpty && flavor != declared) {
      throw StateError('APP_ENV y el flavor Android no coinciden.');
    }
    return (flavor ?? (declared.isEmpty ? 'prod' : declared)) == 'dev'
        ? AppEnvironment.dev
        : AppEnvironment.prod;
  }
}
