import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:spotter/src/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:spotter/src/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/reset_onboarding.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/launch_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_controller.dart';

void registerOnboardingDependencies() {
  if (!Get.isRegistered<OnboardingLocalDataSource>()) {
    Get.put(
      OnboardingLocalDataSource(Get.find<AppLocalStorage>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<OnboardingRepository>()) {
    Get.put<OnboardingRepository>(
      OnboardingRepositoryImpl(Get.find<OnboardingLocalDataSource>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<GetOnboardingStatus>()) {
    Get.put(GetOnboardingStatus(Get.find<OnboardingRepository>()));
  }
  if (!Get.isRegistered<CompleteOnboarding>()) {
    Get.put(CompleteOnboarding(Get.find<OnboardingRepository>()));
  }
  if (!Get.isRegistered<ResetOnboarding>()) {
    Get.put(ResetOnboarding(Get.find<OnboardingRepository>()));
  }
}

final class LaunchBinding extends Bindings {
  @override
  void dependencies() {
    registerOnboardingDependencies();
    Get.put(
      LaunchController(
        getOnboardingStatus: Get.find<GetOnboardingStatus>(),
        authGateController: Get.find<AuthGateController>(),
      ),
    );
  }
}

final class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    registerOnboardingDependencies();
    Get.put(
      OnboardingController(
        getOnboardingStatus: Get.find<GetOnboardingStatus>(),
        completeOnboarding: Get.find<CompleteOnboarding>(),
        authGateController: Get.find<AuthGateController>(),
      ),
    );
  }
}
