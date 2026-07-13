import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/network/network_status_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/launch_controller.dart';
import 'package:spotter/src/features/onboarding/presentation/widgets/spotter_mark.dart';

final class LaunchPage extends GetView<LaunchController> {
  const LaunchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const _LaunchOfflineBanner(),
              const Spacer(),
              const SpotterMark(),
              const SizedBox(height: 28),
              Obx(() {
                if (controller.state.value == LaunchState.storageError ||
                    controller.state.value == LaunchState.unknownError) {
                  return _LaunchError(
                    message: (controller.errorKey.value ?? 'launch.error').tr,
                    onRetry: controller.resolve,
                  );
                }
                return Semantics(
                  label: 'launch.loading'.tr,
                  liveRegion: true,
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'launch.loading'.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                );
              }),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

final class _LaunchError extends StatelessWidget {
  const _LaunchError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            child: Text('onboarding.actions.retry'.tr),
          ),
        ],
      ),
    );
  }
}

final class _LaunchOfflineBanner extends StatelessWidget {
  const _LaunchOfflineBanner();

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkStatusController>();
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      if (network.isOnline.value) {
        return const SizedBox.shrink();
      }
      return DecoratedBox(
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
      );
    });
  }
}
