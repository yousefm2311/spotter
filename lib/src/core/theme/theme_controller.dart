import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';

final class ThemeController extends GetxController {
  ThemeController(this._storage);

  static const _storageKey = 'settings.theme_mode';

  final AppLocalStorage _storage;
  final themeMode = ThemeMode.system.obs;

  @override
  Future<void> onInit() async {
    super.onInit();
    final savedMode = await _storage.readString(_storageKey);
    themeMode.value = switch (savedMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    Get.changeThemeMode(themeMode.value);
  }

  Future<void> changeThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _storage.writeString(_storageKey, mode.name);
    Get.changeThemeMode(mode);
  }
}
