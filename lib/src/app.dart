import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:spotter/src/core/config/app_bootstrap.dart';
import 'package:spotter/src/core/localization/app_localizations.dart';
import 'package:spotter/src/core/theme/app_theme.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/auth_controller.dart';
import 'package:spotter/src/features/auth/presentation/auth_screen.dart';

final class SpotterApp extends StatefulWidget {
  const SpotterApp({required this.bootstrap, super.key});

  final AppBootstrap bootstrap;

  @override
  State<SpotterApp> createState() => _SpotterAppState();
}

final class _SpotterAppState extends State<SpotterApp> {
  late final AuthController _authController;

  @override
  void initState() {
    super.initState();
    _authController = AuthController(
      AuthUseCases(widget.bootstrap.authRepository),
    )..initialize(configurationValid: widget.bootstrap.isConfigurationValid);
  }

  @override
  void dispose() {
    _authController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spotter',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: AuthScreen(
        controller: _authController,
        configurationErrors: widget.bootstrap.configurationErrors,
      ),
    );
  }
}
