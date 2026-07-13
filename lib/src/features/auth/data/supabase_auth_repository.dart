import 'dart:async';

import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

final class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required SupabaseClient? client,
    required NetworkInfo networkInfo,
    required AppLocalStorage localStorage,
    required SecureKeyValueStorage secureStorage,
  }) : _client = client,
       _networkInfo = networkInfo,
       _localStorage = localStorage,
       _secureStorage = secureStorage;

  static const _rememberMeKey = 'auth.remember_me';

  final SupabaseClient? _client;
  final NetworkInfo _networkInfo;
  final AppLocalStorage _localStorage;
  final SecureKeyValueStorage _secureStorage;

  @override
  Stream<AuthSessionState> authStateChanges() {
    final client = _client;
    if (client == null) {
      return Stream.value(
        const AuthSessionState(status: AuthGateStatus.configurationError),
      );
    }
    return client.auth.onAuthStateChange.asyncMap((event) async {
      return _stateFromSession(event.session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> restoreSession() async {
    return _guard(() async {
      final client = _requireClient();
      final rememberMe = await _localStorage.readBool(_rememberMeKey);
      final session = client.auth.currentSession;
      if (session == null) {
        return const AuthSessionState(status: AuthGateStatus.unauthenticated);
      }
      if (!rememberMe) {
        await client.auth.signOut();
        return const AuthSessionState(status: AuthGateStatus.unauthenticated);
      }
      return _stateFromSession(session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request) async {
    return _guard(() async {
      final client = _requireClient();
      final response = await client.auth.signUp(
        email: request.email.trim(),
        password: request.password,
        data: {'full_name': request.fullName.trim()},
      );
      return _stateFromSession(response.session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signIn(SignInRequest request) async {
    return _guard(() async {
      final client = _requireClient();
      final response = await client.auth.signInWithPassword(
        email: request.email.trim(),
        password: request.password,
      );
      await _localStorage.writeBool(_rememberMeKey, request.rememberMe);
      final state = await _stateFromSession(response.session);
      if (state.status == AuthGateStatus.authenticatedUnverified) {
        await client.auth.signOut();
      }
      return state;
    });
  }

  @override
  Future<AppResult<void>> resendVerificationEmail(String email) async {
    return _guard(() async {
      await _requireClient().auth.resend(
        type: OtpType.signup,
        email: email.trim(),
      );
    });
  }

  @override
  Future<AppResult<AuthSessionState>> checkVerification() async {
    return _guard(() async {
      final client = _requireClient();
      await client.auth.refreshSession();
      return _stateFromSession(client.auth.currentSession);
    });
  }

  @override
  Future<AppResult<void>> sendPasswordReset(String email) async {
    return _guard(() async {
      await _requireClient().auth.resetPasswordForEmail(email.trim());
    });
  }

  @override
  Future<AppResult<void>> resetPassword(String newPassword) async {
    return _guard(() async {
      await _requireClient().auth.updateUser(
        UserAttributes(password: newPassword),
      );
    });
  }

  @override
  Future<AppResult<void>> signOut() async {
    return _guard(() async {
      final client = _client;
      if (client != null) {
        await client.auth.signOut();
      }
      await _localStorage.remove(_rememberMeKey);
      await _secureStorage.deleteAll();
    }, requiresNetwork: false);
  }

  Future<AuthSessionState> _stateFromSession(Session? session) async {
    final user = session?.user;
    if (user == null) {
      return const AuthSessionState(status: AuthGateStatus.unauthenticated);
    }
    final authUser = AuthUser(
      id: user.id,
      email: user.email ?? '',
      isEmailVerified: user.emailConfirmedAt != null,
    );
    if (!authUser.isEmailVerified) {
      return AuthSessionState(
        status: AuthGateStatus.authenticatedUnverified,
        user: authUser,
      );
    }
    final profile = await _loadProfile(user.id);
    return AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: authUser,
      profile: profile,
    );
  }

  Future<UserProfile?> _loadProfile(String userId) async {
    final row = await _requireClient()
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return UserProfile(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      preferredLocale: row['preferred_locale'] as String?,
      themeMode: row['theme_mode'] as String?,
      accountStatus: row['account_status'] as String,
      executionEligibilityStatus: row['execution_eligibility_status'] as String,
    );
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthException('Missing runtime configuration.');
    }
    return client;
  }

  Future<AppResult<T>> _guard<T>(
    Future<T> Function() action, {
    bool requiresNetwork = true,
  }) async {
    try {
      if (requiresNetwork && !await _networkInfo.isConnected) {
        return const AppFailureResult(
          AppFailure(kind: FailureKind.network, messageKey: 'error.offline'),
        );
      }
      return AppSuccess(await action());
    } on AuthException catch (error) {
      return AppFailureResult(_mapAuthException(error));
    } on TimeoutException {
      return const AppFailureResult(
        AppFailure(kind: FailureKind.timeout, messageKey: 'error.generic'),
      );
    } on PostgrestException catch (error) {
      return AppFailureResult(
        AppFailure(
          kind: FailureKind.server,
          messageKey: 'error.generic',
          safeDetails: error.code,
        ),
      );
    } on Object {
      return const AppFailureResult(
        AppFailure(kind: FailureKind.unknown, messageKey: 'error.generic'),
      );
    }
  }

  AppFailure _mapAuthException(AuthException error) {
    final statusCode = int.tryParse(error.statusCode ?? '');
    if (statusCode == 429) {
      return const AppFailure(
        kind: FailureKind.rateLimited,
        messageKey: 'error.rateLimited',
      );
    }
    if (statusCode == 401) {
      return const AppFailure(
        kind: FailureKind.unauthorized,
        messageKey: 'error.generic',
      );
    }
    return AppFailure(
      kind: FailureKind.server,
      messageKey: 'error.generic',
      safeDetails: statusCode?.toString(),
    );
  }
}
