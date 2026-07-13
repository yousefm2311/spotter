import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';

abstract interface class OnboardingRepository {
  Future<AppResult<OnboardingStatus>> getOnboardingStatus();
  Future<AppResult<void>> completeOnboarding();
  Future<AppResult<void>> resetOnboarding();
}
