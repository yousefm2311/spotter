import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/routing/app_routes.dart';

final class DeepLinkController extends GetxController {
  DeepLinkController(this._appLinks);
  DeepLinkController.disabled() : _appLinks = null;

  final AppLinks? _appLinks;
  StreamSubscription<Uri>? _subscription;

  @override
  Future<void> onInit() async {
    super.onInit();
    final appLinks = _appLinks;
    if (appLinks == null) {
      return;
    }
    final initialLink = await appLinks.getInitialLink();
    if (initialLink != null) {
      _handle(initialLink);
    }
    _subscription = appLinks.uriLinkStream.listen(_handle);
  }

  void _handle(Uri uri) {
    final path = uri.host == 'auth' ? uri.path : uri.path;
    if (path.contains('reset-password')) {
      Get.toNamed(AppRoutes.resetPassword);
      return;
    }
    if (path.contains('verify-email')) {
      Get.toNamed(AppRoutes.verifyEmail);
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
