import 'package:get/get.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/profile/data/profile_data_sources.dart';
import 'package:spotter/src/features/profile/data/profile_repository_impl.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';
import 'package:spotter/src/features/profile/presentation/controllers/profile_controllers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void registerProfileDependencies() {
  if (!Get.isRegistered<ProfileRepository>()) {
    final client = Get.find<SupabaseClient>();
    final local = ProfileLocalDataSource(Get.find<AppLocalStorage>());
    final installationStore = DeviceInstallationStore(
      Get.find<SecureKeyValueStorage>(),
    );
    final networkInfo = Get.find<NetworkInfo>();
    Get.put<ProfileRepository>(
      ProfileRepositoryImpl(
        remote: ProfileRemoteDataSource(client),
        avatarStorage: AvatarStorageDataSource(client),
        local: local,
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<SavedPlacesRepository>(
      SavedPlacesRepositoryImpl(
        remote: SavedPlacesRemoteDataSource(client),
        local: local,
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<DevicesRepository>(
      DevicesRepositoryImpl(
        remote: DevicesRemoteDataSource(client, installationStore),
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<SecurityRepository>(
      SecurityRepositoryImpl(
        remote: SecurityRemoteDataSource(client),
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
  }

  if (!Get.isRegistered<GetMyProfile>()) {
    Get.put(GetMyProfile(Get.find<ProfileRepository>()));
    Get.put(RefreshMyProfile(Get.find<ProfileRepository>()));
    Get.put(UpdateMyProfile(Get.find<ProfileRepository>()));
    Get.put(UpdateProfilePreferences(Get.find<ProfileRepository>()));
    Get.put(RetryPendingPreferenceSync(Get.find<ProfileRepository>()));
    Get.put(UploadProfileAvatar(Get.find<ProfileRepository>()));
    Get.put(RemoveProfileAvatar(Get.find<ProfileRepository>()));
    Get.put(GetSavedPlaces(Get.find<SavedPlacesRepository>()));
    Get.put(CreateSavedPlace(Get.find<SavedPlacesRepository>()));
    Get.put(UpdateSavedPlace(Get.find<SavedPlacesRepository>()));
    Get.put(DeleteSavedPlace(Get.find<SavedPlacesRepository>()));
    Get.put(SetDefaultSavedPlace(Get.find<SavedPlacesRepository>()));
    Get.put(RegisterCurrentDevice(Get.find<DevicesRepository>()));
    Get.put(RefreshCurrentDeviceActivity(Get.find<DevicesRepository>()));
    Get.put(ObserveCurrentDeviceRevocation(Get.find<DevicesRepository>()));
    Get.put(GetMyDevices(Get.find<DevicesRepository>()));
    Get.put(RenameCurrentDevice(Get.find<DevicesRepository>()));
    Get.put(RevokeDevice(Get.find<DevicesRepository>()));
    Get.put(RevokeOtherDevices(Get.find<DevicesRepository>()));
    Get.put(ChangePassword(Get.find<SecurityRepository>()));
    Get.put(RequestAccountDeletion(Get.find<SecurityRepository>()));
    Get.put(CancelAccountDeletionRequest(Get.find<SecurityRepository>()));
    Get.put(GetAccountDeletionState(Get.find<SecurityRepository>()));
  }
}

final class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      ProfileController(
        getMyProfile: Get.find<GetMyProfile>(),
        refreshMyProfile: Get.find<RefreshMyProfile>(),
        authGateController: Get.find<AuthGateController>(),
        authUseCases: Get.find<AuthUseCases>(),
      ),
    );
  }
}

final class EditProfileBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      EditProfileController(
        getMyProfile: Get.find<GetMyProfile>(),
        updateMyProfile: Get.find<UpdateMyProfile>(),
        updateProfilePreferences: Get.find<UpdateProfilePreferences>(),
        uploadProfileAvatar: Get.find<UploadProfileAvatar>(),
        removeProfileAvatar: Get.find<RemoveProfileAvatar>(),
        themeController: Get.find<ThemeController>(),
        localeController: Get.find<LocaleController>(),
      ),
    );
  }
}

final class SavedPlacesBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      SavedPlacesController(
        getSavedPlaces: Get.find<GetSavedPlaces>(),
        createSavedPlace: Get.find<CreateSavedPlace>(),
        updateSavedPlace: Get.find<UpdateSavedPlace>(),
        deleteSavedPlace: Get.find<DeleteSavedPlace>(),
        setDefaultSavedPlace: Get.find<SetDefaultSavedPlace>(),
      ),
    );
  }
}

final class DevicesBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      DevicesController(
        getMyDevices: Get.find<GetMyDevices>(),
        renameCurrentDevice: Get.find<RenameCurrentDevice>(),
        revokeDevice: Get.find<RevokeDevice>(),
        revokeOtherDevices: Get.find<RevokeOtherDevices>(),
      ),
    );
  }
}

final class SecurityBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      SecurityController(
        getMyProfile: Get.find<GetMyProfile>(),
        getAccountDeletionState: Get.find<GetAccountDeletionState>(),
        revokeOtherDevices: Get.find<RevokeOtherDevices>(),
      ),
    );
  }
}

final class ChangePasswordBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(ChangePasswordController(Get.find<ChangePassword>()));
  }
}

final class AccountDeletionBinding extends Bindings {
  @override
  void dependencies() {
    registerProfileDependencies();
    Get.put(
      AccountDeletionController(
        getAccountDeletionState: Get.find<GetAccountDeletionState>(),
        requestAccountDeletion: Get.find<RequestAccountDeletion>(),
        cancelAccountDeletionRequest: Get.find<CancelAccountDeletionRequest>(),
      ),
    );
  }
}
