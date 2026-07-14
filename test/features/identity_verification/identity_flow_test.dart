import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';

import 'fake_identity_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('processing resume uses authoritative current verification', () async {
    final repository = FakeIdentityVerificationRepository()
      ..verification = fakeVerification(VerificationStatus.ocrProcessing);
    final controller = IdentityStatusController(
      getCurrent: GetCurrentIdentityVerification(repository),
      observe: ObserveIdentityVerification(repository),
    );

    await controller.load();

    expect(
      controller.verification.value?.status,
      VerificationStatus.ocrProcessing,
    );
    expect(controller.errorKey.value, isNull);
  });

  test(
    'provider unavailable remains a terminal honest status in controller',
    () async {
      final repository = FakeIdentityVerificationRepository();
      final controller = IdentityOverviewController(
        getCurrent: GetCurrentIdentityVerification(repository),
        start: StartIdentityVerification(repository),
        resubmit: CreateIdentityResubmission(repository),
      );

      await controller.load();
      await controller.startOrContinue();

      expect(
        controller.verification.value?.status,
        VerificationStatus.providerUnavailable,
      );
      expect(repository.startCalls, 1);
    },
  );
}
