import 'dart:async';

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
  Future<AppResult<UnifiedProfile>> getMyProfile() async {
    return _guardProfile(() async {
      final cached = await _local.readProfile();
      if (cached != null && !await _networkInfo.isConnected) {
        return cached;
      }
      final profile = await _remote.fetchProfile();
      await _local.writeProfile(profile);
      return profile;
    }, allowCachedFallback: true);
  }

  @override
  Future<AppResult<UnifiedProfile>> refreshMyProfile() async {
    return _guardProfile(() async {
      final profile = await _remote.fetchProfile();
      await _local.writeProfile(profile);
      return profile;
    }, allowCachedFallback: true);
  }

  @override
  Future<AppResult<UnifiedProfile>> updateMyProfile(ProfileUpdateInput input) {
    return _guardProfile(() async {
      _requireOnline();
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
      final profile = await _remote.updatePreferences(input);
      await _local.writeProfile(profile);
      return profile;
    }, requiresNetwork: true);
  }

  @override
  Future<AppResult<UnifiedProfile>> uploadProfileAvatar(
    AvatarUploadInput input,
  ) {
    return _guardProfile(() async {
      _requireOnline();
      final current = await _remote.fetchProfile();
      final newPath = await _avatarStorage.upload(
        userId: current.userId,
        input: input,
      );
      try {
        final updated = await _remote.updateAvatarPath(newPath);
        final oldPath = current.avatarPath;
        if (oldPath != null && oldPath != newPath) {
          unawaited(_avatarStorage.remove(oldPath));
        }
        await _local.writeProfile(updated);
        return updated;
      } catch (_) {
        unawaited(_avatarStorage.remove(newPath));
        rethrow;
      }
    });
  }

  @override
  Future<AppResult<UnifiedProfile>> removeProfileAvatar() {
    return _guardProfile(() async {
      _requireOnline();
      final current = await _remote.fetchProfile();
      final oldPath = current.avatarPath;
      final updated = await _remote.updateAvatarPath(null);
      if (oldPath != null) {
        unawaited(_avatarStorage.remove(oldPath));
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
        _requireOnline();
      }
      return AppSuccess(await action());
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

  @override
  Future<AppResult<UserDevice>> registerCurrentDevice() {
    return _guard(() => _remote.registerCurrent());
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
    return _guard(_remote.heartbeat);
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
