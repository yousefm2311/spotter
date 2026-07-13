import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class ProfileCacheKeys {
  static const profile = 'profile.safe_snapshot';
  static const savedPlaces = 'profile.saved_places_snapshot';
  static const currentInstallationId = 'profile.current_installation_id';
  static const pendingPreferenceSync = 'profile.pending_preference_sync';
}

final class ProfileSnapshot {
  const ProfileSnapshot({
    required this.profile,
    required this.fromCache,
    this.partialFailureKey,
  });

  final UnifiedProfile profile;
  final bool fromCache;
  final String? partialFailureKey;
}

final class ProfileLocalDataSource {
  const ProfileLocalDataSource(this._storage);

  final AppLocalStorage _storage;

  Future<UnifiedProfile?> readProfile() async {
    final raw = await _storage.readString(ProfileCacheKeys.profile);
    if (raw == null) {
      return null;
    }
    return ProfileMappers.profileFromJson(jsonDecode(raw));
  }

  Future<void> writeProfile(UnifiedProfile profile) {
    return _storage.writeString(
      ProfileCacheKeys.profile,
      jsonEncode(ProfileMappers.profileToJson(profile)),
    );
  }

  Future<List<SavedPlace>?> readSavedPlaces() async {
    final raw = await _storage.readString(ProfileCacheKeys.savedPlaces);
    if (raw == null) {
      return null;
    }
    return (jsonDecode(raw) as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ProfileMappers.savedPlaceFromJson)
        .toList();
  }

  Future<void> writeSavedPlaces(List<SavedPlace> places) {
    return _storage.writeString(
      ProfileCacheKeys.savedPlaces,
      jsonEncode(places.map(ProfileMappers.savedPlaceToJson).toList()),
    );
  }
}

final class DeviceInstallationStore {
  const DeviceInstallationStore(this._storage);

  final SecureKeyValueStorage _storage;

  Future<String> getOrCreateInstallationId() async {
    final existing = await _storage.read(
      ProfileCacheKeys.currentInstallationId,
    );
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final random = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    final id = base64UrlEncode(bytes);
    await _storage.write(ProfileCacheKeys.currentInstallationId, id);
    return id;
  }

  String hashInstallationId(String value) {
    return sha256.convert(utf8.encode(value)).toString();
  }
}

final class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._client);

  final SupabaseClient _client;

  User get _user => _client.auth.currentUser!;

  String get currentUserId => _user.id;
  String get currentEmail => _user.email ?? '';

  Future<UnifiedProfile> fetchProfile() async {
    final profile = await _client
        .from('profiles')
        .select()
        .eq('id', currentUserId)
        .single();
    final settings = await _client
        .from('user_settings')
        .select()
        .eq('user_id', currentUserId)
        .maybeSingle();
    final private = await _client
        .from('user_private_data')
        .select()
        .eq('user_id', currentUserId)
        .maybeSingle();
    final avatarPath = profile['avatar_path'] as String?;
    final avatarUrl = avatarPath == null
        ? null
        : await _client.storage
              .from('profile-avatars')
              .createSignedUrl(avatarPath, 3600);
    return ProfileMappers.profileFromRows(
      profile: profile,
      settings: settings,
      privateData: private,
      email: currentEmail,
      avatarUrl: avatarUrl,
    );
  }

  Future<UnifiedProfile> updateProfile(ProfileUpdateInput input) async {
    await _client
        .from('profiles')
        .update({
          'full_name': input.fullName.trim().replaceAll(RegExp(r'\s+'), ' '),
          'bio': input.bio?.trim().isEmpty == true ? null : input.bio?.trim(),
          if (input.preferredLocale != null)
            'preferred_locale': input.preferredLocale,
          if (input.themeMode != null) 'theme_mode': input.themeMode!.name,
        })
        .eq('id', currentUserId);
    return fetchProfile();
  }

  Future<UnifiedProfile> updatePreferences(
    ProfilePreferencesInput input,
  ) async {
    await _client.from('user_settings').upsert({
      'user_id': currentUserId,
      'preferred_contact_channel': input.preferredContactChannel.jsonValue,
      'product_updates_enabled': input.productUpdatesEnabled,
      'marketing_enabled': input.marketingEnabled,
      'reduce_motion': input.reduceMotion,
    });
    await _client
        .from('profiles')
        .update({
          if (input.preferredLocale != null)
            'preferred_locale': input.preferredLocale,
          if (input.themeMode != null) 'theme_mode': input.themeMode!.name,
        })
        .eq('id', currentUserId);
    return fetchProfile();
  }

  Future<UnifiedProfile> updateAvatarPath(String? path) async {
    await _client
        .from('profiles')
        .update({'avatar_path': path})
        .eq('id', currentUserId);
    return fetchProfile();
  }
}

final class AvatarStorageDataSource {
  const AvatarStorageDataSource(this._client);

  final SupabaseClient _client;

  Future<String> upload({
    required String userId,
    required AvatarUploadInput input,
  }) async {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final path = '$userId/avatar_$timestamp.${input.fileExtension}';
    await _client.storage
        .from('profile-avatars')
        .uploadBinary(
          path,
          input.bytes,
          fileOptions: FileOptions(
            contentType: input.contentType,
            upsert: false,
          ),
        );
    return path;
  }

  Future<void> remove(String path) {
    return _client.storage.from('profile-avatars').remove([path]);
  }
}

final class SavedPlacesRemoteDataSource {
  const SavedPlacesRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;

  Future<List<SavedPlace>> fetch() async {
    final rows = await _client
        .from('saved_places')
        .select()
        .eq('user_id', _userId)
        .order('is_default', ascending: false)
        .order('updated_at', ascending: false);
    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ProfileMappers.savedPlaceFromJson)
        .toList();
  }

  Future<SavedPlace> create(SavedPlaceInput input) async {
    final row = await _client
        .from('saved_places')
        .insert(ProfileMappers.savedPlaceInputToJson(_userId, input))
        .select()
        .single();
    return ProfileMappers.savedPlaceFromJson(row);
  }

  Future<SavedPlace> update(String id, SavedPlaceInput input) async {
    final row = await _client
        .from('saved_places')
        .update(ProfileMappers.savedPlaceInputToJson(_userId, input))
        .eq('id', id)
        .eq('user_id', _userId)
        .select()
        .single();
    return ProfileMappers.savedPlaceFromJson(row);
  }

  Future<void> delete(String id) async {
    await _client
        .from('saved_places')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }

  Future<SavedPlace> setDefault(String id) async {
    final row = await _client.rpc(
      'set_default_saved_place',
      params: {'target_place_id': id},
    );
    return ProfileMappers.savedPlaceFromJson(
      (row as Map<dynamic, dynamic>).cast<String, dynamic>(),
    );
  }
}

final class DevicesRemoteDataSource {
  const DevicesRemoteDataSource(this._client, this._installationStore);

  final SupabaseClient _client;
  final DeviceInstallationStore _installationStore;

  String get _userId => _client.auth.currentUser!.id;

  Future<UserDevice> registerCurrent() async {
    final installationId = await _installationStore.getOrCreateInstallationId();
    final hash = _installationStore.hashInstallationId(installationId);
    final row = await _client.rpc(
      'register_current_device',
      params: {
        'installation_hash': hash,
        'safe_label': 'This device',
        'platform_name': Platform.operatingSystem,
        'platform_version': Platform.operatingSystemVersion,
        'application_version': '1.0.0',
      },
    );
    return ProfileMappers.deviceFromJson(
      (row as Map<dynamic, dynamic>).cast<String, dynamic>(),
      currentInstallationHash: hash,
    );
  }

  Future<List<UserDevice>> fetch() async {
    final installationId = await _installationStore.getOrCreateInstallationId();
    final hash = _installationStore.hashInstallationId(installationId);
    final rows = await _client
        .from('user_devices')
        .select()
        .eq('user_id', _userId)
        .order('last_seen_at', ascending: false);
    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(
          (row) =>
              ProfileMappers.deviceFromJson(row, currentInstallationHash: hash),
        )
        .toList();
  }

  Future<void> heartbeat() async {
    await registerCurrent();
  }

  Future<UserDevice> renameCurrent(String label) async {
    final installationId = await _installationStore.getOrCreateInstallationId();
    final hash = _installationStore.hashInstallationId(installationId);
    final row = await _client
        .from('user_devices')
        .update({'device_label': label.trim()})
        .eq('user_id', _userId)
        .eq('installation_id_hash', hash)
        .select()
        .single();
    return ProfileMappers.deviceFromJson(row, currentInstallationHash: hash);
  }

  Future<void> revoke(String id) async {
    await _client.rpc('revoke_user_device', params: {'target_device_id': id});
  }

  Future<void> revokeOthers() async {
    final installationId = await _installationStore.getOrCreateInstallationId();
    final hash = _installationStore.hashInstallationId(installationId);
    await _client.rpc(
      'revoke_other_devices',
      params: {'current_installation_hash': hash},
    );
    await _client.auth.signOut(scope: SignOutScope.others);
  }

  Stream<bool> observeCurrentRevocation() async* {
    final installationId = await _installationStore.getOrCreateInstallationId();
    final hash = _installationStore.hashInstallationId(installationId);
    yield* _client
        .from('user_devices')
        .stream(primaryKey: ['id'])
        .eq('user_id', _userId)
        .map(
          (rows) => rows.any(
            (row) =>
                row['installation_id_hash'] == hash &&
                row['revoked_at'] != null,
          ),
        );
  }
}

final class SecurityRemoteDataSource {
  const SecurityRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _userId => _client.auth.currentUser!.id;
  String get _email => _client.auth.currentUser!.email ?? '';

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.auth.signInWithPassword(
      email: _email,
      password: currentPassword,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
    await _client.auth.signOut(scope: SignOutScope.others);
  }

  Future<AccountDeletionState> requestDeletion(String currentPassword) async {
    await _client.auth.signInWithPassword(
      email: _email,
      password: currentPassword,
    );
    final row = await _client.rpc('request_account_deletion');
    return ProfileMappers.deletionStateFromJson(
      (row as Map<dynamic, dynamic>).cast<String, dynamic>(),
    );
  }

  Future<AccountDeletionState> cancelDeletion() async {
    final row = await _client.rpc('cancel_account_deletion_request');
    return ProfileMappers.deletionStateFromJson(
      (row as Map<dynamic, dynamic>).cast<String, dynamic>(),
    );
  }

  Future<AccountDeletionState> getDeletionState() async {
    final row = await _client
        .from('user_private_data')
        .select()
        .eq('user_id', _userId)
        .maybeSingle();
    return ProfileMappers.deletionStateFromJson(row);
  }
}

abstract final class ProfileMappers {
  static UnifiedProfile profileFromRows({
    required Map<String, dynamic> profile,
    required Map<String, dynamic>? settings,
    required Map<String, dynamic>? privateData,
    required String email,
    required String? avatarUrl,
  }) {
    return UnifiedProfile(
      userId: profile['id'] as String,
      fullName: profile['full_name'] as String? ?? '',
      email: email,
      avatarPath: profile['avatar_path'] as String?,
      avatarUrl: avatarUrl,
      bio: profile['bio'] as String?,
      preferredLocale: profile['preferred_locale'] as String?,
      themeMode: _themeModeFromJson(profile['theme_mode'] as String?),
      accountStatus: ProfileAccountStatus.fromJson(
        profile['account_status'] as String?,
      ),
      executionEligibilityStatus: ExecutionEligibilityStatus.fromJson(
        profile['execution_eligibility_status'] as String?,
      ),
      settings: settings == null
          ? const ProfileSettings.defaults()
          : ProfileSettings(
              preferredContactChannel: PreferredContactChannel.fromJson(
                settings['preferred_contact_channel'] as String?,
              ),
              productUpdatesEnabled:
                  settings['product_updates_enabled'] as bool? ?? true,
              marketingEnabled: settings['marketing_enabled'] as bool? ?? false,
              reduceMotion: settings['reduce_motion'] as bool? ?? false,
            ),
      deletionState: deletionStateFromJson(privateData),
      createdAt: _date(profile['created_at']),
      updatedAt: _date(profile['updated_at']),
    );
  }

  static UnifiedProfile profileFromJson(Map<String, dynamic> json) {
    return UnifiedProfile(
      userId: json['userId'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      avatarPath: json['avatarPath'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      preferredLocale: json['preferredLocale'] as String?,
      themeMode: _themeModeFromJson(json['themeMode'] as String?),
      accountStatus: ProfileAccountStatus.fromJson(
        json['accountStatus'] as String?,
      ),
      executionEligibilityStatus: ExecutionEligibilityStatus.fromJson(
        json['executionEligibilityStatus'] as String?,
      ),
      settings: ProfileSettings(
        preferredContactChannel: PreferredContactChannel.fromJson(
          json['preferredContactChannel'] as String?,
        ),
        productUpdatesEnabled: json['productUpdatesEnabled'] as bool? ?? true,
        marketingEnabled: json['marketingEnabled'] as bool? ?? false,
        reduceMotion: json['reduceMotion'] as bool? ?? false,
      ),
      deletionState: AccountDeletionState(
        status: AccountDeletionStatus.fromJson(
          json['deletionStatus'] as String?,
        ),
        requestedAt: _nullableDate(json['deletionRequestedAt']),
        cancelledAt: _nullableDate(json['deletionCancelledAt']),
      ),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  static Map<String, dynamic> profileToJson(UnifiedProfile profile) {
    return {
      'userId': profile.userId,
      'fullName': profile.fullName,
      'email': profile.email,
      'avatarPath': profile.avatarPath,
      'avatarUrl': profile.avatarUrl,
      'bio': profile.bio,
      'preferredLocale': profile.preferredLocale,
      'themeMode': profile.themeMode.name,
      'accountStatus': profile.accountStatus.name,
      'executionEligibilityStatus': profile.executionEligibilityStatus.name,
      'preferredContactChannel': profile.settings.preferredContactChannel.name,
      'productUpdatesEnabled': profile.settings.productUpdatesEnabled,
      'marketingEnabled': profile.settings.marketingEnabled,
      'reduceMotion': profile.settings.reduceMotion,
      'deletionStatus': profile.deletionState.status.name,
      'deletionRequestedAt': profile.deletionState.requestedAt
          ?.toIso8601String(),
      'deletionCancelledAt': profile.deletionState.cancelledAt
          ?.toIso8601String(),
      'createdAt': profile.createdAt.toIso8601String(),
      'updatedAt': profile.updatedAt.toIso8601String(),
    };
  }

  static AccountDeletionState deletionStateFromJson(
    Map<String, dynamic>? json,
  ) {
    if (json == null) {
      return const AccountDeletionState.none();
    }
    return AccountDeletionState(
      status: AccountDeletionStatus.fromJson(
        json['deletion_request_status'] as String?,
      ),
      requestedAt: _nullableDate(json['deletion_requested_at']),
      cancelledAt: _nullableDate(json['deletion_cancelled_at']),
    );
  }

  static SavedPlace savedPlaceFromJson(Map<String, dynamic> json) {
    return SavedPlace(
      id: json['id'] as String,
      label: json['label'] as String? ?? '',
      addressLine: json['address_line'] as String? ?? '',
      city: json['city'] as String? ?? '',
      governorate: json['governorate'] as String? ?? '',
      countryCode: json['country_code'] as String? ?? 'EG',
      notes: json['notes'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: _date(json['created_at']),
      updatedAt: _date(json['updated_at']),
    );
  }

  static Map<String, dynamic> savedPlaceToJson(SavedPlace place) {
    return {
      'id': place.id,
      'label': place.label,
      'address_line': place.addressLine,
      'city': place.city,
      'governorate': place.governorate,
      'country_code': place.countryCode,
      'notes': place.notes,
      'is_default': place.isDefault,
      'created_at': place.createdAt.toIso8601String(),
      'updated_at': place.updatedAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> savedPlaceInputToJson(
    String userId,
    SavedPlaceInput input,
  ) {
    return {
      'user_id': userId,
      'label': input.label.trim(),
      'address_line': input.addressLine.trim(),
      'city': input.city.trim(),
      'governorate': input.governorate.trim(),
      'country_code': input.countryCode.trim().toUpperCase(),
      'notes': input.notes?.trim().isEmpty == true ? null : input.notes?.trim(),
      'is_default': input.isDefault,
    };
  }

  static UserDevice deviceFromJson(
    Map<String, dynamic> json, {
    required String currentInstallationHash,
  }) {
    return UserDevice(
      id: json['id'] as String,
      deviceLabel: json['device_label'] as String? ?? 'Spotter device',
      platform: json['platform'] as String? ?? 'unknown',
      osVersion: json['os_version'] as String? ?? '',
      appVersion: json['app_version'] as String? ?? '',
      firstSeenAt: _date(json['created_at']),
      lastSeenAt: _date(json['last_seen_at']),
      revokedAt: _nullableDate(json['revoked_at']),
      isCurrent: json['installation_id_hash'] == currentInstallationHash,
    );
  }

  static ThemeMode _themeModeFromJson(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static DateTime _date(Object? value) {
    return _nullableDate(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? _nullableDate(Object? value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value.toString());
  }
}
