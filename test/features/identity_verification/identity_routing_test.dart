import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/result/result.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/core/routing/identity_route_middleware.dart';
import 'package:spotter/src/features/auth/domain/auth_models.dart';
import 'package:spotter/src/features/auth/domain/auth_use_cases.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/repositories/identity_repositories.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';
import 'package:spotter/src/features/identity_verification/presentation/pages/identity_pages.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';
import 'package:spotter/src/features/profile/domain/usecases/profile_usecases.dart';

import '../auth/fake_auth_repository.dart';
import '../profile/fake_profile_repositories.dart';
import 'fake_identity_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  test('server step policy denies direct data review skipping', () {
    final access = IdentityAccessController(
      getCurrent: GetCurrentIdentityVerification(
        FakeIdentityVerificationRepository()
          ..verification = fakeVerification(
            VerificationStatus.documentBackRequired,
          ),
      ),
    );

    expect(
      access.allows(
        AppRoutes.identityDataReview,
        fakeVerification(VerificationStatus.documentBackRequired),
      ),
      isFalse,
    );
    expect(
      access.routeFor(
        fakeVerification(VerificationStatus.documentBackRequired),
      ),
      AppRoutes.identityDocumentBack,
    );
  });

  test(
    'state machine never maps provider unavailable to fake OCR or liveness',
    () {
      final step = const IdentityStateMachine().stepForStatus(
        VerificationStatus.providerUnavailable,
      );

      expect(step, VerificationStep.providerUnavailable);
      expect(routeForStep(step), AppRoutes.identityStatus);
    },
  );

  test(
    'identity middleware fails closed when profile access is not registered',
    () {
      final authRepo = FakeAuthRepository()
        ..state = const AuthSessionState(
          status: AuthGateStatus.authenticatedVerified,
          user: AuthUser(
            id: 'user-1',
            email: 'user@example.com',
            isEmailVerified: true,
          ),
        );
      final gate = Get.put(
        AuthGateController(
          useCases: AuthUseCases(authRepo),
          configurationValid: true,
        ),
      );
      gate.applySessionState(
        const AuthSessionState(
          status: AuthGateStatus.authenticatedVerified,
          user: AuthUser(
            id: 'user-1',
            email: 'user@example.com',
            isEmailVerified: true,
          ),
        ),
      );
      Get.put(OnboardingAccessController(completed: true));

      final redirect = IdentityRouteMiddleware().redirect(
        AppRoutes.identityDocumentFront,
      );

      expect(redirect?.name, AppRoutes.configuration);
    },
  );

  testWidgets('cold start direct data review resolves through access gate', (
    tester,
  ) async {
    final repository = _GateRepository(
      fakeVerification(VerificationStatus.documentBackRequired),
    );

    await tester.pumpWidget(
      _IdentityRoutingHarness(
        repository: repository,
        initialRoute: _startRoute,
      ),
    );
    Get.toNamed(AppRoutes.identityDataReview);
    await tester.pumpAndSettle();

    expect(find.text('data-review'), findsNothing);
    expect(Get.currentRoute, AppRoutes.identityDocumentBack);
    expect(find.text('document-back'), findsOneWidget);
  });

  testWidgets('cold start direct document back waits while access loads', (
    tester,
  ) async {
    final completer = Completer<AppResult<IdentityVerification>>();
    final repository = _GateRepository.delayed(completer);

    await tester.pumpWidget(
      _IdentityRoutingHarness(
        repository: repository,
        initialRoute: _startRoute,
      ),
    );
    Get.toNamed(AppRoutes.identityDocumentBack);
    await tester.pump();

    expect(Get.currentRoute, startsWith(AppRoutes.identityAccessGate));
    expect(find.text('document-back'), findsNothing);

    completer.complete(
      AppSuccess(fakeVerification(VerificationStatus.documentBackRequired)),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.identityDocumentBack);
    expect(find.text('document-back'), findsOneWidget);
  });

  testWidgets('access load failure does not render requested sensitive page', (
    tester,
  ) async {
    final repository = _GateRepository.failure();

    await tester.pumpWidget(
      _IdentityRoutingHarness(
        repository: repository,
        initialRoute: _startRoute,
      ),
    );
    Get.toNamed(AppRoutes.identityFaceCapture);
    await tester.pumpAndSettle();

    expect(Get.currentRoute, startsWith(AppRoutes.identityAccessGate));
    expect(find.text('face-capture'), findsNothing);
  });

  testWidgets('user switch while access resolution is running is rejected', (
    tester,
  ) async {
    final completer = Completer<AppResult<IdentityVerification>>();
    final authRepository = FakeAuthRepository()
      ..state = const AuthSessionState(
        status: AuthGateStatus.authenticatedVerified,
        user: AuthUser(
          id: 'user-1',
          email: 'one@example.com',
          isEmailVerified: true,
        ),
      );

    await tester.pumpWidget(
      _IdentityRoutingHarness(
        authRepository: authRepository,
        repository: _GateRepository.delayed(completer),
        initialRoute: _startRoute,
      ),
    );
    Get.toNamed(AppRoutes.identityDocumentBack);
    await tester.pump();

    Get.find<AuthGateController>().applySessionState(
      const AuthSessionState(
        status: AuthGateStatus.authenticatedVerified,
        user: AuthUser(
          id: 'user-2',
          email: 'two@example.com',
          isEmailVerified: true,
        ),
      ),
    );
    completer.complete(
      AppSuccess(fakeVerification(VerificationStatus.documentBackRequired)),
    );
    await tester.pumpAndSettle();

    expect(Get.currentRoute, startsWith(AppRoutes.identityAccessGate));
    expect(find.text('document-back'), findsNothing);
  });

  testWidgets('requested route opens only when it equals server step', (
    tester,
  ) async {
    await tester.pumpWidget(
      _IdentityRoutingHarness(
        repository: _GateRepository(
          fakeVerification(VerificationStatus.documentBackRequired),
        ),
        initialRoute: _startRoute,
      ),
    );
    Get.toNamed(AppRoutes.identityDocumentBack);
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.identityDocumentBack);
    expect(find.text('document-back'), findsOneWidget);
  });
}

const _startRoute = '/test-start';

final class _GateRepository implements IdentityVerificationRepository {
  _GateRepository(IdentityVerification value)
    : _delayed = null,
      _failure = false {
    verification = value;
  }

  _GateRepository.delayed(this._delayed) : _failure = false;

  _GateRepository.failure() : _delayed = null, _failure = true;

  final Completer<AppResult<IdentityVerification>>? _delayed;
  final bool _failure;
  IdentityVerification verification = fakeVerification(
    VerificationStatus.notStarted,
  );

  @override
  Future<AppResult<IdentityVerification>> getCurrentVerification() {
    if (_failure) {
      return Future.value(
        const AppFailureResult(
          AppFailure(
            kind: FailureKind.server,
            messageKey: 'identity.errors.serverFailure',
          ),
        ),
      );
    }
    return _delayed?.future ?? Future.value(AppSuccess(verification));
  }

  @override
  Future<AppResult<IdentityVerification>> startVerification({
    required String idempotencyKey,
  }) async => AppSuccess(verification);

  @override
  Future<AppResult<IdentityVerification>> recordConsent({
    required String verificationId,
    required VerificationConsent consent,
    required String idempotencyKey,
  }) async => AppSuccess(verification);

  @override
  Future<AppResult<IdentityVerification>> cancelDraftVerification({
    required String verificationId,
  }) async => AppSuccess(verification);

  @override
  Future<AppResult<IdentityVerification>> createResubmissionAttempt({
    required String verificationId,
    required String idempotencyKey,
  }) async => AppSuccess(verification);

  @override
  Future<AppResult<List<IdentityVerification>>> getVerificationHistory() async {
    return AppSuccess([verification]);
  }

  @override
  Stream<IdentityVerification> observeVerificationStatus(
    String verificationId,
  ) {
    return const Stream.empty();
  }

  @override
  Future<AppResult<IdentityVerification>> resumeVerification() async {
    return AppSuccess(verification);
  }

  @override
  Future<AppResult<IdentityVerification>> submitExtractedDataReview({
    required String verificationId,
    required List<IdentityDataCorrection> corrections,
    required String idempotencyKey,
  }) async => AppSuccess(verification);

  @override
  Future<AppResult<IdentityVerification>> submitVerification({
    required String verificationId,
    required String idempotencyKey,
  }) async => AppSuccess(verification);
}

final class _IdentityRoutingHarness extends StatelessWidget {
  const _IdentityRoutingHarness({
    required this.repository,
    required this.initialRoute,
    this.authRepository,
  });

  final IdentityVerificationRepository repository;
  final String initialRoute;
  final FakeAuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialBinding: BindingsBuilder(() {
        final authRepo =
            authRepository ??
            (FakeAuthRepository()
              ..state = const AuthSessionState(
                status: AuthGateStatus.authenticatedVerified,
                user: AuthUser(
                  id: 'user-1',
                  email: 'user@example.com',
                  isEmailVerified: true,
                ),
              ));
        final gate = AuthGateController(
          useCases: AuthUseCases(authRepo),
          configurationValid: true,
        );
        Get.put(gate, permanent: true);
        Get.put(OnboardingAccessController(completed: true), permanent: true);
        Get.put(GetMyProfile(FakeProfileRepository()), permanent: true);
        Get.put(
          IdentityAccessController(
            getCurrent: GetCurrentIdentityVerification(repository),
          ),
          permanent: true,
        );
      }),
      initialRoute: initialRoute,
      getPages: [
        GetPage(
          name: _startRoute,
          page: () => const Scaffold(body: Text('start')),
        ),
        GetPage(
          name: AppRoutes.identityAccessGate,
          page: IdentityAccessGatePage.new,
          binding: BindingsBuilder(() {
            Get.put(
              IdentityAccessGateController(
                access: Get.find<IdentityAccessController>(),
              ),
            );
          }),
          middlewares: [IdentityRouteMiddleware()],
        ),
        _page(AppRoutes.identity, 'identity'),
        _page(AppRoutes.identityDocumentFront, 'document-front'),
        _page(AppRoutes.identityDocumentBack, 'document-back'),
        _page(AppRoutes.identityDataReview, 'data-review'),
        _page(AppRoutes.identityFaceCapture, 'face-capture'),
        _page(AppRoutes.identityStatus, 'status'),
      ],
    );
  }

  GetPage<dynamic> _page(String route, String label) {
    return GetPage(
      name: route,
      page: () => Scaffold(body: Text(label)),
      middlewares: [IdentityRouteMiddleware()],
    );
  }
}
