import 'package:get/get.dart';
import 'package:spotter/src/core/routing/auth_middleware.dart';
import 'package:spotter/src/core/routing/identity_route_middleware.dart';
import 'package:spotter/src/core/routing/password_recovery_middleware.dart';
import 'package:spotter/src/core/routing/profile_route_middleware.dart';
import 'package:spotter/src/features/auth/presentation/bindings/auth_bindings.dart';
import 'package:spotter/src/features/auth/presentation/pages/auth_pages.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/presentation/bindings/identity_binding.dart';
import 'package:spotter/src/features/identity_verification/presentation/pages/identity_pages.dart';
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
  static const identity = '/identity';
  static const identityAccessGate = '/identity/access-gate';
  static const identityConsent = '/identity/consent';
  static const identityDocument = '/identity/document';
  static const identityDocumentFront = '/identity/document/front';
  static const identityDocumentBack = '/identity/document/back';
  static const identityDocumentReview = '/identity/document/review';
  static const identityOcrProcessing = '/identity/ocr-processing';
  static const identityDataReview = '/identity/data-review';
  static const identityFaceIntro = '/identity/face-intro';
  static const identityFaceCapture = '/identity/face-capture';
  static const identityLiveness = '/identity/liveness';
  static const identitySubmitting = '/identity/submitting';
  static const identityStatus = '/identity/status';
  static const identityResubmit = '/identity/resubmit';
  static const identityExpired = '/identity/expired';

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
      GetPage(
        name: identityAccessGate,
        page: IdentityAccessGatePage.new,
        binding: IdentityAccessGateBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identity,
        page: IdentityOverviewPage.new,
        binding: IdentityBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityConsent,
        page: IdentityConsentPage.new,
        binding: IdentityConsentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityDocument,
        page: IdentityDocumentPage.new,
        binding: IdentityDocumentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityDocumentFront,
        page: () =>
            const IdentityDocumentCapturePage(side: IdentityDocumentSide.front),
        binding: IdentityDocumentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityDocumentBack,
        page: () =>
            const IdentityDocumentCapturePage(side: IdentityDocumentSide.back),
        binding: IdentityDocumentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityDocumentReview,
        page: IdentityDocumentReviewPage.new,
        binding: IdentityDocumentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityOcrProcessing,
        page: () => const IdentityProcessingPage(
          titleKey: 'identity.ocr.processingTitle',
          bodyKey: 'identity.ocr.processingBody',
        ),
        binding: IdentityStatusBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityDataReview,
        page: IdentityDataReviewPage.new,
        binding: IdentityDocumentBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityFaceIntro,
        page: IdentityFaceIntroPage.new,
        binding: IdentityFaceBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityFaceCapture,
        page: IdentityFaceCapturePage.new,
        binding: IdentityFaceBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityLiveness,
        page: () => const IdentityProcessingPage(
          titleKey: 'identity.liveness.title',
          bodyKey: 'identity.liveness.body',
        ),
        binding: IdentityStatusBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identitySubmitting,
        page: () => const IdentityProcessingPage(
          titleKey: 'identity.submitting.title',
          bodyKey: 'identity.submitting.body',
        ),
        binding: IdentityStatusBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityStatus,
        page: IdentityStatusPage.new,
        binding: IdentityStatusBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityResubmit,
        page: IdentityResubmitPage.new,
        binding: IdentityBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
      GetPage(
        name: identityExpired,
        page: IdentityExpiredPage.new,
        binding: IdentityBinding(),
        middlewares: [IdentityRouteMiddleware()],
      ),
    ];
  }
}
