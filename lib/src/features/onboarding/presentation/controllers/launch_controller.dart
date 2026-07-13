import 'dart:async';

import 'package:get/get.dart';
import 'package:spotter/src/core/config/app_durations.dart';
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

typedef AuthStatusResolver = Future<AuthGateStatus> Function();

final class LaunchController extends GetxController {
  LaunchController({
    required GetOnboardingStatus getOnboardingStatus,
    required AuthGateController authGateController,
    Duration authResolutionTimeout = AppDurations.launchResolutionTimeout,
    AuthStatusResolver? authStatusResolver,
  }) : _getOnboardingStatus = getOnboardingStatus,
       _authGateController = authGateController,
       _authResolutionTimeout = authResolutionTimeout,
       _authStatusResolver = authStatusResolver;

  final GetOnboardingStatus _getOnboardingStatus;
  final AuthGateController _authGateController;
  final Duration _authResolutionTimeout;
  final AuthStatusResolver? _authStatusResolver;
  final state = LaunchState.initializing.obs;
  final errorKey = RxnString();
  bool _routed = false;
  bool _resolving = false;
  bool _disposed = false;
  int _attempt = 0;
  Worker? _authWorker;

  @override
  void onInit() {
    super.onInit();
    resolve();
  }

  Future<void> resolve() async {
    if (_routed || _resolving || _disposed) {
      return;
    }
    final attempt = ++_attempt;
    _authWorker?.dispose();
    _resolving = true;
    state.value = LaunchState.initializing;
    errorKey.value = null;

    try {
      final authStatus = await _resolveAuthStatus(attempt);
      if (!_isCurrentAttempt(attempt)) {
        return;
      }
      if (authStatus == AuthGateStatus.configurationError) {
        _routeTo(_authGateController.targetForStatus(authStatus), attempt);
        return;
      }
      if (_authMustBypassOnboarding(authStatus)) {
        _routeTo(_authGateController.targetForStatus(authStatus), attempt);
        return;
      }

      final onboardingResult = await _getOnboardingStatus();
      if (!_isCurrentAttempt(attempt)) {
        return;
      }
      onboardingResult.when(
        success: (status) {
          if (status == OnboardingStatus.completed) {
            _routeTo(_authGateController.targetForStatus(authStatus), attempt);
          } else {
            _routeTo(AppRoutes.onboarding, attempt, enableAuthRouting: false);
          }
        },
        failure: (failure) {
          if (!_isCurrentAttempt(attempt)) {
            return;
          }
          state.value = LaunchState.storageError;
          errorKey.value = failure.messageKey;
        },
      );
    } on TimeoutException {
      if (_isCurrentAttempt(attempt)) {
        state.value = LaunchState.unknownError;
        errorKey.value = 'launch.errors.timeout';
      }
    } catch (_) {
      if (_isCurrentAttempt(attempt)) {
        state.value = LaunchState.unknownError;
        errorKey.value = 'launch.error';
      }
    } finally {
      if (_attempt == attempt) {
        _resolving = false;
      }
    }
  }

  Future<AuthGateStatus> _resolveAuthStatus(int attempt) {
    final resolver = _authStatusResolver;
    if (resolver != null) {
      return resolver().timeout(_authResolutionTimeout);
    }
    return _resolvedAuthStatus(attempt);
  }

  Future<AuthGateStatus> _resolvedAuthStatus(int attempt) async {
    final current = _authGateController.status.value;
    if (current != AuthGateStatus.initializing) {
      return current;
    }
    final completer = Completer<AuthGateStatus>();
    _authWorker?.dispose();
    _authWorker = ever<AuthGateStatus>(_authGateController.status, (status) {
      if (_isCurrentAttempt(attempt) &&
          status != AuthGateStatus.initializing &&
          !completer.isCompleted) {
        completer.complete(status);
      }
    });
    return completer.future
        .timeout(_authResolutionTimeout)
        .whenComplete(() => _authWorker?.dispose());
  }

  bool _authMustBypassOnboarding(AuthGateStatus status) {
    return status == AuthGateStatus.registrationAwaitingVerification ||
        status == AuthGateStatus.authenticatedUnverified ||
        status == AuthGateStatus.authenticatedVerified ||
        status == AuthGateStatus.passwordRecovery;
  }

  bool _isCurrentAttempt(int attempt) {
    return !_disposed && !_routed && _attempt == attempt;
  }

  void _routeTo(String route, int attempt, {bool enableAuthRouting = true}) {
    if (!_isCurrentAttempt(attempt)) {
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
    _disposed = true;
    _attempt++;
    _authWorker?.dispose();
    super.onClose();
  }
}
