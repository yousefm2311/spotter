import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_form_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';

final class ResetPasswordController extends AuthFormController {
  ResetPasswordController(this._useCases);

  final AuthUseCases _useCases;

  Future<void> resetPassword({
    required String password,
    required String confirmPassword,
  }) async {
    final validationKey =
        AuthValidators.password(password) ??
        AuthValidators.confirmPassword(confirmPassword, password);
    if (validationKey != null) {
      setBanner(validationKey);
      return;
    }
    await submitVoid(() => _useCases.resetPassword(password));
    if (bannerKey.value == null) {
      Get.find<AuthGateController>().applySessionState(
        const AuthSessionState(status: AuthGateStatus.unauthenticated),
      );
      Get.offAllNamed(AppRoutes.login);
    }
  }
}
