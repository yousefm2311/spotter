import 'dart:async';

import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/identity_verification/data/identity_data_sources.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/repositories/identity_repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class IdentityVerificationRepositoryImpl
    implements IdentityVerificationRepository {
  const IdentityVerificationRepositoryImpl({
    required IdentityRemoteDataSource remote,
    required IdentityFunctionDataSource functions,
    required NetworkInfo networkInfo,
  }) : _remote = remote,
       _functions = functions,
       _networkInfo = networkInfo;

  final IdentityRemoteDataSource _remote;
  final IdentityFunctionDataSource _functions;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<IdentityVerification>> getCurrentVerification() {
    return _guard(_remote.fetchCurrentVerification, requiresNetwork: false);
  }

  @override
  Future<AppResult<IdentityVerification>> resumeVerification() {
    return getCurrentVerification();
  }

  @override
  Future<AppResult<IdentityVerification>> startVerification({
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.start(idempotencyKey: idempotencyKey);
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> recordConsent({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.recordConsent(
        verificationId: verificationId,
        consent: consent,
        idempotencyKey: idempotencyKey,
      );
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> submitExtractedDataReview({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.submitReview(
        verificationId: verificationId,
        corrections: corrections,
        idempotencyKey: idempotencyKey,
      );
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> submitVerification({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.submit(
        verificationId: verificationId,
        idempotencyKey: idempotencyKey,
      );
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> cancelDraftVerification({
    required String verificationId,
  }) {
    return _guard(() async {
      final response = await _functions.cancel(verificationId: verificationId);
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> createResubmissionAttempt({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.resubmit(
        verificationId: verificationId,
        idempotencyKey: idempotencyKey,
      );
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<List<IdentityVerification>>> getVerificationHistory() {
    return _guard(_remote.fetchHistory, requiresNetwork: false);
  }

  @override
  Stream<IdentityVerification> observeVerificationStatus(
    String verificationId,
  ) {
    return _remote.observeVerification(verificationId);
  }

  Future<AppResult<T>> _guard<T>(
    Future<T> Function() action, {
    bool requiresNetwork = true,
  }) async {
    try {
      if (requiresNetwork && !await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } on FunctionException catch (error) {
      return AppFailureResult(
        _failureFor(error, 'identity.errors.serverFailure'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.serverFailure',
        ),
      );
    }
  }
}

final class IdentityDocumentRepositoryImpl
    implements IdentityDocumentRepository {
  const IdentityDocumentRepositoryImpl({
    required IdentityFunctionDataSource functions,
    required NetworkInfo networkInfo,
  }) : _functions = functions,
       _networkInfo = networkInfo;

  final IdentityFunctionDataSource _functions;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<IdentityDocument>> uploadIdentityDocument({
    required String verificationId,
    required IdentityDocumentCapture capture,
    required String idempotencyKey,
  }) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      final response = await _functions.uploadDocument(
        verificationId: verificationId,
        capture: capture,
        idempotencyKey: idempotencyKey,
      );
      return AppSuccess(
        IdentityMappers.documentFromJson(
          response['document'] as Map<String, dynamic>,
        ),
      );
    } on FunctionException catch (error) {
      return AppFailureResult(
        _failureFor(error, 'identity.errors.uploadFailed'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.uploadFailed',
        ),
      );
    }
  }

  @override
  Future<AppResult<IdentityVerification>> submitDocumentsForOcr({
    required String verificationId,
    required String idempotencyKey,
  }) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      final response = await _functions.submitDocuments(
        verificationId: verificationId,
        idempotencyKey: idempotencyKey,
      );
      return AppSuccess(
        IdentityMappers.verificationFromJson(
          response['verification'] as Map<String, dynamic>,
        ),
      );
    } on FunctionException catch (error) {
      return AppFailureResult(_failureFor(error, 'identity.errors.ocrFailed'));
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.ocrFailed',
        ),
      );
    }
  }

  @override
  Future<AppResult<void>> deleteDraftDocument({
    required String verificationId,
    required IdentityDocumentSide side,
  }) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      await _functions.deleteDraftDocument(
        verificationId: verificationId,
        side: side,
        idempotencyKey:
            'delete-${verificationId.hashCode}-${side.jsonValue.hashCode}',
      );
      return const AppSuccess(null);
    } on FunctionException catch (error) {
      return AppFailureResult(
        _failureFor(error, 'identity.errors.storageFailure'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.storageFailure',
        ),
      );
    }
  }
}

final class BiometricVerificationRepositoryImpl
    implements BiometricVerificationRepository {
  const BiometricVerificationRepositoryImpl({
    required IdentityFunctionDataSource functions,
    required NetworkInfo networkInfo,
  }) : _functions = functions,
       _networkInfo = networkInfo;

  final IdentityFunctionDataSource _functions;
  final NetworkInfo _networkInfo;

  @override
  Future<AppResult<IdentityVerification>> createBiometricSession({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return _guard(() async {
      final response = await _functions.startBiometric(
        verificationId: verificationId,
        idempotencyKey: idempotencyKey,
      );
      return IdentityMappers.verificationFromJson(
        response['verification'] as Map<String, dynamic>,
      );
    });
  }

  @override
  Future<AppResult<IdentityVerification>> startLiveness({
    required String verificationId,
    required String idempotencyKey,
  }) {
    return createBiometricSession(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<AppResult<IdentityVerification>> submitBiometricResultReference({
    required String verificationId,
    required String providerReference,
    required String idempotencyKey,
  }) {
    return createBiometricSession(
      verificationId: verificationId,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<AppResult<IdentityVerification>> _guard(
    Future<IdentityVerification> Function() action,
  ) async {
    try {
      if (!await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } on FunctionException catch (error) {
      return AppFailureResult(
        _failureFor(error, 'identity.errors.biometricUnavailable'),
      );
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.biometricUnavailable',
        ),
      );
    }
  }
}

AppFailure _failureFor(FunctionException error, String fallbackKey) {
  final details = error.details?.toString() ?? '';
  final key = switch (details) {
    final value when value.contains('provider_unavailable') =>
      'identity.errors.providerUnavailable',
    final value when value.contains('unauthorized') =>
      'identity.errors.unauthorized',
    final value when value.contains('invalid_transition') =>
      'identity.errors.invalidState',
    final value
        when value.contains('byte_size_mismatch') ||
            value.contains('body_too_large') =>
      'identity.errors.uploadTooLarge',
    final value when value.contains('invalid_mime') =>
      'identity.errors.invalidMime',
    final value when value.contains('hash_mismatch') =>
      'identity.errors.hashMismatch',
    final value when value.contains('duplicate') =>
      'identity.errors.duplicateDocument',
    final value when value.contains('rate_limited') =>
      'identity.errors.rateLimited',
    _ => fallbackKey,
  };
  final kind = key == 'identity.errors.providerUnavailable'
      ? FailureKind.validation
      : FailureKind.server;
  return AppFailure(kind: kind, messageKey: key);
}

final class ExecutionEligibilityRepositoryImpl
    implements ExecutionEligibilityRepository {
  const ExecutionEligibilityRepositoryImpl(this._remote);

  final IdentityRemoteDataSource _remote;

  @override
  Future<AppResult<ExecutionEligibility>> getExecutionEligibility() async {
    try {
      return AppSuccess(await _remote.fetchEligibility());
    } catch (_) {
      return const AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'identity.errors.serverFailure',
        ),
      );
    }
  }

  @override
  Stream<ExecutionEligibility> observeExecutionEligibility() {
    return _remote.observeEligibility();
  }
}
