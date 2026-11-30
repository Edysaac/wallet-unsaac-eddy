import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';

void main() {
  const reasons = {
    'invalid-email': AuthFailureReason.invalidEmail,
    'user-disabled': AuthFailureReason.userDisabled,
    'user-not-found': AuthFailureReason.invalidCredentials,
    'wrong-password': AuthFailureReason.invalidCredentials,
    'invalid-credential': AuthFailureReason.invalidCredentials,
    'email-already-in-use': AuthFailureReason.emailAlreadyInUse,
    'weak-password': AuthFailureReason.weakPassword,
    'operation-not-allowed': AuthFailureReason.operationNotAllowed,
    'too-many-requests': AuthFailureReason.tooManyRequests,
    'network-request-failed': AuthFailureReason.network,
    'unexpected-code': AuthFailureReason.unknown,
  };
  for (final entry in reasons.entries) {
    test('traduce ${entry.key} sin filtrar el mensaje del SDK', () {
      final failure = mapFirebaseAuthException(
        FirebaseAuthException(code: entry.key, message: 'detalle privado'),
      );
      expect(failure.reason, entry.value);
      expect(failure.message, AuthMessages.forReason(entry.value));
      expect(failure.message, isNot(contains('detalle privado')));
    });
  }
}
