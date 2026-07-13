import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/repositories/identity_repositories.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';

final class GetCurrentIdentityVerification {
  const GetCurrentIdentityVerification(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call() {
    return _repository.getCurrentVerification();
  }
}

final class StartIdentityVerification {
  const StartIdentityVerification(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String idempotencyKey,
  }) {
    return _repository.startVerification(idempotencyKey: idempotencyKey);
  }
}

final class RecordIdentityConsent {
  const RecordIdentityConsent(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  }) {
    if (!consent.isComplete) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'identity.errors.consentRequired',
          ),
        ),
      );
    }
    return _repository.recordConsent(
      verificationId: verificationId,
      consent: consent,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class ValidateDocumentCapture {
  const ValidateDocumentCapture(this._policy);

  final IdentityCapturePolicy _policy;

  AppFailure? call(IdentityDocumentCapture capture) {
    final failure = _policy.validate(capture);
    if (failure == null) {
      return null;
    }
    return AppFailure(
      kind: FailureKind.validation,
      messageKey: 'identity.errors.${failure.name}',
    );
  }
}

final class UploadIdentityDocument {
  const UploadIdentityDocument({
    required IdentityDocumentRepository repository,
    required ValidateDocumentCapture validate,
  }) : _repository = repository,
       _validate = validate;

  final IdentityDocumentRepository _repository;
  final ValidateDocumentCapture _validate;

  Future<AppResult<IdentityDocument>> call({
    required String verificationId,
    required IdentityDocumentCapture capture,
    required String idempotencyKey,
  }) {
    final failure = _validate(capture);
    if (failure != null) {
      return Future.value(AppFailureResult(failure));
    }
    return _repository.uploadIdentityDocument(
      verificationId: verificationId,
      capture: capture,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class SubmitDocumentsForOcr {
  const SubmitDocumentsForOcr(this._repository);

  final IdentityDocumentRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _repository.submitDocumentsForOcr(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class SubmitOcrCorrections {
  const SubmitOcrCorrections(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  }) {
    final invalid = corrections.any(
      (correction) =>
          correction.field.trim().isEmpty || correction.value.trim().isEmpty,
    );
    if (invalid) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.validation,
            messageKey: 'identity.errors.dataMismatch',
          ),
        ),
      );
    }
    return _repository.submitExtractedDataReview(
      verificationId: verificationId,
      corrections: corrections,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class StartFaceVerification {
  const StartFaceVerification(this._repository);

  final BiometricVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _repository.createBiometricSession(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class SubmitIdentityVerification {
  const SubmitIdentityVerification(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _repository.submitVerification(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class CreateIdentityResubmission {
  const CreateIdentityResubmission(this._repository);

  final IdentityVerificationRepository _repository;

  Future<AppResult<IdentityVerification>> call({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _repository.createResubmissionAttempt(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }
}

final class ObserveIdentityVerification {
  const ObserveIdentityVerification(this._repository);

  final IdentityVerificationRepository _repository;

  Stream<IdentityVerification> call(String verificationId) {
    return _repository.observeVerificationStatus(verificationId);
  }
}

final class GetExecutionEligibility {
  const GetExecutionEligibility(this._repository);

  final ExecutionEligibilityRepository _repository;

  Future<AppResult<ExecutionEligibility>> call() {
    return _repository.getExecutionEligibility();
  }
}

final class ObserveExecutionEligibility {
  const ObserveExecutionEligibility(this._repository);

  final ExecutionEligibilityRepository _repository;

  Stream<ExecutionEligibility> call() {
    return _repository.observeExecutionEligibility();
  }
}
