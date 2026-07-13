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
    state = AuthSessionState(
      status: AuthGateStatus.authenticatedUnverified,
      user: AuthUser(
        id: 'user-1',
        email: request.email,
        isEmailVerified: false,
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
    state = AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: AuthUser(id: 'user-1', email: request.email, isEmailVerified: true),
      profile: const UserProfile(
        id: 'user-1',
        fullName: 'Test User',
        accountStatus: 'active',
        executionEligibilityStatus: 'not_started',
      ),
    );
    _controller.add(state);
    return AppSuccess(state);
  }

  @override
  Future<AppResult<void>> resendVerificationEmail(String email) async {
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
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> resetPassword(String newPassword) async {
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> signOut() async {
    state = const AuthSessionState(status: AuthGateStatus.unauthenticated);
    _controller.add(state);
    return const AppSuccess(null);
  }

  Future<void> dispose() => _controller.close();
}
