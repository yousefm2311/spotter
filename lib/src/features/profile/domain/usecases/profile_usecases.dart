import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/validation/password_policy.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/profile_validators.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';

final class GetMyProfile {
  const GetMyProfile(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<ProfileSnapshot>> call() => _repository.getMyProfile();
}

final class RefreshMyProfile {
  const RefreshMyProfile(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<ProfileSnapshot>> call() => _repository.refreshMyProfile();
}

final class UpdateMyProfile {
  const UpdateMyProfile(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<UnifiedProfile>> call(ProfileUpdateInput input) {
    final nameFailure = ProfileValidators.fullName(input.fullName);
    if (nameFailure != null) {
      return Future.value(AppFailureResult(nameFailure));
    }
    final bioFailure = ProfileValidators.bio(input.bio ?? '');
    if (bioFailure != null) {
      return Future.value(AppFailureResult(bioFailure));
    }
    return _repository.updateMyProfile(input);
  }
}

final class UpdateProfilePreferences {
  const UpdateProfilePreferences(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<UnifiedProfile>> call(ProfilePreferencesInput input) {
    return _repository.updateProfilePreferences(input);
  }
}

final class UploadProfileAvatar {
  const UploadProfileAvatar(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<UnifiedProfile>> call(AvatarUploadInput input) {
    if (input.bytes.lengthInBytes > 2 * 1024 * 1024 ||
        !{'jpg', 'jpeg', 'png', 'webp'}.contains(input.fileExtension)) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'avatar.errors.invalid',
          ),
        ),
      );
    }
    return _repository.uploadProfileAvatar(input);
  }
}

final class RemoveProfileAvatar {
  const RemoveProfileAvatar(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<UnifiedProfile>> call() => _repository.removeProfileAvatar();
}

final class RetryPendingPreferenceSync {
  const RetryPendingPreferenceSync(this._repository);
  final ProfileRepository _repository;
  Future<AppResult<void>> call() => _repository.retryPendingPreferenceSync();
}

final class GetSavedPlaces {
  const GetSavedPlaces(this._repository);
  final SavedPlacesRepository _repository;
  Future<AppResult<List<SavedPlace>>> call() => _repository.getSavedPlaces();
}

final class CreateSavedPlace {
  const CreateSavedPlace(this._repository);
  final SavedPlacesRepository _repository;
  Future<AppResult<SavedPlace>> call(SavedPlaceInput input) {
    final failure = ProfileValidators.savedPlace(input);
    if (failure != null) {
      return Future.value(AppFailureResult(failure));
    }
    return _repository.createSavedPlace(input);
  }
}

final class UpdateSavedPlace {
  const UpdateSavedPlace(this._repository);
  final SavedPlacesRepository _repository;
  Future<AppResult<SavedPlace>> call(String id, SavedPlaceInput input) {
    final failure = ProfileValidators.savedPlace(input);
    if (failure != null) {
      return Future.value(AppFailureResult(failure));
    }
    return _repository.updateSavedPlace(id, input);
  }
}

final class DeleteSavedPlace {
  const DeleteSavedPlace(this._repository);
  final SavedPlacesRepository _repository;
  Future<AppResult<void>> call(String id) => _repository.deleteSavedPlace(id);
}

final class SetDefaultSavedPlace {
  const SetDefaultSavedPlace(this._repository);
  final SavedPlacesRepository _repository;
  Future<AppResult<SavedPlace>> call(String id) {
    return _repository.setDefaultSavedPlace(id);
  }
}

final class RegisterCurrentDevice {
  const RegisterCurrentDevice(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<UserDevice>> call() => _repository.registerCurrentDevice();
}

final class RefreshCurrentDeviceActivity {
  const RefreshCurrentDeviceActivity(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<void>> call() => _repository.refreshCurrentDeviceActivity();
}

final class ObserveCurrentDeviceRevocation {
  const ObserveCurrentDeviceRevocation(this._repository);
  final DevicesRepository _repository;
  Stream<bool> call() => _repository.observeCurrentDeviceRevocation();
}

final class GetMyDevices {
  const GetMyDevices(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<List<UserDevice>>> call() => _repository.getMyDevices();
}

final class RenameCurrentDevice {
  const RenameCurrentDevice(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<UserDevice>> call(String label) {
    final failure = ProfileValidators.deviceLabel(label);
    if (failure != null) {
      return Future.value(AppFailureResult(failure));
    }
    return _repository.renameCurrentDevice(label);
  }
}

final class RevokeDevice {
  const RevokeDevice(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<void>> call(String id) => _repository.revokeDevice(id);
}

final class RevokeOtherDevices {
  const RevokeOtherDevices(this._repository);
  final DevicesRepository _repository;
  Future<AppResult<void>> call() => _repository.revokeOtherDevices();
}

final class ChangePassword {
  const ChangePassword(this._repository);
  final SecurityRepository _repository;
  Future<AppResult<void>> call({
    required String currentPassword,
    required String newPassword,
  }) {
    if (currentPassword.isEmpty) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'changePassword.errors.current',
          ),
        ),
      );
    }
    final passwordFailure = PasswordPolicy.validate(newPassword);
    if (passwordFailure != null) {
      return Future.value(AppFailureResult(passwordFailure));
    }
    if (currentPassword == newPassword) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'changePassword.errors.same',
          ),
        ),
      );
    }
    return _repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}

final class RequestAccountDeletion {
  const RequestAccountDeletion(this._repository);
  final SecurityRepository _repository;
  Future<AppResult<AccountDeletionState>> call({required String password}) {
    if (password.isEmpty) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'accountDeletion.errors.password',
          ),
        ),
      );
    }
    return _repository.requestAccountDeletion(currentPassword: password);
  }
}

final class CancelAccountDeletionRequest {
  const CancelAccountDeletionRequest(this._repository);
  final SecurityRepository _repository;
  Future<AppResult<AccountDeletionState>> call() {
    return _repository.cancelAccountDeletionRequest();
  }
}

final class GetAccountDeletionState {
  const GetAccountDeletionState(this._repository);
  final SecurityRepository _repository;
  Future<AppResult<AccountDeletionState>> call() {
    return _repository.getAccountDeletionState();
  }
}
