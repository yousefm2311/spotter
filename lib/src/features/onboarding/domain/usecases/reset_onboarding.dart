import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/onboarding/domain/repositories/onboarding_repository.dart';

final class ResetOnboarding {
  const ResetOnboarding(this._repository);

  final OnboardingRepository _repository;

  Future<AppResult<void>> call() {
    return _repository.resetOnboarding();
  }
}
