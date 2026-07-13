import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';

final class ThemeController extends GetxController {
  ThemeController(this._storage, ThemeMode initialThemeMode)
    : themeMode = initialThemeMode.obs;

  static const storageKey = 'settings.theme_mode';

  final AppLocalStorage _storage;
  final Rx<ThemeMode> themeMode;

  Future<void> changeThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _storage.writeString(storageKey, mode.name);
    Get.changeThemeMode(mode);
  }
}
