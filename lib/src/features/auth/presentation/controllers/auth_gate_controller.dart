import 'dart:async';

import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';

final class AuthGateController extends GetxController {
  AuthGateController({
    required AuthUseCases useCases,
    required bool configurationValid,
  }) : _useCases = useCases,
       _configurationValid = configurationValid;

  final AuthUseCases _useCases;
  final bool _configurationValid;
  final status = AuthGateStatus.initializing.obs;
  final currentUser = Rxn<AuthUser>();
  StreamSubscription<AuthSessionState>? _subscription;

  bool get isVerified => status.value == AuthGateStatus.authenticatedVerified;
  bool get isUnverified =>
      status.value == AuthGateStatus.authenticatedUnverified;
  bool get isUnauthenticated =>
      status.value == AuthGateStatus.unauthenticated ||
      status.value == AuthGateStatus.sessionExpired;

  @override
  Future<void> onInit() async {
    super.onInit();
    if (!_configurationValid) {
      _applyState(
        const AuthSessionState(status: AuthGateStatus.configurationError),
      );
      return;
    }
    _subscription = _useCases.authStateChanges().listen(_applyState);
    _applyResult(await _useCases.restoreSession());
  }

  Future<void> signOut() async {
    await _useCases.signOut();
    _applyState(const AuthSessionState(status: AuthGateStatus.unauthenticated));
  }

  void _applyResult(AppResult<AuthSessionState> result) {
    result.when(
      success: _applyState,
      failure: (_) => _applyState(
        const AuthSessionState(status: AuthGateStatus.sessionExpired),
      ),
    );
  }

  void _applyState(AuthSessionState state) {
    status.value = state.status;
    currentUser.value = state.user;
    _routeFor(state.status);
  }

  void _routeFor(AuthGateStatus value) {
    final target = switch (value) {
      AuthGateStatus.configurationError => AppRoutes.configuration,
      AuthGateStatus.authenticatedUnverified => AppRoutes.verifyEmail,
      AuthGateStatus.authenticatedVerified => AppRoutes.authComplete,
      AuthGateStatus.initializing => AppRoutes.authGate,
      _ => AppRoutes.login,
    };
    if (Get.currentRoute != target) {
      Get.offAllNamed(target);
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
