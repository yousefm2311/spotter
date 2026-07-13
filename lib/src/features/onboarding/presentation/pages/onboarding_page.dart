import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/widgets/onboarding_illustration.dart';
import 'package:spotter/src/features/onboarding/presentation/widgets/spotter_mark.dart';

final class OnboardingPage extends GetView<OnboardingController> {
  const OnboardingPage({super.key});

  static const _pages = [
    _OnboardingPageData(
      titleKey: 'onboarding.page1.title',
      bodyKey: 'onboarding.page1.body',
      illustration: OnboardingIllustrationKind.nearby,
    ),
    _OnboardingPageData(
      titleKey: 'onboarding.page2.title',
      bodyKey: 'onboarding.page2.body',
      illustration: OnboardingIllustrationKind.unified,
    ),
    _OnboardingPageData(
      titleKey: 'onboarding.page3.title',
      bodyKey: 'onboarding.page3.body',
      illustration: OnboardingIllustrationKind.mission,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) {
        if (controller.canGoBack) {
          controller.previous();
        }
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Obx(() {
              if (controller.isChecking ||
                  controller.state.value == OnboardingViewState.routingAway) {
                return const _OnboardingStatusSurface();
              }
              if (controller.state.value == OnboardingViewState.storageError &&
                  controller.errorKey.value == 'onboarding.errors.read') {
                return const _OnboardingFullError();
              }
              return Column(
                children: [
                  const _OnboardingTopBar(),
                  const _OnboardingOfflineBanner(),
                  Expanded(
                    child: PageView.builder(
                      controller: controller.pageController,
                      itemCount: _pages.length,
                      onPageChanged: controller.onPageChanged,
                      itemBuilder: (context, index) {
                        return _OnboardingStep(
                          data: _pages[index],
                          reduceMotion: reduceMotion,
                        );
                      },
                    ),
                  ),
                  const _OnboardingErrorBanner(),
                  const SizedBox(height: 16),
                  const _OnboardingProgress(),
                  const SizedBox(height: 18),
                  const _OnboardingActions(),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

final class _OnboardingPageData {
  const _OnboardingPageData({
    required this.titleKey,
    required this.bodyKey,
    required this.illustration,
  });

  final String titleKey;
  final String bodyKey;
  final OnboardingIllustrationKind illustration;
}

final class _OnboardingTopBar extends GetView<OnboardingController> {
  const _OnboardingTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SpotterMark(compact: true),
          const Spacer(),
          Obx(() {
            if (controller.pageIndex.value >=
                OnboardingController.pageCount - 1) {
              return const SizedBox(width: 76);
            }
            return TextButton(
              key: const Key('onboarding-skip'),
              onPressed: controller.canUsePageActions ? controller.skip : null,
              child: Text('onboarding.actions.skip'.tr),
            );
          }),
        ],
      ),
    );
  }
}

final class _OnboardingStep extends StatelessWidget {
  const _OnboardingStep({required this.data, required this.reduceMotion});

  final _OnboardingPageData data;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final illustrationHeight = (constraints.maxHeight * 0.42).clamp(
          132.0,
          230.0,
        );
        final child = SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: illustrationHeight,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: OnboardingIllustration(kind: data.illustration),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  data.titleKey.tr,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  data.bodyKey.tr,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(height: 1.45),
                ),
              ],
            ),
          ),
        );
        if (reduceMotion) {
          return child;
        }
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: child,
        );
      },
    );
  }
}

final class _OnboardingProgress extends GetView<OnboardingController> {
  const _OnboardingProgress();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final current = controller.pageIndex.value;
      return Semantics(
        label: 'onboarding.progress'.trParams({
          'current': '${current + 1}',
          'total': '3',
        }),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < OnboardingController.pageCount; index++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: index == current ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == current
                      ? scheme.primary
                      : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
      );
    });
  }
}

final class _OnboardingActions extends GetView<OnboardingController> {
  const _OnboardingActions();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = controller.pageIndex.value;
      final isLast = index == OnboardingController.pageCount - 1;
      final saving = controller.isSaving;
      final enabled = controller.canUsePageActions;
      return Row(
        children: [
          SizedBox(
            width: 96,
            child: TextButton(
              key: const Key('onboarding-back'),
              onPressed: controller.canGoBack ? controller.previous : null,
              child: Text('onboarding.actions.back'.tr),
            ),
          ),
          const Spacer(),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 132, minHeight: 48),
            child: FilledButton(
              key: Key(isLast ? 'onboarding-start' : 'onboarding-next'),
              style: FilledButton.styleFrom(minimumSize: const Size(132, 48)),
              onPressed: enabled ? controller.next : null,
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      isLast
                          ? 'onboarding.actions.getStarted'.tr
                          : 'onboarding.actions.next'.tr,
                    ),
            ),
          ),
        ],
      );
    });
  }
}

final class _OnboardingStatusSurface extends StatelessWidget {
  const _OnboardingStatusSurface();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: 'launch.loading'.tr,
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpotterMark(),
            const SizedBox(height: 28),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(height: 16),
            Text('launch.loading'.tr, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

final class _OnboardingFullError extends GetView<OnboardingController> {
  const _OnboardingFullError();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpotterMark(),
            const SizedBox(height: 24),
            Text(
              (controller.errorKey.value ?? 'onboarding.errors.read').tr,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.error),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('onboarding-status-retry'),
              onPressed: controller.retry,
              child: Text('onboarding.actions.retry'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

final class _OnboardingErrorBanner extends GetView<OnboardingController> {
  const _OnboardingErrorBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (controller.state.value != OnboardingViewState.storageError) {
        return const SizedBox.shrink();
      }
      return Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    (controller.errorKey.value ?? 'onboarding.errors.storage')
                        .tr,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
                TextButton(
                  key: const Key('onboarding-retry'),
                  onPressed: controller.retry,
                  child: Text('onboarding.actions.retry'.tr),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

final class _OnboardingOfflineBanner extends StatelessWidget {
  const _OnboardingOfflineBanner();

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkStatusController>();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (network.isOnline.value) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'auth.offline'.tr,
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ),
      );
    });
  }
}
