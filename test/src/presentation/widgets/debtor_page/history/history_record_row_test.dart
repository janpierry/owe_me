import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_record_row.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

void main() {
  final money = OweMeTheme.light.extension<MoneyColors>()!;
  final neutral = OweMeTheme.light.extension<NeutralColors>()!;

  // Sunday, 13 December 2026.
  final now = DateTime(2026, 12, 13, 18);

  RecordAmount amountOf(int cents) =>
      RecordAmount.create(Money(cents: cents)).asRight();

  OweRecord oweRecord(
    OweType oweType, {
    String? description = 'Almoço',
    required DateTime date,
  }) => OweRecord.create(
    id: 1,
    amount: amountOf(3200),
    description: description,
    date: date,
    oweType: oweType,
  ).asRight();

  final pixPayment = PaymentRecord(
    id: 2,
    amount: amountOf(30000),
    date: DateTime(2026, 12, 5),
    paymentMethod: PaymentMethod.pix,
  );

  Future<void> pumpRow(
    WidgetTester tester,
    MonetaryRecord record, {
    RecurringOweRecord? recurrence,
    VoidCallback? onTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Center(
            child: HistoryRecordRow(
              record: record,
              recurrence: recurrence,
              now: now,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  MoneyText amountOfRow(WidgetTester tester) =>
      tester.widget<MoneyText>(find.byType(MoneyText));

  Icon iconOf(WidgetTester tester) => tester.widget<Icon>(find.byType(Icon));

  group('HistoryRecordRow', () {
    testWidgets(
      '"Me deve" shows the description, the day and type, and the amount '
      'with + in green',
      (tester) async {
        await pumpRow(
          tester,
          oweRecord(OweType.debt, date: DateTime(2026, 12, 9)),
        );

        expect(find.text('Almoço'), findsOneWidget);
        expect(find.text('Qua, 9 · Me deve'), findsOneWidget);
        expect(amountOfRow(tester).amount, const Money(cents: 3200));
        expect(amountOfRow(tester).sign, MoneySign.plus);
        expect(amountOfRow(tester).color, money.aFavor);
        expect(find.textContaining('+R\$'), findsOneWidget);
        expect(iconOf(tester).icon, Icons.north_east);
        expect(iconOf(tester).color, money.aFavor);
      },
    );

    testWidgets('"Eu devo" shows the amount with − (U+2212) in orange', (
      tester,
    ) async {
      await pumpRow(
        tester,
        oweRecord(
          OweType.credit,
          description: 'Uber da volta',
          date: DateTime(2026, 12, 8),
        ),
      );

      expect(find.text('Uber da volta'), findsOneWidget);
      expect(find.text('Ter, 8 · Eu devo'), findsOneWidget);
      expect(amountOfRow(tester).sign, MoneySign.minus);
      expect(amountOfRow(tester).color, money.contra);
      expect(find.textContaining('−R\$'), findsOneWidget);
      expect(find.textContaining('-'), findsNothing);
      expect(iconOf(tester).icon, Icons.south_west);
    });

    testWidgets(
      'a payment reads "Me pagou" with its method, and the amount with − in '
      'plain ink',
      (tester) async {
        await pumpRow(tester, pixPayment);

        expect(find.text('Me pagou'), findsOneWidget);
        expect(find.text('Sáb, 5 · Pix'), findsOneWidget);
        expect(amountOfRow(tester).sign, MoneySign.minus);
        expect(amountOfRow(tester).color, neutral.tinta);
        expect(find.textContaining('−R\$'), findsOneWidget);
        expect(iconOf(tester).icon, Icons.check_circle_outline);
      },
    );

    testWidgets('a record without a description reads "Sem descrição"', (
      tester,
    ) async {
      await pumpRow(
        tester,
        oweRecord(OweType.debt, description: null, date: DateTime(2026, 12, 9)),
      );

      expect(find.text('Sem descrição'), findsOneWidget);
    });

    testWidgets('a record from today says "Hoje"', (tester) async {
      await pumpRow(
        tester,
        oweRecord(OweType.debt, date: DateTime(2026, 12, 13)),
      );

      expect(find.text('Hoje · Me deve'), findsOneWidget);
    });

    testWidgets('is at least 64 px tall', (tester) async {
      await pumpRow(
        tester,
        oweRecord(OweType.debt, date: DateTime(2026, 12, 9)),
      );

      expect(
        tester.getSize(find.byType(HistoryRecordRow)).height,
        greaterThanOrEqualTo(64),
      );
    });

    testWidgets('a tap opens the record, and there is no long-press action '
        'any more', (tester) async {
      var taps = 0;
      await pumpRow(
        tester,
        oweRecord(OweType.debt, date: DateTime(2026, 12, 9)),
        onTap: () => taps++,
      );

      await tester.tap(find.byType(HistoryRecordRow));

      expect(taps, 1);
      final inkWell = tester.widget<InkWell>(
        find.descendant(
          of: find.byType(HistoryRecordRow),
          matching: find.byType(InkWell),
        ),
      );
      expect(inkWell.onLongPress, isNull);
      expect(
        tester
            .getSemantics(find.byType(HistoryRecordRow))
            .getSemanticsData()
            .hasAction(SemanticsAction.longPress),
        isFalse,
      );
    });
  });

  group('a record made by a recurrence (PessoaHistorico)', () {
    RecurringOweRecord recurrence({int? occurrences}) =>
        RecurringOweRecord.create(
          id: 3,
          debtorId: 1,
          oweType: OweType.debt,
          amount: amountOf(1500),
          description: 'Streaming',
          rule: RecurrenceRule.create(
            startDate: DateTime(2026, 11, 10),
            dayOfMonth: 10,
            occurrences: occurrences,
          ).asRight(),
        ).asRight();

    // The 2nd month of a recurrence that started in November.
    final streaming = OweRecord.create(
      id: 9,
      amount: amountOf(1500),
      description: 'Streaming',
      date: DateTime(2026, 12, 10),
      oweType: OweType.debt,
      recurrenceId: 3,
      recurrencePeriod: YearMonth(2026, 12),
    ).asRight();

    /// The subtitle's text, ↻ aside.
    String subtitle(WidgetTester tester) => tester
        .widget<RichText>(
          find.descendant(
            of: find.byType(HistoryRecordRow),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is RichText &&
                  widget.text.toPlainText().startsWith('Qui, 10'),
            ),
          ),
        )
        .text
        .toPlainText(includePlaceholders: false);

    testWidgets('with no end: the day, ↻ and "todo mês", in place of the '
        'type', (tester) async {
      await pumpRow(tester, streaming, recurrence: recurrence());

      expect(find.byIcon(Icons.repeat), findsOneWidget);
      expect(subtitle(tester), 'Qui, 10 · todo mês');
      expect(find.textContaining('Me deve'), findsNothing);
    });

    testWidgets('with an end: which one it is of how many', (tester) async {
      await pumpRow(tester, streaming, recurrence: recurrence(occurrences: 10));

      expect(find.byIcon(Icons.repeat), findsOneWidget);
      expect(subtitle(tester), 'Qui, 10 · 2 de 10');
    });

    testWidgets('screen readers hear that it repeats', (tester) async {
      await pumpRow(tester, streaming, recurrence: recurrence());

      expect(
        find.bySemanticsLabel(RegExp('Qui, 10 · repetida, todo mês')),
        findsOneWidget,
      );
    });

    testWidgets('when its recurrence isn\'t known, it still shows ↻', (
      tester,
    ) async {
      await pumpRow(tester, streaming);

      expect(find.byIcon(Icons.repeat), findsOneWidget);
      expect(subtitle(tester), 'Qui, 10 · ');
    });

    testWidgets('a record typed by hand has no ↻', (tester) async {
      await pumpRow(
        tester,
        oweRecord(OweType.debt, date: DateTime(2026, 12, 9)),
        recurrence: recurrence(),
      );

      expect(find.byIcon(Icons.repeat), findsNothing);
    });

    testWidgets('a payment never has ↻', (tester) async {
      await pumpRow(tester, pixPayment, recurrence: recurrence());

      expect(find.byIcon(Icons.repeat), findsNothing);
      expect(find.text('Sáb, 5 · Pix'), findsOneWidget);
    });
  });
}
