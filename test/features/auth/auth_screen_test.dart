import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/core/localization/app_localizations.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/auth_controller.dart';
import 'package:spotter/src/features/auth/presentation/auth_screen.dart';

import 'fake_auth_repository.dart';

void main() {
  testWidgets('renders login screen and navigates to sign up', (tester) async {
    final repository = FakeAuthRepository();
    final controller = AuthController(AuthUseCases(repository));
    await controller.initialize();

    await tester.pumpWidget(_TestApp(controller: controller));
    await tester.pump();

    expect(find.text('Sign in'), findsWidgets);
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(
      find.text('One account can request and perform services.'),
      findsOneWidget,
    );

    controller.dispose();
    await repository.dispose();
  });

  testWidgets('renders Arabic labels in RTL locale', (tester) async {
    final repository = FakeAuthRepository();
    final controller = AuthController(AuthUseCases(repository));
    await controller.initialize();

    await tester.pumpWidget(
      _TestApp(controller: controller, locale: const Locale('ar')),
    );
    await tester.pump();

    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('تسجيل الدخول'))),
      TextDirection.rtl,
    );

    controller.dispose();
    await repository.dispose();
  });
}

final class _TestApp extends StatelessWidget {
  const _TestApp({required this.controller, this.locale = const Locale('en')});

  final AuthController controller;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: AuthScreen(controller: controller, configurationErrors: const []),
    );
  }
}
