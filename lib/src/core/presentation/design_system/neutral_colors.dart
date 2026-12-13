import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

/// Surfaces, lines and ink, by the names the design proposal uses.
///
/// The theme also maps these into the [ColorScheme] (e.g. [papel] is
/// `surface`, [tinta] is `onSurface`), so Material widgets use them by
/// default. In our own widgets, read them from here: the name says which
/// token the artboard asked for, and some ([contornoSuave], [alca]) have no
/// [ColorScheme] slot at all.
class NeutralColors extends ThemeExtension<NeutralColors> {
  /// Screen background.
  final Color papel;

  /// Cards, lists, sheets, the steps' footer.
  final Color superficie;

  /// Avatars, the "quites" card, the payments' icon. Never put
  /// `MoneyColors.contra` text on it.
  final Color superficie2;

  /// Dividers and card borders (decorative).
  final Color fio;

  /// Borders of fields, outlined buttons and the − / + steppers.
  final Color contorno;

  /// Borders of chips and of unselected type buttons; the empty star.
  final Color contornoSuave;

  /// Main text.
  final Color tinta;

  /// Secondary text and neutral icons.
  final Color tinta2;

  /// Hint text in empty fields.
  final Color placeholder;

  /// The 32 × 4 handle at the top of sheets (decorative).
  final Color alca;

  /// Dims the screen behind sheets and dialogs.
  final Color veu;

  const NeutralColors({
    required this.papel,
    required this.superficie,
    required this.superficie2,
    required this.fio,
    required this.contorno,
    required this.contornoSuave,
    required this.tinta,
    required this.tinta2,
    required this.placeholder,
    required this.alca,
    required this.veu,
  });

  NeutralColors.fromPalette(OweMePalette palette)
    : this(
        papel: palette.papel,
        superficie: palette.superficie,
        superficie2: palette.superficie2,
        fio: palette.fio,
        contorno: palette.contorno,
        contornoSuave: palette.contornoSuave,
        tinta: palette.tinta,
        tinta2: palette.tinta2,
        placeholder: palette.placeholder,
        alca: palette.alca,
        veu: palette.veu,
      );

  @override
  NeutralColors copyWith({
    Color? papel,
    Color? superficie,
    Color? superficie2,
    Color? fio,
    Color? contorno,
    Color? contornoSuave,
    Color? tinta,
    Color? tinta2,
    Color? placeholder,
    Color? alca,
    Color? veu,
  }) {
    return NeutralColors(
      papel: papel ?? this.papel,
      superficie: superficie ?? this.superficie,
      superficie2: superficie2 ?? this.superficie2,
      fio: fio ?? this.fio,
      contorno: contorno ?? this.contorno,
      contornoSuave: contornoSuave ?? this.contornoSuave,
      tinta: tinta ?? this.tinta,
      tinta2: tinta2 ?? this.tinta2,
      placeholder: placeholder ?? this.placeholder,
      alca: alca ?? this.alca,
      veu: veu ?? this.veu,
    );
  }

  @override
  NeutralColors lerp(NeutralColors? other, double t) {
    if (other == null) return this;
    return NeutralColors(
      papel: Color.lerp(papel, other.papel, t)!,
      superficie: Color.lerp(superficie, other.superficie, t)!,
      superficie2: Color.lerp(superficie2, other.superficie2, t)!,
      fio: Color.lerp(fio, other.fio, t)!,
      contorno: Color.lerp(contorno, other.contorno, t)!,
      contornoSuave: Color.lerp(contornoSuave, other.contornoSuave, t)!,
      tinta: Color.lerp(tinta, other.tinta, t)!,
      tinta2: Color.lerp(tinta2, other.tinta2, t)!,
      placeholder: Color.lerp(placeholder, other.placeholder, t)!,
      alca: Color.lerp(alca, other.alca, t)!,
      veu: Color.lerp(veu, other.veu, t)!,
    );
  }
}

extension NeutralColorsContext on BuildContext {
  /// The current theme's [NeutralColors].
  NeutralColors get neutralColors => Theme.of(this).extension<NeutralColors>()!;
}
