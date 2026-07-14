import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/identity_verification/domain/entities/identity_entities.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/sensitive_screen_controller.dart';

final class IdentityOverviewPage extends GetView<IdentityOverviewController> {
  const IdentityOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.overview.title',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            _StatusPill(verification: controller.verification.value),
            _InfoBlock(
              titleKey: 'identity.overview.whyTitle',
              bodyKey: 'identity.overview.whyBody',
            ),
            _InfoBlock(
              titleKey: 'identity.overview.collectTitle',
              bodyKey: 'identity.overview.collectBody',
            ),
            _InfoBlock(
              titleKey: 'identity.overview.privacyTitle',
              bodyKey: 'identity.overview.privacyBody',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: controller.state.value == IdentityViewState.submitting
                  ? null
                  : controller.startOrContinue,
              child: Text(_overviewAction(controller.verification.value).tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityAccessGatePage
    extends GetView<IdentityAccessGateController> {
  const IdentityAccessGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(
          () => _IdentityBody(
            state: controller.state.value,
            errorKey: controller.errorKey.value,
            onRetry: () => controller.resolve(
              Get.parameters['requested'] ??
                  (Get.arguments is String
                      ? Get.arguments as String
                      : AppRoutes.identity),
            ),
            children: const [],
          ),
        ),
      ),
    );
  }
}

final class IdentityConsentPage extends GetView<IdentityConsentController> {
  const IdentityConsentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.consent.title',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            Text('identity.consent.body'.tr),
            const SizedBox(height: 12),
            _ConsentTile(controller.document, 'identity.consent.document'),
            _ConsentTile(controller.ocr, 'identity.consent.ocr'),
            _ConsentTile(controller.biometric, 'identity.consent.biometric'),
            _ConsentTile(controller.liveness, 'identity.consent.liveness'),
            _ConsentTile(controller.face, 'identity.consent.face'),
            _ConsentTile(controller.manual, 'identity.consent.manual'),
            _ConsentTile(controller.retention, 'identity.consent.retention'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: controller.allAccepted ? controller.submit : null,
              child: Text('identity.actions.acceptConsent'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityDocumentPage extends StatelessWidget {
  const IdentityDocumentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.document.title',
      child: _IdentityBody(
        state: IdentityViewState.ready,
        children: [
          _InfoBlock(
            titleKey: 'identity.document.supportedTitle',
            bodyKey: 'identity.document.supportedBody',
          ),
          _InstructionList(
            keys: const [
              'identity.document.original',
              'identity.document.glare',
              'identity.document.corners',
              'identity.document.background',
              'identity.document.noScreenshots',
            ],
          ),
          FilledButton(
            onPressed: () => Get.toNamed(AppRoutes.identityDocumentFront),
            child: Text('identity.actions.continue'.tr),
          ),
        ],
      ),
    );
  }
}

final class IdentityDocumentCapturePage
    extends GetView<DocumentCaptureController> {
  const IdentityDocumentCapturePage({required this.side, super.key});

  final IdentityDocumentSide side;

  @override
  Widget build(BuildContext context) {
    final isFront = side == IdentityDocumentSide.front;
    return _IdentityScaffold(
      titleKey: isFront
          ? 'identity.capture.frontTitle'
          : 'identity.capture.backTitle',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            _CaptureFrame(
              labelKey: isFront
                  ? 'identity.capture.frontFrame'
                  : 'identity.capture.backFrame',
            ),
            const SizedBox(height: 16),
            Text('identity.capture.cameraOnly'.tr),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: controller.state.value == IdentityViewState.submitting
                  ? null
                  : () => controller.capture(side),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text('identity.actions.capture'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityDocumentReviewPage
    extends GetView<DocumentCaptureController> {
  const IdentityDocumentReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.review.title',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            _InfoBlock(
              titleKey: 'identity.review.documentsTitle',
              bodyKey: 'identity.review.documentsBody',
            ),
            OutlinedButton(
              onPressed: () => Get.offNamed(AppRoutes.identityDocumentFront),
              child: Text('identity.actions.retakeFront'.tr),
            ),
            OutlinedButton(
              onPressed: () => Get.offNamed(AppRoutes.identityDocumentBack),
              child: Text('identity.actions.retakeBack'.tr),
            ),
            FilledButton(
              onPressed: controller.submitForOcr,
              child: Text('identity.actions.uploadDocuments'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityProcessingPage extends StatelessWidget {
  const IdentityProcessingPage({
    required this.titleKey,
    required this.bodyKey,
    super.key,
  });

  final String titleKey;
  final String bodyKey;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<IdentityStatusController>();
    return _IdentityScaffold(
      titleKey: titleKey,
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 18),
            Text(bodyKey.tr, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            _StatusPill(verification: controller.verification.value),
          ],
        ),
      ),
    );
  }
}

final class IdentityDataReviewPage extends StatelessWidget {
  const IdentityDataReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.ocr.reviewTitle',
      child: _IdentityBody(
        state: IdentityViewState.ready,
        children: [
          _InfoBlock(
            titleKey: 'identity.ocr.maskedTitle',
            bodyKey: 'identity.ocr.maskedBody',
          ),
          _InlineNotice(message: 'identity.status.providerBody'.tr),
        ],
      ),
    );
  }
}

final class IdentityFaceIntroPage extends StatelessWidget {
  const IdentityFaceIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.face.title',
      child: _IdentityBody(
        state: IdentityViewState.ready,
        children: [
          _InstructionList(
            keys: const [
              'identity.face.lighting',
              'identity.face.position',
              'identity.face.privacy',
              'identity.face.noGallery',
            ],
          ),
          FilledButton(
            onPressed: () => Get.toNamed(AppRoutes.identityFaceCapture),
            child: Text('identity.actions.continue'.tr),
          ),
        ],
      ),
    );
  }
}

final class IdentityFaceCapturePage
    extends GetView<FaceVerificationController> {
  const IdentityFaceCapturePage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.face.captureTitle',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            _CaptureFrame(labelKey: 'identity.face.frame'),
            const SizedBox(height: 16),
            Text('identity.face.providerBoundary'.tr),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: controller.start,
              child: Text('identity.actions.startLiveness'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityStatusPage extends GetView<IdentityStatusController> {
  const IdentityStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _IdentityScaffold(
      titleKey: 'identity.status.title',
      child: Obx(
        () => _IdentityBody(
          state: controller.state.value,
          errorKey: controller.errorKey.value,
          onRetry: controller.load,
          children: [
            _StatusPill(verification: controller.verification.value),
            _InfoBlock(
              titleKey: 'identity.status.currentTitle',
              bodyKey: _statusBody(controller.verification.value?.status),
            ),
            FilledButton(
              onPressed: () => Get.offNamed(AppRoutes.profile),
              child: Text('identity.actions.backToProfile'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class IdentityResubmitPage extends StatelessWidget {
  const IdentityResubmitPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const IdentityOverviewPage();
  }
}

final class IdentityExpiredPage extends StatelessWidget {
  const IdentityExpiredPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const IdentityOverviewPage();
  }
}

final class _IdentityScaffold extends StatelessWidget {
  const _IdentityScaffold({required this.titleKey, required this.child});

  final String titleKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _SensitiveScreenScope(
      child: Scaffold(
        appBar: AppBar(title: Text(titleKey.tr)),
        body: SafeArea(child: child),
      ),
    );
  }
}

final class _SensitiveScreenScope extends StatefulWidget {
  const _SensitiveScreenScope({required this.child});

  final Widget child;

  @override
  State<_SensitiveScreenScope> createState() => _SensitiveScreenScopeState();
}

final class _SensitiveScreenScopeState extends State<_SensitiveScreenScope> {
  SensitiveScreenController? _controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<SensitiveScreenController>()) {
      _controller = Get.find<SensitiveScreenController>();
      _controller!.enter();
    }
  }

  @override
  void dispose() {
    _controller?.leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

final class _IdentityBody extends StatelessWidget {
  const _IdentityBody({
    required this.state,
    required this.children,
    this.errorKey,
    this.onRetry,
  });

  final IdentityViewState state;
  final String? errorKey;
  final VoidCallback? onRetry;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (state == IdentityViewState.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state == IdentityViewState.error && errorKey != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(errorKey!.tr, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: Text('onboarding.actions.retry'.tr),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (errorKey != null) _InlineNotice(message: errorKey!.tr),
        ...children,
      ],
    );
  }
}

final class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.titleKey, required this.bodyKey});

  final String titleKey;
  final String bodyKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titleKey.tr, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(bodyKey.tr),
        ],
      ),
    );
  }
}

final class _InstructionList extends StatelessWidget {
  const _InstructionList({required this.keys});

  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final key in keys)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline),
            title: Text(key.tr),
          ),
      ],
    );
  }
}

final class _ConsentTile extends StatelessWidget {
  const _ConsentTile(this.value, this.titleKey);

  final RxBool value;
  final String titleKey;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => CheckboxListTile(
        value: value.value,
        onChanged: (next) => value.value = next ?? false,
        title: Text(titleKey.tr),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }
}

final class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.verification});

  final IdentityVerification? verification;

  @override
  Widget build(BuildContext context) {
    final status = verification?.status ?? VerificationStatus.notStarted;
    return _InlineNotice(message: 'identity.status.${status.name}'.tr);
  }
}

final class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Text(message),
    );
  }
}

final class _CaptureFrame extends StatelessWidget {
  const _CaptureFrame({required this.labelKey});

  final String labelKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: labelKey.tr,
      child: AspectRatio(
        aspectRatio: 1.58,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary,
              width: 2,
            ),
          ),
          child: Center(child: Text(labelKey.tr, textAlign: TextAlign.center)),
        ),
      ),
    );
  }
}

String _overviewAction(IdentityVerification? verification) {
  return switch (verification?.status) {
    VerificationStatus.rejected ||
    VerificationStatus.resubmissionRequired => 'identity.actions.resubmit',
    VerificationStatus.expired => 'identity.actions.reverify',
    VerificationStatus.verified => 'identity.actions.viewStatus',
    VerificationStatus.notStarted || null => 'identity.actions.start',
    _ => 'identity.actions.continue',
  };
}

String _statusBody(VerificationStatus? status) {
  return switch (status) {
    VerificationStatus.providerUnavailable => 'identity.status.providerBody',
    VerificationStatus.pendingManualReview => 'identity.status.manualBody',
    VerificationStatus.verified => 'identity.status.verifiedBody',
    VerificationStatus.rejected => 'identity.status.rejectedBody',
    VerificationStatus.expired => 'identity.status.expiredBody',
    _ => 'identity.status.processingBody',
  };
}
