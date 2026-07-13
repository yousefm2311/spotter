import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';
import 'package:spotter/src/features/profile/presentation/controllers/profile_controllers.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';
import 'fake_profile_repositories.dart';

void main() {
  late FakeProfileRepository profileRepository;
  late FakeSavedPlacesRepository savedPlacesRepository;
  late FakeDevicesRepository devicesRepository;
  late FakeSecurityRepository securityRepository;
  late FakeAuthRepository authRepository;

  setUp(() {
    Get.testMode = true;
    profileRepository = FakeProfileRepository();
    savedPlacesRepository = FakeSavedPlacesRepository();
    devicesRepository = FakeDevicesRepository();
    securityRepository = FakeSecurityRepository();
    authRepository = FakeAuthRepository();
  });

  tearDown(() async {
    await authRepository.dispose();
    Get.reset();
  });

  test('profile controller loads private profile', () async {
    final controller = ProfileController(
      getMyProfile: GetMyProfile(profileRepository),
      refreshMyProfile: RefreshMyProfile(profileRepository),
      registerCurrentDevice: RegisterCurrentDevice(devicesRepository),
      authGateController: AuthGateController(
        useCases: AuthUseCases(authRepository),
        configurationValid: true,
      ),
      authUseCases: AuthUseCases(authRepository),
    );

    await controller.load();

    expect(controller.state.value, ProfileLoadState.ready);
    expect(controller.profile.value?.fullName, 'Test User');
  });

  test('edit controller persists safe profile and preferences', () async {
    final storage = FakeLocalStorage();
    final controller = EditProfileController(
      getMyProfile: GetMyProfile(profileRepository),
      updateMyProfile: UpdateMyProfile(profileRepository),
      updateProfilePreferences: UpdateProfilePreferences(profileRepository),
      uploadProfileAvatar: UploadProfileAvatar(profileRepository),
      removeProfileAvatar: RemoveProfileAvatar(profileRepository),
      themeController: ThemeController(storage, ThemeMode.system),
      localeController: LocaleController(storage, const Locale('en', 'US')),
    );
    await controller.load();

    controller.fullName.value = 'Updated User';
    controller.bio.value = 'Short bio';
    controller.localeCode.value = 'ar';
    controller.themeMode.value = ThemeMode.dark;
    controller.preferredContact.value = PreferredContactChannel.inApp;
    await controller.save();

    expect(profileRepository.profile.fullName, 'Updated User');
    expect(profileRepository.profile.bio, 'Short bio');
    expect(
      profileRepository.profile.settings.preferredContactChannel,
      PreferredContactChannel.inApp,
    );
    expect(await storage.readString('settings.locale'), 'ar_EG');
    expect(await storage.readString('settings.theme_mode'), 'dark');
  });

  test(
    'saved places controller creates and defaults places atomically',
    () async {
      final controller = SavedPlacesController(
        getSavedPlaces: GetSavedPlaces(savedPlacesRepository),
        createSavedPlace: CreateSavedPlace(savedPlacesRepository),
        updateSavedPlace: UpdateSavedPlace(savedPlacesRepository),
        deleteSavedPlace: DeleteSavedPlace(savedPlacesRepository),
        setDefaultSavedPlace: SetDefaultSavedPlace(savedPlacesRepository),
      );

      await controller.save(
        input: const SavedPlaceInput(
          label: 'Home',
          addressLine: 'Street 1',
          city: 'Cairo',
          governorate: 'Cairo',
        ),
      );
      await controller.save(
        input: const SavedPlaceInput(
          label: 'Office',
          addressLine: 'Street 2',
          city: 'Giza',
          governorate: 'Giza',
        ),
      );
      await controller.setDefault('place-2');

      expect(
        controller.places.singleWhere((p) => p.id == 'place-2').isDefault,
        isTrue,
      );
      expect(controller.places.where((p) => p.isDefault), hasLength(1));
    },
  );

  test('devices and security controllers expose account state', () async {
    final devices = DevicesController(
      getMyDevices: GetMyDevices(devicesRepository),
      registerCurrentDevice: RegisterCurrentDevice(devicesRepository),
      renameCurrentDevice: RenameCurrentDevice(devicesRepository),
      revokeDevice: RevokeDevice(devicesRepository),
      revokeOtherDevices: RevokeOtherDevices(devicesRepository),
    );
    await devices.load();
    expect(devices.devices.single.isCurrent, isTrue);

    final deletion = AccountDeletionController(
      getAccountDeletionState: GetAccountDeletionState(securityRepository),
      requestAccountDeletion: RequestAccountDeletion(securityRepository),
      cancelAccountDeletionRequest: CancelAccountDeletionRequest(
        securityRepository,
      ),
    );
    await deletion.load();
    await deletion.request('Secure123');
    expect(
      deletion.deletionState.value.status,
      AccountDeletionStatus.requested,
    );
    await deletion.cancel();
    expect(
      deletion.deletionState.value.status,
      AccountDeletionStatus.cancelled,
    );
  });
}
