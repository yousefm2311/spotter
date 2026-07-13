import 'dart:async';

import 'package:flutter/material.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';

final class FakeProfileRepository implements ProfileRepository {
  UnifiedProfile profile = UnifiedProfile(
    userId: 'user-1',
    fullName: 'Test User',
    email: 'user@example.com',
    accountStatus: ProfileAccountStatus.active,
    executionEligibilityStatus: ExecutionEligibilityStatus.notStarted,
    settings: const ProfileSettings.defaults(),
    deletionState: const AccountDeletionState.none(),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    themeMode: ThemeMode.system,
    preferredLocale: 'en',
  );
  AppFailure? nextFailure;
  AppFailure? nextUpdateFailure;
  AppFailure? nextPreferenceFailure;
  ProfileDataFreshness nextFreshness = ProfileDataFreshness.fresh;
  int preferenceWrites = 0;

  @override
  Future<AppResult<ProfileSnapshot>> getMyProfile() async => _snapshotResult();

  @override
  Future<AppResult<ProfileSnapshot>> refreshMyProfile() async =>
      _snapshotResult();

  @override
  Future<AppResult<void>> retryPendingPreferenceSync() async {
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<UnifiedProfile>> removeProfileAvatar() async {
    profile = _copy(avatarPath: null, avatarUrl: null);
    return AppSuccess(profile);
  }

  @override
  Future<AppResult<UnifiedProfile>> updateMyProfile(
    ProfileUpdateInput input,
  ) async {
    final failure = nextUpdateFailure;
    if (failure != null) {
      return AppFailureResult(failure);
    }
    profile = _copy(
      fullName: input.fullName.trim(),
      bio: input.bio,
      preferredLocale: input.preferredLocale,
      themeMode: input.themeMode,
    );
    return AppSuccess(profile);
  }

  @override
  Future<AppResult<UnifiedProfile>> updateProfilePreferences(
    ProfilePreferencesInput input,
  ) async {
    preferenceWrites++;
    final failure = nextPreferenceFailure;
    if (failure != null) {
      return AppFailureResult(failure);
    }
    profile = _copy(
      settings: ProfileSettings(
        preferredContactChannel: input.preferredContactChannel,
        productUpdatesEnabled: input.productUpdatesEnabled,
        marketingEnabled: input.marketingEnabled,
        reduceMotion: input.reduceMotion,
      ),
      preferredLocale: input.preferredLocale,
      themeMode: input.themeMode,
    );
    return AppSuccess(profile);
  }

  @override
  Future<AppResult<UnifiedProfile>> uploadProfileAvatar(
    AvatarUploadInput input,
  ) async {
    profile = _copy(
      avatarPath: 'user-1/avatar.jpg',
      avatarUrl: 'https://avatar',
    );
    return AppSuccess(profile);
  }

  Future<AppResult<ProfileSnapshot>> _snapshotResult() async {
    final failure = nextFailure;
    if (failure != null) {
      return AppFailureResult(failure);
    }
    return AppSuccess(
      ProfileSnapshot(
        profile: profile,
        freshness: nextFreshness,
        partialFailureKey: nextFreshness == ProfileDataFreshness.fresh
            ? null
            : 'profile.freshness.${nextFreshness.name}',
      ),
    );
  }

  UnifiedProfile _copy({
    String? fullName,
    String? avatarPath,
    String? avatarUrl,
    String? bio,
    String? preferredLocale,
    ThemeMode? themeMode,
    ProfileSettings? settings,
  }) {
    return UnifiedProfile(
      userId: profile.userId,
      fullName: fullName ?? profile.fullName,
      email: profile.email,
      avatarPath: avatarPath ?? profile.avatarPath,
      avatarUrl: avatarUrl ?? profile.avatarUrl,
      bio: bio ?? profile.bio,
      preferredLocale: preferredLocale ?? profile.preferredLocale,
      themeMode: themeMode ?? profile.themeMode,
      accountStatus: profile.accountStatus,
      executionEligibilityStatus: profile.executionEligibilityStatus,
      settings: settings ?? profile.settings,
      deletionState: profile.deletionState,
      createdAt: profile.createdAt,
      updatedAt: DateTime(2026, 1, 2),
    );
  }
}

final class FakeSavedPlacesRepository implements SavedPlacesRepository {
  final places = <SavedPlace>[];
  int writes = 0;

  @override
  Future<AppResult<SavedPlace>> createSavedPlace(SavedPlaceInput input) async {
    writes++;
    final place = _place(
      id: 'place-${places.length + 1}',
      input: input,
      isDefault: input.isDefault || places.isEmpty,
    );
    if (place.isDefault) {
      _clearDefault();
    }
    places.add(place);
    return AppSuccess(place);
  }

  @override
  Future<AppResult<void>> deleteSavedPlace(String id) async {
    places.removeWhere((place) => place.id == id);
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<List<SavedPlace>>> getSavedPlaces() async {
    return AppSuccess(List.unmodifiable(places));
  }

  @override
  Future<AppResult<SavedPlace>> setDefaultSavedPlace(String id) async {
    _clearDefault();
    final index = places.indexWhere((place) => place.id == id);
    final updated = _copy(places[index], isDefault: true);
    places[index] = updated;
    return AppSuccess(updated);
  }

  @override
  Future<AppResult<SavedPlace>> updateSavedPlace(
    String id,
    SavedPlaceInput input,
  ) async {
    final index = places.indexWhere((place) => place.id == id);
    final updated = _place(id: id, input: input, isDefault: input.isDefault);
    if (updated.isDefault) {
      _clearDefault();
    }
    places[index] = updated;
    return AppSuccess(updated);
  }

  SavedPlace _place({
    required String id,
    required SavedPlaceInput input,
    required bool isDefault,
  }) {
    return SavedPlace(
      id: id,
      label: input.label,
      addressLine: input.addressLine,
      city: input.city,
      governorate: input.governorate,
      countryCode: input.countryCode,
      notes: input.notes,
      isDefault: isDefault,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
  }

  SavedPlace _copy(SavedPlace place, {required bool isDefault}) {
    return SavedPlace(
      id: place.id,
      label: place.label,
      addressLine: place.addressLine,
      city: place.city,
      governorate: place.governorate,
      countryCode: place.countryCode,
      notes: place.notes,
      isDefault: isDefault,
      createdAt: place.createdAt,
      updatedAt: DateTime(2026, 1, 2),
    );
  }

  void _clearDefault() {
    for (var i = 0; i < places.length; i++) {
      places[i] = _copy(places[i], isDefault: false);
    }
  }
}

final class FakeDevicesRepository implements DevicesRepository {
  final revocationController = StreamController<bool>.broadcast();
  Completer<AppResult<UserDevice>>? registerGate;
  int registerCalls = 0;
  int revocationListenCalls = 0;
  int heartbeatCalls = 0;
  final devices = <UserDevice>[
    UserDevice(
      id: 'device-1',
      deviceLabel: 'This device',
      platform: 'android',
      osVersion: 'test',
      appVersion: 'test-version',
      firstSeenAt: DateTime(2026),
      lastSeenAt: DateTime(2026),
      isCurrent: true,
    ),
  ];

  @override
  Future<AppResult<List<UserDevice>>> getMyDevices() async {
    return AppSuccess(List.unmodifiable(devices));
  }

  @override
  Stream<bool> observeCurrentDeviceRevocation() {
    revocationListenCalls++;
    return revocationController.stream;
  }

  @override
  Future<AppResult<UserDevice>> registerCurrentDevice() async {
    registerCalls++;
    final gate = registerGate;
    if (gate != null) {
      return gate.future;
    }
    return AppSuccess(devices.first);
  }

  @override
  Future<AppResult<void>> refreshCurrentDeviceActivity() async {
    heartbeatCalls++;
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<UserDevice>> renameCurrentDevice(String label) async {
    final updated = UserDevice(
      id: devices.first.id,
      deviceLabel: label,
      platform: devices.first.platform,
      osVersion: devices.first.osVersion,
      appVersion: devices.first.appVersion,
      firstSeenAt: devices.first.firstSeenAt,
      lastSeenAt: DateTime(2026, 1, 2),
      isCurrent: true,
    );
    devices[0] = updated;
    return AppSuccess(updated);
  }

  @override
  Future<AppResult<void>> revokeDevice(String id) async {
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> revokeOtherDevices() async {
    return const AppSuccess(null);
  }
}

final class FakeSecurityRepository implements SecurityRepository {
  AccountDeletionState deletionState = const AccountDeletionState.none();

  @override
  Future<AppResult<AccountDeletionState>> cancelAccountDeletionRequest() async {
    deletionState = AccountDeletionState(
      status: AccountDeletionStatus.cancelled,
      cancelledAt: DateTime(2026),
    );
    return AppSuccess(deletionState);
  }

  @override
  Future<AppResult<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<AccountDeletionState>> getAccountDeletionState() async {
    return AppSuccess(deletionState);
  }

  @override
  Future<AppResult<AccountDeletionState>> requestAccountDeletion({
    required String currentPassword,
  }) async {
    deletionState = AccountDeletionState(
      status: AccountDeletionStatus.requested,
      requestedAt: DateTime(2026),
    );
    return AppSuccess(deletionState);
  }
}
