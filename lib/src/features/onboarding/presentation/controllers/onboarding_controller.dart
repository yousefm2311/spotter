import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';
import 'package:spotter/src/features/onboarding/domain/entities/onboarding_status.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:spotter/src/features/onboarding/domain/usecases/get_onboarding_status.dart';
import 'package:spotter/src/features/onboarding/presentation/controllers/onboarding_access_controller.dart';

enum OnboardingViewState {
  initial,
  checkingStatus,
  ready,
  changingPage,
  routingAway,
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
  bool _pageTransitionInFlight = false;
  bool _routeInFlight = false;

  bool get isSaving => state.value == OnboardingViewState.saving;
  bool get isChecking => state.value == OnboardingViewState.checkingStatus;
  bool get isTransitioning =>
      state.value == OnboardingViewState.changingPage ||
      _pageTransitionInFlight;
  bool get canGoBack => pageIndex.value > 0 && !isSaving && !isTransitioning;
  bool get canUsePageActions =>
      !isSaving &&
      !isChecking &&
      !isTransitioning &&
      state.value != OnboardingViewState.routingAway;

  @override
  void onInit() {
    super.onInit();
    checkStatus();
  }

  Future<void> checkStatus() async {
    if (_routeInFlight) {
      return;
    }
    state.value = OnboardingViewState.checkingStatus;
    errorKey.value = null;
    final result = await _getOnboardingStatus();
    result.when(
      success: (status) {
        if (status == OnboardingStatus.completed) {
          _routeAway();
        } else {
          state.value = OnboardingViewState.ready;
        }
      },
      failure: (failure) {
        state.value = OnboardingViewState.storageError;
        errorKey.value = failure.messageKey == 'onboarding.errors.storage'
            ? 'onboarding.errors.read'
            : failure.messageKey;
      },
    );
  }

  Future<void> next() async {
    if (!canUsePageActions) {
      return;
    }
    if (pageIndex.value >= pageCount - 1) {
      await complete();
      return;
    }
    await _animatePage(() {
      return pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> previous() async {
    if (!canGoBack) {
      return;
    }
    await _animatePage(() {
      return pageController.previousPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _animatePage(Future<void> Function() animate) async {
    if (_pageTransitionInFlight) {
      return;
    }
    _pageTransitionInFlight = true;
    state.value = OnboardingViewState.changingPage;
    try {
      await animate();
    } finally {
      _pageTransitionInFlight = false;
      if (!isSaving && state.value == OnboardingViewState.changingPage) {
        state.value = OnboardingViewState.ready;
      }
    }
  }

  void onPageChanged(int index) {
    pageIndex.value = index;
    if (!_pageTransitionInFlight &&
        state.value == OnboardingViewState.changingPage) {
      state.value = OnboardingViewState.ready;
    }
  }

  Future<void> skip() => complete();

  Future<void> retry() {
    if (state.value == OnboardingViewState.storageError &&
        errorKey.value == 'onboarding.errors.read') {
      return checkStatus();
    }
    return complete();
  }

  Future<void> complete() async {
    if (_completionInFlight ||
        isChecking ||
        isTransitioning ||
        _routeInFlight) {
      return;
    }
    _completionInFlight = true;
    state.value = OnboardingViewState.saving;
    errorKey.value = null;
    final result = await _completeOnboarding();
    result.when(
      success: (_) {
        if (Get.isRegistered<OnboardingAccessController>()) {
          Get.find<OnboardingAccessController>().markCompleted();
        }
        state.value = OnboardingViewState.completed;
        _routeAway();
      },
      failure: (failure) {
        state.value = OnboardingViewState.storageError;
        errorKey.value = failure.messageKey;
      },
    );
    _completionInFlight = false;
  }

  void _routeAway() {
    if (_routeInFlight) {
      return;
    }
    _routeInFlight = true;
    state.value = OnboardingViewState.routingAway;
    _authGateController.routeForCurrentState();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
