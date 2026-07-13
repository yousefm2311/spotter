import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';

final class IdentityStateMachine {
  const IdentityStateMachine();

  static const allowedTransitions =
      <VerificationStatus, Set<VerificationStatus>>{
        VerificationStatus.notStarted: {
          VerificationStatus.consentRequired,
          VerificationStatus.providerUnavailable,
        },
        VerificationStatus.consentRequired: {
          VerificationStatus.documentFrontRequired,
          VerificationStatus.cancelled,
        },
        VerificationStatus.documentFrontRequired: {
          VerificationStatus.documentBackRequired,
          VerificationStatus.cancelled,
        },
        VerificationStatus.documentBackRequired: {
          VerificationStatus.documentReviewRequired,
          VerificationStatus.cancelled,
        },
        VerificationStatus.documentReviewRequired: {
          VerificationStatus.uploadingDocuments,
          VerificationStatus.documentFrontRequired,
          VerificationStatus.documentBackRequired,
          VerificationStatus.cancelled,
        },
        VerificationStatus.uploadingDocuments: {
          VerificationStatus.ocrProcessing,
          VerificationStatus.technicalFailure,
        },
        VerificationStatus.ocrProcessing: {
          VerificationStatus.dataReviewRequired,
          VerificationStatus.providerUnavailable,
          VerificationStatus.pendingManualReview,
          VerificationStatus.technicalFailure,
        },
        VerificationStatus.dataReviewRequired: {
          VerificationStatus.faceCaptureRequired,
          VerificationStatus.pendingManualReview,
        },
        VerificationStatus.faceCaptureRequired: {
          VerificationStatus.livenessProcessing,
          VerificationStatus.cancelled,
        },
        VerificationStatus.livenessProcessing: {
          VerificationStatus.faceMatchProcessing,
          VerificationStatus.providerUnavailable,
          VerificationStatus.pendingManualReview,
          VerificationStatus.resubmissionRequired,
          VerificationStatus.technicalFailure,
        },
        VerificationStatus.faceMatchProcessing: {
          VerificationStatus.submitted,
          VerificationStatus.pendingManualReview,
          VerificationStatus.resubmissionRequired,
          VerificationStatus.technicalFailure,
        },
        VerificationStatus.submitted: {
          VerificationStatus.pendingManualReview,
          VerificationStatus.verified,
          VerificationStatus.rejected,
        },
        VerificationStatus.pendingManualReview: {
          VerificationStatus.verified,
          VerificationStatus.rejected,
          VerificationStatus.resubmissionRequired,
        },
        VerificationStatus.rejected: {VerificationStatus.resubmissionRequired},
        VerificationStatus.resubmissionRequired: {
          VerificationStatus.consentRequired,
          VerificationStatus.providerUnavailable,
        },
        VerificationStatus.expired: {
          VerificationStatus.consentRequired,
          VerificationStatus.providerUnavailable,
        },
      };

  bool canTransition(VerificationStatus from, VerificationStatus to) {
    if (from == to) {
      return true;
    }
    if (from.isFinal &&
        from != VerificationStatus.rejected &&
        from != VerificationStatus.expired) {
      return false;
    }
    return allowedTransitions[from]?.contains(to) ?? false;
  }

  VerificationStep stepForStatus(VerificationStatus status) {
    return switch (status) {
      VerificationStatus.notStarted => VerificationStep.overview,
      VerificationStatus.draft ||
      VerificationStatus.consentRequired => VerificationStep.consent,
      VerificationStatus.documentFrontRequired =>
        VerificationStep.documentFront,
      VerificationStatus.documentBackRequired => VerificationStep.documentBack,
      VerificationStatus.documentReviewRequired =>
        VerificationStep.documentReview,
      VerificationStatus.uploadingDocuments ||
      VerificationStatus.ocrProcessing => VerificationStep.ocrProcessing,
      VerificationStatus.dataReviewRequired => VerificationStep.dataReview,
      VerificationStatus.faceCaptureRequired => VerificationStep.faceIntro,
      VerificationStatus.livenessProcessing ||
      VerificationStatus.faceMatchProcessing => VerificationStep.liveness,
      VerificationStatus.submitted ||
      VerificationStatus.pendingManualReview ||
      VerificationStatus.verified => VerificationStep.status,
      VerificationStatus.rejected ||
      VerificationStatus.resubmissionRequired => VerificationStep.resubmit,
      VerificationStatus.expired => VerificationStep.expired,
      VerificationStatus.providerUnavailable =>
        VerificationStep.providerUnavailable,
      VerificationStatus.cancelled ||
      VerificationStatus.technicalFailure ||
      VerificationStatus.unknown => VerificationStep.status,
    };
  }
}

final class SupportedDocumentRegistry {
  const SupportedDocumentRegistry();

  List<IdentityDocumentType> get supportedTypes => const [
    IdentityDocumentType.egyptianNationalId,
  ];

  bool isSupported(IdentityDocumentType type, String countryCode) {
    return type == IdentityDocumentType.egyptianNationalId &&
        countryCode.toUpperCase() == 'EG';
  }

  bool requiresBack(IdentityDocumentType type) {
    return type == IdentityDocumentType.egyptianNationalId;
  }
}

final class IdentityCapturePolicy {
  const IdentityCapturePolicy();

  static const maxBytes = 6 * 1024 * 1024;
  static const minBytes = 10 * 1024;
  static const allowedMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  IdentityFailureCode? validate(IdentityDocumentCapture capture) {
    if (!allowedMimeTypes.contains(capture.mimeType)) {
      return IdentityFailureCode.imageInvalid;
    }
    if (capture.byteSize < minBytes) {
      return IdentityFailureCode.imageTooSmall;
    }
    if (capture.byteSize > maxBytes) {
      return IdentityFailureCode.imageTooLarge;
    }
    if (capture.sha256Hash.trim().length != 64) {
      return IdentityFailureCode.imageInvalid;
    }
    return null;
  }
}
