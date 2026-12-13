import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';

void main() {
  final modes = [
    (name: 'light', theme: OweMeTheme.light, palette: OweMePalette.light),
    (name: 'dark', theme: OweMeTheme.dark, palette: OweMePalette.dark),
  ];

  for (final (:name, :theme, :palette) in modes) {
    group('OweMeTheme.$name', () {
      test('is a Material 3 theme with the matching brightness', () {
        expect(theme.useMaterial3, isTrue);
        expect(
          theme.brightness,
          name == 'light' ? Brightness.light : Brightness.dark,
        );
        expect(theme.colorScheme.brightness, theme.brightness);
      });

      test('exposes the money, accent and neutral extensions', () {
        final money = theme.extension<MoneyColors>()!;
        expect(money.aFavor, palette.aFavor);
        expect(money.aFavorFundo, palette.aFavorFundo);
        expect(money.contra, palette.contra);
        expect(money.contraFundo, palette.contraFundo);

        final accent = theme.extension<AccentColors>()!;
        expect(accent.acento, palette.acento);
        expect(accent.noAcento, palette.noAcento);
        expect(accent.acentoPressionado, palette.acentoPressionado);
        expect(accent.acentoTexto, palette.acentoTexto);
        expect(accent.acentoFundo, palette.acentoFundo);
        expect(accent.sombraAnotar, palette.sombraAnotar);

        final neutral = theme.extension<NeutralColors>()!;
        expect(neutral.papel, palette.papel);
        expect(neutral.superficie, palette.superficie);
        expect(neutral.superficie2, palette.superficie2);
        expect(neutral.fio, palette.fio);
        expect(neutral.contorno, palette.contorno);
        expect(neutral.contornoSuave, palette.contornoSuave);
        expect(neutral.tinta, palette.tinta);
        expect(neutral.tinta2, palette.tinta2);
        expect(neutral.placeholder, palette.placeholder);
        expect(neutral.alca, palette.alca);
        expect(neutral.veu, palette.veu);
      });

      test('maps the tokens onto the color scheme', () {
        final scheme = theme.colorScheme;
        expect(scheme.surface, palette.papel);
        expect(scheme.onSurface, palette.tinta);
        expect(scheme.onSurfaceVariant, palette.tinta2);
        expect(scheme.surfaceContainerLowest, palette.superficie);
        expect(scheme.surfaceContainerHighest, palette.superficie2);
        expect(scheme.outline, palette.contorno);
        expect(scheme.outlineVariant, palette.fio);
        expect(scheme.primary, palette.acento);
        expect(scheme.onPrimary, palette.noAcento);
        expect(scheme.secondaryContainer, palette.acentoFundo);
        expect(scheme.inverseSurface, palette.snackbar);
        expect(scheme.onInverseSurface, palette.snackbarTexto);
        expect(scheme.inversePrimary, palette.snackbarAcao);
        expect(scheme.scrim, palette.veu);
        expect(theme.scaffoldBackgroundColor, palette.papel);
      });

      test('keeps red for errors only, apart from the money colors', () {
        expect(theme.colorScheme.error, palette.perigo);
        expect(theme.colorScheme.onError, palette.noPerigo);
        expect(theme.colorScheme.errorContainer, palette.perigoFundo);
        expect(palette.contra, isNot(palette.perigo));
      });

      test('styles the system bars so their icons read on the mode', () {
        final style = theme.appBarTheme.systemOverlayStyle!;
        // Dark icons on the light paper, light icons on the dark one.
        final icons = name == 'light' ? Brightness.dark : Brightness.light;

        expect(style.statusBarColor, const Color(0x00000000));
        expect(style.statusBarIconBrightness, icons);
        // iOS takes the bar's own brightness: a light bar has dark text.
        expect(style.statusBarBrightness, theme.brightness);
        expect(style.systemNavigationBarColor, palette.papel);
        expect(style.systemNavigationBarIconBrightness, icons);
      });

      test('marks today in the date picker with the accent text color', () {
        final picker = theme.datePickerTheme;

        expect(picker.todayForegroundColor!.resolve({}), palette.acentoTexto);
        expect(
          picker.todayForegroundColor!.resolve({WidgetState.selected}),
          palette.noAcento,
        );
        expect(picker.todayBorder!.color, palette.acentoTexto);
      });

      test('colors a focused field label with the accent text color', () {
        final fields = theme.inputDecorationTheme;

        for (final style in [fields.labelStyle, fields.floatingLabelStyle]) {
          Color? colorWhen(Set<WidgetState> states) =>
              WidgetStateProperty.resolveAs(style, states)!.color;

          expect(colorWhen({}), palette.tinta2);
          expect(colorWhen({WidgetState.focused}), palette.acentoTexto);
          expect(
            colorWhen({WidgetState.focused, WidgetState.error}),
            palette.perigo,
          );
        }
      });

      test('sets Inter and the typography tokens in the text theme', () {
        final text = theme.textTheme;
        expect(text.bodyMedium!.fontFamily, 'Inter');
        expect(text.displayLarge!.fontFamily, 'Inter');
        expect(text.displayLarge!.fontSize, 52);
        expect(text.displayMedium!.fontSize, 48);
        expect(text.titleLarge!.fontSize, 20);
        expect(text.titleLarge!.fontWeight, FontWeight.w600);
        expect(text.titleMedium!.fontSize, 17);
        expect(text.bodyLarge!.fontSize, 16);
        expect(text.bodySmall!.fontSize, 12);
        expect(text.bodyMedium!.color, palette.tinta);
      });
    });
  }

  testWidgets('the context accessors read the current theme', (tester) async {
    late BuildContext captured;
    Future<void> pumpWith(ThemeData theme) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpWith(OweMeTheme.light);
    expect(captured.moneyColors.aFavor, OweMePalette.light.aFavor);
    expect(captured.accentColors.acentoTexto, OweMePalette.light.acentoTexto);
    expect(captured.neutralColors.papel, OweMePalette.light.papel);

    await pumpWith(OweMeTheme.dark);
    expect(captured.moneyColors.aFavor, OweMePalette.dark.aFavor);
    expect(captured.accentColors.acentoTexto, OweMePalette.dark.acentoTexto);
    expect(captured.neutralColors.papel, OweMePalette.dark.papel);
  });
}
