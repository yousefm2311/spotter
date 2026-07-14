import 'dart:async';
import 'dart:convert';

import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class IdentityRemoteDataSource {
  const IdentityRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get currentUserId => _client.auth.currentUser!.id;

  Future<IdentityVerification> fetchCurrentVerification() async {
    final row = await _client
        .from('identity_verifications')
        .select(_verificationColumns)
        .eq('user_id', currentUserId)
        .order('attempt_number', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) {
      return IdentityMappers.emptyVerification(currentUserId);
    }
    return IdentityMappers.verificationFromJson(row);
  }

  Future<List<IdentityVerification>> fetchHistory() async {
    final rows = await _client
        .from('identity_verifications')
        .select(_verificationColumns)
        .eq('user_id', currentUserId)
        .order('attempt_number', ascending: false);
    return rows
        .cast<Map<String, dynamic>>()
        .map(IdentityMappers.verificationFromJson)
        .toList();
  }

  Stream<IdentityVerification> observeVerification(String verificationId) {
    return _client
        .from('identity_verifications')
        .stream(primaryKey: ['id'])
        .eq('id', verificationId)
        .map((rows) => rows.isEmpty ? null : rows.first)
        .where((row) => row != null)
        .cast<Map<String, dynamic>>()
        .map(IdentityMappers.verificationFromJson);
  }

  Stream<ExecutionEligibility> observeEligibility() {
    return _client
        .from('execution_eligibility')
        .stream(primaryKey: ['user_id'])
        .eq('user_id', currentUserId)
        .map((rows) => rows.isEmpty ? null : rows.first)
        .where((row) => row != null)
        .cast<Map<String, dynamic>>()
        .map(IdentityMappers.eligibilityFromJson);
  }

  Future<ExecutionEligibility> fetchEligibility() async {
    final row = await _client
        .from('execution_eligibility')
        .select()
        .eq('user_id', currentUserId)
        .maybeSingle();
    if (row == null) {
      return ExecutionEligibility(
        status: 'not_started',
        updatedAt: DateTime.now().toUtc(),
      );
    }
    return IdentityMappers.eligibilityFromJson(row);
  }
}

final class IdentityFunctionDataSource {
  const IdentityFunctionDataSource(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> start({required String idempotencyKey}) {
    return _invoke('identity-start', {'idempotencyKey': idempotencyKey});
  }

  Future<Map<String, dynamic>> recordConsent({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  }) {
    return _invoke('identity-record-consent', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
      'consentVersion': consent.consentVersion,
      'policyVersion': consent.policyVersion,
      'documentProcessing': consent.acceptedDocumentProcessing,
      'ocrProcessing': consent.acceptedOcrProcessing,
      'biometricProcessing': consent.acceptedBiometricProcessing,
      'livenessProcessing': consent.acceptedLivenessProcessing,
      'faceComparison': consent.acceptedFaceComparison,
      'manualReview': consent.acceptedManualReview,
      'retentionPolicy': consent.acceptedRetentionPolicy,
    });
  }

  Future<Map<String, dynamic>> uploadDocument({
    required String verificationId,
    required IdentityDocumentCapture capture,
    required String idempotencyKey,
  }) {
    return _invoke('identity-create-document-upload', {
      'verificationId': verificationId,
      'side': capture.side.jsonValue,
      'mimeType': capture.mimeType,
      'byteSize': capture.byteSize,
      'sha256Hash': capture.sha256Hash,
      'idempotencyKey': idempotencyKey,
      'contentBase64': base64Encode(capture.bytes),
    });
  }

  Future<Map<String, dynamic>> submitDocuments({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _invoke('identity-submit-documents', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
    });
  }

  Future<Map<String, dynamic>> submitReview({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  }) {
    return _invoke('identity-submit-review', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
      'corrections': corrections
          .map(
            (correction) => {
              'field': correction.field,
              'value': correction.value,
            },
          )
          .toList(),
    });
  }

  Future<Map<String, dynamic>> startBiometric({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _invoke('identity-start-biometric-session', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
    });
  }

  Future<Map<String, dynamic>> submit({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _invoke('identity-submit', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
    });
  }

  Future<Map<String, dynamic>> resubmit({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _invoke('identity-resubmit', {
      'verificationId': verificationId,
      'idempotencyKey': idempotencyKey,
    });
  }

  Future<Map<String, dynamic>> cancel({required String verificationId}) {
    return _invoke('identity-cancel', {'verificationId': verificationId});
  }

  Future<Map<String, dynamic>> deleteDraftDocument({
    required String verificationId,
    required IdentityDocumentSide side,
    required String idempotencyKey,
  }) {
    return _invoke('identity-delete-draft-document', {
      'verificationId': verificationId,
      'side': side.jsonValue,
      'idempotencyKey': idempotencyKey,
    });
  }

  Future<Map<String, dynamic>> _invoke(
    String functionName,
    Map<String, dynamic> body,
  ) async {
    final response = await _client.functions.invoke(functionName, body: body);
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return data.cast<String, dynamic>();
    }
    throw const FunctionException(
      status: 502,
      details: 'Invalid identity function response.',
      reasonPhrase: 'Bad Gateway',
    );
  }
}

abstract final class IdentityMappers {
  static IdentityVerification emptyVerification(String userId) {
    final now = DateTime.now().toUtc();
    return IdentityVerification(
      id: '',
      userId: userId,
      attemptNumber: 0,
      status: VerificationStatus.notStarted,
      currentStep: VerificationStep.overview,
      documentType: IdentityDocumentType.egyptianNationalId,
      countryCode: 'EG',
      providerAvailability: VerificationProviderAvailability.unavailable,
      startedAt: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  static IdentityVerification verificationFromJson(Map<String, dynamic> json) {
    return IdentityVerification(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      attemptNumber: json['attempt_number'] as int? ?? 0,
      status: VerificationStatus.fromJson(json['status'] as String?),
      currentStep: VerificationStep.fromJson(json['current_step'] as String?),
      documentType: IdentityDocumentType.fromJson(
        json['document_type'] as String?,
      ),
      countryCode: json['country_code'] as String? ?? 'EG',
      providerAvailability: VerificationProviderAvailability.fromJson(
        json['provider_availability'] as String?,
      ),
      consentVersion: json['consent_version'] as String?,
      consentedAt: _date(json['consented_at']),
      rejectionReason: json['rejection_code'] == null
          ? null
          : VerificationRejectionReason.fromJson(
              json['rejection_code'] as String?,
            ),
      startedAt: _date(json['started_at']) ?? DateTime.now().toUtc(),
      expiresAt: _date(json['expires_at']),
      createdAt: _date(json['created_at']) ?? DateTime.now().toUtc(),
      updatedAt: _date(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  static IdentityDocument documentFromJson(Map<String, dynamic> json) {
    return IdentityDocument(
      id: json['id'] as String? ?? '',
      verificationId: json['verification_id'] as String? ?? '',
      side: IdentityDocumentSide.fromJson(json['side'] as String?),
      storagePath: json['storage_path'] as String? ?? '',
      sha256Hash: json['sha256_hash'] as String? ?? '',
      mimeType: json['mime_type'] as String? ?? '',
      byteSize: json['byte_size'] as int? ?? 0,
      createdAt: _date(json['created_at']) ?? DateTime.now().toUtc(),
      confirmedAt: _date(json['confirmed_at']),
    );
  }

  static ExecutionEligibility eligibilityFromJson(Map<String, dynamic> json) {
    return ExecutionEligibility(
      status: json['status'] as String? ?? 'not_started',
      reason: json['reason'] as String?,
      expiresAt: _date(json['expires_at']),
      updatedAt: _date(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  static DateTime? _date(Object? value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value.toString())?.toUtc();
  }
}

const _verificationColumns = '''
id,user_id,attempt_number,status,current_step,document_type,country_code,
provider_availability,consent_version,consented_at,rejection_code,started_at,
expires_at,created_at,updated_at
''';
