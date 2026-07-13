import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/core/config/app_bootstrap.dart';

import '../fakes/fake_storage.dart';

void main() {
  test('saved dark and light theme values are hydrated', () async {
    final storage = FakeLocalStorage();
    await storage.writeString('settings.theme_mode', 'dark');
    expect(await AppBootstrap.resolveInitialThemeMode(storage), ThemeMode.dark);

    await storage.writeString('settings.theme_mode', 'light');
    expect(
      await AppBootstrap.resolveInitialThemeMode(storage),
      ThemeMode.light,
    );
  });

  test('missing theme falls back to system mode', () async {
    expect(
      await AppBootstrap.resolveInitialThemeMode(FakeLocalStorage()),
      ThemeMode.system,
    );
  });

  test('saved locale overrides device locale', () async {
    final storage = FakeLocalStorage();
    await storage.writeString('settings.locale', 'ar_EG');

    expect(
      await AppBootstrap.resolveInitialLocale(
        storage,
        deviceLocale: const Locale('en', 'US'),
      ),
      const Locale('ar', 'EG'),
    );
  });

  test(
    'device locale resolves Arabic English and unsupported fallback',
    () async {
      final storage = FakeLocalStorage();

      expect(
        await AppBootstrap.resolveInitialLocale(
          storage,
          deviceLocale: const Locale('ar', 'EG'),
        ),
        const Locale('ar', 'EG'),
      );
      expect(
        await AppBootstrap.resolveInitialLocale(
          storage,
          deviceLocale: const Locale('en', 'US'),
        ),
        const Locale('en', 'US'),
      );
      expect(
        await AppBootstrap.resolveInitialLocale(
          storage,
          deviceLocale: const Locale('fr', 'FR'),
        ),
        const Locale('en', 'US'),
      );
    },
  );
}
