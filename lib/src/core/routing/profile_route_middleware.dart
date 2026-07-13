import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';

final class ProfileRouteMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final gate = Get.find<AuthGateController>();
    return switch (gate.status.value) {
      AuthGateStatus.configurationError => const RouteSettings(
        name: AppRoutes.configuration,
      ),
      AuthGateStatus.passwordRecovery => const RouteSettings(
        name: AppRoutes.resetPassword,
      ),
      AuthGateStatus.registrationAwaitingVerification ||
      AuthGateStatus.authenticatedUnverified => const RouteSettings(
        name: AppRoutes.verifyEmail,
      ),
      AuthGateStatus.authenticatedVerified =>
        Get.find<OnboardingAccessController>().completed.value
            ? null
            : const RouteSettings(name: AppRoutes.onboarding),
      _ => const RouteSettings(name: AppRoutes.login),
    };
  }
}
