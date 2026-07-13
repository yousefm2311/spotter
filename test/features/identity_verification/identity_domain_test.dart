import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';

void main() {
  test('unknown identity values map safely', () {
    expect(VerificationStatus.fromJson('future'), VerificationStatus.unknown);
    expect(VerificationStep.fromJson('future'), VerificationStep.unknown);
    expect(
      IdentityDocumentType.fromJson('passport'),
      IdentityDocumentType.unknown,
    );
    expect(
      VerificationRejectionReason.fromJson('raw_provider_reason'),
      VerificationRejectionReason.unknown,
    );
  });

  test('state machine allows only forward authoritative transitions', () {
    const machine = IdentityStateMachine();

    expect(
      machine.canTransition(
        VerificationStatus.consentRequired,
        VerificationStatus.documentFrontRequired,
      ),
      isTrue,
    );
    expect(
      machine.canTransition(
        VerificationStatus.verified,
        VerificationStatus.rejected,
      ),
      isFalse,
    );
  });

  test('supported document registry is Egypt national ID only', () {
    const registry = SupportedDocumentRegistry();

    expect(
      registry.isSupported(IdentityDocumentType.egyptianNationalId, 'EG'),
      isTrue,
    );
    expect(registry.isSupported(IdentityDocumentType.unknown, 'EG'), isFalse);
  });

  test('capture policy rejects unsupported or unsafe images', () {
    const policy = IdentityCapturePolicy();

    expect(
      policy.validate(
        const IdentityDocumentCapture(
          side: IdentityDocumentSide.front,
          bytes: [1, 2],
          mimeType: 'image/jpeg',
          sha256Hash:
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      ),
      IdentityFailureCode.imageTooSmall,
    );
    expect(
      policy.validate(
        List<int>.filled(12 * 1024, 1).let(
          (bytes) => IdentityDocumentCapture(
            side: IdentityDocumentSide.front,
            bytes: bytes,
            mimeType: 'application/pdf',
            sha256Hash:
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        ),
      ),
      IdentityFailureCode.imageInvalid,
    );
  });
}

extension _Let<T> on T {
  R let<R>(R Function(T value) action) => action(this);
}
