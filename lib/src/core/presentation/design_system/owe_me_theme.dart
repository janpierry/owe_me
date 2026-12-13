import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The app's light and dark Material 3 themes, built from the tokens in
/// [OweMePalette] and [OweMeTextStyles].
///
/// Besides the [ColorScheme], each theme carries the [MoneyColors],
/// [AccentColors] and [NeutralColors] extensions. The [ColorScheme] maps the
/// tokens onto Material's slots so Material widgets match the design:
///
/// | Slot | Token |
/// |---|---|
/// | `surface` / `onSurface` / `onSurfaceVariant` | `papel` / `tinta` / `tinta2` |
/// | `surfaceContainerLowest` … `surfaceContainerHigh` | `superficie` |
/// | `surfaceContainerHighest` | `superficie2` |
/// | `outline` / `outlineVariant` | `contorno` / `fio` |
/// | `primary` / `onPrimary` | `acento` / `noAcento` |
/// | `primaryContainer`, `secondaryContainer` | `acentoFundo` |
/// | `secondary` | `acentoTexto` |
/// | `error` / `onError` / `errorContainer` | `perigo` / `noPerigo` / `perigoFundo` |
/// | `inverseSurface` / `onInverseSurface` / `inversePrimary` | `snackbar` / `snackbarTexto` / `snackbarAcao` |
/// | `scrim` | `veu` |
abstract final class OweMeTheme {
  static final ThemeData light = _build(OweMePalette.light, Brightness.light);

  static final ThemeData dark = _build(OweMePalette.dark, Brightness.dark);

  static ThemeData _build(OweMePalette p, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.acento,
      onPrimary: p.noAcento,
      primaryContainer: p.acentoFundo,
      onPrimaryContainer: p.tinta,
      secondary: p.acentoTexto,
      onSecondary: p.papel,
      secondaryContainer: p.acentoFundo,
      onSecondaryContainer: p.tinta,
      error: p.perigo,
      onError: p.noPerigo,
      errorContainer: p.perigoFundo,
      onErrorContainer: p.perigo,
      surface: p.papel,
      onSurface: p.tinta,
      onSurfaceVariant: p.tinta2,
      surfaceContainerLowest: p.superficie,
      surfaceContainerLow: p.superficie,
      surfaceContainer: p.superficie,
      surfaceContainerHigh: p.superficie,
      surfaceContainerHighest: p.superficie2,
      outline: p.contorno,
      outlineVariant: p.fio,
      shadow: const Color(0xFF000000),
      scrim: p.veu,
      inverseSurface: p.snackbar,
      onInverseSurface: p.snackbarTexto,
      inversePrimary: p.snackbarAcao,
      // No tint on raised surfaces: cards and sheets stay `superficie`.
      surfaceTint: const Color(0x00000000),
    );

    const pillShape = StadiumBorder();
    const buttonMinimumSize = Size(64, OweMeSizes.minTouchTarget);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: OweMeTextStyles.fontFamily,
      scaffoldBackgroundColor: p.papel,
      textTheme: _textTheme,
      extensions: [
        MoneyColors.fromPalette(p),
        AccentColors.fromPalette(p),
        NeutralColors.fromPalette(p),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: p.papel,
        foregroundColor: p.tinta,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: OweMeTextStyles.tituloTela.copyWith(color: p.tinta),
        systemOverlayStyle: _systemBars(p, brightness),
      ),
      cardTheme: CardThemeData(
        color: p.superficie,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: OweMeRadii.listBorder,
          side: BorderSide(color: p.fio),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.fio, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.superficie,
        hintStyle: _fieldText.copyWith(color: p.placeholder),
        // Material colors a focused label with `primary`, which is too dark
        // to read on the dark surfaces.
        labelStyle: _fieldLabel(p),
        floatingLabelStyle: _fieldLabel(p),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        border: _fieldBorder(p.contorno, 1),
        enabledBorder: _fieldBorder(p.contorno, 1),
        focusedBorder: _fieldBorder(p.acentoTexto, 2),
        errorBorder: _fieldBorder(p.perigo, 1),
        focusedErrorBorder: _fieldBorder(p.perigo, 2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.acentoTexto,
        selectionHandleColor: p.acentoTexto,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(buttonMinimumSize),
          shape: const WidgetStatePropertyAll(pillShape),
          textStyle: const WidgetStatePropertyAll(OweMeTextStyles.botao),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? p.acentoPressionado
                : null,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.acentoTexto,
          minimumSize: buttonMinimumSize,
          shape: pillShape,
          textStyle: OweMeTextStyles.botao,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.tinta,
          minimumSize: buttonMinimumSize,
          shape: pillShape,
          side: BorderSide(color: p.contorno),
          textStyle: OweMeTextStyles.botao,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.acento,
        foregroundColor: p.noAcento,
        shape: const RoundedRectangleBorder(borderRadius: OweMeRadii.fabBorder),
        extendedTextStyle: OweMeTextStyles.botao,
        extendedSizeConstraints: const BoxConstraints.tightFor(
          height: OweMeSizes.fab,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.superficie,
        selectedColor: p.acentoFundo,
        checkmarkColor: p.acentoTexto,
        side: BorderSide(color: p.contornoSuave),
        shape: pillShape,
        labelStyle: OweMeTextStyles.rotulo.copyWith(color: p.tinta),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snackbar,
        contentTextStyle: _bodyMedium.copyWith(color: p.snackbarTexto),
        actionTextColor: p.snackbarAcao,
        shape: const RoundedRectangleBorder(
          borderRadius: OweMeRadii.fieldBorder,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.superficie,
        modalBackgroundColor: p.superficie,
        surfaceTintColor: const Color(0x00000000),
        modalBarrierColor: p.veu,
        dragHandleColor: p.alca,
        dragHandleSize: const Size(32, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(OweMeRadii.sheet),
          ),
        ),
      ),
      // The picker marks today with `primary` by default, too dark to read on
      // the dark surfaces.
      datePickerTheme: DatePickerThemeData(
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.noAcento
              : p.acentoTexto,
        ),
        todayBorder: BorderSide(color: p.acentoTexto),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.superficie,
        surfaceTintColor: const Color(0x00000000),
        barrierColor: p.veu,
        shape: const RoundedRectangleBorder(
          borderRadius: OweMeRadii.sheetBorder,
        ),
        titleTextStyle: OweMeTextStyles.tituloTela.copyWith(color: p.tinta),
        contentTextStyle: _bodyMedium.copyWith(color: p.tinta2),
      ),
    );
  }

  /// What is typed into a field: 16 px at regular weight, as in the
  /// artboards' inputs.
  static final TextStyle _fieldText = OweMeTextStyles.corpo.copyWith(
    fontWeight: FontWeight.w400,
  );

  /// Running text, snackbars and dialog bodies: 14 / 20 at regular weight.
  static final TextStyle _bodyMedium = OweMeTextStyles.rotulo.copyWith(
    fontWeight: FontWeight.w400,
  );

  /// The tokens in Material's slots, for Material widgets and plain `Text`
  /// (which uses [TextTheme.bodyMedium]). Colors come from the theme.
  static final TextTheme _textTheme = TextTheme(
    displayLarge: OweMeTextStyles.numeroSaldo,
    displayMedium: OweMeTextStyles.numeroTotal,
    displaySmall: OweMeTextStyles.marca,
    headlineSmall: OweMeTextStyles.tituloTela,
    titleLarge: OweMeTextStyles.tituloTela,
    titleMedium: OweMeTextStyles.tituloSecao,
    titleSmall: OweMeTextStyles.rotulo.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: _fieldText,
    bodyMedium: _bodyMedium,
    bodySmall: OweMeTextStyles.legenda,
    labelLarge: OweMeTextStyles.botao,
    labelMedium: OweMeTextStyles.rotulo,
    labelSmall: OweMeTextStyles.legenda,
  );

  /// The status and navigation bars over [OweMePalette.papel]: their icons
  /// are dark in light mode and light in dark mode.
  ///
  /// The app bars take it from the theme; `App` also sets it on the whole
  /// app, for screens without one and for the navigation bar at the bottom.
  /// The navigation bar's color only shows before Android 15, which draws
  /// the app behind it.
  static SystemUiOverlayStyle _systemBars(
    OweMePalette p,
    Brightness brightness,
  ) {
    final icons = brightness == Brightness.light
        ? Brightness.dark
        : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: icons,
      // iOS reads the bar's own brightness: a light bar has dark text.
      statusBarBrightness: brightness,
      systemNavigationBarColor: p.papel,
      systemNavigationBarIconBrightness: icons,
    );
  }

  /// A field's label: [OweMePalette.tinta2], [OweMePalette.acentoTexto] when
  /// focused and [OweMePalette.perigo] on error. Only the date picker's typed
  /// input has one.
  static TextStyle _fieldLabel(OweMePalette p) {
    return WidgetStateTextStyle.resolveWith((states) {
      final Color color;
      if (states.contains(WidgetState.error)) {
        color = p.perigo;
      } else if (states.contains(WidgetState.focused)) {
        color = p.acentoTexto;
      } else {
        color = p.tinta2;
      }
      return TextStyle(color: color);
    });
  }

  static OutlineInputBorder _fieldBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: OweMeRadii.fieldBorder,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
