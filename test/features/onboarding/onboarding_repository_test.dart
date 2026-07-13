import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:spotter/src/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/reset_onboarding.dart';

import '../../fakes/fake_storage.dart';

void main() {
  late FakeLocalStorage storage;
  late OnboardingLocalDataSource dataSource;
  late OnboardingRepositoryImpl repository;

  setUp(() {
    storage = FakeLocalStorage();
    dataSource = OnboardingLocalDataSource(storage);
    repository = OnboardingRepositoryImpl(dataSource);
  });

  test('reads incomplete status when value is missing', () async {
    final result = await GetOnboardingStatus(repository)();

    result.when(
      success: (status) => expect(status, OnboardingStatus.incomplete),
      failure: (_) => fail('expected success'),
    );
  });

  test('reads completed status', () async {
    storage.setString(AppStorageKeys.onboardingCompleted, 'completed');

    final result = await repository.getOnboardingStatus();

    result.when(
      success: (status) => expect(status, OnboardingStatus.completed),
      failure: (_) => fail('expected success'),
    );
  });

  test('complete and reset persist expected values', () async {
    final complete = await CompleteOnboarding(repository)();
    expect(complete.isSuccess, isTrue);
    expect(
      await storage.readString(AppStorageKeys.onboardingCompleted),
      'completed',
    );

    final reset = await ResetOnboarding(repository)();
    expect(reset.isSuccess, isTrue);
    expect(
      await storage.readString(AppStorageKeys.onboardingCompleted),
      'incomplete',
    );
  });

  test('maps read failure write failure and corrupted state', () async {
    storage.throwOnRead = true;
    final readFailure = await repository.getOnboardingStatus();
    expect(readFailure.isSuccess, isFalse);

    storage.throwOnRead = false;
    storage.throwOnWrite = true;
    final writeFailure = await repository.completeOnboarding();
    expect(writeFailure.isSuccess, isFalse);

    storage.throwOnWrite = false;
    storage.setString(AppStorageKeys.onboardingCompleted, 'yes');
    final corrupted = await repository.getOnboardingStatus();
    expect(corrupted.isSuccess, isFalse);
  });
}
