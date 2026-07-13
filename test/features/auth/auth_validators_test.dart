import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('accepts valid email and rejects invalid email', () {
      expect(AuthValidators.email('user@example.com'), isNull);
      expect(AuthValidators.email('invalid'), 'error.email');
    });

    test('requires strong enough password', () {
      expect(AuthValidators.password('Secure123'), isNull);
      expect(AuthValidators.password('short'), 'error.password');
      expect(AuthValidators.password('abcdefgh'), 'error.password');
    });

    test('requires full name and matching confirmation', () {
      expect(AuthValidators.fullName('Yousef Mohamed'), isNull);
      expect(AuthValidators.fullName('Yousef'), 'error.fullName');
      expect(AuthValidators.confirmPassword('Secure123', 'Secure123'), isNull);
      expect(
        AuthValidators.confirmPassword('Secure124', 'Secure123'),
        'error.confirmPassword',
      );
    });
  });
}
