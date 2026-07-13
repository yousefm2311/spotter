import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';

final class ProfileUpdateInput {
  const ProfileUpdateInput({
    required this.fullName,
    this.bio,
    this.preferredLocale,
    this.themeMode,
  });

  final String fullName;
  final String? bio;
  final String? preferredLocale;
  final ThemeMode? themeMode;
}

final class ProfilePreferencesInput {
  const ProfilePreferencesInput({
    required this.preferredContactChannel,
    required this.productUpdatesEnabled,
    required this.marketingEnabled,
    required this.reduceMotion,
    this.preferredLocale,
    this.themeMode,
  });

  final PreferredContactChannel preferredContactChannel;
  final bool productUpdatesEnabled;
  final bool marketingEnabled;
  final bool reduceMotion;
  final String? preferredLocale;
  final ThemeMode? themeMode;
}

final class AvatarUploadInput {
  const AvatarUploadInput({
    required this.bytes,
    required this.fileExtension,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileExtension;
  final String contentType;
}

abstract interface class ProfileRepository {
  Future<AppResult<ProfileSnapshot>> getMyProfile();
  Future<AppResult<ProfileSnapshot>> refreshMyProfile();
  Future<AppResult<UnifiedProfile>> updateMyProfile(ProfileUpdateInput input);
  Future<AppResult<UnifiedProfile>> updateProfilePreferences(
    ProfilePreferencesInput input,
  );
  Future<AppResult<UnifiedProfile>> uploadProfileAvatar(
    AvatarUploadInput input,
  );
  Future<AppResult<UnifiedProfile>> removeProfileAvatar();
  Future<AppResult<void>> retryPendingPreferenceSync();
}

abstract interface class SavedPlacesRepository {
  Future<AppResult<List<SavedPlace>>> getSavedPlaces();
  Future<AppResult<SavedPlace>> createSavedPlace(SavedPlaceInput input);
  Future<AppResult<SavedPlace>> updateSavedPlace(
    String id,
    SavedPlaceInput input,
  );
  Future<AppResult<void>> deleteSavedPlace(String id);
  Future<AppResult<SavedPlace>> setDefaultSavedPlace(String id);
}

abstract interface class DevicesRepository {
  Future<AppResult<UserDevice>> registerCurrentDevice();
  Future<AppResult<List<UserDevice>>> getMyDevices();
  Future<AppResult<void>> refreshCurrentDeviceActivity();
  Future<AppResult<UserDevice>> renameCurrentDevice(String label);
  Future<AppResult<void>> revokeDevice(String id);
  Future<AppResult<void>> revokeOtherDevices();
  Stream<bool> observeCurrentDeviceRevocation();
}

abstract interface class SecurityRepository {
  Future<AppResult<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<AppResult<AccountDeletionState>> requestAccountDeletion({
    required String currentPassword,
  });
  Future<AppResult<AccountDeletionState>> cancelAccountDeletionRequest();
  Future<AppResult<AccountDeletionState>> getAccountDeletionState();
}
