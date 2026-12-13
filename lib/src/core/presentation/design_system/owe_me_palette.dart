import 'package:flutter/painting.dart';

/// The redesign's color tokens (`docs/design/proposta.md` §4.1), one instance
/// per mode. This is the only place that holds their values.
///
/// Token names follow the proposal, so a hex value read in an artboard maps to
/// a field here by the proposal's table. Widgets never read this class: they
/// read the theme built from it by `OweMeTheme`.
///
/// | Tokens | Read them from |
/// |---|---|
/// | `papel` … `veu` (surfaces, lines, ink) | `context.neutralColors` |
/// | `acento` … `acentoFundo`, `sombraAnotar` | `context.accentColors` |
/// | `aFavor` … `contraFundo` (money) | `context.moneyColors` |
/// | `perigo`, `perigoFundo`, `noPerigo` | `ColorScheme.error`, `errorContainer`, `onError` |
/// | `snackbar`, `snackbarTexto`, `snackbarAcao` | `SnackBar` (via its theme), or `ColorScheme.inverseSurface`, `onInverseSurface`, `inversePrimary` |
///
/// Red (`perigo`) is only for errors and delete, never for money.
class OweMePalette {
  /// Screen background.
  final Color papel;

  /// Cards, lists, sheets, the steps' footer.
  final Color superficie;

  /// Avatars, the "quites" card, the payments' icon.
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

  /// Background of the main button and of the "Anotar" button.
  final Color acento;

  /// Text on [acento].
  final Color noAcento;

  /// Main button while pressed.
  final Color acentoPressionado;

  /// Accent text, icons and selection borders.
  final Color acentoTexto;

  /// Background of what is selected; the notice box.
  final Color acentoFundo;

  /// Money in your favor ("te deve"), and the ↗ icon.
  final Color aFavor;

  /// Background of the "te deve" card and of the ↗ icon's circle.
  final Color aFavorFundo;

  /// Money against you ("você deve"), and the ↙ icon. Never on
  /// [superficie2].
  final Color contra;

  /// Background of the "você deve" card and of the ↙ icon's circle.
  final Color contraFundo;

  /// Validation errors and delete. Kept apart from [contra].
  final Color perigo;

  /// Circle of the error icon and of the delete dialog's icon.
  final Color perigoFundo;

  /// Text of the "Excluir" button.
  final Color noPerigo;

  /// Snackbar background.
  final Color snackbar;

  /// Snackbar text.
  final Color snackbarTexto;

  /// Snackbar action ("Desfazer").
  final Color snackbarAcao;

  /// Dims the screen behind sheets and dialogs.
  final Color veu;

  /// The 32 × 4 handle at the top of sheets (decorative).
  final Color alca;

  /// Shadow of the "Anotar" button.
  final BoxShadow sombraAnotar;

  const OweMePalette({
    required this.papel,
    required this.superficie,
    required this.superficie2,
    required this.fio,
    required this.contorno,
    required this.contornoSuave,
    required this.tinta,
    required this.tinta2,
    required this.placeholder,
    required this.acento,
    required this.noAcento,
    required this.acentoPressionado,
    required this.acentoTexto,
    required this.acentoFundo,
    required this.aFavor,
    required this.aFavorFundo,
    required this.contra,
    required this.contraFundo,
    required this.perigo,
    required this.perigoFundo,
    required this.noPerigo,
    required this.snackbar,
    required this.snackbarTexto,
    required this.snackbarAcao,
    required this.veu,
    required this.alca,
    required this.sombraAnotar,
  });

  static const light = OweMePalette(
    papel: Color(0xFFF6F4EF),
    superficie: Color(0xFFFFFFFF),
    superficie2: Color(0xFFEFECE5),
    fio: Color(0xFFE3DFD6),
    contorno: Color(0xFF8C867C),
    contornoSuave: Color(0xFFCBC5BA),
    tinta: Color(0xFF1D1B18),
    tinta2: Color(0xFF625D55),
    placeholder: Color(0xFF625D55),
    acento: Color(0xFF2563EB),
    noAcento: Color(0xFFFFFFFF),
    acentoPressionado: Color(0xFF1D4ED8),
    acentoTexto: Color(0xFF2563EB),
    acentoFundo: Color(0xFFEFF6FF),
    aFavor: Color(0xFF15803D),
    aFavorFundo: Color(0xFFEAF6EE),
    contra: Color(0xFFC2410C),
    contraFundo: Color(0xFFFFF1E8),
    perigo: Color(0xFFD32F2F),
    perigoFundo: Color(0xFFFCEDED),
    noPerigo: Color(0xFFFFFFFF),
    snackbar: Color(0xFF2B2925),
    snackbarTexto: Color(0xFFF3F0EA),
    snackbarAcao: Color(0xFF93C5FD),
    // rgba(20, 19, 18, 0.48)
    veu: Color(0x7A141312),
    alca: Color(0xFFCFC9BE),
    // 0 6px 18px rgba(37, 99, 235, 0.32)
    sombraAnotar: BoxShadow(
      color: Color(0x522563EB),
      offset: Offset(0, 6),
      blurRadius: 18,
    ),
  );

  static const dark = OweMePalette(
    papel: Color(0xFF141312),
    superficie: Color(0xFF1E1C1A),
    superficie2: Color(0xFF2A2724),
    fio: Color(0xFF36322E),
    contorno: Color(0xFF7D776E),
    contornoSuave: Color(0xFF4A4540),
    tinta: Color(0xFFF3F0EA),
    tinta2: Color(0xFFADA79D),
    placeholder: Color(0xFFADA79D),
    acento: Color(0xFF2563EB),
    noAcento: Color(0xFFFFFFFF),
    acentoPressionado: Color(0xFF1D4ED8),
    acentoTexto: Color(0xFF93C5FD),
    acentoFundo: Color(0xFF1B2A47),
    aFavor: Color(0xFF6BCB8B),
    aFavorFundo: Color(0xFF17301F),
    contra: Color(0xFFFB923C),
    contraFundo: Color(0xFF3A2416),
    perigo: Color(0xFFF87171),
    perigoFundo: Color(0xFF3A1C1C),
    noPerigo: Color(0xFF2A0A0A),
    snackbar: Color(0xFFF3F0EA),
    snackbarTexto: Color(0xFF1D1B18),
    snackbarAcao: Color(0xFF1D4ED8),
    // rgba(0, 0, 0, 0.60)
    veu: Color(0x99000000),
    alca: Color(0xFF4A4540),
    // 0 6px 18px rgba(0, 0, 0, 0.50)
    sombraAnotar: BoxShadow(
      color: Color(0x80000000),
      offset: Offset(0, 6),
      blurRadius: 18,
    ),
  );
}
