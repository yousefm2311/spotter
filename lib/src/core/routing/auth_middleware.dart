import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class AuthRouteMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final gate = Get.find<AuthGateController>();
    if (gate.status.value == AuthGateStatus.configurationError) {
      return const RouteSettings(name: AppRoutes.configuration);
    }
    if (route == AppRoutes.authComplete && !gate.isVerified) {
      return const RouteSettings(name: AppRoutes.login);
    }
    if (route == AppRoutes.verifyEmail && !gate.isUnverified) {
      return RouteSettings(
        name: gate.isVerified ? AppRoutes.authComplete : AppRoutes.login,
      );
    }
    if ((route == AppRoutes.login || route == AppRoutes.signUp) &&
        gate.isVerified) {
      return const RouteSettings(name: AppRoutes.authComplete);
    }
    return null;
  }
}
