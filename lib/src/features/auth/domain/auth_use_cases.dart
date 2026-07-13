import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';

final class AuthUseCases {
  const AuthUseCases(this._repository);

  final AuthRepository _repository;

  Stream<AuthSessionState> authStateChanges() => _repository.authStateChanges();

  Future<AppResult<AuthSessionState>> restoreSession() {
    return _repository.restoreSession();
  }

  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request) {
    return _repository.signUp(request);
  }

  Future<AppResult<AuthSessionState>> signIn(SignInRequest request) {
    return _repository.signIn(request);
  }

  Future<AppResult<void>> resendVerificationEmail(String email) {
    return _repository.resendVerificationEmail(email);
  }

  Future<AppResult<AuthSessionState>> checkVerification() {
    return _repository.checkVerification();
  }

  Future<AppResult<void>> sendPasswordReset(String email) {
    return _repository.sendPasswordReset(email);
  }

  Future<AppResult<void>> resetPassword(String newPassword) {
    return _repository.resetPassword(newPassword);
  }

  Future<AppResult<void>> signOut() => _repository.signOut();
}
