import 'dart:async';

import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/data/auth_remote_data_source.dart';
import 'package:spotter/src/features/auth/data/auth_session_mapper.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required AuthRemoteDataSource? remoteDataSource,
    required NetworkInfo networkInfo,
    required AppLocalStorage localStorage,
    required SecureKeyValueStorage secureStorage,
  }) : _remoteDataSource = remoteDataSource,
       _networkInfo = networkInfo,
       _localStorage = localStorage,
       _secureStorage = secureStorage;

  static const _rememberMeKey = 'auth.remember_me';

  final AuthRemoteDataSource? _remoteDataSource;
  final NetworkInfo _networkInfo;
  final AppLocalStorage _localStorage;
  final SecureKeyValueStorage _secureStorage;

  AuthSessionMapper get _mapper {
    return AuthSessionMapper(_requireRemoteDataSource());
  }

  @override
  Stream<AuthSessionState> authStateChanges() {
    final remoteDataSource = _remoteDataSource;
    if (remoteDataSource == null) {
      return Stream.value(
        const AuthSessionState(status: AuthGateStatus.configurationError),
      );
    }
    return remoteDataSource.authStateChanges().asyncMap((event) {
      return _mapper.fromSession(event.session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> restoreSession() async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      final rememberMe = await _localStorage.readBool(_rememberMeKey);
      final session = remoteDataSource.currentSession;
      if (session == null) {
        return const AuthSessionState(status: AuthGateStatus.unauthenticated);
      }
      if (!rememberMe) {
        await remoteDataSource.signOut();
        return const AuthSessionState(status: AuthGateStatus.unauthenticated);
      }
      return _mapper.fromSession(session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signUp(SignUpRequest request) async {
    return _guard(() async {
      final response = await _requireRemoteDataSource().signUp(
        email: request.email,
        password: request.password,
        fullName: request.fullName,
      );
      return _mapper.fromSession(response.session);
    });
  }

  @override
  Future<AppResult<AuthSessionState>> signIn(SignInRequest request) async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      final response = await remoteDataSource.signInWithPassword(
        email: request.email,
        password: request.password,
      );
      await _localStorage.writeBool(_rememberMeKey, request.rememberMe);
      final state = await _mapper.fromSession(response.session);
      if (state.status == AuthGateStatus.authenticatedUnverified) {
        await remoteDataSource.signOut();
      }
      return state;
    });
  }

  @override
  Future<AppResult<void>> resendVerificationEmail(String email) async {
    return _guard(
      () => _requireRemoteDataSource().resendVerificationEmail(email),
    );
  }

  @override
  Future<AppResult<AuthSessionState>> checkVerification() async {
    return _guard(() async {
      final remoteDataSource = _requireRemoteDataSource();
      await remoteDataSource.refreshSession();
      return _mapper.fromSession(remoteDataSource.currentSession);
    });
  }

  @override
  Future<AppResult<void>> sendPasswordReset(String email) async {
    return _guard(() => _requireRemoteDataSource().sendPasswordReset(email));
  }

  @override
  Future<AppResult<void>> resetPassword(String newPassword) async {
    return _guard(() => _requireRemoteDataSource().updatePassword(newPassword));
  }

  @override
  Future<AppResult<void>> signOut() async {
    return _guard(() async {
      final remoteDataSource = _remoteDataSource;
      if (remoteDataSource != null) {
        await remoteDataSource.signOut();
      }
      await _localStorage.remove(_rememberMeKey);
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
