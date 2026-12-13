import 'package:flutter/painting.dart';

/// Legacy flat colors of the screens that predate the redesign (#70).
///
/// They now hold the redesign's light tokens (named in each comment), so those
/// screens already look close to the new palette. New code must not use this
/// class: read colors from the theme (`context.neutralColors`,
/// `context.accentColors`, `context.moneyColors`, `ColorScheme.error`), which
/// also follows dark mode. Each member goes away as its screens are
/// redesigned.
abstract final class OweMeColors {
  /// `acento`.
  static const Color primaryBlue = Color(0xFF2563EB);

  /// Light blue of the accent scale, used as a highlight.
  static const Color primaryBlueLight = Color(0xFF93C5FD);

  /// `acentoFundo`.
  static const Color primaryBlueLightest = Color(0xFFEFF6FF);

  /// `perigo`.
  static const Color red = Color(0xFFD32F2F);

  /// `papel`.
  static const Color backgroundLight = Color(0xFFF6F4EF);

  /// `superficie`.
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  /// `fio`.
  static const Color borderGray = Color(0xFFE3DFD6);

  /// `tinta`.
  static const Color textBlack = Color(0xFF1D1B18);

  /// `tinta2`.
  static const Color textGray = Color(0xFF625D55);

  /// `noAcento`.
  static const Color white = Color(0xFFFFFFFF);

  /// `tinta2`.
  static const Color gray600 = Color(0xFF625D55);

  /// `contornoSuave`.
  static const Color gray400 = Color(0xFFCBC5BA);
}
