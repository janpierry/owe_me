import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/platform/system_clipboard_preview.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/person_balance_card.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final money = OweMeTheme.light.extension<MoneyColors>()!;
  final neutral = OweMeTheme.light.extension<NeutralColors>()!;
  final accent = OweMeTheme.light.extension<AccentColors>()!;

  Debtor person(String nickname, int cents) => Debtor.create(
    id: 1,
    nickname: nickname,
    totalDebt: Money(cents: cents),
  ).asRight();

  /// What the app wrote to the clipboard, through the platform channel.
  String? clipboard;

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Makes `MainActivity` answer with [sdkInt] as the Android API level.
  /// Tests run as Android. Without an answer the call would wait on the real
  /// clock, which widget tests don't advance.
  void runOnAndroidSdk(int sdkInt) => messenger.setMockMethodCallHandler(
    SystemClipboardPreview.channel,
    (call) async => sdkInt,
  );

  setUp(() {
    clipboard = null;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    runOnAndroidSdk(31);
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(SystemClipboardPreview.channel, null);
    });
  });

  Future<void> pumpCard(WidgetTester tester, Debtor person) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PersonBalanceCard(person: person),
            ),
          ),
        ),
      ),
    );
  }

  Color backgroundOf(WidgetTester tester) {
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PersonBalanceCard),
            matching: find.byType(Container),
          )
          .first,
    );
    return (card.decoration! as BoxDecoration).color!;
  }

  MoneyText amountOf(WidgetTester tester) =>
      tester.widget<MoneyText>(find.byType(MoneyText));

  final copyButton = find.byTooltip('Copiar valor');

  group('PersonBalanceCard', () {
    testWidgets('is 116 px tall', (tester) async {
      await pumpCard(tester, person('Ana Paula', 9500));

      expect(tester.getSize(find.byType(PersonBalanceCard)).height, 116);
    });

    testWidgets(
      'when the person owes you, says "Ana Paula te deve" with the amount in '
      'green on a green tint',
      (tester) async {
        await pumpCard(tester, person('Ana Paula', 9500));

        expect(find.text('Ana Paula te deve'), findsOneWidget);
        expect(amountOf(tester).amount, const Money(cents: 9500));
        expect(amountOf(tester).variant, MoneyTextVariant.display);
        expect(amountOf(tester).color, money.aFavor);
        expect(backgroundOf(tester), money.aFavorFundo);
        expect(copyButton, findsOneWidget);
      },
    );

    testWidgets(
      'when you owe the person, says "Você deve para Marcos" with the amount '
      'in orange on an orange tint, without a sign',
      (tester) async {
        await pumpCard(tester, person('Marcos', -8000));

        expect(find.text('Você deve para Marcos'), findsOneWidget);
        expect(amountOf(tester).sign, MoneySign.none);
        expect(amountOf(tester).color, money.contra);
        expect(backgroundOf(tester), money.contraFundo);
        expect(find.textContaining('−'), findsNothing);
        expect(find.textContaining('-'), findsNothing);
        expect(copyButton, findsOneWidget);
      },
    );

    testWidgets(
      'when quits, says "Você e Bia estão / Quites" on the neutral surface, '
      'with no amount to copy',
      (tester) async {
        await pumpCard(tester, person('Bia', 0));

        expect(find.text('Você e Bia estão'), findsOneWidget);
        expect(find.text('Quites'), findsOneWidget);
        expect(find.byType(MoneyText), findsNothing);
        expect(backgroundOf(tester), neutral.superficie2);
        expect(copyButton, findsNothing);
      },
    );

    group('copying', () {
      testWidgets(
        'copies the amount as shown, with a normal space after "R\$"',
        (tester) async {
          await pumpCard(tester, person('Ana Paula', 9500));

          await tester.tap(copyButton);
          await tester.pump();

          expect(clipboard, 'R\$ 95,00');
          expect(clipboard, isNot(contains(' ')));
        },
      );

      testWidgets('copies a negative balance without its sign', (tester) async {
        await pumpCard(tester, person('Marcos', -8000));

        await tester.tap(copyButton);
        await tester.pump();

        expect(clipboard, 'R\$ 80,00');
      });

      testWidgets(
        'turns the icon into a blue ✓ for 2 seconds, then back to copy',
        (tester) async {
          await pumpCard(tester, person('Ana Paula', 9500));
          expect(find.byIcon(Icons.content_copy), findsOneWidget);

          await tester.tap(copyButton);
          await tester.pump();

          expect(find.byIcon(Icons.check), findsOneWidget);
          expect(find.byIcon(Icons.content_copy), findsNothing);
          expect(
            tester.widget<IconButton>(find.byType(IconButton)).color,
            accent.acentoTexto,
          );

          await tester.pump(const Duration(milliseconds: 1900));
          expect(find.byIcon(Icons.check), findsOneWidget);

          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byIcon(Icons.content_copy), findsOneWidget);
          expect(
            tester.widget<IconButton>(find.byType(IconButton)).color,
            neutral.tinta2,
          );
          await tester.pumpAndSettle();
        },
      );

      testWidgets('shows the "Valor copiado" snackbar', (tester) async {
        await pumpCard(tester, person('Ana Paula', 9500));

        await tester.tap(copyButton);
        await tester.pump();
        await tester.pump();

        expect(find.text('Valor copiado'), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets(
        'on Android 13 or later, skips the snackbar: the system previews the '
        'copy',
        (tester) async {
          runOnAndroidSdk(33);
          await pumpCard(tester, person('Ana Paula', 9500));

          await tester.tap(copyButton);
          await tester.pump();
          await tester.pump();

          expect(clipboard, 'R\$ 95,00');
          expect(find.byIcon(Icons.check), findsOneWidget);
          expect(find.text('Valor copiado'), findsNothing);
          await tester.pumpAndSettle();
        },
      );

      testWidgets('on Android 12L, shows the snackbar', (tester) async {
        runOnAndroidSdk(32);
        await pumpCard(tester, person('Ana Paula', 9500));

        await tester.tap(copyButton);
        await tester.pump();
        await tester.pump();

        expect(find.text('Valor copiado'), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets('tells screen readers what was copied', (tester) async {
        await pumpCard(tester, person('Ana Paula', 9500));

        await tester.tap(copyButton);
        await tester.pump();

        expect(
          tester.takeAnnouncements(),
          contains(isAccessibilityAnnouncement('Valor copiado: R\$ 95,00')),
        );
        await tester.pumpAndSettle();
      });

      testWidgets('a long press on the amount copies it too', (tester) async {
        await pumpCard(tester, person('Ana Paula', 9500));

        await tester.longPress(find.byType(MoneyText));
        await tester.pump();
        await tester.pump();

        expect(clipboard, 'R\$ 95,00');
        expect(find.byIcon(Icons.check), findsOneWidget);
        expect(find.text('Valor copiado'), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets('leaving the page while the ✓ shows cancels its timer', (
        tester,
      ) async {
        await pumpCard(tester, person('Ana Paula', 9500));
        await tester.tap(copyButton);
        await tester.pump();
        expect(find.byIcon(Icons.check), findsOneWidget);

        // The test fails on its own if a timer is still pending after the
        // tree is gone.
        await tester.pumpWidget(const SizedBox());
      });
    });
  });
}
