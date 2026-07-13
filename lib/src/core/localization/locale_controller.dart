import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';

final class LocaleController extends GetxController {
  LocaleController(this._storage);

  static const _storageKey = 'settings.locale';

  final AppLocalStorage _storage;
  final locale = const Locale('en').obs;

  @override
  Future<void> onInit() async {
    super.onInit();
    final savedLocale = await _storage.readString(_storageKey);
    if (savedLocale == 'ar' || savedLocale == 'en') {
      locale.value = Locale(savedLocale!);
      Get.updateLocale(locale.value);
    }
  }

  Future<void> changeLocale(Locale value) async {
    locale.value = value;
    await _storage.writeString(_storageKey, value.languageCode);
    Get.updateLocale(value);
  }
}
