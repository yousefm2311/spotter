import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:spotter/src/app/initial_binding.dart';
import 'package:spotter/src/core/config/app_bootstrap.dart';
import 'package:spotter/src/core/localization/app_translations.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/theme/app_theme.dart';

final class SpotterApp extends StatelessWidget {
  const SpotterApp({required this.bootstrap, super.key});

  final AppBootstrap bootstrap;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Spotter',
      debugShowCheckedModeBanner: false,
      initialBinding: InitialBinding(bootstrap),
      initialRoute: AppRoutes.authGate,
      getPages: AppRoutes.pages(),
      translations: AppTranslations(),
      locale: bootstrap.initialLocale,
      fallbackLocale: const Locale('en', 'US'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: bootstrap.initialThemeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US'), Locale('ar', 'EG')],
    );
  }
}
