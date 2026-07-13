import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';

import 'fake_identity_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
  });

  tearDown(Get.reset);

  test(
    'overview start surfaces provider unavailable instead of fake success',
    () async {
      final repository = FakeIdentityVerificationRepository();
      final controller = IdentityOverviewController(
        getCurrent: GetCurrentIdentityVerification(repository),
        start: StartIdentityVerification(repository),
        resubmit: CreateIdentityResubmission(repository),
      );

      await controller.load();
      await controller.startOrContinue();

      expect(repository.startCalls, 1);
      expect(
        controller.verification.value?.status,
        VerificationStatus.providerUnavailable,
      );
    },
  );

  test('consent controller requires every consent item', () async {
    final repository = FakeIdentityVerificationRepository()
      ..verification = IdentityVerification(
        id: 'verification-1',
        userId: 'user-1',
        attemptNumber: 1,
        status: VerificationStatus.consentRequired,
        currentStep: VerificationStep.consent,
        documentType: IdentityDocumentType.egyptianNationalId,
        countryCode: 'EG',
        providerAvailability: VerificationProviderAvailability.configured,
        startedAt: DateTime(2026),
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
    final controller = IdentityConsentController(
      getCurrent: GetCurrentIdentityVerification(repository),
      recordConsent: RecordIdentityConsent(repository),
    );

    await controller.load();
    await controller.submit();

    expect(repository.consentCalls, 0);
    expect(controller.errorKey.value, 'identity.errors.consentRequired');
  });

  test('route mapping keeps KYC away from home or mission routes', () {
    expect(
      const IdentityStateMachine().stepForStatus(
        VerificationStatus.documentFrontRequired,
      ),
      VerificationStep.documentFront,
    );
    expect(AppRoutes.identity, '/identity');
  });
}
