import 'dart:async';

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
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';
import '../profile/fake_profile_repositories.dart';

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
    'completed direct onboarding access routes away without page one',
    (tester) async {
      storage.setString(AppStorageKeys.onboardingCompleted, 'completed');

      await tester.pumpWidget(
        _Harness(
          storage: storage,
          repository: authRepository,
          initialRoute: AppRoutes.onboarding,
        ),
      );
      await tester.pump();

      expect(find.text('Someone there when you need them'), findsNothing);

      await tester.pumpAndSettle();

      expect(Get.currentRoute, AppRoutes.login);
      expect(find.text('Someone there when you need them'), findsNothing);
    },
  );

  testWidgets('incomplete direct onboarding access renders first page', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        initialRoute: AppRoutes.onboarding,
      ),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(find.text('Someone there when you need them'), findsOneWidget);
  });

  testWidgets('direct onboarding read failure stays put and retries', (
    tester,
  ) async {
    storage.throwOnRead = true;

    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        initialRoute: AppRoutes.onboarding,
      ),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(
      find.text(
        'Could not check onboarding status. Check storage access and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Someone there when you need them'), findsNothing);

    storage.throwOnRead = false;
    await tester.tap(find.byKey(const Key('onboarding-status-retry')));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.onboarding);
    expect(find.text('Someone there when you need them'), findsOneWidget);
  });

  testWidgets('direct onboarding waits for status without first page flicker', (
    tester,
  ) async {
    storage.readGate = Completer<void>();

    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        initialRoute: AppRoutes.onboarding,
      ),
    );
    await tester.pump();

    expect(find.text('Preparing Spotter'), findsOneWidget);
    expect(find.text('Someone there when you need them'), findsNothing);

    storage.readGate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Someone there when you need them'), findsOneWidget);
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

  testWidgets('verified user without onboarding routes to onboarding', (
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

    expect(Get.currentRoute, AppRoutes.onboarding);
  });

  testWidgets('verified onboarded user routes to profile destination', (
    tester,
  ) async {
    storage.setString(AppStorageKeys.onboardingCompleted, 'completed');
    authRepository.state = const AuthSessionState(
      status: AuthGateStatus.authenticatedVerified,
      user: AuthUser(
        id: 'user-1',
        email: 'user@example.com',
        isEmailVerified: true,
      ),
    );

    await tester.pumpWidget(
      _Harness(
        storage: storage,
        repository: authRepository,
        onboardingCompletedForAccess: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.profile);
    expect(find.text('Profile'), findsOneWidget);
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

  testWidgets('rapid next and back taps only advance one page at a time', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    expect(find.text('One account, two possibilities'), findsOneWidget);
    expect(find.text('Follow the mission with confidence'), findsNothing);

    await tester.tap(find.byKey(const Key('onboarding-back')));
    await tester.tap(find.byKey(const Key('onboarding-back')));
    await tester.pumpAndSettle();

    expect(find.text('Someone there when you need them'), findsOneWidget);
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

  testWidgets('rapid get started persists once', (tester) async {
    await tester.pumpWidget(
      _Harness(storage: storage, repository: authRepository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('onboarding-start')));
    await tester.tap(
      find.byKey(const Key('onboarding-start')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(storage.writeStringCalls, 1);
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
    this.initialRoute = AppRoutes.launch,
    this.onboardingCompletedForAccess = false,
  });

  final FakeLocalStorage storage;
  final FakeAuthRepository repository;
  final bool configurationValid;
  final Locale locale;
  final ThemeMode themeMode;
  final TextScaler textScaler;
  final String initialRoute;
  final bool onboardingCompletedForAccess;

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
          Get.put(
            OnboardingAccessController(completed: onboardingCompletedForAccess),
            permanent: true,
          );
          Get.put<ProfileRepository>(FakeProfileRepository(), permanent: true);
          Get.put<SavedPlacesRepository>(
            FakeSavedPlacesRepository(),
            permanent: true,
          );
          Get.put<DevicesRepository>(FakeDevicesRepository(), permanent: true);
          Get.put<SecurityRepository>(
            FakeSecurityRepository(),
            permanent: true,
          );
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
        initialRoute: initialRoute,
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
