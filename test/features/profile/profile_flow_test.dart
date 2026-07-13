import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/localization/app_translations.dart';
import 'package:spotter/src/core/localization/locale_controller.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/routing/profile_route_middleware.dart';
import 'package:spotter/src/core/storage/app_storage.dart';
import 'package:spotter/src/core/theme/app_theme.dart';
import 'package:spotter/src/core/theme/theme_controller.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_repository.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';
import 'package:spotter/src/features/profile/domain/repositories/profile_repositories.dart';
import 'package:spotter/src/features/profile/presentation/bindings/profile_binding.dart';
import 'package:spotter/src/features/profile/presentation/pages/profile_pages.dart';

import '../../fakes/fake_storage.dart';
import '../auth/fake_auth_repository.dart';
import 'fake_profile_repositories.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeLocalStorage storage;
  late FakeProfileRepository profileRepository;
  late FakeSavedPlacesRepository savedPlacesRepository;
  late FakeDevicesRepository devicesRepository;
  late FakeSecurityRepository securityRepository;

  setUp(() {
    Get.testMode = true;
    authRepository = FakeAuthRepository();
    storage = FakeLocalStorage();
    profileRepository = FakeProfileRepository();
    savedPlacesRepository = FakeSavedPlacesRepository();
    devicesRepository = FakeDevicesRepository();
    securityRepository = FakeSecurityRepository();
  });

  tearDown(() async {
    await authRepository.dispose();
    Get.reset();
  });

  testWidgets('profile page renders private account state', (tester) async {
    await tester.pumpWidget(
      _Harness(
        authRepository: authRepository,
        storage: storage,
        profileRepository: profileRepository,
        savedPlacesRepository: savedPlacesRepository,
        devicesRepository: devicesRepository,
        securityRepository: securityRepository,
      ),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.profile);
    expect(find.text('Test User'), findsOneWidget);
    expect(find.text('Execution eligibility'), findsOneWidget);
    expect(find.text('Saved places'), findsOneWidget);
  });

  testWidgets('edit profile renders safe editable fields', (tester) async {
    await tester.pumpWidget(
      _Harness(
        authRepository: authRepository,
        storage: storage,
        profileRepository: profileRepository,
        savedPlacesRepository: savedPlacesRepository,
        devicesRepository: devicesRepository,
        securityRepository: securityRepository,
        initialRoute: AppRoutes.editProfile,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Full name'), findsOneWidget);
    expect(find.text('Short bio'), findsOneWidget);
  });

  testWidgets('saved places empty state and create form work', (tester) async {
    await tester.pumpWidget(
      _Harness(
        authRepository: authRepository,
        storage: storage,
        profileRepository: profileRepository,
        savedPlacesRepository: savedPlacesRepository,
        devicesRepository: devicesRepository,
        securityRepository: securityRepository,
        initialRoute: AppRoutes.savedPlaces,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No saved places yet.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('saved-place-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Label'), 'Home');
    await tester.enterText(
      find.widgetWithText(TextField, 'Address line'),
      'Street',
    );
    await tester.enterText(find.widgetWithText(TextField, 'City'), 'Cairo');
    await tester.enterText(
      find.widgetWithText(TextField, 'Governorate'),
      'Cairo',
    );
    await tester.tap(find.byKey(const Key('saved-place-save')));
    await tester.pumpAndSettle();

    expect(savedPlacesRepository.places, hasLength(1));
    expect(Get.currentRoute, AppRoutes.savedPlaces);
  });

  testWidgets('devices and security pages render actions', (tester) async {
    await tester.pumpWidget(
      _Harness(
        authRepository: authRepository,
        storage: storage,
        profileRepository: profileRepository,
        savedPlacesRepository: savedPlacesRepository,
        devicesRepository: devicesRepository,
        securityRepository: securityRepository,
        initialRoute: AppRoutes.devices,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget);
  });

  testWidgets('profile supports Arabic RTL and dark theme', (tester) async {
    await tester.pumpWidget(
      _Harness(
        authRepository: authRepository,
        storage: storage,
        profileRepository: profileRepository,
        savedPlacesRepository: savedPlacesRepository,
        devicesRepository: devicesRepository,
        securityRepository: securityRepository,
        locale: const Locale('ar', 'EG'),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الملف الشخصي'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('الملف الشخصي'))),
      TextDirection.rtl,
    );
  });

  testWidgets('direct profile access is protected for unauthenticated users', (
    tester,
  ) async {
    final gate = AuthGateController(
      useCases: AuthUseCases(authRepository),
      configurationValid: true,
    );
    gate.applySessionState(
      const AuthSessionState(status: AuthGateStatus.unauthenticated),
    );
    Get.put(gate);

    final redirect = ProfileRouteMiddleware().redirect(AppRoutes.profile);

    expect(redirect?.name, AppRoutes.login);
  });
}

final class _Harness extends StatelessWidget {
  const _Harness({
    required this.authRepository,
    required this.storage,
    required this.profileRepository,
    required this.savedPlacesRepository,
    required this.devicesRepository,
    required this.securityRepository,
    this.initialRoute = AppRoutes.profile,
    this.locale = const Locale('en', 'US'),
    this.themeMode = ThemeMode.light,
  });

  final FakeAuthRepository authRepository;
  final FakeLocalStorage storage;
  final FakeProfileRepository profileRepository;
  final FakeSavedPlacesRepository savedPlacesRepository;
  final FakeDevicesRepository devicesRepository;
  final FakeSecurityRepository securityRepository;
  final String initialRoute;
  final Locale locale;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialBinding: BindingsBuilder(() {
        authRepository.state = const AuthSessionState(
          status: AuthGateStatus.authenticatedVerified,
          user: AuthUser(
            id: 'user-1',
            email: 'user@example.com',
            isEmailVerified: true,
          ),
        );
        final gate = AuthGateController(
          useCases: AuthUseCases(authRepository),
          configurationValid: true,
        );
        gate.applySessionState(authRepository.state);
        Get.put<AppLocalStorage>(storage, permanent: true);
        Get.put<AuthRepository>(authRepository, permanent: true);
        Get.put(AuthUseCases(authRepository), permanent: true);
        Get.put(NetworkStatusController.alwaysOnline(), permanent: true);
        Get.put(ThemeController(storage, themeMode), permanent: true);
        Get.put(LocaleController(storage, locale), permanent: true);
        Get.put(OnboardingAccessController(completed: true), permanent: true);
        Get.put(gate, permanent: true);
        Get.put<ProfileRepository>(profileRepository, permanent: true);
        Get.put<SavedPlacesRepository>(savedPlacesRepository, permanent: true);
        Get.put<DevicesRepository>(devicesRepository, permanent: true);
        Get.put<SecurityRepository>(securityRepository, permanent: true);
      }),
      initialRoute: initialRoute,
      getPages: [
        GetPage(
          name: AppRoutes.profile,
          page: ProfilePage.new,
          binding: ProfileBinding(),
        ),
        GetPage(
          name: AppRoutes.editProfile,
          page: EditProfilePage.new,
          binding: EditProfileBinding(),
        ),
        GetPage(
          name: AppRoutes.savedPlaces,
          page: SavedPlacesPage.new,
          binding: SavedPlacesBinding(),
        ),
        GetPage(
          name: AppRoutes.newSavedPlace,
          page: SavedPlaceFormPage.new,
          binding: SavedPlacesBinding(),
        ),
        GetPage(
          name: AppRoutes.editSavedPlace,
          page: SavedPlaceFormPage.new,
          binding: SavedPlacesBinding(),
        ),
        GetPage(
          name: AppRoutes.devices,
          page: DevicesPage.new,
          binding: DevicesBinding(),
        ),
        GetPage(
          name: AppRoutes.security,
          page: SecurityPage.new,
          binding: SecurityBinding(),
        ),
        GetPage(
          name: AppRoutes.changePassword,
          page: ChangePasswordPage.new,
          binding: ChangePasswordBinding(),
        ),
        GetPage(
          name: AppRoutes.deleteAccount,
          page: AccountDeletionPage.new,
          binding: AccountDeletionBinding(),
        ),
      ],
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
    );
  }
}
