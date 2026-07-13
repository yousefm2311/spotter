import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class VerifyEmailController extends AuthFormController {
  VerifyEmailController(this._useCases, this._gateController);

  final AuthUseCases _useCases;
  final AuthGateController _gateController;
  final lastVerificationEmailSentAt = Rxn<DateTime>();

  AuthUser? get currentUser => _gateController.currentUser.value;
  String? get verificationEmail =>
      currentUser?.email ?? _gateController.pendingVerificationEmail.value;

  bool get canResendVerification {
    final lastSent = lastVerificationEmailSentAt.value;
    if (lastSent == null) {
      return true;
    }
    return DateTime.now().difference(lastSent) >= const Duration(seconds: 60);
  }

  Future<void> resendVerification() async {
    final email = verificationEmail;
    if (email == null || !canResendVerification || isLoading.value) {
      return;
    }
    await submitVoid(() => _useCases.resendVerificationEmail(email));
    lastVerificationEmailSentAt.value = DateTime.now();
    setBanner('success.verificationSent');
  }

  Future<void> checkVerification() async {
    if (isLoading.value) {
      return;
    }
    isLoading.value = true;
    bannerKey.value = null;
    final result = await _useCases.checkVerification();
    isLoading.value = false;
    result.when(
      success: (state) {
        if (state.status == AuthGateStatus.authenticatedVerified) {
          _gateController.applySessionState(state);
          Get.offAllNamed(AppRoutes.authComplete);
        }
      },
      failure: (failure) => bannerKey.value = failure.messageKey,
    );
  }

  Future<void> useAnotherEmail() async {
    await _gateController.signOut();
  }
}
