import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class AuthRemoteDataSource {
  Stream<AuthState> authStateChanges();
  Session? get currentSession;
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String emailRedirectTo,
  });
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  });
  Future<void> resendVerificationEmail({
    required String email,
    required String emailRedirectTo,
  });
  Future<void> refreshSession();
  Future<void> sendPasswordReset({
    required String email,
    required String redirectTo,
  });
  Future<void> updatePassword(String newPassword);
  Future<void> signOut();
  Future<Map<String, dynamic>?> loadProfile(String userId);
}

final class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String emailRedirectTo,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
      emailRedirectTo: emailRedirectTo,
    );
  }

  @override
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    required String emailRedirectTo,
  }) {
    return _client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: emailRedirectTo,
    );
  }

  @override
  Future<void> refreshSession() async {
    await _client.auth.refreshSession();
  }

  @override
  Future<void> sendPasswordReset({
    required String email,
    required String redirectTo,
  }) {
    return _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: redirectTo,
    );
  }

  @override
  Future<void> updatePassword(String newPassword) {
    return _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<Map<String, dynamic>?> loadProfile(String userId) {
    return _client.from('profiles').select().eq('id', userId).maybeSingle();
  }
}
