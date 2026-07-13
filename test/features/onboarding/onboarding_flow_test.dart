import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/localization/app_translations.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/routing/deep_link_controller.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/core/theme/app_theme.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLocalStorage storage;
  late FakeAuthRepository authRepository;

  setUp(() {
    Get.testMode = true;
    storage = FakeLocalStorage();
    authRepository = FakeAuthRepository();
  });

  tearDown(() async {
    await authRepository.dispose();
    Get.reset();
  });

  testWidgets('first launch unauthenticated routes to onboarding', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(find.text('Someone there when you need them'), findsOneWidget);
    expect(find.byKey(const Key('onboarding-next')), findsOneWidget);
  });

  testWidgets('returning unauthenticated user routes to login', (tester) async {
    storage.setString(AppStorageKeys.onboardingCompleted, 'completed');

    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.login);
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets(
    'authenticated unverified and pending verification bypass onboarding',
    (tester) async {
      authRepository.state = const AuthSessionState(
        status: AuthGateStatus.registrationAwaitingVerification,
        pendingVerificationEmail: 'user@example.com',
      );

      await tester.pumpWidget(
        _Harness(storage: storage, repository: authRepository),
      );
      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.verifyEmail);
      expect(find.text('Verify email'), findsWidgets);
    },
  );

  testWidgets('verified user routes to existing authenticated destination', (
    tester,
  ) async {
    authRepository.state = const AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: AuthUser(
        id: 'user-1',
        email: 'user@example.com',
        isEmailVerified: true,
      ),
    );

    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.authComplete);
    expect(find.text('Authentication complete'), findsOneWidget);
  });

  testWidgets('active password recovery bypasses onboarding', (tester) async {
    authRepository.state = const AuthSessionState(
      status: AuthGateStatus.passwordRecovery,
      user: AuthUser(
        id: 'user-1',
        email: 'user@example.com',
        isEmailVerified: true,
      ),
      passwordRecovery: PasswordRecoveryState(
        status: PasswordRecoveryStatus.active,
        email: 'user@example.com',
      ),
    );

    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.resetPassword);
    expect(find.text('Choose a new password'), findsWidgets);
  });

  testWidgets('configuration error routes to configuration page', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        configurationValid: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.configuration);
    expect(find.text('Configuration required'), findsOneWidget);
  });

  testWidgets('onboarding supports next back skip and persistence', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('One account, two possibilities'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-back')));
    await tester.pumpAndSettle();
    expect(find.text('Someone there when you need them'), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(
      await storage.readString(AppStorageKeys.onboardingCompleted),
      'completed',
    );
    expect(Get.currentRoute, AppRoutes.login);
  });

  testWidgets('get started saves after final page', (tester) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    expect(find.text('Follow the mission with confidence'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-start')));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.login);
  });

  testWidgets('onboarding storage error shows retry without navigating', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    storage.throwOnWrite = true;
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(
      find.text(
        'Could not save onboarding. Check storage access and try again.',
      ),
      findsOneWidget,
    );

    storage.throwOnWrite = false;
    await tester.tap(find.byKey(const Key('onboarding-retry')));
    await tester.pumpAndSettle();
    expect(Get.currentRoute, AppRoutes.login);
  });

  testWidgets('Arabic RTL dark large text and small viewport render', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        locale: const Locale('ar', 'EG'),
        themeMode: ThemeMode.dark,
        textScaler: const TextScaler.linear(1.25),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('شخص يصل للمكان عندما تحتاج'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.text('شخص يصل للمكان عندما تحتاج')),
      ),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });
}

final class _Harness extends StatelessWidget {
  const _Harness({
    required this.storage,
    required this.repository,
    this.configurationValid = true,
    this.locale = const Locale('en', 'US'),
    this.themeMode = ThemeMode.light,
    this.textScaler = TextScaler.noScaling,
  });

  final FakeLocalStorage storage;
  final FakeAuthRepository repository;
  final bool configurationValid;
  final Locale locale;
  final ThemeMode themeMode;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: GetMaterialApp(
        initialBinding: BindingsBuilder(() {
          final authGate = AuthGateController(
            useCases: AuthUseCases(repository),
            configurationValid: configurationValid,
          );
          Get.put<AppLocalStorage>(storage, permanent: true);
          Get.put<AuthRepository>(repository, permanent: true);
          Get.put(AuthUseCases(repository), permanent: true);
          Get.put(NetworkStatusController.alwaysOnline(), permanent: true);
          Get.put(authGate, permanent: true);
          Get.put<List<String>>(['SUPABASE_URL'], permanent: true);
          Get.put(
            DeepLinkController.disabled(
              config: const AppConfig(
                supabaseUrl: 'https://project.supabase.co',
                supabaseAnonKey: 'anon',
                deepLinkScheme: 'spotter',
                emailVerificationRedirectUrl: 'spotter://auth/verify-email',
                passwordRecoveryRedirectUrl: 'spotter://auth/reset-password',
              ),
              authGateController: authGate,
            ),
            permanent: true,
          );
        }),
        initialRoute: AppRoutes.launch,
        getPages: AppRoutes.pages(),
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: const Locale('en', 'US'),
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
      ),
    );
  }
}
