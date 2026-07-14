import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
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
        state.value = IdentityViewState.ready;
      },
      failure: (_) => state.value = IdentityViewState.error,
    );
    return resolved;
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
            idempotencyKey: await _key('resubmit'),
          )
        : await _start(idempotencyKey: await _key('start'));
    applyResult(result, attempt: attempt, onSuccess: _goToStep);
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
        idempotencyKey: await _key('consent'),
      ),
      attempt: attempt,
      onSuccess: (_) => Get.offNamed(AppRoutes.identityDocument),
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
      idempotencyKey: await _key('document-${side.jsonValue}'),
    );
    bytes.fillRange(0, bytes.length, 0);
    if (!isCurrent(attempt)) {
      return;
    }
    result.when(
      success: (_) {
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
        idempotencyKey: await _key('submit-documents'),
      ),
      attempt: attempt,
      onSuccess: (_) => Get.offNamed(AppRoutes.identityOcrProcessing),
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
        idempotencyKey: await _key('face'),
      ),
      attempt: attempt,
      onSuccess: (_) => Get.offNamed(AppRoutes.identityStatus),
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
        idempotencyKey: await _key('submit'),
      ),
      attempt: attempt,
      onSuccess: (_) => Get.offNamed(AppRoutes.identityStatus),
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

Future<String> _key(String scope) async {
  final currentUser = Get.isRegistered<IdentityAccessController>()
      ? Get.find<IdentityAccessController>().verification.value?.userId
      : null;
  final storageKey = 'identity.operation.${currentUser ?? 'anonymous'}.$scope';
  if (Get.isRegistered<SecureKeyValueStorage>()) {
    final storage = Get.find<SecureKeyValueStorage>();
    final existing = await storage.read(storageKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = _newKey(scope);
    await storage.write(storageKey, generated);
    return generated;
  }
  return _newKey(scope);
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
