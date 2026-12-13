import 'package:flutter/painting.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_colors.dart';

/// The redesign's typography tokens (`docs/design/proposta.md` §4.2), all in
/// Inter, the variable font bundled under `assets/fonts/`.
///
/// The tokens carry no color: text takes `tinta` from the theme unless a
/// widget sets one from the color extensions. They are also mapped into the
/// theme's `TextTheme` by `OweMeTheme`, so Material widgets use them.
///
/// Notes on the variable font:
/// - `fontWeight` moves Inter's weight axis by itself, so the body tokens can
///   take `copyWith(fontWeight: ...)` (e.g. [corpo] at 600 for values).
/// - The display numerals and the brand also set `FontVariation('wght', ...)`,
///   as the proposal asks (§7.1). That variation wins over `fontWeight`: to
///   change their weight, change both together.
/// - Inter has an optical-size axis (`opsz`, 14 to 32). Browsers set it to the
///   font size on their own, and the artboards were drawn that way, so the
///   tokens above 14 px set it explicitly. The numerals use 32 (§4.2).
/// - `leadingDistribution: even` splits the line height above and below the
///   text the way CSS does.
abstract final class OweMeTextStyles {
  static const String fontFamily = 'Inter';

  static const FontFeature _tabularFigures = FontFeature.tabularFigures();

  /// The person's balance: Inter 52 / 56, weight 700, tabular figures.
  static const TextStyle numeroSaldo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 52,
    height: 56 / 52,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.3, // −0.025 em
    fontFeatures: [_tabularFigures],
    fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 32)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// The "R$" next to [numeroSaldo]: half its size, weight 500.
  static const TextStyle numeroSaldoMoeda = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    fontVariations: [FontVariation('wght', 500), FontVariation('opsz', 32)],
  );

  /// The Home total, the review's amount and the amount being typed:
  /// Inter 48 / 52, weight 700, tabular figures.
  static const TextStyle numeroTotal = TextStyle(
    fontFamily: fontFamily,
    fontSize: 48,
    height: 52 / 48,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.2, // −0.025 em
    fontFeatures: [_tabularFigures],
    fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 32)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// The "R$" next to [numeroTotal]: half its size, weight 500.
  static const TextStyle numeroTotalMoeda = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    fontVariations: [FontVariation('wght', 500), FontVariation('opsz', 32)],
  );

  /// "OweMe" at the top of the Home.
  static const TextStyle marca = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 26)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Screen and step titles.
  static const TextStyle tituloTela = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontVariations: [FontVariation('opsz', 20)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Section titles: "Pessoas", "Histórico", the month's name.
  static const TextStyle tituloSecao = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontVariations: [FontVariation('opsz', 17)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Names, row values and fields. Weight 500; values use 600 (see
  /// [valorLinha]).
  static const TextStyle corpo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    fontVariations: [FontVariation('opsz', 16)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Field labels, chips and type buttons. Weight 500; 600 when emphasized.
  static const TextStyle rotulo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Subtitles and the step indicator.
  static const TextStyle secundario = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Counters and small notes. The smallest text in the app.
  static const TextStyle legenda = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Button labels: 16 / 20, weight 600. Not in the proposal's table, but
  /// every button in the artboards uses it.
  static const TextStyle botao = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontVariations: [FontVariation('opsz', 16)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Text-only buttons, such as "Usar outro apelido", "Excluir Ana Paula" and
  /// a dialog's "Cancelar": 15 / 20, weight 600. Not in the proposal's table;
  /// the artboards draw them a step below [botao].
  static const TextStyle botaoTexto = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontVariations: [FontVariation('opsz', 15)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// An amount in a list row: [corpo] at weight 600 with tabular figures.
  static const TextStyle valorLinha = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: [_tabularFigures],
    fontVariations: [FontVariation('opsz', 16)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// A secondary amount, such as "Você deve" on the Home card: 20 / 28,
  /// weight 600, tabular figures.
  static const TextStyle valorSecundario = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: [_tabularFigures],
    fontVariations: [FontVariation('opsz', 20)],
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Legacy styles of the screens that predate the redesign. They take Inter
  // from the theme. Don't use them in new code: each goes away as its screens
  // are redesigned (#70).

  static const TextStyle headline1 = TextStyle(
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.bold,
    color: OweMeColors.textBlack,
  );

  static const TextStyle headline2 = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w500,
    color: OweMeColors.textBlack,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    color: OweMeColors.textBlack,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    color: OweMeColors.textBlack,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    color: OweMeColors.textGray,
  );
}
