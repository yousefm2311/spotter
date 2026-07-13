import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/profile_validators.dart';

void main() {
  test('unknown enum values map safely', () {
    expect(
      ProfileAccountStatus.fromJson('surprise'),
      ProfileAccountStatus.unknown,
    );
    expect(
      ExecutionEligibilityStatus.fromJson('future_status'),
      ExecutionEligibilityStatus.unknown,
    );
    expect(
      AccountDeletionStatus.fromJson('future_status'),
      AccountDeletionStatus.unknown,
    );
  });

  test('profile completion separates optional enrichment from eligibility', () {
    final profile = UnifiedProfile(
      userId: 'user-1',
      fullName: 'Test User',
      email: 'user@example.com',
      accountStatus: ProfileAccountStatus.active,
      executionEligibilityStatus: ExecutionEligibilityStatus.verified,
      settings: const ProfileSettings.defaults(),
      deletionState: const AccountDeletionState.none(),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      themeMode: ThemeMode.system,
    );

    final completion = ProfileCompletion.fromProfile(
      profile: profile,
      hasSavedPlaces: false,
      emailVerified: true,
    );

    expect(completion.requiredComplete, isTrue);
    expect(completion.completedOptionalCount, 0);
  });

  test('saved place validation rejects missing required manual fields', () {
    final failure = ProfileValidators.savedPlace(
      const SavedPlaceInput(
        label: '',
        addressLine: 'Street',
        city: 'Cairo',
        governorate: 'Cairo',
      ),
    );

    expect(failure?.messageKey, 'savedPlaces.errors.label');
  });
}
