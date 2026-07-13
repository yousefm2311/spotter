import 'package:get/get.dart';

final class OnboardingAccessController extends GetxController {
  OnboardingAccessController({required bool completed})
    : completed = completed.obs;

  final RxBool completed;

  void markCompleted() {
    completed.value = true;
  }

  void markIncomplete() {
    completed.value = false;
  }
}
