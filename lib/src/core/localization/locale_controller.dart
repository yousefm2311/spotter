import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:spotter/src/core/storage/app_storage.dart';

final class LocaleController extends GetxController {
  LocaleController(this._storage, Locale initialLocale)
    : locale = initialLocale.obs;

  static const storageKey = 'settings.locale';

  final AppLocalStorage _storage;
  final Rx<Locale> locale;

  Future<void> changeLocale(Locale value) async {
    locale.value = value;
    await _storage.writeString(
      storageKey,
      '${value.languageCode}_${value.countryCode}',
    );
    Get.updateLocale(value);
  }
}
