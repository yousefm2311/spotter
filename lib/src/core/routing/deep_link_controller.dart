import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/config/app_config.dart';
import 'package:spotter/src/core/routing/app_routes.dart';
import 'package:spotter/src/features/auth/presentation/controllers/auth_gate_controller.dart';

final class DeepLinkController extends GetxController {
  DeepLinkController({
    required AppLinks appLinks,
    required AppConfig config,
    required AuthGateController authGateController,
  }) : _appLinks = appLinks,
       _config = config,
       _authGateController = authGateController;

  DeepLinkController.disabled({
    required AppConfig config,
    required AuthGateController authGateController,
  }) : _appLinks = null,
       _config = config,
       _authGateController = authGateController;

  final AppLinks? _appLinks;
  final AppConfig _config;
  final AuthGateController _authGateController;
  final invalidLinkKey = RxnString();
  StreamSubscription<Uri>? _subscription;
  String? _lastCallbackKey;

  @override
  Future<void> onInit() async {
    super.onInit();
    final appLinks = _appLinks;
    if (appLinks == null) {
      return;
    }
    final initialLink = await appLinks.getInitialLink();
    if (initialLink != null) {
      handleIncomingLink(initialLink);
    }
    _subscription = appLinks.uriLinkStream.listen(handleIncomingLink);
  }

  bool handleIncomingLink(Uri uri) {
    invalidLinkKey.value = null;
    if (!_hasExpectedOrigin(uri)) {
      _markInvalidIfRecovering();
      return false;
    }
    final callbackKey = '${uri.scheme}://${uri.host}${uri.path}';
    if (_lastCallbackKey == callbackKey) {
      return true;
    }
    if (uri.path == '/verify-email') {
      _lastCallbackKey = callbackKey;
      Get.toNamed(AppRoutes.verifyEmail);
      return true;
    }
    if (uri.path == '/reset-password') {
      if (!_authGateController.hasActivePasswordRecovery) {
        _markInvalidIfRecovering();
        return false;
      }
      _lastCallbackKey = callbackKey;
      Get.toNamed(AppRoutes.resetPassword);
      return true;
    }
    _markInvalidIfRecovering();
    return false;
  }

  bool _hasExpectedOrigin(Uri uri) {
    return uri.scheme == _config.deepLinkScheme && uri.host == 'auth';
  }

  void _markInvalidIfRecovering() {
    if (_authGateController.hasActivePasswordRecovery) {
      invalidLinkKey.value = 'error.invalidLink';
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
