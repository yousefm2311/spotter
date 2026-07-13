import 'package:get/get.dart';
import 'package:spotter/src/core/routing/auth_middleware.dart';
import 'package:spotter/src/core/routing/password_recovery_middleware.dart';
import 'package:spotter/src/features/auth/presentation/bindings/auth_bindings.dart';
import 'package:spotter/src/features/auth/presentation/pages/auth_pages.dart';
import 'package:spotter/src/features/onboarding/presentation/bindings/onboarding_binding.dart';
import 'package:spotter/src/features/onboarding/presentation/pages/launch_page.dart';
import 'package:spotter/src/features/onboarding/presentation/pages/onboarding_page.dart';

abstract final class AppRoutes {
  static const launch = '/';
  static const authGate = '/auth/gate';
  static const onboarding = '/onboarding';
  static const configuration = '/configuration';
  static const login = '/auth/login';
  static const signUp = '/auth/sign-up';
  static const verifyEmail = '/auth/verify-email';
  static const forgotPassword = '/auth/forgot-password';
  static const resetPassword = '/auth/reset-password';
  static const authComplete = '/auth/complete';

  static List<GetPage<dynamic>> pages() {
    return [
      GetPage(name: launch, page: LaunchPage.new, binding: LaunchBinding()),
      GetPage(
        name: onboarding,
        page: OnboardingPage.new,
        binding: OnboardingBinding(),
      ),
      GetPage(
        name: authGate,
        page: AuthGatePage.new,
        binding: AuthGateBinding(),
      ),
      GetPage(
        name: configuration,
        page: ConfigurationPage.new,
        binding: AuthGateBinding(),
      ),
      GetPage(
        name: login,
        page: LoginPage.new,
        binding: LoginBinding(),
        middlewares: [AuthRouteMiddleware()],
      ),
      GetPage(
        name: signUp,
        page: SignUpPage.new,
        binding: SignUpBinding(),
        middlewares: [AuthRouteMiddleware()],
      ),
      GetPage(
        name: verifyEmail,
        page: VerifyEmailPage.new,
        binding: VerifyEmailBinding(),
        middlewares: [AuthRouteMiddleware()],
      ),
      GetPage(
        name: forgotPassword,
        page: ForgotPasswordPage.new,
        binding: ForgotPasswordBinding(),
      ),
      GetPage(
        name: resetPassword,
        page: ResetPasswordPage.new,
        binding: ResetPasswordBinding(),
        middlewares: [PasswordRecoveryMiddleware()],
      ),
      GetPage(
        name: authComplete,
        page: AuthCompletePage.new,
        binding: AuthGateBinding(),
        middlewares: [AuthRouteMiddleware()],
      ),
    ];
  }
}
