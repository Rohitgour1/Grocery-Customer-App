import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/theme/kigen/kigen_colors.dart';

void main() {
  group('KigenColors lerp', () {
    test('smoothly interpolates semantic colors between light and dark', () {
      final lightColors = KigenColors.light();
      final darkColors = KigenColors.dark();

      final midColors = lightColors.lerp(darkColors, 0.5);

      final expectedSurface = Color.lerp(
        lightColors.surfaceDefault,
        darkColors.surfaceDefault,
        0.5,
      );
      final expectedForeground = Color.lerp(
        lightColors.foregroundPrimary,
        darkColors.foregroundPrimary,
        0.5,
      );

      expect(midColors.surfaceDefault, expectedSurface);
      expect(midColors.foregroundPrimary, expectedForeground);
    });
  });
}
