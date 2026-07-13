import 'package:app_links/app_links.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/config/app_bootstrap.dart';
import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/routing/deep_link_controller.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/identity_verification/presentation/bindings/identity_binding.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';
import 'package:spotter/src/features/profile/presentation/bindings/profile_binding.dart';
import 'package:spotter/src/features/profile/presentation/controllers/profile_controllers.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class InitialBinding extends Bindings {
  InitialBinding(this._bootstrap);

  final AppBootstrap _bootstrap;

  @override
  void dependencies() {
    Get.put<AppConfig>(_bootstrap.config, permanent: true);
    Get.put<List<String>>(_bootstrap.configurationErrors, permanent: true);
    Get.put<AppLocalStorage>(_bootstrap.localStorage, permanent: true);
    Get.put<SecureKeyValueStorage>(_bootstrap.secureStorage, permanent: true);
    Get.put<NetworkInfo>(_bootstrap.networkInfo, permanent: true);
    if (_bootstrap.supabaseClient != null) {
      Get.put<SupabaseClient>(_bootstrap.supabaseClient!, permanent: true);
    }
    Get.put<AuthRepository>(_bootstrap.authRepository, permanent: true);
    Get.put<AuthUseCases>(
      AuthUseCases(Get.find<AuthRepository>()),
      permanent: true,
    );
    Get.put(NetworkStatusController(Connectivity()), permanent: true);
    Get.put(
      ThemeController(Get.find<AppLocalStorage>(), _bootstrap.initialThemeMode),
      permanent: true,
    );
    Get.put(
      LocaleController(Get.find<AppLocalStorage>(), _bootstrap.initialLocale),
      permanent: true,
    );
    Get.put(
      OnboardingAccessController(completed: _bootstrap.onboardingCompleted),
      permanent: true,
    );
    Get.put(
      AuthGateController(
        useCases: Get.find<AuthUseCases>(),
        configurationValid: _bootstrap.isConfigurationValid,
      ),
      permanent: true,
    );
    Get.put(
      DeepLinkController(
        appLinks: AppLinks(),
        config: Get.find<AppConfig>(),
        authGateController: Get.find<AuthGateController>(),
      ),
      permanent: true,
    );
    if (_bootstrap.supabaseClient != null) {
      registerProfileDependencies();
      registerIdentityDependencies();
      Get.put(
        DeviceSecurityController(
          authGateController: Get.find<AuthGateController>(),
          authUseCases: Get.find<AuthUseCases>(),
          registerCurrentDevice: Get.find<RegisterCurrentDevice>(),
          refreshCurrentDeviceActivity:
              Get.find<RefreshCurrentDeviceActivity>(),
          observeCurrentDeviceRevocation:
              Get.find<ObserveCurrentDeviceRevocation>(),
          retryPendingPreferenceSync: Get.find<RetryPendingPreferenceSync>(),
        ),
        permanent: true,
      );
    }
  }
}
