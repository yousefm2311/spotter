import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';

import 'fake_identity_repositories.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('server step policy denies direct data review skipping', () {
    final access = IdentityAccessController(
      getCurrent: GetCurrentIdentityVerification(
        FakeIdentityVerificationRepository()
          ..verification = fakeVerification(
            VerificationStatus.documentBackRequired,
          ),
      ),
    );

    expect(
      access.allows(
        AppRoutes.identityDataReview,
        fakeVerification(VerificationStatus.documentBackRequired),
      ),
      isFalse,
    );
    expect(
      access.routeFor(
        fakeVerification(VerificationStatus.documentBackRequired),
      ),
      AppRoutes.identityDocumentBack,
    );
  });

  test(
    'state machine never maps provider unavailable to fake OCR or liveness',
    () {
      final step = const IdentityStateMachine().stepForStatus(
        VerificationStatus.providerUnavailable,
      );

      expect(step, VerificationStep.providerUnavailable);
      expect(routeForStep(step), AppRoutes.identityStatus);
    },
  );
}
