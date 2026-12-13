import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

/// Colors for money: green when it is in your favor, orange when it is against
/// you. Material's [ColorScheme] has no slot for this, so it lives in a theme
/// extension (`docs/design/proposta.md` §7.1).
///
/// Errors and delete use [ColorScheme.error] instead, never [contra].
class MoneyColors extends ThemeExtension<MoneyColors> {
  /// Money in your favor ("te deve"), and the ↗ icon.
  final Color aFavor;

  /// Background of the "te deve" card and of the ↗ icon's circle.
  final Color aFavorFundo;

  /// Money against you ("você deve"), and the ↙ icon.
  final Color contra;

  /// Background of the "você deve" card and of the ↙ icon's circle.
  final Color contraFundo;

  const MoneyColors({
    required this.aFavor,
    required this.aFavorFundo,
    required this.contra,
    required this.contraFundo,
  });

  MoneyColors.fromPalette(OweMePalette palette)
    : this(
        aFavor: palette.aFavor,
        aFavorFundo: palette.aFavorFundo,
        contra: palette.contra,
        contraFundo: palette.contraFundo,
      );

  @override
  MoneyColors copyWith({
    Color? aFavor,
    Color? aFavorFundo,
    Color? contra,
    Color? contraFundo,
  }) {
    return MoneyColors(
      aFavor: aFavor ?? this.aFavor,
      aFavorFundo: aFavorFundo ?? this.aFavorFundo,
      contra: contra ?? this.contra,
      contraFundo: contraFundo ?? this.contraFundo,
    );
  }

  @override
  MoneyColors lerp(MoneyColors? other, double t) {
    if (other == null) return this;
    return MoneyColors(
      aFavor: Color.lerp(aFavor, other.aFavor, t)!,
      aFavorFundo: Color.lerp(aFavorFundo, other.aFavorFundo, t)!,
      contra: Color.lerp(contra, other.contra, t)!,
      contraFundo: Color.lerp(contraFundo, other.contraFundo, t)!,
    );
  }
}

extension MoneyColorsContext on BuildContext {
  /// The current theme's [MoneyColors].
  MoneyColors get moneyColors => Theme.of(this).extension<MoneyColors>()!;
}
