import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/domain/auth_validators.dart';

enum AuthView {
  login,
  signUp,
  verifyEmail,
  forgotPassword,
  resetPassword,
  done,
}

final class AuthController extends ChangeNotifier {
  AuthController(this._useCases);

  final AuthUseCases _useCases;
  StreamSubscription<AuthSessionState>? _subscription;

  AuthView view = AuthView.login;
  AuthGateStatus gateStatus = AuthGateStatus.initializing;
  AuthUser? currentUser;
  String? bannerKey;
  bool isLoading = false;
  DateTime? _lastVerificationEmailSentAt;

  bool get canResendVerification {
    final lastSent = _lastVerificationEmailSentAt;
    if (lastSent == null) {
      return true;
    }
    return DateTime.now().difference(lastSent) >= const Duration(seconds: 60);
  }

  Future<void> initialize({bool configurationValid = true}) async {
    if (!configurationValid) {
      gateStatus = AuthGateStatus.configurationError;
      notifyListeners();
      return;
    }
    _subscription = _useCases.authStateChanges().listen(_applySessionState);
    final result = await _useCases.restoreSession();
    _applyResult(result);
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
    required bool acceptedTerms,
  }) async {
    final validationKey =
        AuthValidators.fullName(fullName) ??
        AuthValidators.email(email) ??
        AuthValidators.password(password) ??
        AuthValidators.confirmPassword(confirmPassword, password) ??
        AuthValidators.acceptedTerms(acceptedTerms);
    if (validationKey != null) {
      _setBanner(validationKey);
      return;
    }
    await _submit(
      () => _useCases.signUp(
        SignUpRequest(
          fullName: fullName,
          email: email,
          password: password,
          acceptedTerms: acceptedTerms,
        ),
      ),
    );
  }

  Future<void> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final validationKey =
        AuthValidators.email(email) ?? AuthValidators.password(password);
    if (validationKey != null) {
      _setBanner(validationKey);
      return;
    }
    await _submit(
      () => _useCases.signIn(
        SignInRequest(email: email, password: password, rememberMe: rememberMe),
      ),
    );
  }

  Future<void> resendVerification() async {
    final user = currentUser;
    if (user == null || !canResendVerification || isLoading) {
      return;
    }
    await _submitVoid(() => _useCases.resendVerificationEmail(user.email));
    _lastVerificationEmailSentAt = DateTime.now();
    _setBanner('success.verificationSent');
  }

  Future<void> checkVerification() async {
    await _submit(_useCases.checkVerification);
  }

  Future<void> sendPasswordReset(String email) async {
    final validationKey = AuthValidators.email(email);
    if (validationKey != null) {
      _setBanner(validationKey);
      return;
    }
    await _submitVoid(() => _useCases.sendPasswordReset(email));
    _setBanner('success.resetSent');
  }

  Future<void> resetPassword({
    required String password,
    required String confirmPassword,
  }) async {
    final validationKey =
        AuthValidators.password(password) ??
        AuthValidators.confirmPassword(confirmPassword, password);
    if (validationKey != null) {
      _setBanner(validationKey);
      return;
    }
    await _submitVoid(() => _useCases.resetPassword(password));
    view = AuthView.login;
    _setBanner('success.passwordUpdated');
  }

  Future<void> signOut() async {
    await _submitVoid(_useCases.signOut);
    _applySessionState(
      const AuthSessionState(status: AuthGateStatus.unauthenticated),
    );
  }

  void showLogin() {
    view = AuthView.login;
    bannerKey = null;
    notifyListeners();
  }

  void showSignUp() {
    view = AuthView.signUp;
    bannerKey = null;
    notifyListeners();
  }

  void showForgotPassword() {
    view = AuthView.forgotPassword;
    bannerKey = null;
    notifyListeners();
  }

  void showResetPassword() {
    view = AuthView.resetPassword;
    bannerKey = null;
    notifyListeners();
  }

  Future<void> _submit(
    Future<AppResult<AuthSessionState>> Function() action,
  ) async {
    if (isLoading) {
      return;
    }
    isLoading = true;
    bannerKey = null;
    notifyListeners();
    final result = await action();
    isLoading = false;
    _applyResult(result);
  }

  Future<void> _submitVoid(Future<AppResult<void>> Function() action) async {
    if (isLoading) {
      return;
    }
    isLoading = true;
    bannerKey = null;
    notifyListeners();
    final result = await action();
    isLoading = false;
    result.when(
      success: (_) {},
      failure: (failure) => bannerKey = failure.messageKey,
    );
    notifyListeners();
  }

  void _applyResult(AppResult<AuthSessionState> result) {
    result.when(
      success: _applySessionState,
      failure: (failure) => bannerKey = failure.messageKey,
    );
    notifyListeners();
  }

  void _applySessionState(AuthSessionState state) {
    gateStatus = state.status;
    currentUser = state.user;
    view = switch (state.status) {
      AuthGateStatus.authenticatedUnverified => AuthView.verifyEmail,
      AuthGateStatus.authenticatedVerified => AuthView.done,
      AuthGateStatus.configurationError => AuthView.login,
      _ =>
        view == AuthView.signUp ||
                view == AuthView.forgotPassword ||
                view == AuthView.resetPassword
            ? view
            : AuthView.login,
    };
    notifyListeners();
  }

  void _setBanner(String key) {
    bannerKey = key;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
