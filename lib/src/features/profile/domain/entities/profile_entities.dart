import 'package:flutter/material.dart';

enum ProfileAccountStatus {
  active,
  disabled,
  restricted,
  unknown;

  static ProfileAccountStatus fromJson(String? value) {
    return switch (value) {
      'active' => active,
      'disabled' => disabled,
      'restricted' => restricted,
      _ => unknown,
    };
  }
}

enum ExecutionEligibilityStatus {
  notStarted,
  incomplete,
  pendingReview,
  verified,
  requiresUpdate,
  temporarilyRestricted,
  rejected,
  expired,
  unknown;

  static ExecutionEligibilityStatus fromJson(String? value) {
    return switch (value) {
      'not_started' => notStarted,
      'incomplete' => incomplete,
      'pending_review' => pendingReview,
      'verified' => verified,
      'requires_update' => requiresUpdate,
      'temporarily_restricted' => temporarilyRestricted,
      'rejected' => rejected,
      'expired' => expired,
      _ => unknown,
    };
  }
}

enum PreferredContactChannel {
  email,
  inApp,
  none,
  unknown;

  static PreferredContactChannel fromJson(String? value) {
    return switch (value) {
      'email' => email,
      'in_app' => inApp,
      'none' => none,
      _ => unknown,
    };
  }

  String get jsonValue {
    return switch (this) {
      email => 'email',
      inApp => 'in_app',
      none => 'none',
      unknown => 'email',
    };
  }
}

enum AccountDeletionStatus {
  none,
  requested,
  processing,
  cancelled,
  completed,
  unknown;

  static AccountDeletionStatus fromJson(String? value) {
    return switch (value) {
      null || 'none' => none,
      'requested' => requested,
      'processing' => processing,
      'cancelled' => cancelled,
      'completed' => completed,
      _ => unknown,
    };
  }
}

final class ProfileSettings {
  const ProfileSettings({
    required this.preferredContactChannel,
    required this.productUpdatesEnabled,
    required this.marketingEnabled,
    required this.reduceMotion,
  });

  const ProfileSettings.defaults()
    : preferredContactChannel = PreferredContactChannel.email,
      productUpdatesEnabled = true,
      marketingEnabled = false,
      reduceMotion = false;

  final PreferredContactChannel preferredContactChannel;
  final bool productUpdatesEnabled;
  final bool marketingEnabled;
  final bool reduceMotion;
}

enum ProfileDataFreshness { fresh, cached, stale, partial }

final class ProfileSnapshot {
  const ProfileSnapshot({
    required this.profile,
    required this.freshness,
    this.partialFailureKey,
  });

  final UnifiedProfile profile;
  final ProfileDataFreshness freshness;
  final String? partialFailureKey;

  bool get isFresh => freshness == ProfileDataFreshness.fresh;
}

final class AccountDeletionState {
  const AccountDeletionState({
    required this.status,
    this.requestedAt,
    this.cancelledAt,
  });

  const AccountDeletionState.none()
    : status = AccountDeletionStatus.none,
      requestedAt = null,
      cancelledAt = null;

  final AccountDeletionStatus status;
  final DateTime? requestedAt;
  final DateTime? cancelledAt;

  bool get isPending =>
      status == AccountDeletionStatus.requested ||
      status == AccountDeletionStatus.processing;
  bool get canCancel => status == AccountDeletionStatus.requested;
}

final class UnifiedProfile {
  const UnifiedProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.accountStatus,
    required this.executionEligibilityStatus,
    required this.settings,
    required this.deletionState,
    required this.createdAt,
    required this.updatedAt,
    this.avatarPath,
    this.avatarUrl,
    this.bio,
    this.preferredLocale,
    this.themeMode = ThemeMode.system,
  });

  final String userId;
  final String fullName;
  final String email;
  final String? avatarPath;
  final String? avatarUrl;
  final String? bio;
  final String? preferredLocale;
  final ThemeMode themeMode;
  final ProfileAccountStatus accountStatus;
  final ExecutionEligibilityStatus executionEligibilityStatus;
  final ProfileSettings settings;
  final AccountDeletionState deletionState;
  final DateTime createdAt;
  final DateTime updatedAt;

  UnifiedProfile copyWith({
    String? fullName,
    String? avatarPath,
    String? avatarUrl,
    String? bio,
    String? preferredLocale,
    ThemeMode? themeMode,
    ProfileSettings? settings,
  }) {
    return UnifiedProfile(
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      themeMode: themeMode ?? this.themeMode,
      accountStatus: accountStatus,
      executionEligibilityStatus: executionEligibilityStatus,
      settings: settings ?? this.settings,
      deletionState: deletionState,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

final class ProfileCompletion {
  const ProfileCompletion({
    required this.hasRequiredName,
    required this.hasVerifiedEmail,
    required this.hasOptionalAvatar,
    required this.hasOptionalBio,
    required this.hasOptionalSavedPlace,
  });

  factory ProfileCompletion.fromProfile({
    required UnifiedProfile profile,
    required bool hasSavedPlaces,
    required bool emailVerified,
  }) {
    return ProfileCompletion(
      hasRequiredName: profile.fullName.trim().length >= 2,
      hasVerifiedEmail: emailVerified,
      hasOptionalAvatar: profile.avatarPath != null,
      hasOptionalBio: (profile.bio ?? '').trim().isNotEmpty,
      hasOptionalSavedPlace: hasSavedPlaces,
    );
  }

  final bool hasRequiredName;
  final bool hasVerifiedEmail;
  final bool hasOptionalAvatar;
  final bool hasOptionalBio;
  final bool hasOptionalSavedPlace;

  bool get requiredComplete => hasRequiredName && hasVerifiedEmail;
  int get completedOptionalCount => [
    hasOptionalAvatar,
    hasOptionalBio,
    hasOptionalSavedPlace,
  ].where((value) => value).length;
}

final class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.label,
    required this.addressLine,
    required this.city,
    required this.governorate,
    required this.countryCode,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
  });

  final String id;
  final String label;
  final String addressLine;
  final String city;
  final String governorate;
  final String countryCode;
  final String? notes;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class SavedPlaceInput {
  const SavedPlaceInput({
    required this.label,
    required this.addressLine,
    required this.city,
    required this.governorate,
    this.countryCode = 'EG',
    this.notes,
    this.isDefault = false,
  });

  final String label;
  final String addressLine;
  final String city;
  final String governorate;
  final String countryCode;
  final String? notes;
  final bool isDefault;
}

final class UserDevice {
  const UserDevice({
    required this.id,
    required this.deviceLabel,
    required this.platform,
    required this.osVersion,
    required this.appVersion,
    required this.firstSeenAt,
    required this.lastSeenAt,
    required this.isCurrent,
    this.revokedAt,
  });

  final String id;
  final String deviceLabel;
  final String platform;
  final String osVersion;
  final String appVersion;
  final DateTime firstSeenAt;
  final DateTime lastSeenAt;
  final DateTime? revokedAt;
  final bool isCurrent;

  bool get isRevoked => revokedAt != null;
}
