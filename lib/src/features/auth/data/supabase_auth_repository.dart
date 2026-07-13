import 'dart:async';

import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/data/auth_remote_data_source.dart';
import 'package:spotter/src/features/auth/data/auth_session_mapper.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

final class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required AuthRemoteDataSource? remoteDataSource,
    required NetworkInfo networkInfo,
    required AppLocalStorage localStorage,
    required SecureKeyValueStorage secureStorage,
    required AppConfig config,
  }) : _remoteDataSource = remoteDataSource,
       _networkInfo = networkInfo,
       _localStorage = localStorage,
       _secureStorage = secureStorage,
       _config = config;

  static const _rememberMeKey = 'auth.remember_me';
  static const _pendingVerificationEmailKey = 'auth.pending_verification_email';
  static const _passwordRecoveryActiveKey = 'auth.password_recovery_active';

  final AuthRemoteDataSource? _remoteDataSource;
  final NetworkInfo _networkInfo;
  final AppLocalStorage _localStorage;
  final SecureKeyValueStorage _secureStorage;
  final AppConfig _config;

  AuthSessionMapper get _mapper =>
      AuthSessionMapper(_requireRemoteDataSource());

  @override
  Stream<AuthSessionState> authStateChanges() {
    final remoteDataSource = _remoteDataSource;
    if (remoteDataSource == null) {
      return Stream.value(
        const AuthSessionState(status: AuthGateStatus.configurationError),
      );
    }
    return remoteDataSource.authStateChanges().asyncMap((event) async {
      if (event.event == AuthChangeEvent.passwordRecovery) {
        await _localStorage.writeBool(_passwordRecoveryActiveKey, true);
        final user = event.session?.user;
        return AuthSessionState(
          status: AuthGateStatus.passwordRecovery,
          user: user == null
              ? null
              : AuthUser(
                  id: user.id,
                  email: user.email ?? '',
                  isEmailVerified: user.emailConfirmedAt != null,
                ),
          passwordRecovery: PasswordRecoveryState(
            status: PasswordRecoveryStatus.active,
            email: user?.email,
          ),
        );
      }
      return _mapper.fromSession(event.session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> restoreSession() async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      final session = remoteDataSource.currentSession;
      final pendingEmail = await _localStorage.readString(
        _pendingVerificationEmailKey,
      );
      final hasRecovery = await _localStorage.readBool(
        _passwordRecoveryActiveKey,
      );
      if (hasRecovery && session != null) {
        return AuthSessionState(
          status: AuthGateStatus.passwordRecovery,
          user: AuthUser(
            id: session.user.id,
            email: session.user.email ?? '',
            isEmailVerified: session.user.emailConfirmedAt != null,
          ),
          passwordRecovery: PasswordRecoveryState(
            status: PasswordRecoveryStatus.active,
            email: session.user.email,
          ),
        );
      }
      if (session == null) {
        if (pendingEmail != null) {
          return AuthSessionState(
            status: AuthGateStatus.registrationAwaitingVerification,
            pendingVerificationEmail: pendingEmail,
          );
        }
        return const AuthSessionState(status: AuthGateStatus.unauthenticated);
      }
      final rememberMe = await _localStorage.readBool(_rememberMeKey);
      if (!rememberMe) {
        await remoteDataSource.signOut();
        return pendingEmail == null
            ? const AuthSessionState(status: AuthGateStatus.unauthenticated)
            : AuthSessionState(
                status: AuthGateStatus.registrationAwaitingVerification,
                pendingVerificationEmail: pendingEmail,
              );
      }
      return _mapper.fromSession(session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request) async {
    return _guard(() async {
      final normalizedEmail = request.email.trim().toLowerCase();
      final response = await _requireRemoteDataSource().signUp(
        email: normalizedEmail,
        password: request.password,
        fullName: request.fullName,
        emailRedirectTo: _config.emailVerificationRedirectUrl,
      );
      if (response.session == null && response.user != null) {
        await _localStorage.writeString(
          _pendingVerificationEmailKey,
          normalizedEmail,
        );
        return AuthSessionState(
          status: AuthGateStatus.registrationAwaitingVerification,
          pendingVerificationEmail: normalizedEmail,
        );
      }
      final state = await _mapper.fromSession(response.session);
      if (state.status == AuthGateStatus.authenticatedUnverified) {
        await _localStorage.writeString(
          _pendingVerificationEmailKey,
          state.user?.email ?? normalizedEmail,
        );
        return AuthSessionState(
          status: AuthGateStatus.authenticatedUnverified,
          user: state.user,
          pendingVerificationEmail: state.user?.email ?? normalizedEmail,
        );
      }
      return state;
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signIn(SignInRequest request) async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      final normalizedEmail = request.email.trim().toLowerCase();
      final response = await remoteDataSource.signInWithPassword(
        email: normalizedEmail,
        password: request.password,
      );
      await _localStorage.writeBool(_rememberMeKey, request.rememberMe);
      final state = await _mapper.fromSession(response.session);
      if (state.status == AuthGateStatus.authenticatedUnverified) {
        final email = state.user?.email ?? normalizedEmail;
        await _localStorage.writeString(_pendingVerificationEmailKey, email);
        await remoteDataSource.signOut();
        return AuthSessionState(
          status: AuthGateStatus.authenticatedUnverified,
          user: state.user,
          pendingVerificationEmail: email,
        );
      }
      await _localStorage.remove(_pendingVerificationEmailKey);
      if (state.status == AuthGateStatus.authenticatedVerified) {
        await _secureStorage.delete(AppStorageKeys.currentInstallationId);
      }
      return state;
    });
  }

  @override
  Future<AppResult<void>> resendVerificationEmail(String email) async {
    return _guard(
      () => _requireRemoteDataSource().resendVerificationEmail(
        email: email,
        emailRedirectTo: _config.emailVerificationRedirectUrl,
      ),
    );
  }

  @override
  Future<AppResult<AuthSessionState>> checkVerification() async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      await remoteDataSource.refreshSession();
      final state = await _mapper.fromSession(remoteDataSource.currentSession);
      if (state.status == AuthGateStatus.authenticatedVerified) {
        await _localStorage.remove(_pendingVerificationEmailKey);
      }
      return state;
    });
  }

  @override
  Future<AppResult<void>> sendPasswordReset(String email) async {
    return _guard(
      () => _requireRemoteDataSource().sendPasswordReset(
        email: email,
        redirectTo: _config.passwordRecoveryRedirectUrl,
      ),
    );
  }

  @override
  Future<AppResult<void>> resetPassword(String newPassword) async {
    return _guard(() async {
      final hasRecovery = await _localStorage.readBool(
        _passwordRecoveryActiveKey,
      );
      if (!hasRecovery) {
        throw const AuthException('Invalid recovery state.');
      }
      final remoteDataSource = _requireRemoteDataSource();
      await remoteDataSource.updatePassword(newPassword);
      await _localStorage.remove(_passwordRecoveryActiveKey);
      await remoteDataSource.signOut();
    });
  }

  @override
  Future<AppResult<void>> signOut() async {
    return _guard(() async {
      final remoteDataSource = _remoteDataSource;
      if (remoteDataSource != null) {
        await remoteDataSource.signOut();
      }
      await _localStorage.remove(_rememberMeKey);
      await _localStorage.remove(_pendingVerificationEmailKey);
      await _localStorage.remove(_passwordRecoveryActiveKey);
      await _secureStorage.deleteAll();
    }, requiresNetwork: false);
  }

  AuthRemoteDataSource _requireRemoteDataSource() {
    final remoteDataSource = _remoteDataSource;
    if (remoteDataSource == null) {
      throw const AuthException('Missing runtime configuration.');
    }
    return remoteDataSource;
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
