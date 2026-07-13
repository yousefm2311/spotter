import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';

abstract final class ProfileValidationLimits {
  static const fullNameMin = 2;
  static const fullNameMax = 120;
  static const bioMax = 280;
  static const placeLabelMax = 60;
  static const addressMax = 160;
  static const cityMax = 80;
  static const governorateMax = 80;
  static const notesMax = 240;
  static const deviceLabelMax = 60;
  static const savedPlacesMax = 20;
}

abstract final class ProfileValidators {
  static AppFailure? fullName(String value) {
    final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length < ProfileValidationLimits.fullNameMin ||
        trimmed.length > ProfileValidationLimits.fullNameMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'profile.errors.fullName',
      );
    }
    return null;
  }

  static AppFailure? bio(String value) {
    if (value.trim().length > ProfileValidationLimits.bioMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'profile.errors.bio',
      );
    }
    return null;
  }

  static AppFailure? deviceLabel(String value) {
    if (value.trim().length > ProfileValidationLimits.deviceLabelMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'devices.errors.label',
      );
    }
    return null;
  }

  static AppFailure? savedPlace(SavedPlaceInput input) {
    if (input.label.trim().isEmpty ||
        input.label.trim().length > ProfileValidationLimits.placeLabelMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.label',
      );
    }
    if (input.addressLine.trim().isEmpty ||
        input.addressLine.trim().length > ProfileValidationLimits.addressMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.address',
      );
    }
    if (input.city.trim().isEmpty ||
        input.city.trim().length > ProfileValidationLimits.cityMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.city',
      );
    }
    if (input.governorate.trim().isEmpty ||
        input.governorate.trim().length >
            ProfileValidationLimits.governorateMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.governorate',
      );
    }
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(input.countryCode.trim())) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.country',
      );
    }
    if ((input.notes ?? '').trim().length > ProfileValidationLimits.notesMax) {
      return const AppFailure(
        kind: FailureKind.validation,
        messageKey: 'savedPlaces.errors.notes',
      );
    }
    return null;
  }
}
