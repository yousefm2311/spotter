import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:spotter/src/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_controller.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';

void main() {
  late FakeLocalStorage storage;
  late FakeAuthRepository authRepository;
  late OnboardingRepositoryImpl onboardingRepository;
  late AuthGateController gate;

  setUp(() {
    Get.testMode = true;
    storage = FakeLocalStorage();
    authRepository = FakeAuthRepository();
    onboardingRepository = OnboardingRepositoryImpl(
      OnboardingLocalDataSource(storage),
    );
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

  OnboardingController buildController() {
    final controller = OnboardingController(
      getOnboardingStatus: GetOnboardingStatus(onboardingRepository),
      completeOnboarding: CompleteOnboarding(onboardingRepository),
      authGateController: gate,
    );
    controller.onInit();
    return controller;
  }

  test('tracks initial page and swipe index changes', () {
    final controller = buildController();

    expect(controller.pageIndex.value, 0);
    expect(controller.state.value, OnboardingViewState.ready);

    controller.onPageChanged(1);
    expect(controller.pageIndex.value, 1);
    expect(controller.canGoBack, isTrue);

    controller.onClose();
  });

  test('skip and complete persist once and enable auth routing', () async {
    await gate.onInit();
    final controller = buildController();

    await controller.skip();
    await controller.skip();

    expect(
      await storage.readString(AppStorageKeys.onboardingCompleted),
      'completed',
    );
    expect(controller.state.value, OnboardingViewState.completed);
    expect(gate.status.value, isNotNull);

    controller.onClose();
  });

  test('storage failure keeps page stable and exposes retry state', () async {
    final controller = buildController();
    storage.throwOnWrite = true;

    await controller.complete();

    expect(controller.state.value, OnboardingViewState.storageError);
    expect(controller.errorKey.value, 'onboarding.errors.storage');
    expect(controller.pageIndex.value, 0);

    storage.throwOnWrite = false;
    await controller.retry();
    expect(controller.state.value, OnboardingViewState.completed);

    controller.onClose();
  });

  test('direct access after completion routes away', () async {
    await gate.onInit();
    storage.setString(AppStorageKeys.onboardingCompleted, 'completed');
    final controller = buildController();
    await Future<void>.delayed(Duration.zero);

    expect(gate.status.value, isNotNull);

    controller.onClose();
  });
}
