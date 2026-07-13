import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/features/auth/data/auth_remote_data_source.dart';
import 'package:spotter/src/features/auth/data/supabase_auth_repository.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class AppBootstrap {
  const AppBootstrap({
    required this.config,
    required this.configurationErrors,
    required this.authRepository,
    required this.localStorage,
    required this.secureStorage,
  });

  final AppConfig config;
  final List<String> configurationErrors;
  final AuthRepository authRepository;
  final AppLocalStorage localStorage;
  final SecureKeyValueStorage secureStorage;

  bool get isConfigurationValid => configurationErrors.isEmpty;

  static Future<AppBootstrap> initialize() async {
    final config = AppConfig.fromEnvironment();
    final configurationErrors = config.validate();
    final preferences = await SharedPreferences.getInstance();
    final localStorage = SharedPreferencesAppLocalStorage(preferences);
    const secureStorage = FlutterSecureKeyValueStorage(FlutterSecureStorage());
    final networkInfo = ConnectivityNetworkInfo(Connectivity());

    AuthRemoteDataSource? remoteDataSource;
    if (configurationErrors.isEmpty) {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      remoteDataSource = SupabaseAuthRemoteDataSource(Supabase.instance.client);
    }

    return AppBootstrap(
      config: config,
      configurationErrors: configurationErrors,
      authRepository: SupabaseAuthRepository(
        remoteDataSource: remoteDataSource,
        networkInfo: networkInfo,
        localStorage: localStorage,
        secureStorage: secureStorage,
      ),
      localStorage: localStorage,
      secureStorage: secureStorage,
    );
  }
}
