import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';

abstract interface class IdentityVerificationRepository {
  Future<AppResult<IdentityVerification>> getCurrentVerification();

  Future<AppResult<IdentityVerification>> startVerification({
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> resumeVerification();

  Future<AppResult<IdentityVerification>> recordConsent({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> submitExtractedDataReview({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> submitVerification({
    required String verificationId,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> cancelDraftVerification({
    required String verificationId,
  });

  Future<AppResult<IdentityVerification>> createResubmissionAttempt({
    required String verificationId,
    required String idempotencyKey,
  });

  Future<AppResult<List<IdentityVerification>>> getVerificationHistory();

  Stream<IdentityVerification> observeVerificationStatus(String verificationId);
}

abstract interface class IdentityDocumentRepository {
  Future<AppResult<IdentityDocument>> uploadIdentityDocument({
    required String verificationId,
    required IdentityDocumentCapture capture,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> submitDocumentsForOcr({
    required String verificationId,
    required String idempotencyKey,
  });

  Future<AppResult<void>> deleteDraftDocument({
    required String verificationId,
    required IdentityDocumentSide side,
  });
}

abstract interface class BiometricVerificationRepository {
  Future<AppResult<IdentityVerification>> createBiometricSession({
    required String verificationId,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> startLiveness({
    required String verificationId,
    required String idempotencyKey,
  });

  Future<AppResult<IdentityVerification>> submitBiometricResultReference({
    required String verificationId,
    required String providerReference,
    required String idempotencyKey,
  });
}

abstract interface class ExecutionEligibilityRepository {
  Future<AppResult<ExecutionEligibility>> getExecutionEligibility();

  Stream<ExecutionEligibility> observeExecutionEligibility();
}
