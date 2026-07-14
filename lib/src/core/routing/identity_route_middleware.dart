import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/routing/profile_route_middleware.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';
import 'package:spotter/src/features/profile/domain/entities/profile_entities.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';

final class IdentityRouteMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final profileRedirect = ProfileRouteMiddleware().redirect(route);
    if (profileRedirect != null) {
      return profileRedirect;
    }
    if (route?.startsWith(AppRoutes.identityAccessGate) ?? false) {
      return null;
    }
    if (!Get.isRegistered<GetMyProfile>()) {
      return const RouteSettings(name: AppRoutes.configuration);
    }
    if (route != null && Get.isRegistered<IdentityAccessController>()) {
      final access = Get.find<IdentityAccessController>();
      if (access.isResolvedFor(route)) {
        return null;
      }
    }
    return RouteSettings(
      name:
          '${AppRoutes.identityAccessGate}?requested=${Uri.encodeComponent(route ?? AppRoutes.identity)}',
    );
  }

  static String routeForEligibility(ExecutionEligibilityStatus status) {
    return switch (status) {
      ExecutionEligibilityStatus.notStarted => AppRoutes.identity,
      ExecutionEligibilityStatus.incomplete => AppRoutes.identity,
      ExecutionEligibilityStatus.pendingReview => AppRoutes.identityStatus,
      ExecutionEligibilityStatus.verified => AppRoutes.identityStatus,
      ExecutionEligibilityStatus.requiresUpdate => AppRoutes.identity,
      ExecutionEligibilityStatus.rejected => AppRoutes.identityResubmit,
      ExecutionEligibilityStatus.expired => AppRoutes.identityExpired,
      ExecutionEligibilityStatus.temporarilyRestricted ||
      ExecutionEligibilityStatus.unknown => AppRoutes.identityStatus,
    };
  }
}
