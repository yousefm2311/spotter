final class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.deepLinkScheme,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      deepLinkScheme: String.fromEnvironment(
        'DEEP_LINK_SCHEME',
        defaultValue: 'spotter',
      ),
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String deepLinkScheme;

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
    return errors;
  }
}
