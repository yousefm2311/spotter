import 'dart:async';

import 'package:spotter/src/core/config/app_durations.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/profile/data/profile_data_sources.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required ProfileRemoteDataSource remote,
    required AvatarStorageDataSource avatarStorage,
    required ProfileLocalDataSource local,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _avatarStorage = avatarStorage,
       _local = local,
       _networkInfo = networkInfo;

  final ProfileRemoteDataSource _remote;
  final AvatarStorageDataSource _avatarStorage;
  final ProfileLocalDataSource _local;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<ProfileSnapshot>> getMyProfile() async {
    try {
      final cached = await _local.readProfile();
      if (cached != null && !await _networkInfo.isConnected) {
        return AppSuccess(
          ProfileSnapshot(
            profile: cached,
            freshness: ProfileDataFreshness.cached,
            partialFailureKey: 'profile.freshness.cached',
          ),
        );
      }
      final profile = await _remote.fetchProfile();
      await _local.writeProfile(profile);
      return AppSuccess(
        ProfileSnapshot(
          profile: profile,
          freshness: ProfileDataFreshness.fresh,
        ),
      );
    } catch (_) {
      final cached = await _local.readProfile();
      if (cached != null) {
        return AppSuccess(
          ProfileSnapshot(
            profile: cached,
            freshness: ProfileDataFreshness.partial,
            partialFailureKey: 'profile.freshness.partial',
          ),
        );
      }
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'profile.errors.load',
        ),
      );
    }
  }

  @override
  Future<AppResult<ProfileSnapshot>> refreshMyProfile() async {
    try {
      await retryPendingPreferenceSync();
      final profile = await _remote.fetchProfile();
      await _local.writeProfile(profile);
      return AppSuccess(
        ProfileSnapshot(
          profile: profile,
          freshness: ProfileDataFreshness.fresh,
        ),
      );
    } catch (_) {
      final cached = await _local.readProfile();
      if (cached != null) {
        return AppSuccess(
          ProfileSnapshot(
            profile: cached,
            freshness: ProfileDataFreshness.partial,
            partialFailureKey: 'profile.freshness.partial',
          ),
        );
      }
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'profile.errors.load',
        ),
      );
    }
  }

  @override
  Future<AppResult<UnifiedProfile>> updateMyProfile(ProfileUpdateInput input) {
    return _guardProfile(() async {
      await _requireOnline();
      final profile = await _remote.updateProfile(input);
      await _local.writeProfile(profile);
      return profile;
    });
  }

  @override
  Future<AppResult<UnifiedProfile>> updateProfilePreferences(
    ProfilePreferencesInput input,
  ) {
    return _guardProfile(() async {
      final userId = _remote.currentUserId;
      if (!await _networkInfo.isConnected) {
        await _local.writePendingPreferenceSync(userId: userId, input: input);
        final cached = await _local.readProfile();
        if (cached != null && cached.userId == userId) {
          final updated = _applyPreferences(cached, input);
          await _local.writeProfile(updated);
        }
        throw const AuthException('Offline');
      }
      final profile = await _remote.updatePreferences(input);
      await _local.writeProfile(profile);
      await _local.clearPendingPreferenceSync();
      return profile;
    });
  }

  @override
  Future<AppResult<UnifiedProfile>> uploadProfileAvatar(
    AvatarUploadInput input,
  ) {
    return _guardProfile(() async {
      await _requireOnline();
      final current = await _remote.fetchProfile();
      final newPath = await _avatarStorage.upload(
        userId: current.userId,
        input: input,
      );
      try {
        final updated = await _remote.updateAvatarPath(newPath);
        final oldPath = current.avatarPath;
        if (oldPath != null && oldPath != newPath) {
          await _safeAvatarCleanup(oldPath);
        }
        await _local.writeProfile(updated);
        return updated;
      } catch (error) {
        await _safeAvatarCleanup(newPath);
        rethrow;
      }
    });
  }

  @override
  Future<AppResult<UnifiedProfile>> removeProfileAvatar() {
    return _guardProfile(() async {
      await _requireOnline();
      final current = await _remote.fetchProfile();
      final oldPath = current.avatarPath;
      final updated = await _remote.updateAvatarPath(null);
      if (oldPath != null) {
        await _safeAvatarCleanup(oldPath);
      }
      await _local.writeProfile(updated);
      return updated;
    });
  }

  Future<AppResult<UnifiedProfile>> _guardProfile(
    Future<UnifiedProfile> Function() action, {
    bool requiresNetwork = false,
    bool allowCachedFallback = false,
  }) async {
    try {
      if (requiresNetwork) {
        await _requireOnline();
      }
      return AppSuccess(await action());
    } on AuthException {
      return const AppFailureResult(
        AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
      );
    } catch (_) {
      if (allowCachedFallback) {
        final cached = await _local.readProfile();
        if (cached != null) {
          return AppSuccess(cached);
        }
      }
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'profile.errors.load',
        ),
      );
    }
  }

  Future<void> _requireOnline() async {
    if (!await _networkInfo.isConnected) {
      throw const AuthException('Offline');
    }
  }

  @override
  Future<AppResult<void>> retryPendingPreferenceSync() async {
    try {
      final pending = await _local.readPendingPreferenceSync();
      if (pending == null) {
        return const AppSuccess(null);
      }
      if (pending.userId != _remote.currentUserId) {
        return const AppSuccess(null);
      }
      await _requireOnline();
      final profile = await _remote.updatePreferences(pending.input);
      await _local.writeProfile(profile);
      await _local.clearPendingPreferenceSync();
      return const AppSuccess(null);
    } on AuthException {
      return const AppFailureResult(
        AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'profile.errors.partialSync',
        ),
      );
    }
  }

  UnifiedProfile _applyPreferences(
    UnifiedProfile profile,
    ProfilePreferencesInput input,
  ) {
    return profile.copyWith(
      preferredLocale: input.preferredLocale ?? profile.preferredLocale,
      themeMode: input.themeMode ?? profile.themeMode,
      settings: ProfileSettings(
        preferredContactChannel: input.preferredContactChannel,
        productUpdatesEnabled: input.productUpdatesEnabled,
        marketingEnabled: input.marketingEnabled,
        reduceMotion: input.reduceMotion,
      ),
    );
  }

  Future<void> _safeAvatarCleanup(String path) async {
    try {
      await _avatarStorage.remove(path);
    } catch (_) {
      // Cleanup failure is intentionally contained; do not expose storage paths.
    }
  }
}

final class SavedPlacesRepositoryImpl implements SavedPlacesRepository {
  SavedPlacesRepositoryImpl({
    required SavedPlacesRemoteDataSource remote,
    required ProfileLocalDataSource local,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _local = local,
       _networkInfo = networkInfo;

  final SavedPlacesRemoteDataSource _remote;
  final ProfileLocalDataSource _local;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<List<SavedPlace>>> getSavedPlaces() async {
    try {
      if (!await _networkInfo.isConnected) {
        final cached = await _local.readSavedPlaces();
        if (cached != null) {
          return AppSuccess(cached);
        }
      }
      final places = await _remote.fetch();
      await _local.writeSavedPlaces(places);
      return AppSuccess(places);
    } catch (_) {
      final cached = await _local.readSavedPlaces();
      if (cached != null) {
        return AppSuccess(cached);
      }
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'savedPlaces.errors.load',
        ),
      );
    }
  }

  @override
  Future<AppResult<SavedPlace>> createSavedPlace(SavedPlaceInput input) {
    return _guard(() => _remote.create(input));
  }

  @override
  Future<AppResult<void>> deleteSavedPlace(String id) {
    return _guard(() => _remote.delete(id));
  }

  @override
  Future<AppResult<SavedPlace>> setDefaultSavedPlace(String id) {
    return _guard(() => _remote.setDefault(id));
  }

  @override
  Future<AppResult<SavedPlace>> updateSavedPlace(
    String id,
    SavedPlaceInput input,
  ) {
    return _guard(() => _remote.update(id, input));
  }

  Future<AppResult<T>> _guard<T>(Future<T> Function() action) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'savedPlaces.errors.save',
        ),
      );
    }
  }
}

final class DevicesRepositoryImpl implements DevicesRepository {
  DevicesRepositoryImpl({
    required DevicesRemoteDataSource remote,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _networkInfo = networkInfo;

  final DevicesRemoteDataSource _remote;
  final NetworkInfo _networkInfo;
  DateTime? _lastHeartbeatAt;
  bool _heartbeatInFlight = false;
  bool _currentDeviceRevoked = false;

  @override
  Future<AppResult<UserDevice>> registerCurrentDevice() {
    return _guard(() async {
      final device = await _remote.registerCurrent();
      _currentDeviceRevoked = device.isRevoked;
      if (device.isRevoked) {
        throw const AuthException('Device revoked');
      }
      _lastHeartbeatAt = DateTime.now();
      return device;
    });
  }

  @override
  Future<AppResult<List<UserDevice>>> getMyDevices() {
    return _guard(() => _remote.fetch());
  }

  @override
  Stream<bool> observeCurrentDeviceRevocation() {
    return _remote.observeCurrentRevocation();
  }

  @override
  Future<AppResult<void>> refreshCurrentDeviceActivity() {
    return _guard(() async {
      if (_currentDeviceRevoked || _heartbeatInFlight) {
        return;
      }
      final last = _lastHeartbeatAt;
      if (last != null &&
          DateTime.now().difference(last) <
              AppDurations.deviceHeartbeatMinimumWriteInterval) {
        return;
      }
      _heartbeatInFlight = true;
      try {
        final device = await _remote.registerCurrent();
        _currentDeviceRevoked = device.isRevoked;
        if (device.isRevoked) {
          throw const AuthException('Device revoked');
        }
        _lastHeartbeatAt = DateTime.now();
      } finally {
        _heartbeatInFlight = false;
      }
    });
  }

  @override
  Future<AppResult<UserDevice>> renameCurrentDevice(String label) {
    return _guard(() => _remote.renameCurrent(label));
  }

  @override
  Future<AppResult<void>> revokeDevice(String id) {
    return _guard(() => _remote.revoke(id));
  }

  @override
  Future<AppResult<void>> revokeOtherDevices() {
    return _guard(_remote.revokeOthers);
  }

  Future<AppResult<T>> _guard<T>(Future<T> Function() action) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } on AuthException {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.forbidden,
          messageKey: 'devices.revokedMessage',
        ),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'devices.errors.load',
        ),
      );
    }
  }
}

final class SecurityRepositoryImpl implements SecurityRepository {
  SecurityRepositoryImpl({
    required SecurityRemoteDataSource remote,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _networkInfo = networkInfo;

  final SecurityRemoteDataSource _remote;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(
      () => _remote.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  @override
  Future<AppResult<AccountDeletionState>> cancelAccountDeletionRequest() {
    return _guard(_remote.cancelDeletion);
  }

  @override
  Future<AppResult<AccountDeletionState>> getAccountDeletionState() {
    return _guard(_remote.getDeletionState);
  }

  @override
  Future<AppResult<AccountDeletionState>> requestAccountDeletion({
    required String currentPassword,
  }) {
    return _guard(() => _remote.requestDeletion(currentPassword));
  }

  Future<AppResult<T>> _guard<T>(Future<T> Function() action) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } on AuthException {
      return const AppFailureResult(
        AppFailure(kind: FailureKind.unauthorized, messageKey: 'error.generic'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.unknown,
          messageKey: 'security.errors.load',
        ),
      );
    }
  }
}
