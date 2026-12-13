import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

/// Relative luminance of an opaque [color], by the WCAG 2.x formula.
double relativeLuminance(Color color) {
  double linear(double channel) => channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

  return 0.2126 * linear(color.r) +
      0.7152 * linear(color.g) +
      0.0722 * linear(color.b);
}

/// WCAG contrast ratio between two opaque colors: from 1 (same color) to 21
/// (black on white).
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Minimum for text up to 18 px (14 px bold).
const text = 4.5;

/// Minimum for large text (the balance numbers) and for icons and the
/// borders of controls.
const largeTextOrGlyph = 3.0;

/// A foreground token over a background token, and the minimum the pair must
/// reach.
typedef Pair = ({
  String name,
  Color Function(OweMePalette) foreground,
  Color Function(OweMePalette) background,
  double minimum,
});

Pair pair(
  String name,
  Color Function(OweMePalette) foreground,
  Color Function(OweMePalette) background,
  double minimum,
) => (
  name: name,
  foreground: foreground,
  background: background,
  minimum: minimum,
);

/// The pairs the screens draw, as measured in `docs/design/proposta.md` §4.1.
final pairs = <Pair>[
  // Ink.
  pair('tinta on papel', (p) => p.tinta, (p) => p.papel, text),
  pair('tinta on superficie', (p) => p.tinta, (p) => p.superficie, text),
  pair('tinta on superficie2', (p) => p.tinta, (p) => p.superficie2, text),
  pair('tinta on acentoFundo', (p) => p.tinta, (p) => p.acentoFundo, text),
  pair('tinta on aFavorFundo', (p) => p.tinta, (p) => p.aFavorFundo, text),
  pair('tinta on contraFundo', (p) => p.tinta, (p) => p.contraFundo, text),
  pair('tinta2 on papel', (p) => p.tinta2, (p) => p.papel, text),
  pair('tinta2 on superficie', (p) => p.tinta2, (p) => p.superficie, text),
  pair('tinta2 on superficie2', (p) => p.tinta2, (p) => p.superficie2, text),
  pair('tinta2 on acentoFundo', (p) => p.tinta2, (p) => p.acentoFundo, text),
  pair('tinta2 on aFavorFundo', (p) => p.tinta2, (p) => p.aFavorFundo, text),
  pair('tinta2 on contraFundo', (p) => p.tinta2, (p) => p.contraFundo, text),
  pair(
    'placeholder on superficie',
    (p) => p.placeholder,
    (p) => p.superficie,
    text,
  ),
  // Accent.
  pair('noAcento on acento', (p) => p.noAcento, (p) => p.acento, text),
  pair(
    'noAcento on acentoPressionado',
    (p) => p.noAcento,
    (p) => p.acentoPressionado,
    text,
  ),
  pair(
    'acentoTexto on superficie',
    (p) => p.acentoTexto,
    (p) => p.superficie,
    text,
  ),
  pair('acentoTexto on papel', (p) => p.acentoTexto, (p) => p.papel, text),
  pair(
    'acentoTexto on acentoFundo',
    (p) => p.acentoTexto,
    (p) => p.acentoFundo,
    text,
  ),
  pair(
    'acento (button) against papel',
    (p) => p.acento,
    (p) => p.papel,
    largeTextOrGlyph,
  ),
  // Money.
  pair('aFavor on superficie', (p) => p.aFavor, (p) => p.superficie, text),
  pair('aFavor on papel', (p) => p.aFavor, (p) => p.papel, text),
  pair('aFavor on acentoFundo', (p) => p.aFavor, (p) => p.acentoFundo, text),
  pair(
    'aFavor on aFavorFundo',
    (p) => p.aFavor,
    (p) => p.aFavorFundo,
    largeTextOrGlyph,
  ),
  pair('contra on superficie', (p) => p.contra, (p) => p.superficie, text),
  pair('contra on papel', (p) => p.contra, (p) => p.papel, text),
  pair('contra on acentoFundo', (p) => p.contra, (p) => p.acentoFundo, text),
  pair(
    'contra on contraFundo',
    (p) => p.contra,
    (p) => p.contraFundo,
    largeTextOrGlyph,
  ),
  // Errors and delete.
  pair('perigo on superficie', (p) => p.perigo, (p) => p.superficie, text),
  pair('perigo on papel', (p) => p.perigo, (p) => p.papel, text),
  pair(
    'perigo on perigoFundo',
    (p) => p.perigo,
    (p) => p.perigoFundo,
    largeTextOrGlyph,
  ),
  pair('noPerigo on perigo', (p) => p.noPerigo, (p) => p.perigo, text),
  // Snackbar.
  pair(
    'snackbarTexto on snackbar',
    (p) => p.snackbarTexto,
    (p) => p.snackbar,
    text,
  ),
  pair(
    'snackbarAcao on snackbar',
    (p) => p.snackbarAcao,
    (p) => p.snackbar,
    text,
  ),
  // Borders of fields, outlined buttons and steppers.
  pair(
    'contorno on superficie',
    (p) => p.contorno,
    (p) => p.superficie,
    largeTextOrGlyph,
  ),
  pair(
    'contorno on papel',
    (p) => p.contorno,
    (p) => p.papel,
    largeTextOrGlyph,
  ),
];

void main() {
  group('contrastRatio', () {
    test('is 21:1 for black on white and 1:1 for a color on itself', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);

      expect(contrastRatio(black, white), closeTo(21, 0.001));
      expect(contrastRatio(white, black), closeTo(21, 0.001));
      expect(contrastRatio(white, white), closeTo(1, 0.001));
    });

    test('matches a ratio measured in the proposal', () {
      // `acentoTexto` on `superficie` in dark mode: 9,4:1 in §4.1.
      expect(
        contrastRatio(const Color(0xFF93C5FD), const Color(0xFF1E1C1A)),
        closeTo(9.4, 0.05),
      );
    });
  });

  for (final (mode, palette) in [
    ('light', OweMePalette.light),
    ('dark', OweMePalette.dark),
  ]) {
    group('OweMePalette.$mode contrast', () {
      for (final pair in pairs) {
        test('${pair.name} reaches ${pair.minimum}:1', () {
          final ratio = contrastRatio(
            pair.foreground(palette),
            pair.background(palette),
          );
          expect(ratio, greaterThanOrEqualTo(pair.minimum));
        });
      }
    });
  }

  group('OweMePalette.dark', () {
    test('needs acentoTexto: acento is too dark to read on the surfaces', () {
      const dark = OweMePalette.dark;

      expect(contrastRatio(dark.acento, dark.superficie), lessThan(text));
      expect(
        contrastRatio(dark.acentoTexto, dark.superficie),
        greaterThanOrEqualTo(text),
      );
    });
  });
}
