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
  final pendingVerificationEmail = RxnString();
  final passwordRecovery = Rxn<PasswordRecoveryState>();
  StreamSubscription<AuthSessionState>? _subscription;
  bool _routingEnabled = false;

  bool get isVerified => status.value == AuthGateStatus.authenticatedVerified;
  bool get isUnverified =>
      status.value == AuthGateStatus.authenticatedUnverified ||
      status.value == AuthGateStatus.registrationAwaitingVerification;
  bool get hasActivePasswordRecovery =>
      status.value == AuthGateStatus.passwordRecovery &&
      passwordRecovery.value?.status == PasswordRecoveryStatus.active;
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
    pendingVerificationEmail.value = null;
    passwordRecovery.value = null;
    _applyState(const AuthSessionState(status: AuthGateStatus.unauthenticated));
  }

  void applySessionState(AuthSessionState state) {
    _applyState(state);
  }

  void enableRouting() {
    _routingEnabled = true;
  }

  void routeForCurrentState() {
    enableRouting();
    _routeFor(status.value);
  }

  String targetForStatus(AuthGateStatus value) {
    return switch (value) {
      AuthGateStatus.configurationError => AppRoutes.configuration,
      AuthGateStatus.registrationAwaitingVerification => AppRoutes.verifyEmail,
      AuthGateStatus.authenticatedUnverified => AppRoutes.verifyEmail,
      AuthGateStatus.authenticatedVerified => AppRoutes.authComplete,
      AuthGateStatus.passwordRecovery => AppRoutes.resetPassword,
      AuthGateStatus.initializing => AppRoutes.authGate,
      _ => AppRoutes.login,
    };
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
    if (state.status == AuthGateStatus.unauthenticated &&
        (status.value == AuthGateStatus.authenticatedUnverified ||
            status.value == AuthGateStatus.registrationAwaitingVerification) &&
        pendingVerificationEmail.value != null) {
      return;
    }
    status.value = state.status;
    currentUser.value = state.user;
    if (state.pendingVerificationEmail != null) {
      pendingVerificationEmail.value = state.pendingVerificationEmail;
    } else if (state.user?.email != null &&
        state.status == AuthGateStatus.authenticatedUnverified) {
      pendingVerificationEmail.value = state.user!.email;
    }
    if (state.status == AuthGateStatus.authenticatedVerified) {
      pendingVerificationEmail.value = null;
    }
    passwordRecovery.value = state.passwordRecovery;
    if (_routingEnabled) {
      _routeFor(state.status);
    }
  }

  void _routeFor(AuthGateStatus value) {
    final target = targetForStatus(value);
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
