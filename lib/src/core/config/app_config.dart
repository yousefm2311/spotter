final class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.deepLinkScheme,
    required this.emailVerificationRedirectUrl,
    required this.passwordRecoveryRedirectUrl,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      deepLinkScheme: String.fromEnvironment(
        'DEEP_LINK_SCHEME',
        defaultValue: 'spotter',
      ),
      emailVerificationRedirectUrl: String.fromEnvironment(
        'SPOTTER_EMAIL_VERIFICATION_REDIRECT_URL',
        defaultValue: 'spotter://auth/verify-email',
      ),
      passwordRecoveryRedirectUrl: String.fromEnvironment(
        'SPOTTER_PASSWORD_RECOVERY_REDIRECT_URL',
        defaultValue: 'spotter://auth/reset-password',
      ),
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String deepLinkScheme;
  final String emailVerificationRedirectUrl;
  final String passwordRecoveryRedirectUrl;

  List<String> validate() {
    final errors = <String>[];
    final parsedUrl = Uri.tryParse(supabaseUrl);
    if (parsedUrl == null ||
        !parsedUrl.hasScheme ||
        parsedUrl.host.isEmpty ||
        parsedUrl.scheme != 'https') {
      errors.add('SUPABASE_URL must be a valid HTTPS URL.');
    }
    if (supabaseAnonKey.trim().isEmpty) {
      errors.add('SUPABASE_ANON_KEY is required.');
    }
    if (deepLinkScheme.trim().isEmpty) {
      errors.add('DEEP_LINK_SCHEME is required.');
    }
    _validateRedirectUrl(
      emailVerificationRedirectUrl,
      'SPOTTER_EMAIL_VERIFICATION_REDIRECT_URL',
      errors,
    );
    _validateRedirectUrl(
      passwordRecoveryRedirectUrl,
      'SPOTTER_PASSWORD_RECOVERY_REDIRECT_URL',
      errors,
    );
    return errors;
  }

  void _validateRedirectUrl(String value, String name, List<String> errors) {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      errors.add('$name must be an absolute URL with a scheme and host.');
    }
  }
}
