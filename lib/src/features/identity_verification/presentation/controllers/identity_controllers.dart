import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';

enum IdentityViewState { loading, ready, submitting, error }

final class IdentityAccessController extends GetxController {
  IdentityAccessController({required GetCurrentIdentityVerification getCurrent})
    : _getCurrent = getCurrent;

  final GetCurrentIdentityVerification _getCurrent;
  final verification = Rxn<IdentityVerification>();
  final state = IdentityViewState.loading.obs;
  final resolvedRoute = RxnString();
  String? _resolvedUserId;
  int _generation = 0;

  Future<IdentityVerification?> refreshAccess() async {
    final attempt = ++_generation;
    state.value = IdentityViewState.loading;
    IdentityVerification? resolved;
    final result = await _getCurrent();
    if (attempt != _generation) {
      return null;
    }
    result.when(
      success: (value) {
        verification.value = value;
        resolved = value;
        resolvedRoute.value = routeFor(value);
        _resolvedUserId = _currentUserId ?? value.userId;
        state.value = IdentityViewState.ready;
      },
      failure: (_) {
        resolvedRoute.value = null;
        state.value = IdentityViewState.error;
      },
    );
    return resolved;
  }

  Future<String?> resolveRequestedRoute(String requestedRoute) async {
    final userId = _currentUserId;
    if (_resolvedUserId != null &&
        userId != null &&
        _resolvedUserId != userId) {
      clear();
    }
    final value = await refreshAccess();
    if (userId != _currentUserId) {
      clear();
      return null;
    }
    if (state.value == IdentityViewState.error) {
      return null;
    }
    final allowed = routeFor(value);
    resolvedRoute.value = allowed;
    _resolvedUserId = userId ?? value?.userId;
    return requestedRoute == allowed ? requestedRoute : allowed;
  }

  bool isResolvedFor(String route) {
    final userId = _currentUserId;
    if (_resolvedUserId != null &&
        userId != null &&
        _resolvedUserId != userId) {
      clear();
      return false;
    }
    return resolvedRoute.value == route;
  }

  void clear() {
    _generation++;
    verification.value = null;
    resolvedRoute.value = null;
    _resolvedUserId = null;
    state.value = IdentityViewState.loading;
  }

  String routeFor(IdentityVerification? value) {
    if (value == null || value.status == VerificationStatus.notStarted) {
      return AppRoutes.identity;
    }
    return routeForStep(
      const IdentityStateMachine().stepForStatus(value.status),
    );
  }

  bool allows(String route, IdentityVerification? value) {
    if (route == AppRoutes.identity) {
      return true;
    }
    return route == routeFor(value);
  }

  String? get _currentUserId => Get.isRegistered<AuthGateController>()
      ? Get.find<AuthGateController>().currentUser.value?.id
      : null;
}

final class IdentityAccessGateController extends GetxController {
  IdentityAccessGateController({required IdentityAccessController access})
    : _access = access;

  final IdentityAccessController _access;
  final state = IdentityViewState.loading.obs;
  final errorKey = RxnString();
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    resolve(_requestedRoute);
  }

  Future<void> resolve(String requestedRoute) async {
    final attempt = ++_generation;
    state.value = IdentityViewState.loading;
    errorKey.value = null;
    final target = await _access.resolveRequestedRoute(requestedRoute);
    if (attempt != _generation || isClosed) {
      return;
    }
    if (target == null) {
      state.value = IdentityViewState.error;
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    if (Get.currentRoute != target) {
      Get.offNamed(target);
    }
  }

  String get _requestedRoute {
    final argument = Get.arguments;
    final parameter = Get.parameters['requested'];
    return parameter != null && parameter.startsWith('/identity')
        ? parameter
        : argument is String && argument.startsWith('/identity')
        ? argument
        : AppRoutes.identity;
  }
}

mixin IdentityControllerState on GetxController {
  final state = IdentityViewState.loading.obs;
  final errorKey = RxnString();
  final verification = Rxn<IdentityVerification>();
  int _generation = 0;

  int nextAttempt() => ++_generation;

  bool isCurrent(int attempt) => !_disposed && attempt == _generation;

  bool _disposed = false;

  @override
  void onClose() {
    _disposed = true;
    _generation++;
    super.onClose();
  }

  void applyResult(
    AppResult<IdentityVerification> result, {
    required int attempt,
    void Function(IdentityVerification value)? onSuccess,
  }) {
    if (!isCurrent(attempt)) {
      return;
    }
    result.when(
      success: (value) {
        verification.value = value;
        if (Get.isRegistered<IdentityAccessController>()) {
          Get.find<IdentityAccessController>().verification.value = value;
        }
        state.value = IdentityViewState.ready;
        errorKey.value = null;
        onSuccess?.call(value);
      },
      failure: (failure) {
        state.value = IdentityViewState.error;
        errorKey.value = failure.messageKey;
      },
    );
  }
}

final class IdentityOverviewController extends GetxController
    with IdentityControllerState {
  IdentityOverviewController({
    required GetCurrentIdentityVerification getCurrent,
    required StartIdentityVerification start,
    required CreateIdentityResubmission resubmit,
  }) : _getCurrent = getCurrent,
       _start = start,
       _resubmit = resubmit;

  final GetCurrentIdentityVerification _getCurrent;
  final StartIdentityVerification _start;
  final CreateIdentityResubmission _resubmit;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final attempt = nextAttempt();
    state.value = IdentityViewState.loading;
    applyResult(await _getCurrent(), attempt: attempt);
  }

  Future<void> startOrContinue() async {
    if (state.value == IdentityViewState.submitting) {
      return;
    }
    final current = verification.value;
    if (current != null &&
        current.status != VerificationStatus.notStarted &&
        current.status != VerificationStatus.rejected &&
        current.status != VerificationStatus.expired &&
        current.status != VerificationStatus.resubmissionRequired) {
      _goToStep(current);
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    final result = current?.status == VerificationStatus.resubmissionRequired
        ? await _resubmit(
            verificationId: current!.id,
            idempotencyKey: await _operationKey(
              'resubmit',
              verificationId: current.id,
            ),
          )
        : await _start(idempotencyKey: await _operationKey('start'));
    applyResult(
      result,
      attempt: attempt,
      onSuccess: (value) async {
        await _clearOperationKey(
          current?.status == VerificationStatus.resubmissionRequired
              ? 'resubmit'
              : 'start',
          verificationId: current?.id,
        );
        _goToStep(value);
      },
    );
  }

  void _goToStep(IdentityVerification value) {
    final step = const IdentityStateMachine().stepForStatus(value.status);
    Get.offNamed(routeForStep(step));
  }
}

final class IdentityConsentController extends GetxController
    with IdentityControllerState {
  IdentityConsentController({
    required GetCurrentIdentityVerification getCurrent,
    required RecordIdentityConsent recordConsent,
  }) : _getCurrent = getCurrent,
       _recordConsent = recordConsent;

  static const consentVersion = 'disabled-until-approved-provider-policy';
  static const policyVersion = 'disabled-until-approved-provider-policy';

  final GetCurrentIdentityVerification _getCurrent;
  final RecordIdentityConsent _recordConsent;
  final document = false.obs;
  final ocr = false.obs;
  final biometric = false.obs;
  final liveness = false.obs;
  final face = false.obs;
  final manual = false.obs;
  final retention = false.obs;

  bool get allAccepted =>
      document.value &&
      ocr.value &&
      biometric.value &&
      liveness.value &&
      face.value &&
      manual.value &&
      retention.value;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final attempt = nextAttempt();
    state.value = IdentityViewState.loading;
    applyResult(await _getCurrent(), attempt: attempt);
  }

  Future<void> submit() async {
    if (!allAccepted || state.value == IdentityViewState.submitting) {
      errorKey.value = 'identity.errors.consentRequired';
      return;
    }
    final current = verification.value;
    if (current == null || current.id.isEmpty) {
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    applyResult(
      await _recordConsent(
        verificationId: current.id,
        consent: const VerificationConsent(
          consentVersion: consentVersion,
          policyVersion: policyVersion,
          acceptedDocumentProcessing: true,
          acceptedOcrProcessing: true,
          acceptedBiometricProcessing: true,
          acceptedLivenessProcessing: true,
          acceptedFaceComparison: true,
          acceptedManualReview: true,
          acceptedRetentionPolicy: true,
        ),
        idempotencyKey: await _operationKey(
          'consent',
          verificationId: current.id,
        ),
      ),
      attempt: attempt,
      onSuccess: (_) async {
        await _clearOperationKey('consent', verificationId: current.id);
        Get.offNamed(AppRoutes.identityDocument);
      },
    );
  }
}

final class DocumentCaptureController extends GetxController
    with IdentityControllerState {
  DocumentCaptureController({
    required GetCurrentIdentityVerification getCurrent,
    required UploadIdentityDocument uploadDocument,
    required SubmitDocumentsForOcr submitDocuments,
    required ImagePicker imagePicker,
  }) : _getCurrent = getCurrent,
       _uploadDocument = uploadDocument,
       _submitDocuments = submitDocuments,
       _imagePicker = imagePicker;

  final GetCurrentIdentityVerification _getCurrent;
  final UploadIdentityDocument _uploadDocument;
  final SubmitDocumentsForOcr _submitDocuments;
  final ImagePicker _imagePicker;
  final frontHash = RxnString();
  final backHash = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final attempt = nextAttempt();
    state.value = IdentityViewState.loading;
    applyResult(await _getCurrent(), attempt: attempt);
  }

  Future<void> capture(IdentityDocumentSide side) async {
    if (state.value == IdentityViewState.submitting) {
      return;
    }
    final current = verification.value;
    if (current == null || current.id.isEmpty) {
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    final picked = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 92,
    );
    if (picked == null) {
      errorKey.value = 'identity.errors.captureCancelled';
      return;
    }
    final bytes = await picked.readAsBytes();
    final hash = sha256.convert(bytes).toString();
    if (side == IdentityDocumentSide.back && hash == frontHash.value) {
      errorKey.value = 'identity.errors.documentMismatch';
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    final result = await _uploadDocument(
      verificationId: current.id,
      capture: IdentityDocumentCapture(
        side: side,
        bytes: bytes,
        mimeType: _mimeTypeForPath(picked.path),
        sha256Hash: hash,
      ),
      idempotencyKey: await _operationKey(
        'document',
        verificationId: current.id,
        side: side.jsonValue,
        instanceId: hash,
      ),
    );
    bytes.fillRange(0, bytes.length, 0);
    if (!isCurrent(attempt)) {
      return;
    }
    result.when(
      success: (_) {
        unawaited(
          _clearOperationKey(
            'document',
            verificationId: current.id,
            side: side.jsonValue,
            instanceId: hash,
          ),
        );
        if (side == IdentityDocumentSide.front) {
          frontHash.value = hash;
          Get.offNamed(AppRoutes.identityDocumentBack);
        } else {
          backHash.value = hash;
          Get.offNamed(AppRoutes.identityDocumentReview);
        }
        state.value = IdentityViewState.ready;
      },
      failure: (failure) {
        state.value = IdentityViewState.error;
        errorKey.value = failure.messageKey;
      },
    );
  }

  Future<void> submitForOcr() async {
    final current = verification.value;
    if (current == null || current.id.isEmpty) {
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    applyResult(
      await _submitDocuments(
        verificationId: current.id,
        idempotencyKey: await _operationKey(
          'submit-documents',
          verificationId: current.id,
        ),
      ),
      attempt: attempt,
      onSuccess: (_) async {
        await _clearOperationKey(
          'submit-documents',
          verificationId: current.id,
        );
        Get.offNamed(AppRoutes.identityOcrProcessing);
      },
    );
  }
}

final class FaceVerificationController extends GetxController
    with IdentityControllerState {
  FaceVerificationController({
    required GetCurrentIdentityVerification getCurrent,
    required StartFaceVerification startFace,
    required SubmitIdentityVerification submit,
  }) : _getCurrent = getCurrent,
       _startFace = startFace,
       _submit = submit;

  final GetCurrentIdentityVerification _getCurrent;
  final StartFaceVerification _startFace;
  final SubmitIdentityVerification _submit;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final attempt = nextAttempt();
    state.value = IdentityViewState.loading;
    applyResult(await _getCurrent(), attempt: attempt);
  }

  Future<void> start() async {
    final current = verification.value;
    if (current == null || current.id.isEmpty) {
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    applyResult(
      await _startFace(
        verificationId: current.id,
        idempotencyKey: await _operationKey('face', verificationId: current.id),
      ),
      attempt: attempt,
      onSuccess: (_) async {
        await _clearOperationKey('face', verificationId: current.id);
        Get.offNamed(AppRoutes.identityStatus);
      },
    );
  }

  Future<void> submit() async {
    final current = verification.value;
    if (current == null || current.id.isEmpty) {
      errorKey.value = 'identity.errors.serverFailure';
      return;
    }
    final attempt = nextAttempt();
    state.value = IdentityViewState.submitting;
    applyResult(
      await _submit(
        verificationId: current.id,
        idempotencyKey: await _operationKey(
          'submit',
          verificationId: current.id,
        ),
      ),
      attempt: attempt,
      onSuccess: (_) async {
        await _clearOperationKey('submit', verificationId: current.id);
        Get.offNamed(AppRoutes.identityStatus);
      },
    );
  }
}

final class IdentityStatusController extends GetxController
    with IdentityControllerState {
  IdentityStatusController({
    required GetCurrentIdentityVerification getCurrent,
    required ObserveIdentityVerification observe,
  }) : _getCurrent = getCurrent,
       _observe = observe;

  final GetCurrentIdentityVerification _getCurrent;
  final ObserveIdentityVerification _observe;
  StreamSubscription<IdentityVerification>? _subscription;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final attempt = nextAttempt();
    state.value = IdentityViewState.loading;
    final result = await _getCurrent();
    applyResult(result, attempt: attempt, onSuccess: _subscribe);
  }

  void _subscribe(IdentityVerification value) {
    unawaited(_subscription?.cancel());
    if (value.id.isEmpty) {
      return;
    }
    _subscription = _observe(value.id).listen((next) {
      verification.value = next;
      if (Get.isRegistered<IdentityAccessController>()) {
        Get.find<IdentityAccessController>().verification.value = next;
      }
      final target = routeForStep(
        const IdentityStateMachine().stepForStatus(next.status),
      );
      if (Get.currentRoute.startsWith('/identity') &&
          Get.currentRoute != target) {
        Get.offNamed(target);
      }
    }, onError: (_) => errorKey.value = 'identity.errors.serverFailure');
  }

  @override
  void onClose() {
    unawaited(_subscription?.cancel());
    super.onClose();
  }
}

String routeForStep(VerificationStep step) {
  return switch (step) {
    VerificationStep.consent => AppRoutes.identityConsent,
    VerificationStep.documentFront => AppRoutes.identityDocumentFront,
    VerificationStep.documentBack => AppRoutes.identityDocumentBack,
    VerificationStep.documentReview => AppRoutes.identityDocumentReview,
    VerificationStep.ocrProcessing => AppRoutes.identityOcrProcessing,
    VerificationStep.dataReview => AppRoutes.identityDataReview,
    VerificationStep.faceIntro => AppRoutes.identityFaceIntro,
    VerificationStep.faceCapture => AppRoutes.identityFaceCapture,
    VerificationStep.liveness => AppRoutes.identityLiveness,
    VerificationStep.resubmit => AppRoutes.identityResubmit,
    VerificationStep.expired => AppRoutes.identityExpired,
    VerificationStep.providerUnavailable => AppRoutes.identityStatus,
    VerificationStep.overview ||
    VerificationStep.submitting ||
    VerificationStep.status ||
    VerificationStep.unknown => AppRoutes.identityStatus,
  };
}

Future<String> _operationKey(
  String operation, {
  String? verificationId,
  String? side,
  String? instanceId,
}) async {
  final currentUser = Get.isRegistered<IdentityAccessController>()
      ? Get.find<IdentityAccessController>().verification.value?.userId
      : null;
  final storageKey = _operationStorageKey(
    operation,
    userId: currentUser,
    verificationId: verificationId,
    side: side,
    instanceId: instanceId,
  );
  if (Get.isRegistered<SecureKeyValueStorage>()) {
    final storage = Get.find<SecureKeyValueStorage>();
    final existing = await storage.read(storageKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = _newKey(storageKey);
    await storage.write(storageKey, generated);
    return generated;
  }
  return _newKey(storageKey);
}

Future<void> _clearOperationKey(
  String operation, {
  String? verificationId,
  String? side,
  String? instanceId,
}) async {
  if (!Get.isRegistered<SecureKeyValueStorage>()) {
    return;
  }
  final currentUser = Get.isRegistered<IdentityAccessController>()
      ? Get.find<IdentityAccessController>().verification.value?.userId
      : null;
  await Get.find<SecureKeyValueStorage>().delete(
    _operationStorageKey(
      operation,
      userId: currentUser,
      verificationId: verificationId,
      side: side,
      instanceId: instanceId,
    ),
  );
}

String _operationStorageKey(
  String operation, {
  required String? userId,
  String? verificationId,
  String? side,
  String? instanceId,
}) {
  return [
    'identity.operation',
    userId ?? 'anonymous',
    verificationId ?? 'no-verification',
    operation,
    side ?? 'none',
    instanceId ?? 'current',
  ].join('.');
}

String _newKey(String scope) {
  final source = '$scope-${DateTime.now().microsecondsSinceEpoch}';
  return base64UrlEncode(sha256.convert(utf8.encode(source)).bytes);
}

String _mimeTypeForPath(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.png')) {
    return 'image/png';
  }
  if (lower.endsWith('.webp')) {
    return 'image/webp';
  }
  return 'image/jpeg';
}
