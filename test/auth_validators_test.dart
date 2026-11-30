import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';

void main() {
  test('correo obligatorio', () {
    expect(AuthValidators.email(null), 'Ingresa tu correo.');
    expect(AuthValidators.email('  '), 'Ingresa tu correo.');
  });
  test('rechaza correo sin dominio y espacios internos', () {
    for (final value in [
      'abc',
      'a@b',
      'a b@unsaac.edu.pe',
      'a@@unsaac.edu.pe',
    ]) {
      expect(AuthValidators.email(value), isNotNull);
    }
  });
  test('correo válido admite espacios exteriores', () {
    expect(AuthValidators.email(' estudiante@unsaac.edu.pe '), isNull);
  });
  test('contraseña obligatoria y mínimo seis caracteres', () {
    expect(AuthValidators.password(null), 'Ingresa tu contraseña.');
    expect(AuthValidators.password('12345'), 'Usa al menos 6 caracteres.');
    expect(AuthValidators.password('123456'), isNull);
  });
  test('confirmación obligatoria y coincidencia exacta', () {
    expect(AuthValidators.confirmPassword('', 'secret'), isNotNull);
    expect(AuthValidators.confirmPassword('Secret', 'secret'), isNotNull);
    expect(AuthValidators.confirmPassword('secret', 'secret'), isNull);
  });
}
