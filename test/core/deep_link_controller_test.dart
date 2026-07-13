import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/routing/deep_link_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

import '../features/auth/fake_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAuthRepository repository;
  late AuthGateController gate;
  late DeepLinkController controller;

  const config = AppConfig(
    supabaseUrl: 'https://project.supabase.co',
    supabaseAnonKey: 'anon',
    deepLinkScheme: 'spotter',
    emailVerificationRedirectUrl: 'spotter://auth/verify-email',
    passwordRecoveryRedirectUrl: 'spotter://auth/reset-password',
  );

  setUp(() {
    Get.testMode = true;
    repository = FakeAuthRepository();
    gate = AuthGateController(
      useCases: AuthUseCases(repository),
      configurationValid: true,
    );
    controller = DeepLinkController.disabled(
      config: config,
      authGateController: gate,
    );
  });

  tearDown(() async {
    await repository.dispose();
    Get.reset();
  });

  test('valid verification URI is accepted', () {
    expect(
      controller.handleIncomingLink(Uri.parse('spotter://auth/verify-email')),
      isTrue,
    );
  });

  test('wrong scheme host and path are rejected', () {
    expect(
      controller.handleIncomingLink(Uri.parse('https://auth/verify-email')),
      isFalse,
    );
    expect(
      controller.handleIncomingLink(Uri.parse('spotter://wrong/verify-email')),
      isFalse,
    );
    expect(
      controller.handleIncomingLink(Uri.parse('spotter://auth/unknown')),
      isFalse,
    );
    expect(controller.handleIncomingLink(Uri(path: '/verify-email')), isFalse);
  });

  test('reset URI requires active password recovery state', () {
    final uri = Uri.parse('spotter://auth/reset-password');

    expect(controller.handleIncomingLink(uri), isFalse);

    gate.applySessionState(
      const AuthSessionState(
        status: AuthGateStatus.passwordRecovery,
        passwordRecovery: PasswordRecoveryState(
          status: PasswordRecoveryStatus.active,
        ),
      ),
    );

    expect(controller.handleIncomingLink(uri), isTrue);
  });

  test('invalid link inside recovery exposes localized error key', () {
    gate.applySessionState(
      const AuthSessionState(
        status: AuthGateStatus.passwordRecovery,
        passwordRecovery: PasswordRecoveryState(
          status: PasswordRecoveryStatus.active,
        ),
      ),
    );

    expect(
      controller.handleIncomingLink(Uri.parse('spotter://auth/bad-link')),
      isFalse,
    );
    expect(controller.invalidLinkKey.value, 'error.invalidLink');
  });

  test('duplicate accepted link event is idempotent', () {
    final uri = Uri.parse('spotter://auth/verify-email');

    expect(controller.handleIncomingLink(uri), isTrue);
    expect(controller.handleIncomingLink(uri), isTrue);
  });
}
