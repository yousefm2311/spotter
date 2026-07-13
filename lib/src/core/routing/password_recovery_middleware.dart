import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class PasswordRecoveryMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final gate = Get.find<AuthGateController>();
    if (!gate.hasActivePasswordRecovery) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}
