import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';

final class OnboardingStorageException implements Exception {
  const OnboardingStorageException(this.message);

  final String message;
}

final class OnboardingLocalDataSource {
  const OnboardingLocalDataSource(this._storage);

  static const _completedValue = 'completed';
  static const _incompleteValue = 'incomplete';

  final AppLocalStorage _storage;

  Future<OnboardingStatus> readStatus() async {
    final value = await _storage.readString(AppStorageKeys.onboardingCompleted);
    return switch (value) {
      null => OnboardingStatus.incomplete,
      _completedValue => OnboardingStatus.completed,
      _incompleteValue => OnboardingStatus.incomplete,
      _ => throw const OnboardingStorageException(
        'Corrupted onboarding completion value.',
      ),
    };
  }

  Future<void> markCompleted() {
    return _storage.writeString(
      AppStorageKeys.onboardingCompleted,
      _completedValue,
    );
  }

  Future<void> reset() {
    return _storage.writeString(
      AppStorageKeys.onboardingCompleted,
      _incompleteValue,
    );
  }
}
