import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';

void main() {
  test('capture policy rejects unsupported MIME and tiny images', () {
    const policy = IdentityCapturePolicy();

    expect(
      policy.validate(
        const IdentityDocumentCapture(
          side: IdentityDocumentSide.front,
          bytes: [1, 2, 3],
          mimeType: 'application/pdf',
          sha256Hash:
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      ),
      IdentityFailureCode.imageInvalid,
    );

    expect(
      policy.validate(
        const IdentityDocumentCapture(
          side: IdentityDocumentSide.front,
          bytes: [1, 2, 3],
          mimeType: 'image/jpeg',
          sha256Hash:
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      ),
      IdentityFailureCode.imageTooSmall,
    );
  });

  test('trusted transition table blocks premature verification', () {
    const machine = IdentityStateMachine();

    expect(
      machine.canTransition(
        VerificationStatus.documentFrontRequired,
        VerificationStatus.verified,
      ),
      isFalse,
    );
  });
}
