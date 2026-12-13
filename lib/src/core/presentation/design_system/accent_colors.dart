import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

/// The blue accent scale (`#2563EB`): main actions and selection.
///
/// [acento] is also [ColorScheme.primary], so Material buttons pick it up on
/// their own. In dark mode [acentoTexto] is a lighter blue, because `#2563EB`
/// is too dark to read on the dark surfaces.
class AccentColors extends ThemeExtension<AccentColors> {
  /// Background of the main button and of the "Anotar" button.
  final Color acento;

  /// Text and icons on [acento].
  final Color noAcento;

  /// Main button while pressed.
  final Color acentoPressionado;

  /// Accent text, icons and selection borders (selected type button, filled
  /// star, "Copiado").
  final Color acentoTexto;

  /// Background of what is selected; the notice box.
  final Color acentoFundo;

  /// Shadow of the "Anotar" button.
  final BoxShadow sombraAnotar;

  const AccentColors({
    required this.acento,
    required this.noAcento,
    required this.acentoPressionado,
    required this.acentoTexto,
    required this.acentoFundo,
    required this.sombraAnotar,
  });

  AccentColors.fromPalette(OweMePalette palette)
    : this(
        acento: palette.acento,
        noAcento: palette.noAcento,
        acentoPressionado: palette.acentoPressionado,
        acentoTexto: palette.acentoTexto,
        acentoFundo: palette.acentoFundo,
        sombraAnotar: palette.sombraAnotar,
      );

  @override
  AccentColors copyWith({
    Color? acento,
    Color? noAcento,
    Color? acentoPressionado,
    Color? acentoTexto,
    Color? acentoFundo,
    BoxShadow? sombraAnotar,
  }) {
    return AccentColors(
      acento: acento ?? this.acento,
      noAcento: noAcento ?? this.noAcento,
      acentoPressionado: acentoPressionado ?? this.acentoPressionado,
      acentoTexto: acentoTexto ?? this.acentoTexto,
      acentoFundo: acentoFundo ?? this.acentoFundo,
      sombraAnotar: sombraAnotar ?? this.sombraAnotar,
    );
  }

  @override
  AccentColors lerp(AccentColors? other, double t) {
    if (other == null) return this;
    return AccentColors(
      acento: Color.lerp(acento, other.acento, t)!,
      noAcento: Color.lerp(noAcento, other.noAcento, t)!,
      acentoPressionado: Color.lerp(
        acentoPressionado,
        other.acentoPressionado,
        t,
      )!,
      acentoTexto: Color.lerp(acentoTexto, other.acentoTexto, t)!,
      acentoFundo: Color.lerp(acentoFundo, other.acentoFundo, t)!,
      sombraAnotar: BoxShadow.lerp(sombraAnotar, other.sombraAnotar, t)!,
    );
  }
}

extension AccentColorsContext on BuildContext {
  /// The current theme's [AccentColors].
  AccentColors get accentColors => Theme.of(this).extension<AccentColors>()!;
}
