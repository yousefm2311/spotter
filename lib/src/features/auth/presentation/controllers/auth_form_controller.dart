import 'package:get/get.dart';
import 'package:spotter/src/core/result/result.dart';

abstract base class AuthFormController extends GetxController {
  final isLoading = false.obs;
  final bannerKey = RxnString();

  Future<void> submitVoid(Future<AppResult<void>> Function() action) async {
    if (isLoading.value) {
      return;
    }
    isLoading.value = true;
    bannerKey.value = null;
    final result = await action();
    isLoading.value = false;
    result.when(
      success: (_) {},
      failure: (failure) => bannerKey.value = failure.messageKey,
    );
  }

  void setBanner(String key) {
    bannerKey.value = key;
  }
}
