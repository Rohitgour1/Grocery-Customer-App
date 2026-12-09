import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/labelKeys.dart';
import 'package:project/theme/app_theme_mode.dart';

void main() {
  group('AppThemeMode', () {
    test('contains only light and dark modes', () {
      expect(AppThemeMode.values, [
        AppThemeMode.light,
        AppThemeMode.dark,
      ]);
    });

    test('storage values and label keys match expected constants', () {
      expect(AppThemeMode.light.storageValue, 'Light');
      expect(AppThemeMode.light.labelKey, themeDisplayNamesLightLabel);

      expect(AppThemeMode.dark.storageValue, 'Dark');
      expect(AppThemeMode.dark.labelKey, themeDisplayNamesDarkLabel);
    });

    test('fromStorage correctly resolves "Light" and "Dark"', () {
      expect(AppThemeMode.fromStorage('Light'), AppThemeMode.light);
      expect(AppThemeMode.fromStorage('Dark'), AppThemeMode.dark);
    });

    test('fromStorage falls back to light for legacy or unknown values', () {
      expect(AppThemeMode.fromStorage('System default'), AppThemeMode.light);
      expect(AppThemeMode.fromStorage(''), AppThemeMode.light);
      expect(AppThemeMode.fromStorage('unknown'), AppThemeMode.light);
    });

    test('isDark and brightness map accurately', () {
      expect(AppThemeMode.light.isDark, isFalse);
      expect(AppThemeMode.light.brightness, Brightness.light);

      expect(AppThemeMode.dark.isDark, isTrue);
      expect(AppThemeMode.dark.brightness, Brightness.dark);
    });
  });
}
