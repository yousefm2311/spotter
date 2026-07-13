enum VerificationStatus {
  notStarted,
  draft,
  consentRequired,
  documentFrontRequired,
  documentBackRequired,
  documentReviewRequired,
  uploadingDocuments,
  ocrProcessing,
  dataReviewRequired,
  faceCaptureRequired,
  livenessProcessing,
  faceMatchProcessing,
  submitted,
  pendingManualReview,
  verified,
  rejected,
  resubmissionRequired,
  expired,
  cancelled,
  providerUnavailable,
  technicalFailure,
  unknown;

  static VerificationStatus fromJson(String? value) {
    return switch (value) {
      null || 'not_started' => notStarted,
      'draft' => draft,
      'consent_required' => consentRequired,
      'document_front_required' => documentFrontRequired,
      'document_back_required' => documentBackRequired,
      'document_review_required' => documentReviewRequired,
      'uploading_documents' => uploadingDocuments,
      'ocr_processing' => ocrProcessing,
      'data_review_required' => dataReviewRequired,
      'face_capture_required' => faceCaptureRequired,
      'liveness_processing' => livenessProcessing,
      'face_match_processing' => faceMatchProcessing,
      'submitted' => submitted,
      'pending_manual_review' => pendingManualReview,
      'verified' => verified,
      'rejected' => rejected,
      'resubmission_required' => resubmissionRequired,
      'expired' => expired,
      'cancelled' => cancelled,
      'provider_unavailable' => providerUnavailable,
      'technical_failure' => technicalFailure,
      _ => unknown,
    };
  }

  String get jsonValue {
    return switch (this) {
      notStarted => 'not_started',
      draft => 'draft',
      consentRequired => 'consent_required',
      documentFrontRequired => 'document_front_required',
      documentBackRequired => 'document_back_required',
      documentReviewRequired => 'document_review_required',
      uploadingDocuments => 'uploading_documents',
      ocrProcessing => 'ocr_processing',
      dataReviewRequired => 'data_review_required',
      faceCaptureRequired => 'face_capture_required',
      livenessProcessing => 'liveness_processing',
      faceMatchProcessing => 'face_match_processing',
      submitted => 'submitted',
      pendingManualReview => 'pending_manual_review',
      verified => 'verified',
      rejected => 'rejected',
      resubmissionRequired => 'resubmission_required',
      expired => 'expired',
      cancelled => 'cancelled',
      providerUnavailable => 'provider_unavailable',
      technicalFailure => 'technical_failure',
      unknown => 'unknown',
    };
  }

  bool get isFinal =>
      this == verified ||
      this == rejected ||
      this == expired ||
      this == cancelled;
}

enum VerificationStep {
  overview,
  consent,
  documentFront,
  documentBack,
  documentReview,
  ocrProcessing,
  dataReview,
  faceIntro,
  faceCapture,
  liveness,
  submitting,
  status,
  resubmit,
  expired,
  providerUnavailable,
  unknown;

  static VerificationStep fromJson(String? value) {
    return switch (value) {
      null || 'overview' => overview,
      'consent' => consent,
      'document_front' => documentFront,
      'document_back' => documentBack,
      'document_review' => documentReview,
      'ocr_processing' => ocrProcessing,
      'data_review' => dataReview,
      'face_intro' => faceIntro,
      'face_capture' => faceCapture,
      'liveness' => liveness,
      'submitting' => submitting,
      'status' => status,
      'resubmit' => resubmit,
      'expired' => expired,
      'provider_unavailable' => providerUnavailable,
      _ => unknown,
    };
  }

  String get jsonValue {
    return switch (this) {
      overview => 'overview',
      consent => 'consent',
      documentFront => 'document_front',
      documentBack => 'document_back',
      documentReview => 'document_review',
      ocrProcessing => 'ocr_processing',
      dataReview => 'data_review',
      faceIntro => 'face_intro',
      faceCapture => 'face_capture',
      liveness => 'liveness',
      submitting => 'submitting',
      status => 'status',
      resubmit => 'resubmit',
      expired => 'expired',
      providerUnavailable => 'provider_unavailable',
      unknown => 'unknown',
    };
  }
}

enum IdentityDocumentType {
  egyptianNationalId,
  unknown;

  static IdentityDocumentType fromJson(String? value) {
    return switch (value) {
      'egyptian_national_id' => egyptianNationalId,
      _ => unknown,
    };
  }

  String get jsonValue {
    return switch (this) {
      egyptianNationalId => 'egyptian_national_id',
      unknown => 'unknown',
    };
  }
}

enum IdentityDocumentSide {
  front,
  back,
  unknown;

  static IdentityDocumentSide fromJson(String? value) {
    return switch (value) {
      'front' => front,
      'back' => back,
      _ => unknown,
    };
  }

  String get jsonValue {
    return switch (this) {
      front => 'front',
      back => 'back',
      unknown => 'unknown',
    };
  }
}

enum VerificationRejectionReason {
  documentUnreadable,
  documentExpired,
  dataMismatch,
  unsupportedDocument,
  faceMismatch,
  livenessFailed,
  duplicateOrSuspicious,
  manualReviewNeedsNewImages,
  genericFailure,
  unknown;

  static VerificationRejectionReason fromJson(String? value) {
    return switch (value) {
      'document_unreadable' => documentUnreadable,
      'document_expired' => documentExpired,
      'data_mismatch' => dataMismatch,
      'unsupported_document' => unsupportedDocument,
      'face_mismatch' => faceMismatch,
      'liveness_failed' => livenessFailed,
      'duplicate_or_suspicious' => duplicateOrSuspicious,
      'manual_review_needs_new_images' => manualReviewNeedsNewImages,
      'generic_failure' => genericFailure,
      _ => unknown,
    };
  }
}

enum VerificationProviderAvailability {
  configured,
  unavailable,
  testOnly,
  unknown;

  static VerificationProviderAvailability fromJson(String? value) {
    return switch (value) {
      'configured' => configured,
      'unavailable' => unavailable,
      'test_only' => testOnly,
      _ => unknown,
    };
  }
}

enum IdentityFailureCode {
  offline,
  cameraDenied,
  cameraPermanentlyDenied,
  cameraUnavailable,
  captureCancelled,
  imageInvalid,
  imageTooSmall,
  imageTooLarge,
  imageBlurred,
  imageGlare,
  documentUnsupported,
  documentExpired,
  documentMismatch,
  uploadFailed,
  uploadExpired,
  ocrFailed,
  ocrInconclusive,
  dataMismatch,
  biometricUnavailable,
  livenessFailed,
  livenessInconclusive,
  faceMatchFailed,
  providerUnavailable,
  providerRateLimited,
  verificationLocked,
  attemptLimitReached,
  manualReviewRequired,
  sessionExpired,
  unauthorized,
  serverFailure,
  unknown,
}

final class IdentityVerification {
  const IdentityVerification({
    required this.id,
    required this.userId,
    required this.attemptNumber,
    required this.status,
    required this.currentStep,
    required this.documentType,
    required this.countryCode,
    required this.providerAvailability,
    required this.startedAt,
    required this.createdAt,
    required this.updatedAt,
    this.consentVersion,
    this.consentedAt,
    this.rejectionReason,
    this.expiresAt,
  });

  final String id;
  final String userId;
  final int attemptNumber;
  final VerificationStatus status;
  final VerificationStep currentStep;
  final IdentityDocumentType documentType;
  final String countryCode;
  final VerificationProviderAvailability providerAvailability;
  final String? consentVersion;
  final DateTime? consentedAt;
  final VerificationRejectionReason? rejectionReason;
  final DateTime startedAt;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get canStart =>
      status == VerificationStatus.notStarted ||
      status == VerificationStatus.rejected ||
      status == VerificationStatus.expired ||
      status == VerificationStatus.resubmissionRequired;

  bool get providerConfigured =>
      providerAvailability == VerificationProviderAvailability.configured;
}

final class IdentityDocument {
  const IdentityDocument({
    required this.id,
    required this.verificationId,
    required this.side,
    required this.storagePath,
    required this.sha256Hash,
    required this.mimeType,
    required this.byteSize,
    required this.createdAt,
    this.confirmedAt,
  });

  final String id;
  final String verificationId;
  final IdentityDocumentSide side;
  final String storagePath;
  final String sha256Hash;
  final String mimeType;
  final int byteSize;
  final DateTime createdAt;
  final DateTime? confirmedAt;
}

final class IdentityDocumentCapture {
  const IdentityDocumentCapture({
    required this.side,
    required this.bytes,
    required this.mimeType,
    required this.sha256Hash,
  });

  final IdentityDocumentSide side;
  final List<int> bytes;
  final String mimeType;
  final String sha256Hash;

  int get byteSize => bytes.length;
}

final class IdentityExtractedData {
  const IdentityExtractedData({
    this.fullName,
    this.nationalIdMasked,
    this.dateOfBirth,
    this.address,
    this.documentExpiresAt,
  });

  final String? fullName;
  final String? nationalIdMasked;
  final DateTime? dateOfBirth;
  final String? address;
  final DateTime? documentExpiresAt;
}

final class IdentityDataCorrection {
  const IdentityDataCorrection({required this.field, required this.value});

  final String field;
  final String value;
}

final class VerificationConsent {
  const VerificationConsent({
    required this.consentVersion,
    required this.policyVersion,
    required this.acceptedDocumentProcessing,
    required this.acceptedOcrProcessing,
    required this.acceptedBiometricProcessing,
    required this.acceptedLivenessProcessing,
    required this.acceptedFaceComparison,
    required this.acceptedManualReview,
    required this.acceptedRetentionPolicy,
  });

  final String consentVersion;
  final String policyVersion;
  final bool acceptedDocumentProcessing;
  final bool acceptedOcrProcessing;
  final bool acceptedBiometricProcessing;
  final bool acceptedLivenessProcessing;
  final bool acceptedFaceComparison;
  final bool acceptedManualReview;
  final bool acceptedRetentionPolicy;

  bool get isComplete =>
      acceptedDocumentProcessing &&
      acceptedOcrProcessing &&
      acceptedBiometricProcessing &&
      acceptedLivenessProcessing &&
      acceptedFaceComparison &&
      acceptedManualReview &&
      acceptedRetentionPolicy;
}

final class ExecutionEligibility {
  const ExecutionEligibility({
    required this.status,
    required this.updatedAt,
    this.reason,
    this.expiresAt,
  });

  final String status;
  final String? reason;
  final DateTime? expiresAt;
  final DateTime updatedAt;
}
