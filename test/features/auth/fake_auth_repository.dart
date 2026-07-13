import 'dart:async';

import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';

final class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthSessionState>.broadcast();
  AuthSessionState state = const AuthSessionState(
    status: AuthGateStatus.unauthenticated,
  );
  int signInCalls = 0;
  AppFailure? nextFailure;
  bool signUpAwaitsVerification = true;
  bool signInReturnsUnverified = false;
  String? lastVerificationEmail;
  String? lastPasswordResetEmail;

  @override
  Stream<AuthSessionState> authStateChanges() => _controller.stream;

  @override
  Future<AppResult<AuthSessionState>> restoreSession() async {
    return AppSuccess(state);
  }

  @override
  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request) async {
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      return AppFailureResult(failure);
    }
    state = signUpAwaitsVerification
        ? AuthSessionState(
            status: AuthGateStatus.registrationAwaitingVerification,
            pendingVerificationEmail: request.email.trim().toLowerCase(),
          )
        : AuthSessionState(
            status: AuthGateStatus.authenticatedVerified,
            user: AuthUser(
              id: 'user-1',
              email: request.email,
              isEmailVerified: true,
            ),
          );
    _controller.add(state);
    return AppSuccess(state);
  }

  @override
  Future<AppResult<AuthSessionState>> signIn(SignInRequest request) async {
    signInCalls += 1;
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      return AppFailureResult(failure);
    }
    state = signInReturnsUnverified
        ? AuthSessionState(
            status: AuthGateStatus.authenticatedUnverified,
            user: AuthUser(
              id: 'user-1',
              email: request.email.trim().toLowerCase(),
              isEmailVerified: false,
            ),
            pendingVerificationEmail: request.email.trim().toLowerCase(),
          )
        : AuthSessionState(
            status: AuthGateStatus.authenticatedVerified,
            user: AuthUser(
              id: 'user-1',
              email: request.email,
              isEmailVerified: true,
            ),
            profile: const UserProfile(
              id: 'user-1',
              fullName: 'Test User',
              accountStatus: 'active',
              executionEligibilityStatus: 'not_started',
            ),
          );
    _controller.add(state);
    if (signInReturnsUnverified) {
      _controller.add(
        const AuthSessionState(status: AuthGateStatus.unauthenticated),
      );
    }
    return AppSuccess(state);
  }

  @override
  Future<AppResult<void>> resendVerificationEmail(String email) async {
    lastVerificationEmail = email;
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<AuthSessionState>> checkVerification() async {
    state = AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: AuthUser(
        id: 'user-1',
        email: state.user?.email ?? 'user@example.com',
        isEmailVerified: true,
      ),
    );
    _controller.add(state);
    return AppSuccess(state);
  }

  @override
  Future<AppResult<void>> sendPasswordReset(String email) async {
    lastPasswordResetEmail = email;
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> resetPassword(String newPassword) async {
    state = const AuthSessionState(status: AuthGateStatus.unauthenticated);
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> signOut() async {
    state = const AuthSessionState(status: AuthGateStatus.unauthenticated);
    _controller.add(state);
    return const AppSuccess(null);
  }

  Future<void> dispose() => _controller.close();

  void emitPasswordRecovery({String email = 'user@example.com'}) {
    state = AuthSessionState(
      status: AuthGateStatus.passwordRecovery,
      user: AuthUser(id: 'user-1', email: email, isEmailVerified: true),
      passwordRecovery: PasswordRecoveryState(
        status: PasswordRecoveryStatus.active,
        email: email,
      ),
    );
    _controller.add(state);
  }
}
