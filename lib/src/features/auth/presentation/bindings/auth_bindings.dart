import 'package:get/get.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/forgot_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/login_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/reset_password_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/sign_up_controller.dart';
import 'package:spotter/src/features/auth/presentation/controllers/verify_email_controller.dart';

final class AuthGateBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthGateController>()) {
      throw StateError(
        'AuthGateController must be registered by InitialBinding.',
      );
    }
  }
}

final class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LoginController(Get.find<AuthUseCases>()));
  }
}

final class SignUpBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => SignUpController(Get.find<AuthUseCases>()));
  }
}

final class VerifyEmailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => VerifyEmailController(
        Get.find<AuthUseCases>(),
        Get.find<AuthGateController>(),
      ),
    );
  }
}

final class ForgotPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ForgotPasswordController(Get.find<AuthUseCases>()));
  }
}

final class ResetPasswordBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ResetPasswordController(Get.find<AuthUseCases>()));
  }
}
