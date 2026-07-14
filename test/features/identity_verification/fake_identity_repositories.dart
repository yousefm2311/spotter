import 'dart:async';

import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/repositories/identity_repositories.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';

final class FakeIdentityVerificationRepository
    implements IdentityVerificationRepository {
  IdentityVerification verification = fakeVerification(
    VerificationStatus.notStarted,
  );
  int startCalls = 0;
  int consentCalls = 0;

  @override
  Future<AppResult<IdentityVerification>> getCurrentVerification() async {
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> startVerification({
    required String idempotencyKey,
  }) async {
    startCalls++;
    verification = fakeVerification(VerificationStatus.providerUnavailable);
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> recordConsent({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  }) async {
    consentCalls++;
    verification = fakeVerification(VerificationStatus.documentFrontRequired);
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> cancelDraftVerification({
    required String verificationId,
  }) async {
    verification = fakeVerification(VerificationStatus.cancelled);
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> createResubmissionAttempt({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    verification = fakeVerification(VerificationStatus.providerUnavailable);
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<List<IdentityVerification>>> getVerificationHistory() async {
    return AppSuccess([verification]);
  }

  @override
  Stream<IdentityVerification> observeVerificationStatus(
    String verificationId,
  ) {
    return const Stream.empty();
  }

  @override
  Future<AppResult<IdentityVerification>> resumeVerification() async {
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> submitExtractedDataReview({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  }) async {
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> submitVerification({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    return AppSuccess(verification);
  }
}

final class FakeIdentityDocumentRepository
    implements IdentityDocumentRepository {
  @override
  Future<AppResult<void>> deleteDraftDocument({
    required String verificationId,
    required IdentityDocumentSide side,
  }) async {
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<IdentityVerification>> submitDocumentsForOcr({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    return AppSuccess(fakeVerification(VerificationStatus.providerUnavailable));
  }

  @override
  Future<AppResult<IdentityDocument>> uploadIdentityDocument({
    required String verificationId,
    required IdentityDocumentCapture capture,
    required String idempotencyKey,
  }) async {
    return AppSuccess(
      IdentityDocument(
        id: 'doc-1',
        verificationId: verificationId,
        side: capture.side,
        storagePath: 'user/ver/doc.jpg',
        sha256Hash: capture.sha256Hash,
        mimeType: capture.mimeType,
        byteSize: capture.byteSize,
        createdAt: DateTime(2026),
      ),
    );
  }
}

final class FakeBiometricVerificationRepository
    implements BiometricVerificationRepository {
  @override
  Future<AppResult<IdentityVerification>> createBiometricSession({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    return AppSuccess(fakeVerification(VerificationStatus.providerUnavailable));
  }

  @override
  Future<AppResult<IdentityVerification>> startLiveness({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    return AppSuccess(fakeVerification(VerificationStatus.providerUnavailable));
  }

  @override
  Future<AppResult<IdentityVerification>> submitBiometricResultReference({
    required String verificationId,
    required String providerReference,
    required String idempotencyKey,
  }) async {
    return AppSuccess(fakeVerification(VerificationStatus.providerUnavailable));
  }
}

final class FakeExecutionEligibilityRepository
    implements ExecutionEligibilityRepository {
  @override
  Future<AppResult<ExecutionEligibility>> getExecutionEligibility() async {
    return AppSuccess(
      ExecutionEligibility(status: 'not_started', updatedAt: DateTime(2026)),
    );
  }

  @override
  Stream<ExecutionEligibility> observeExecutionEligibility() {
    return const Stream.empty();
  }
}

IdentityVerification fakeVerification(VerificationStatus status) {
  final now = DateTime(2026);
  return IdentityVerification(
    id: status == VerificationStatus.notStarted ? '' : 'verification-1',
    userId: 'user-1',
    attemptNumber: status == VerificationStatus.notStarted ? 0 : 1,
    status: status,
    currentStep: const IdentityStateMachine().stepForStatus(status),
    documentType: IdentityDocumentType.egyptianNationalId,
    countryCode: 'EG',
    providerAvailability: VerificationProviderAvailability.unavailable,
    startedAt: now,
    createdAt: now,
    updatedAt: now,
  );
}
