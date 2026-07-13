import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/onboarding/domain/repositories/onboarding_repository.dart';

final class CompleteOnboarding {
  const CompleteOnboarding(this._repository);

  final OnboardingRepository _repository;

  Future<AppResult<void>> call() {
    return _repository.completeOnboarding();
  }
}
