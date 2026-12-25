import 'dart:io' show SecurityContext, TlsException;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reutiliza únicamente en debug el certificado local opcional de Android.
/// No contiene certificados en el código ni acepta certificados arbitrarios.
/// En release no consulta el canal ni modifica la confianza de Dart.
abstract final class DebugNetworkTrust {
  static Future<void> initialize() async {
    if (!kDebugMode ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final bytes = await const MethodChannel(
        'wallet_unsaac/debug_trust',
      ).invokeMethod<Uint8List>('workstationRoot');
      if (bytes != null && bytes.isNotEmpty) {
        SecurityContext.defaultContext.setTrustedCertificatesBytes(bytes);
      }
    } on MissingPluginException {
      // Sin extensión nativa se conserva exclusivamente la confianza estándar.
    } on PlatformException {
      debugPrint('No se pudo leer el certificado local de depuración.');
    } on TlsException {
      debugPrint('El certificado local de depuración no es válido.');
    }
  }
}
