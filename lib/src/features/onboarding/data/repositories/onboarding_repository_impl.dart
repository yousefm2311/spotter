import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/repositories/onboarding_repository.dart';

final class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl(this._localDataSource);

  final OnboardingLocalDataSource _localDataSource;

  @override
  Future<AppResult<OnboardingStatus>> getOnboardingStatus() async {
    try {
      return AppSuccess(await _localDataSource.readStatus());
    } on OnboardingStorageException catch (error) {
      return AppFailureResult(_storageFailure(error.message));
    } catch (_) {
      return AppFailureResult(_storageFailure());
    }
  }

  @override
  Future<AppResult<void>> completeOnboarding() async {
    try {
      await _localDataSource.markCompleted();
      return const AppSuccess(null);
    } catch (_) {
      return AppFailureResult(_storageFailure());
    }
  }

  @override
  Future<AppResult<void>> resetOnboarding() async {
    try {
      await _localDataSource.reset();
      return const AppSuccess(null);
    } catch (_) {
      return AppFailureResult(_storageFailure());
    }
  }

  AppFailure _storageFailure([String? details]) {
    return AppFailure(
      kind: FailureKind.unknown,
      messageKey: 'onboarding.errors.storage',
      safeDetails: details,
    );
  }
}
