import 'package:spotter/src/features/auth/data/auth_remote_data_source.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

final class AuthSessionMapper {
  const AuthSessionMapper(this._remoteDataSource);

  final AuthRemoteDataSource _remoteDataSource;

  Future<AuthSessionState> fromSession(Session? session) async {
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
    final profileRow = await _remoteDataSource.loadProfile(user.id);
    return AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: authUser,
      profile: profileRow == null ? null : _profileFromRow(profileRow),
    );
  }

  UserProfile _profileFromRow(Map<String, dynamic> row) {
    return UserProfile(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      preferredLocale: row['preferred_locale'] as String?,
      themeMode: row['theme_mode'] as String?,
      accountStatus: row['account_status'] as String,
      executionEligibilityStatus: row['execution_eligibility_status'] as String,
    );
  }
}
