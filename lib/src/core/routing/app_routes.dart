import 'package:get/get.dart';
import 'package:spotter/src/core/routing/auth_middleware.dart';
import 'package:spotter/src/core/routing/password_recovery_middleware.dart';
import 'package:spotter/src/core/routing/profile_route_middleware.dart';
import 'package:spotter/src/features/auth/presentation/bindings/auth_bindings.dart';
import 'package:spotter/src/features/auth/presentation/pages/auth_pages.dart';
import 'package:spotter/src/features/onboarding/presentation/bindings/onboarding_binding.dart';
import 'package:spotter/src/features/onboarding/presentation/pages/launch_page.dart';
import 'package:spotter/src/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:spotter/src/features/profile/presentation/bindings/profile_binding.dart';
import 'package:spotter/src/features/profile/presentation/pages/profile_pages.dart';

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
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const savedPlaces = '/profile/saved-places';
  static const newSavedPlace = '/profile/saved-places/new';
  static const editSavedPlace = '/profile/saved-places/:id/edit';
  static const devices = '/profile/devices';
  static const security = '/profile/security';
  static const changePassword = '/profile/security/change-password';
  static const deleteAccount = '/profile/security/delete-account';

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
        page: ProfilePage.new,
        binding: ProfileBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: profile,
        page: ProfilePage.new,
        binding: ProfileBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: editProfile,
        page: EditProfilePage.new,
        binding: EditProfileBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: savedPlaces,
        page: SavedPlacesPage.new,
        binding: SavedPlacesBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: newSavedPlace,
        page: SavedPlaceFormPage.new,
        binding: SavedPlacesBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: editSavedPlace,
        page: SavedPlaceFormPage.new,
        binding: SavedPlacesBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: devices,
        page: DevicesPage.new,
        binding: DevicesBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: security,
        page: SecurityPage.new,
        binding: SecurityBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: changePassword,
        page: ChangePasswordPage.new,
        binding: ChangePasswordBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
      GetPage(
        name: deleteAccount,
        page: AccountDeletionPage.new,
        binding: AccountDeletionBinding(),
        middlewares: [ProfileRouteMiddleware()],
      ),
    ];
  }
}
