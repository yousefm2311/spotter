enum AuthGateStatus {
  initializing,
  unauthenticated,
  registrationAwaitingVerification,
  authenticatedUnverified,
  authenticatedVerified,
  sessionExpired,
  configurationError,
  passwordRecovery,
  offlineWithCachedSession,
}

final class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.isEmailVerified,
  });

  final String id;
  final String email;
  final bool isEmailVerified;
}

final class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.accountStatus,
    required this.executionEligibilityStatus,
    this.preferredLocale,
    this.themeMode,
  });

  final String id;
  final String fullName;
  final String accountStatus;
  final String executionEligibilityStatus;
  final String? preferredLocale;
  final String? themeMode;
}

final class AuthSessionState {
  const AuthSessionState({
    required this.status,
    this.user,
    this.profile,
    this.pendingVerificationEmail,
    this.passwordRecovery,
  });

  final AuthGateStatus status;
  final AuthUser? user;
  final UserProfile? profile;
  final String? pendingVerificationEmail;
  final PasswordRecoveryState? passwordRecovery;
}

enum PasswordRecoveryStatus { none, active, expired, invalid, used }

final class PasswordRecoveryState {
  const PasswordRecoveryState({required this.status, this.email});

  final PasswordRecoveryStatus status;
  final String? email;
}

final class SignUpRequest {
  const SignUpRequest({
    required this.fullName,
    required this.email,
    required this.password,
    required this.acceptedTerms,
  });

  final String fullName;
  final String email;
  final String password;
  final bool acceptedTerms;
}

final class SignInRequest {
  const SignInRequest({
    required this.email,
    required this.password,
    required this.rememberMe,
  });

  final String email;
  final String password;
  final bool rememberMe;
}
