import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';

abstract interface class AuthRepository {
  Stream<AuthSessionState> authStateChanges();
  Future<AppResult<AuthSessionState>> restoreSession();
  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request);
  Future<AppResult<AuthSessionState>> signIn(SignInRequest request);
  Future<AppResult<void>> resendVerificationEmail(String email);
  Future<AppResult<AuthSessionState>> checkVerification();
  Future<AppResult<void>> sendPasswordReset(String email);
  Future<AppResult<void>> resetPassword(String newPassword);
  Future<AppResult<void>> signOut();
}
