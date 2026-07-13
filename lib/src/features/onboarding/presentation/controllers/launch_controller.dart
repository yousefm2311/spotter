import 'dart:async';

import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';

enum LaunchState {
  initializing,
  routing,
  configurationError,
  storageError,
  offline,
  unknownError,
}

final class LaunchController extends GetxController {
  LaunchController({
    required GetOnboardingStatus getOnboardingStatus,
    required AuthGateController authGateController,
  }) : _getOnboardingStatus = getOnboardingStatus,
       _authGateController = authGateController;

  final GetOnboardingStatus _getOnboardingStatus;
  final AuthGateController _authGateController;
  final state = LaunchState.initializing.obs;
  final errorKey = RxnString();
  bool _routed = false;
  Worker? _authWorker;

  @override
  void onInit() {
    super.onInit();
    resolve();
  }

  Future<void> resolve() async {
    if (_routed) {
      return;
    }
    state.value = LaunchState.initializing;
    errorKey.value = null;

    final authStatus = await _resolvedAuthStatus();
    if (_routed) {
      return;
    }
    if (authStatus == AuthGateStatus.configurationError) {
      _routeTo(_authGateController.targetForStatus(authStatus));
      return;
    }
    if (_authMustBypassOnboarding(authStatus)) {
      _routeTo(_authGateController.targetForStatus(authStatus));
      return;
    }

    final onboardingResult = await _getOnboardingStatus();
    if (_routed) {
      return;
    }
    onboardingResult.when(
      success: (status) {
        if (status == OnboardingStatus.completed) {
          _routeTo(_authGateController.targetForStatus(authStatus));
        } else {
          _routeTo(AppRoutes.onboarding, enableAuthRouting: false);
        }
      },
      failure: (failure) {
        state.value = LaunchState.storageError;
        errorKey.value = failure.messageKey;
      },
    );
  }

  Future<AuthGateStatus> _resolvedAuthStatus() async {
    final current = _authGateController.status.value;
    if (current != AuthGateStatus.initializing) {
      return current;
    }
    final completer = Completer<AuthGateStatus>();
    _authWorker?.dispose();
    _authWorker = ever<AuthGateStatus>(_authGateController.status, (status) {
      if (status != AuthGateStatus.initializing && !completer.isCompleted) {
        completer.complete(status);
      }
    });
    return completer.future.whenComplete(() => _authWorker?.dispose());
  }

  bool _authMustBypassOnboarding(AuthGateStatus status) {
    return status == AuthGateStatus.registrationAwaitingVerification ||
        status == AuthGateStatus.authenticatedUnverified ||
        status == AuthGateStatus.authenticatedVerified ||
        status == AuthGateStatus.passwordRecovery;
  }

  void _routeTo(String route, {bool enableAuthRouting = true}) {
    if (_routed) {
      return;
    }
    _routed = true;
    state.value = LaunchState.routing;
    if (enableAuthRouting) {
      _authGateController.enableRouting();
    }
    if (Get.currentRoute != route) {
      Get.offAllNamed(route);
    }
  }

  @override
  void onClose() {
    _authWorker?.dispose();
    super.onClose();
  }
}
