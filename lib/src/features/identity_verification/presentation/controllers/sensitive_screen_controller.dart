import 'package:flutter/services.dart';
import 'package:get/get.dart';

final class SensitiveScreenController extends GetxController {
  static const _channel = MethodChannel('spotter/sensitive_screen');
  int _activeScreens = 0;

  Future<void> enter() async {
    _activeScreens++;
    if (_activeScreens == 1) {
      await _channel.invokeMethod<void>('enable');
    }
  }

  Future<void> leave() async {
    if (_activeScreens == 0) {
      return;
    }
    _activeScreens--;
    if (_activeScreens == 0) {
      await _channel.invokeMethod<void>('disable');
    }
  }

  @override
  void onClose() {
    _activeScreens = 0;
    _channel.invokeMethod<void>('disable');
    super.onClose();
  }
}
