import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class SignUpController extends AuthFormController {
  SignUpController(this._useCases);

  final AuthUseCases _useCases;
  final acceptedTerms = false.obs;

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final validationKey =
        AuthValidators.fullName(fullName) ??
        AuthValidators.email(email) ??
        AuthValidators.password(password) ??
        AuthValidators.confirmPassword(confirmPassword, password) ??
        AuthValidators.acceptedTerms(acceptedTerms.value);
    if (validationKey != null) {
      setBanner(validationKey);
      return;
    }
    if (isLoading.value) {
      return;
    }
    isLoading.value = true;
    bannerKey.value = null;
    final result = await _useCases.signUp(
      SignUpRequest(
        fullName: fullName,
        email: email,
        password: password,
        acceptedTerms: acceptedTerms.value,
      ),
    );
    isLoading.value = false;
    result.when(
      success: (state) {
        Get.find<AuthGateController>().applySessionState(state);
        Get.offAllNamed(AppRoutes.verifyEmail);
      },
      failure: (failure) => bannerKey.value = failure.messageKey,
    );
  }
}
