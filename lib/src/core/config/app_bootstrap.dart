import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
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
    required this.networkInfo,
    required this.supabaseClient,
    required this.initialThemeMode,
    required this.initialLocale,
    required this.onboardingCompleted,
  });

  final AppConfig config;
  final List<String> configurationErrors;
  final AuthRepository authRepository;
  final AppLocalStorage localStorage;
  final SecureKeyValueStorage secureStorage;
  final NetworkInfo networkInfo;
  final SupabaseClient? supabaseClient;
  final ThemeMode initialThemeMode;
  final Locale initialLocale;
  final bool onboardingCompleted;

  bool get isConfigurationValid => configurationErrors.isEmpty;

  static Future<AppBootstrap> initialize() async {
    final config = AppConfig.fromEnvironment();
    final configurationErrors = config.validate();
    final preferences = await SharedPreferences.getInstance();
    final localStorage = SharedPreferencesAppLocalStorage(preferences);
    final initialThemeMode = await resolveInitialThemeMode(localStorage);
    final initialLocale = await resolveInitialLocale(localStorage);
    final onboardingCompleted =
        await localStorage.readString(AppStorageKeys.onboardingCompleted) ==
        'completed';
    const secureStorage = FlutterSecureKeyValueStorage(FlutterSecureStorage());
    final networkInfo = ConnectivityNetworkInfo(Connectivity());

    AuthRemoteDataSource? remoteDataSource;
    SupabaseClient? supabaseClient;
    if (configurationErrors.isEmpty) {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      final supabase = Supabase.instance;
      supabaseClient = supabase.client;
      remoteDataSource = SupabaseAuthRemoteDataSource(supabaseClient);
    }

    return AppBootstrap(
      config: config,
      configurationErrors: configurationErrors,
      authRepository: SupabaseAuthRepository(
        remoteDataSource: remoteDataSource,
        networkInfo: networkInfo,
        localStorage: localStorage,
        secureStorage: secureStorage,
        config: config,
      ),
      localStorage: localStorage,
      secureStorage: secureStorage,
      networkInfo: networkInfo,
      supabaseClient: supabaseClient,
      initialThemeMode: initialThemeMode,
      initialLocale: initialLocale,
      onboardingCompleted: onboardingCompleted,
    );
  }

  static Future<ThemeMode> resolveInitialThemeMode(
    AppLocalStorage storage,
  ) async {
    return switch (await storage.readString(ThemeControllerStorage.key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.system,
    };
  }

  static Future<Locale> resolveInitialLocale(
    AppLocalStorage storage, {
    Locale? deviceLocale,
  }) async {
    final savedLocale = await storage.readString(LocaleControllerStorage.key);
    final locale = _localeFromStorage(savedLocale);
    if (locale != null) {
      return locale;
    }
    final platformLocale =
        deviceLocale ?? WidgetsBinding.instance.platformDispatcher.locale;
    return switch (platformLocale.languageCode) {
      'ar' => const Locale('ar', 'EG'),
      'en' => const Locale('en', 'US'),
      _ => const Locale('en', 'US'),
    };
  }

  static Locale? _localeFromStorage(String? value) {
    return switch (value) {
      'ar_EG' || 'ar' => const Locale('ar', 'EG'),
      'en_US' || 'en' => const Locale('en', 'US'),
      _ => null,
    };
  }
}

abstract final class ThemeControllerStorage {
  static const key = 'settings.theme_mode';
}

abstract final class LocaleControllerStorage {
  static const key = 'settings.locale';
}
