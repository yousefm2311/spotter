import 'package:flutter/services.dart';
import 'package:get/get.dart';

final class SensitiveScreenController extends GetxController {
  static const _channel = MethodChannel('spotter/sensitive_screen');
  int _activeScreens = 0;

  Future<void> enter() async {
    _activeScreens++;
    if (_activeScreens == 1) {
      await _invoke('enable');
    }
  }

  Future<void> leave() async {
    if (_activeScreens == 0) {
      return;
    }
    _activeScreens--;
    if (_activeScreens == 0) {
      await _invoke('disable');
    }
  }

  @override
  void onClose() {
    _activeScreens = 0;
    _invoke('disable');
    super.onClose();
  }

  Future<void> _invoke(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
