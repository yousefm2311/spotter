import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/localization/app_translations.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/theme/app_theme.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/bindings/auth_bindings.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

import 'fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() {
    Get.testMode = true;
    repository = FakeAuthRepository();
  });

  tearDown(() async {
    await repository.dispose();
    Get.reset();
  });

  testWidgets('GetPage login route renders and navigates to sign up', (
    tester,
  ) async {
    await tester.pumpWidget(_TestGetApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('One account can request and perform services.'),
      findsOneWidget,
    );
    expect(Get.isRegistered<AuthRepository>(), isTrue);
  });

  testWidgets('Arabic locale renders RTL labels', (tester) async {
    await tester.pumpWidget(
      _TestGetApp(repository: repository, locale: const Locale('ar', 'EG')),
    );
    await tester.pumpAndSettle();

    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.text('تسجيل الدخول').first)),
      TextDirection.rtl,
    );
  });

  testWidgets(
    'direct reset password route is rejected without recovery state',
    (tester) async {
      await tester.pumpWidget(
        _TestGetApp(
          repository: repository,
          initialRoute: AppRoutes.resetPassword,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);
    },
  );

  testWidgets('dark theme is available through GetMaterialApp', (tester) async {
    await tester.pumpWidget(
      _TestGetApp(repository: repository, themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();

    final material = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(material.themeMode, ThemeMode.dark);
  });

  test('auth bindings register page controllers', () {
    Get.put<AuthRepository>(repository);
    Get.put(AuthUseCases(repository));
    Get.put(
      AuthGateController(
        useCases: AuthUseCases(repository),
        configurationValid: true,
      ),
    );

    LoginBinding().dependencies();
    SignUpBinding().dependencies();
    VerifyEmailBinding().dependencies();
    ForgotPasswordBinding().dependencies();
    ResetPasswordBinding().dependencies();

    expect(Get.isRegistered<AuthGateController>(), isTrue);
  });
}

final class _TestGetApp extends StatelessWidget {
  const _TestGetApp({
    required this.repository,
    this.locale = const Locale('en', 'US'),
    this.themeMode = ThemeMode.system,
    this.initialRoute = AppRoutes.login,
  });

  final FakeAuthRepository repository;
  final Locale locale;
  final ThemeMode themeMode;
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialBinding: BindingsBuilder(() {
        Get.put<AuthRepository>(repository, permanent: true);
        Get.put(AuthUseCases(repository), permanent: true);
        Get.put(NetworkStatusController.alwaysOnline(), permanent: true);
        Get.put(
          AuthGateController(
            useCases: AuthUseCases(repository),
            configurationValid: true,
          ),
          permanent: true,
        );
      }),
      initialRoute: initialRoute,
      getPages: AppRoutes.pages(),
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
    );
  }
}
