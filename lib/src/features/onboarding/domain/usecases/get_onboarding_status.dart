import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/repositories/onboarding_repository.dart';

final class GetOnboardingStatus {
  const GetOnboardingStatus(this._repository);

  final OnboardingRepository _repository;

  Future<AppResult<OnboardingStatus>> call() {
    return _repository.getOnboardingStatus();
  }
}
