import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/forgot_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/login_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/reset_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/sign_up_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/verify_email_controller.dart';

import '../../fakes/fake_storage.dart';
import 'fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthUseCases useCases;

  setUp(() {
    Get.testMode = true;
    repository = FakeAuthRepository();
    useCases = AuthUseCases(repository);
    Get.put(
      AuthGateController(useCases: useCases, configurationValid: true),
      permanent: true,
    );
  });

  tearDown(() async {
    await repository.dispose();
    Get.reset();
  });

  test('AuthGate routes configuration errors to configuration page', () async {
    final controller = AuthGateController(
      useCases: useCases,
      configurationValid: false,
    );

    await controller.onInit();

    expect(controller.status.value, AuthGateStatus.configurationError);
    expect(controller.status.value, AuthGateStatus.configurationError);
  });

  test('Login validation blocks repository call', () async {
    final controller = LoginController(useCases);

    await controller.signIn(email: 'bad-email', password: 'Secure123');

    expect(controller.bannerKey.value, 'error.email');
    expect(repository.signInCalls, 0);
  });

  test('Login success routes to auth complete', () async {
    final controller = LoginController(useCases);

    await controller.signIn(email: 'user@example.com', password: 'Secure123');

    expect(repository.signInCalls, 1);
    expect(repository.state.status, AuthGateStatus.authenticatedVerified);
  });

  test(
    'Unverified login keeps verification screen state after sign-out event',
    () async {
      repository.signInReturnsUnverified = true;
      final gate = Get.find<AuthGateController>();
      await gate.onInit();
      final controller = LoginController(useCases);

      await controller.signIn(email: 'User@Example.com', password: 'Secure123');
      await Future<void>.delayed(Duration.zero);

      expect(gate.status.value, AuthGateStatus.authenticatedUnverified);
      expect(gate.pendingVerificationEmail.value, 'user@example.com');
    },
  );

  test('Login failure exposes localized banner key', () async {
    repository.nextFailure = const AppFailure(
      kind: FailureKind.unauthorized,
      messageKey: 'error.generic',
    );
    final controller = LoginController(useCases);

    await controller.signIn(email: 'user@example.com', password: 'Secure123');

    expect(controller.bannerKey.value, 'error.generic');
  });

  test('Sign-up validation and success route to verification', () async {
    final controller = SignUpController(useCases);

    await controller.signUp(
      fullName: 'Test',
      email: 'user@example.com',
      password: 'Secure123',
      confirmPassword: 'Secure123',
    );
    expect(controller.bannerKey.value, 'error.fullName');

    controller.acceptedTerms.value = true;
    await controller.signUp(
      fullName: 'Test User',
      email: 'user@example.com',
      password: 'Secure123',
      confirmPassword: 'Secure123',
    );

    expect(
      Get.find<AuthGateController>().pendingVerificationEmail.value,
      'user@example.com',
    );
    expect(
      repository.state.status,
      AuthGateStatus.registrationAwaitingVerification,
    );
  });

  test(
    'Verify email supports resend cooldown and verification routing',
    () async {
      repository.state = const AuthSessionState(
        status: AuthGateStatus.authenticatedUnverified,
        user: AuthUser(
          id: 'user-1',
          email: 'user@example.com',
          isEmailVerified: false,
        ),
      );
      final gate = AuthGateController(
        useCases: useCases,
        configurationValid: true,
      );
      await gate.onInit();
      final controller = VerifyEmailController(useCases, gate);

      await controller.resendVerification();
      expect(controller.canResendVerification, isFalse);
      expect(controller.bannerKey.value, 'success.verificationSent');

      await controller.checkVerification();
      expect(repository.state.status, AuthGateStatus.authenticatedVerified);
    },
  );

  test('Forgot and reset password validate inputs', () async {
    final forgot = ForgotPasswordController(useCases);
    await forgot.sendPasswordReset('bad-email');
    expect(forgot.bannerKey.value, 'error.email');

    await forgot.sendPasswordReset('user@example.com');
    expect(forgot.bannerKey.value, 'success.resetSent');

    final reset = ResetPasswordController(useCases);
    await reset.resetPassword(password: 'short', confirmPassword: 'short');
    expect(reset.bannerKey.value, 'error.password');
  });

  test('Theme and locale controllers persist changes', () async {
    final storage = FakeLocalStorage();
    final theme = ThemeController(storage, ThemeMode.system);
    final locale = LocaleController(storage, const Locale('en', 'US'));

    await theme.changeThemeMode(ThemeMode.dark);
    await locale.changeLocale(const Locale('ar', 'EG'));

    expect(await storage.readString('settings.theme_mode'), 'dark');
    expect(await storage.readString('settings.locale'), 'ar_EG');
  });

  test('Password recovery state allows successful reset cleanup', () async {
    final gate = Get.find<AuthGateController>();
    await gate.onInit();
    repository.emitPasswordRecovery();
    await Future<void>.delayed(Duration.zero);
    final reset = ResetPasswordController(useCases);

    await reset.resetPassword(
      password: 'Secure123',
      confirmPassword: 'Secure123',
    );

    expect(repository.state.status, AuthGateStatus.unauthenticated);
  });
}
