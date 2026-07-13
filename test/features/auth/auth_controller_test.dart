import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/auth_controller.dart';

import 'fake_auth_repository.dart';

void main() {
  group('AuthController', () {
    late FakeAuthRepository repository;
    late AuthController controller;

    setUp(() {
      repository = FakeAuthRepository();
      controller = AuthController(AuthUseCases(repository));
    });

    tearDown(() async {
      controller.dispose();
      await repository.dispose();
    });

    test(
      'moves to configuration error when configuration is invalid',
      () async {
        await controller.initialize(configurationValid: false);

        expect(controller.gateStatus, AuthGateStatus.configurationError);
      },
    );

    test('validates login before calling repository', () async {
      await controller.initialize();
      await controller.signIn(
        email: 'bad-email',
        password: 'Secure123',
        rememberMe: true,
      );

      expect(controller.bannerKey, 'error.email');
      expect(repository.signInCalls, 0);
    });

    test('prevents double sign in submissions while loading', () async {
      await controller.initialize();
      final first = controller.signIn(
        email: 'user@example.com',
        password: 'Secure123',
        rememberMe: true,
      );
      final second = controller.signIn(
        email: 'user@example.com',
        password: 'Secure123',
        rememberMe: true,
      );

      await Future.wait([first, second]);

      expect(repository.signInCalls, 1);
      expect(controller.view, AuthView.done);
    });
  });
}
