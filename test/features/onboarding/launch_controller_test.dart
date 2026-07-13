import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:spotter/src/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/launch_controller.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';

void main() {
  late FakeLocalStorage storage;
  late FakeAuthRepository authRepository;
  late AuthGateController gate;

  setUp(() {
    Get.testMode = true;
    storage = FakeLocalStorage();
    authRepository = FakeAuthRepository();
    gate = AuthGateController(
      useCases: AuthUseCases(authRepository),
      configurationValid: true,
    );
    Get.put(gate);
  });

  tearDown(() async {
    await authRepository.dispose();
    Get.reset();
  });

  GetOnboardingStatus getOnboardingStatus() {
    return GetOnboardingStatus(
      OnboardingRepositoryImpl(OnboardingLocalDataSource(storage)),
    );
  }

  LaunchController buildController({
    Duration timeout = const Duration(milliseconds: 1),
    required AuthStatusResolver resolver,
  }) {
    return LaunchController(
      getOnboardingStatus: getOnboardingStatus(),
      authGateController: gate,
      authResolutionTimeout: timeout,
      authStatusResolver: resolver,
    );
  }

  test('auth resolution timeout shows retryable timeout state', () async {
    final pending = Completer<AuthGateStatus>();
    final controller = buildController(resolver: () => pending.future);

    await controller.resolve();

    expect(controller.state.value, LaunchState.unknownError);
    expect(controller.errorKey.value, 'launch.errors.timeout');
  });

  test('retry after timeout can resolve and route once', () async {
    var pending = Completer<AuthGateStatus>();
    final controller = buildController(resolver: () => pending.future);

    await controller.resolve();
    expect(controller.state.value, LaunchState.unknownError);

    pending = Completer<AuthGateStatus>()
      ..complete(AuthGateStatus.unauthenticated);
    await controller.resolve();

    expect(controller.state.value, LaunchState.routing);
  });

  test('late auth result after timeout cannot navigate', () async {
    final pending = Completer<AuthGateStatus>();
    final controller = buildController(resolver: () => pending.future);

    await controller.resolve();
    pending.complete(AuthGateStatus.unauthenticated);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.value, LaunchState.unknownError);
    expect(Get.currentRoute, isNot(AppRoutes.onboarding));
  });

  test('unexpected auth orchestration exception is retryable', () async {
    final controller = buildController(
      resolver: () => throw StateError('auth failed'),
    );

    await controller.resolve();

    expect(controller.state.value, LaunchState.unknownError);
    expect(controller.errorKey.value, 'launch.error');
  });

  test('onboarding repository failure does not navigate', () async {
    storage.throwOnRead = true;
    final controller = buildController(
      resolver: () async => AuthGateStatus.unauthenticated,
    );

    await controller.resolve();

    expect(controller.state.value, LaunchState.storageError);
    expect(controller.errorKey.value, 'onboarding.errors.storage');
    expect(Get.currentRoute, isNot(AppRoutes.onboarding));
  });

  test('duplicate resolve cannot duplicate navigation', () async {
    storage.setString(AppStorageKeys.onboardingCompleted, 'completed');
    var calls = 0;
    final controller = buildController(
      resolver: () async {
        calls++;
        return AuthGateStatus.unauthenticated;
      },
    );

    await Future.wait([controller.resolve(), controller.resolve()]);

    expect(calls, 1);
    expect(controller.state.value, LaunchState.routing);
  });

  test('dispose before auth resolution prevents late navigation', () async {
    final pending = Completer<AuthGateStatus>();
    final controller = buildController(
      timeout: const Duration(seconds: 1),
      resolver: () => pending.future,
    );

    final resolving = controller.resolve();
    controller.onClose();
    pending.complete(AuthGateStatus.unauthenticated);
    await resolving;

    expect(Get.currentRoute, isNot(AppRoutes.onboarding));
  });
}
