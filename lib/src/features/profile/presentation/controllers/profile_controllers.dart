import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spotter/src/core/config/app_durations.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';

enum ProfileLoadState { loading, ready, partial, error, saving }

final class ProfileController extends GetxController {
  ProfileController({
    required GetMyProfile getMyProfile,
    required RefreshMyProfile refreshMyProfile,
    required AuthGateController authGateController,
    required AuthUseCases authUseCases,
  }) : _getMyProfile = getMyProfile,
       _refreshMyProfile = refreshMyProfile,
       _authGateController = authGateController,
       _authUseCases = authUseCases;

  final GetMyProfile _getMyProfile;
  final RefreshMyProfile _refreshMyProfile;
  final AuthGateController _authGateController;
  final AuthUseCases _authUseCases;

  final state = ProfileLoadState.loading.obs;
  final profile = Rxn<UnifiedProfile>();
  final freshness = ProfileDataFreshness.fresh.obs;
  final errorKey = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = ProfileLoadState.loading;
    errorKey.value = null;
    final result = await _getMyProfile();
    result.when(
      success: (snapshot) {
        profile.value = snapshot.profile;
        freshness.value = snapshot.freshness;
        errorKey.value = snapshot.partialFailureKey;
        state.value = snapshot.freshness == ProfileDataFreshness.fresh
            ? ProfileLoadState.ready
            : ProfileLoadState.partial;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = profile.value == null
            ? ProfileLoadState.error
            : ProfileLoadState.partial;
      },
    );
  }

  Future<void> refreshProfile() async {
    final result = await _refreshMyProfile();
    result.when(
      success: (snapshot) {
        profile.value = snapshot.profile;
        freshness.value = snapshot.freshness;
        errorKey.value = snapshot.partialFailureKey;
        state.value = snapshot.freshness == ProfileDataFreshness.fresh
            ? ProfileLoadState.ready
            : ProfileLoadState.partial;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = profile.value == null
            ? ProfileLoadState.error
            : ProfileLoadState.partial;
      },
    );
  }

  Future<void> signOut() async {
    await _authUseCases.signOut();
    _authGateController.applySessionState(
      const AuthSessionState(status: AuthGateStatus.unauthenticated),
    );
    Get.offAllNamed(AppRoutes.login);
  }
}

final class DeviceSecurityController extends GetxController {
  DeviceSecurityController({
    required AuthGateController authGateController,
    required AuthUseCases authUseCases,
    required RegisterCurrentDevice registerCurrentDevice,
    required RefreshCurrentDeviceActivity refreshCurrentDeviceActivity,
    required ObserveCurrentDeviceRevocation observeCurrentDeviceRevocation,
    required RetryPendingPreferenceSync retryPendingPreferenceSync,
  }) : _authGateController = authGateController,
       _authUseCases = authUseCases,
       _registerCurrentDevice = registerCurrentDevice,
       _refreshCurrentDeviceActivity = refreshCurrentDeviceActivity,
       _observeCurrentDeviceRevocation = observeCurrentDeviceRevocation,
       _retryPendingPreferenceSync = retryPendingPreferenceSync;

  final AuthGateController _authGateController;
  final AuthUseCases _authUseCases;
  final RegisterCurrentDevice _registerCurrentDevice;
  final RefreshCurrentDeviceActivity _refreshCurrentDeviceActivity;
  final ObserveCurrentDeviceRevocation _observeCurrentDeviceRevocation;
  final RetryPendingPreferenceSync _retryPendingPreferenceSync;
  StreamSubscription<bool>? _revocationSubscription;
  Timer? _heartbeatTimer;
  Worker? _authWorker;
  bool _revocationHandled = false;
  bool _starting = false;
  bool _disposed = false;
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    _authWorker = ever<AuthGateStatus>(
      _authGateController.status,
      _handleAuthStatus,
    );
    _handleAuthStatus(_authGateController.status.value);
  }

  void _handleAuthStatus(AuthGateStatus status) {
    if (status == AuthGateStatus.authenticatedVerified) {
      unawaited(_start());
    } else {
      _stop(invalidate: true);
    }
  }

  Future<void> _start() async {
    if (_disposed || _starting || _revocationSubscription != null) {
      return;
    }
    final attempt = ++_generation;
    _starting = true;
    _revocationHandled = false;
    await _retryPendingPreferenceSync();
    if (!_isCurrentAttempt(attempt)) {
      return;
    }
    final registration = await _registerCurrentDevice();
    if (!_isCurrentAttempt(attempt)) {
      return;
    }
    _starting = false;
    registration.when(
      success: (_) {
        if (!_isCurrentAttempt(attempt)) {
          return;
        }
        _revocationSubscription = _observeCurrentDeviceRevocation().listen(
          (revoked) {
            if (revoked && _isCurrentAttempt(attempt)) {
              unawaited(_handleRevocation(attempt));
            }
          },
          onError: (_) {
            if (_isCurrentAttempt(attempt)) {
              errorKeyForTests.value = 'devices.errors.load';
            }
          },
        );
        _heartbeatTimer = Timer.periodic(AppDurations.deviceHeartbeatInterval, (
          _,
        ) {
          if (_isCurrentAttempt(attempt)) {
            unawaited(_refreshCurrentDeviceActivity());
          }
        });
      },
      failure: (failure) {
        if (_isCurrentAttempt(attempt) &&
            failure.messageKey == 'devices.revokedMessage') {
          unawaited(_handleRevocation(attempt));
        }
      },
    );
  }

  final errorKeyForTests = RxnString();

  bool _isCurrentAttempt(int attempt) {
    return !_disposed &&
        !_revocationHandled &&
        _generation == attempt &&
        _authGateController.status.value ==
            AuthGateStatus.authenticatedVerified;
  }

  Future<void> _handleRevocation(int attempt) async {
    if (!_isCurrentAttempt(attempt)) {
      return;
    }
    _revocationHandled = true;
    _stop(invalidate: true);
    await _authUseCases.signOut();
    if (_disposed) {
      return;
    }
    _authGateController.applySessionState(
      const AuthSessionState(status: AuthGateStatus.unauthenticated),
    );
    if (Get.overlayContext != null) {
      Get.snackbar('security.title'.tr, 'devices.revokedMessage'.tr);
    }
    Get.offAllNamed(AppRoutes.login);
  }

  void _stop({required bool invalidate}) {
    if (invalidate) {
      _generation++;
    }
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    final subscription = _revocationSubscription;
    _revocationSubscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel().catchError((_) {}));
    }
    _starting = false;
  }

  @override
  void onClose() {
    _disposed = true;
    _authWorker?.dispose();
    _stop(invalidate: true);
    super.onClose();
  }
}

final class EditProfileController extends GetxController {
  EditProfileController({
    required GetMyProfile getMyProfile,
    required UpdateMyProfile updateMyProfile,
    required UpdateProfilePreferences updateProfilePreferences,
    required UploadProfileAvatar uploadProfileAvatar,
    required RemoveProfileAvatar removeProfileAvatar,
    required ThemeController themeController,
    required LocaleController localeController,
    ImagePicker? imagePicker,
  }) : _getMyProfile = getMyProfile,
       _updateMyProfile = updateMyProfile,
       _updateProfilePreferences = updateProfilePreferences,
       _uploadProfileAvatar = uploadProfileAvatar,
       _removeProfileAvatar = removeProfileAvatar,
       _themeController = themeController,
       _localeController = localeController,
       _imagePicker = imagePicker ?? ImagePicker();

  final GetMyProfile _getMyProfile;
  final UpdateMyProfile _updateMyProfile;
  final UpdateProfilePreferences _updateProfilePreferences;
  final UploadProfileAvatar _uploadProfileAvatar;
  final RemoveProfileAvatar _removeProfileAvatar;
  final ThemeController _themeController;
  final LocaleController _localeController;
  final ImagePicker _imagePicker;

  final state = ProfileLoadState.loading.obs;
  final profile = Rxn<UnifiedProfile>();
  final errorKey = RxnString();
  final successKey = RxnString();
  final isDirty = false.obs;
  final isAvatarBusy = false.obs;
  final fullName = ''.obs;
  final bio = ''.obs;
  final localeCode = 'en'.obs;
  final themeMode = ThemeMode.system.obs;
  final preferredContact = PreferredContactChannel.email.obs;
  final productUpdates = true.obs;
  final marketing = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = ProfileLoadState.loading;
    final result = await _getMyProfile();
    result.when(
      success: (snapshot) {
        final value = snapshot.profile;
        profile.value = value;
        fullName.value = value.fullName;
        bio.value = value.bio ?? '';
        localeCode.value = value.preferredLocale ?? 'en';
        themeMode.value = value.themeMode;
        preferredContact.value = value.settings.preferredContactChannel;
        productUpdates.value = value.settings.productUpdatesEnabled;
        marketing.value = value.settings.marketingEnabled;
        isDirty.value = false;
        errorKey.value = snapshot.partialFailureKey;
        state.value = snapshot.freshness == ProfileDataFreshness.fresh
            ? ProfileLoadState.ready
            : ProfileLoadState.partial;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = ProfileLoadState.error;
      },
    );
  }

  void markDirty() => isDirty.value = true;

  Future<void> save() async {
    if (state.value == ProfileLoadState.saving) {
      return;
    }
    state.value = ProfileLoadState.saving;
    errorKey.value = null;
    final locale = localeCode.value == 'ar'
        ? const Locale('ar', 'EG')
        : const Locale('en', 'US');
    await _localeController.changeLocale(locale);
    await _themeController.changeThemeMode(themeMode.value);
    final updateResult = await _updateMyProfile(
      ProfileUpdateInput(fullName: fullName.value, bio: bio.value),
    );
    UnifiedProfile? updatedProfile;
    AppFailure? profileFailure;
    updateResult.when(
      success: (updated) => updatedProfile = updated,
      failure: (failure) => profileFailure = failure,
    );

    final preferencesResult = await _updateProfilePreferences(
      ProfilePreferencesInput(
        preferredContactChannel: preferredContact.value,
        productUpdatesEnabled: productUpdates.value,
        marketingEnabled: marketing.value,
        reduceMotion: false,
        preferredLocale: localeCode.value,
        themeMode: themeMode.value,
      ),
    );
    AppFailure? preferenceFailure;
    preferencesResult.when(
      success: (value) => profile.value = value,
      failure: (failure) => preferenceFailure = failure,
    );

    if (updatedProfile != null && preferenceFailure != null) {
      profile.value = updatedProfile;
    }

    if (profileFailure == null && preferenceFailure == null) {
      isDirty.value = false;
      successKey.value = 'profile.edit.saved';
      state.value = ProfileLoadState.ready;
      return;
    }

    errorKey.value = switch ((profileFailure, preferenceFailure)) {
      (final failure?, null) => failure.messageKey,
      (null, final failure?) =>
        failure.messageKey == 'error.offline'
            ? 'profile.errors.partialSync'
            : failure.messageKey,
      _ => 'profile.errors.partialSync',
    };
    state.value = ProfileLoadState.partial;
  }

  Future<void> pickAvatar(ImageSource source) async {
    if (isAvatarBusy.value) {
      return;
    }
    isAvatarBusy.value = true;
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 86,
      );
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      final extension = _extension(file.name);
      final result = await _uploadProfileAvatar(
        AvatarUploadInput(
          bytes: Uint8List.fromList(bytes),
          fileExtension: extension,
          contentType: _contentType(extension),
        ),
      );
      result.when(
        success: (value) {
          profile.value = value;
          successKey.value = 'avatar.updated';
        },
        failure: (failure) => errorKey.value = failure.messageKey,
      );
    } finally {
      isAvatarBusy.value = false;
    }
  }

  Future<void> removeAvatar() async {
    if (isAvatarBusy.value) {
      return;
    }
    isAvatarBusy.value = true;
    final result = await _removeProfileAvatar();
    result.when(
      success: (value) => profile.value = value,
      failure: (failure) => errorKey.value = failure.messageKey,
    );
    isAvatarBusy.value = false;
  }

  String _extension(String name) {
    final value = name.split('.').last.toLowerCase();
    return value == 'jpg' ||
            value == 'jpeg' ||
            value == 'png' ||
            value == 'webp'
        ? value
        : 'jpg';
  }

  String _contentType(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}

final class SavedPlacesController extends GetxController {
  SavedPlacesController({
    required GetSavedPlaces getSavedPlaces,
    required CreateSavedPlace createSavedPlace,
    required UpdateSavedPlace updateSavedPlace,
    required DeleteSavedPlace deleteSavedPlace,
    required SetDefaultSavedPlace setDefaultSavedPlace,
  }) : _getSavedPlaces = getSavedPlaces,
       _createSavedPlace = createSavedPlace,
       _updateSavedPlace = updateSavedPlace,
       _deleteSavedPlace = deleteSavedPlace,
       _setDefaultSavedPlace = setDefaultSavedPlace;

  final GetSavedPlaces _getSavedPlaces;
  final CreateSavedPlace _createSavedPlace;
  final UpdateSavedPlace _updateSavedPlace;
  final DeleteSavedPlace _deleteSavedPlace;
  final SetDefaultSavedPlace _setDefaultSavedPlace;

  final state = ProfileLoadState.loading.obs;
  final places = <SavedPlace>[].obs;
  final errorKey = RxnString();
  bool _submitting = false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = ProfileLoadState.loading;
    final result = await _getSavedPlaces();
    result.when(
      success: (value) {
        places.assignAll(value);
        state.value = ProfileLoadState.ready;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = ProfileLoadState.error;
      },
    );
  }

  Future<void> save({String? id, required SavedPlaceInput input}) async {
    if (_submitting) {
      return;
    }
    _submitting = true;
    final result = id == null
        ? await _createSavedPlace(input)
        : await _updateSavedPlace(id, input);
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
    _submitting = false;
  }

  Future<void> delete(String id) async {
    final result = await _deleteSavedPlace(id);
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
  }

  Future<void> setDefault(String id) async {
    final result = await _setDefaultSavedPlace(id);
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
  }

  SavedPlace? byId(String? id) {
    return places.firstWhereOrNull((place) => place.id == id);
  }
}

final class DevicesController extends GetxController {
  DevicesController({
    required GetMyDevices getMyDevices,
    required RenameCurrentDevice renameCurrentDevice,
    required RevokeDevice revokeDevice,
    required RevokeOtherDevices revokeOtherDevices,
  }) : _getMyDevices = getMyDevices,
       _renameCurrentDevice = renameCurrentDevice,
       _revokeDevice = revokeDevice,
       _revokeOtherDevices = revokeOtherDevices;

  final GetMyDevices _getMyDevices;
  final RenameCurrentDevice _renameCurrentDevice;
  final RevokeDevice _revokeDevice;
  final RevokeOtherDevices _revokeOtherDevices;

  final state = ProfileLoadState.loading.obs;
  final devices = <UserDevice>[].obs;
  final errorKey = RxnString();
  bool _busy = false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    state.value = ProfileLoadState.loading;
    final result = await _getMyDevices();
    result.when(
      success: (value) {
        devices.assignAll(value);
        state.value = ProfileLoadState.ready;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = ProfileLoadState.error;
      },
    );
  }

  Future<void> renameCurrent(String label) async {
    if (_busy) {
      return;
    }
    _busy = true;
    final result = await _renameCurrentDevice(label);
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
    _busy = false;
  }

  Future<void> revoke(String id) async {
    if (_busy) {
      return;
    }
    _busy = true;
    final result = await _revokeDevice(id);
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
    _busy = false;
  }

  Future<void> revokeOthers() async {
    if (_busy) {
      return;
    }
    _busy = true;
    final result = await _revokeOtherDevices();
    await result.when(
      success: (_) async => load(),
      failure: (failure) async => errorKey.value = failure.messageKey,
    );
    _busy = false;
  }
}

final class SecurityController extends GetxController {
  SecurityController({
    required GetMyProfile getMyProfile,
    required GetAccountDeletionState getAccountDeletionState,
    required RevokeOtherDevices revokeOtherDevices,
  }) : _getMyProfile = getMyProfile,
       _getAccountDeletionState = getAccountDeletionState,
       _revokeOtherDevices = revokeOtherDevices;

  final GetMyProfile _getMyProfile;
  final GetAccountDeletionState _getAccountDeletionState;
  final RevokeOtherDevices _revokeOtherDevices;
  final state = ProfileLoadState.loading.obs;
  final profile = Rxn<UnifiedProfile>();
  final deletionState = const AccountDeletionState.none().obs;
  final errorKey = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final profileResult = await _getMyProfile();
    profileResult.when(
      success: (snapshot) {
        profile.value = snapshot.profile;
        if (!snapshot.isFresh) {
          errorKey.value = snapshot.partialFailureKey;
        }
      },
      failure: (failure) => errorKey.value = failure.messageKey,
    );
    final deletionResult = await _getAccountDeletionState();
    deletionResult.when(
      success: (value) => deletionState.value = value,
      failure: (failure) => errorKey.value = failure.messageKey,
    );
    state.value = profile.value == null
        ? ProfileLoadState.error
        : ProfileLoadState.ready;
  }

  Future<void> signOutOtherDevices() async {
    final result = await _revokeOtherDevices();
    result.when(
      success: (_) {},
      failure: (failure) => errorKey.value = failure.messageKey,
    );
  }
}

final class ChangePasswordController extends GetxController {
  ChangePasswordController(this._changePassword);

  final ChangePassword _changePassword;
  final state = ProfileLoadState.ready.obs;
  final errorKey = RxnString();
  final successKey = RxnString();

  Future<void> submit({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (state.value == ProfileLoadState.saving) {
      return;
    }
    if (newPassword != confirmPassword) {
      errorKey.value = 'error.confirmPassword';
      return;
    }
    state.value = ProfileLoadState.saving;
    final result = await _changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    result.when(
      success: (_) {
        successKey.value = 'changePassword.success';
        state.value = ProfileLoadState.ready;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = ProfileLoadState.ready;
      },
    );
  }
}

final class AccountDeletionController extends GetxController {
  AccountDeletionController({
    required GetAccountDeletionState getAccountDeletionState,
    required RequestAccountDeletion requestAccountDeletion,
    required CancelAccountDeletionRequest cancelAccountDeletionRequest,
  }) : _getAccountDeletionState = getAccountDeletionState,
       _requestAccountDeletion = requestAccountDeletion,
       _cancelAccountDeletionRequest = cancelAccountDeletionRequest;

  final GetAccountDeletionState _getAccountDeletionState;
  final RequestAccountDeletion _requestAccountDeletion;
  final CancelAccountDeletionRequest _cancelAccountDeletionRequest;
  final state = ProfileLoadState.loading.obs;
  final deletionState = const AccountDeletionState.none().obs;
  final errorKey = RxnString();
  bool _busy = false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final result = await _getAccountDeletionState();
    result.when(
      success: (value) {
        deletionState.value = value;
        state.value = ProfileLoadState.ready;
      },
      failure: (failure) {
        errorKey.value = failure.messageKey;
        state.value = ProfileLoadState.error;
      },
    );
  }

  Future<void> request(String password) async {
    if (_busy || deletionState.value.isPending) {
      return;
    }
    _busy = true;
    state.value = ProfileLoadState.saving;
    final result = await _requestAccountDeletion(password: password);
    result.when(
      success: (value) => deletionState.value = value,
      failure: (failure) => errorKey.value = failure.messageKey,
    );
    state.value = ProfileLoadState.ready;
    _busy = false;
  }

  Future<void> cancel() async {
    if (_busy || !deletionState.value.canCancel) {
      return;
    }
    _busy = true;
    final result = await _cancelAccountDeletionRequest();
    result.when(
      success: (value) => deletionState.value = value,
      failure: (failure) => errorKey.value = failure.messageKey,
    );
    _busy = false;
  }
}
