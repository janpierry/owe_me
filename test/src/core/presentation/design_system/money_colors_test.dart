import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

void main() {
  const light = OweMePalette.light;
  const dark = OweMePalette.dark;

  group('MoneyColors', () {
    final lightColors = MoneyColors.fromPalette(light);
    final darkColors = MoneyColors.fromPalette(dark);

    test('copyWith replaces only the given colors', () {
      const red = Color(0xFFFF0000);
      final copy = lightColors.copyWith(contra: red);

      expect(copy.contra, red);
      expect(copy.aFavor, light.aFavor);
      expect(copy.aFavorFundo, light.aFavorFundo);
      expect(copy.contraFundo, light.contraFundo);
    });

    test('lerp goes from one mode to the other', () {
      expect(lightColors.lerp(darkColors, 0).aFavor, light.aFavor);
      expect(lightColors.lerp(darkColors, 1).aFavor, dark.aFavor);
      expect(
        lightColors.lerp(darkColors, 0.5).contra,
        Color.lerp(light.contra, dark.contra, 0.5),
      );
      expect(lightColors.lerp(null, 0.5), same(lightColors));
    });
  });
}
