import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';

enum OnboardingViewState {
  initial,
  ready,
  changingPage,
  saving,
  completed,
  storageError,
}

final class OnboardingController extends GetxController {
  OnboardingController({
    required GetOnboardingStatus getOnboardingStatus,
    required CompleteOnboarding completeOnboarding,
    required AuthGateController authGateController,
  }) : _getOnboardingStatus = getOnboardingStatus,
       _completeOnboarding = completeOnboarding,
       _authGateController = authGateController;

  static const pageCount = 3;

  final GetOnboardingStatus _getOnboardingStatus;
  final CompleteOnboarding _completeOnboarding;
  final AuthGateController _authGateController;
  final pageController = PageController();
  final pageIndex = 0.obs;
  final state = OnboardingViewState.initial.obs;
  final errorKey = RxnString();
  bool _completionInFlight = false;

  bool get isSaving => state.value == OnboardingViewState.saving;
  bool get canGoBack => pageIndex.value > 0 && !isSaving;

  @override
  void onInit() {
    super.onInit();
    state.value = OnboardingViewState.ready;
    _guardCompletedDirectAccess();
  }

  Future<void> _guardCompletedDirectAccess() async {
    final result = await _getOnboardingStatus();
    result.when(
      success: (status) {
        if (status == OnboardingStatus.completed) {
          _authGateController.routeForCurrentState();
        }
      },
      failure: (_) {},
    );
  }

  Future<void> next() async {
    if (isSaving) {
      return;
    }
    if (pageIndex.value >= pageCount - 1) {
      await complete();
      return;
    }
    state.value = OnboardingViewState.changingPage;
    await pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
    state.value = OnboardingViewState.ready;
  }

  Future<void> previous() async {
    if (!canGoBack) {
      return;
    }
    state.value = OnboardingViewState.changingPage;
    await pageController.previousPage(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
    state.value = OnboardingViewState.ready;
  }

  void onPageChanged(int index) {
    pageIndex.value = index;
    if (state.value == OnboardingViewState.changingPage) {
      state.value = OnboardingViewState.ready;
    }
  }

  Future<void> skip() => complete();

  Future<void> retry() => complete();

  Future<void> complete() async {
    if (_completionInFlight) {
      return;
    }
    _completionInFlight = true;
    state.value = OnboardingViewState.saving;
    errorKey.value = null;
    final result = await _completeOnboarding();
    result.when(
      success: (_) {
        state.value = OnboardingViewState.completed;
        _authGateController.routeForCurrentState();
      },
      failure: (failure) {
        state.value = OnboardingViewState.storageError;
        errorKey.value = failure.messageKey;
      },
    );
    _completionInFlight = false;
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
