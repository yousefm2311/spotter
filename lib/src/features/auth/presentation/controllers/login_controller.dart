import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class LoginController extends AuthFormController {
  LoginController(this._useCases);

  final AuthUseCases _useCases;
  final rememberMe = true.obs;

  Future<void> signIn({required String email, required String password}) async {
    final validationKey =
        AuthValidators.email(email) ?? AuthValidators.password(password);
    if (validationKey != null) {
      setBanner(validationKey);
      return;
    }
    if (isLoading.value) {
      return;
    }
    isLoading.value = true;
    bannerKey.value = null;
    final result = await _useCases.signIn(
      SignInRequest(
        email: email,
        password: password,
        rememberMe: rememberMe.value,
      ),
    );
    isLoading.value = false;
    result.when(
      success: (state) {
        Get.find<AuthGateController>().applySessionState(state);
        final route =
            state.status == AuthGateStatus.authenticatedUnverified ||
                state.status == AuthGateStatus.registrationAwaitingVerification
            ? AppRoutes.verifyEmail
            : AppRoutes.authComplete;
        Get.offAllNamed(route);
      },
      failure: (failure) => bannerKey.value = failure.messageKey,
    );
  }
}
