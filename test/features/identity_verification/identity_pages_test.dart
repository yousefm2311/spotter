import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/localization/app_translations.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';
import 'package:spotter/src/features/identity_verification/presentation/pages/identity_pages.dart';

import 'fake_identity_repositories.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets('processing page has no fake continue button', (tester) async {
    final repository = FakeIdentityVerificationRepository()
      ..verification = fakeVerification(VerificationStatus.ocrProcessing);
    Get.put(
      IdentityStatusController(
        getCurrent: GetCurrentIdentityVerification(repository),
        observe: ObserveIdentityVerification(repository),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: const IdentityProcessingPage(
          titleKey: 'identity.ocr.processingTitle',
          bodyKey: 'identity.ocr.processingBody',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('data review shows provider boundary instead of confirm', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: const IdentityDataReviewPage(),
      ),
    );

    expect(find.text('Confirm review'), findsNothing);
    expect(find.textContaining('temporarily unavailable'), findsOneWidget);
  });
}
