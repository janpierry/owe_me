import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/history/build_history.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';

void main() {
  // "Today" in these tests: 13 December 2026.
  final now = DateTime(2026, 12, 13, 15, 30);

  var nextId = 1;

  RecordAmount amountOf(int cents) =>
      RecordAmount.create(Money(cents: cents)).asRight();

  OweRecord theyOweMe(int cents, DateTime date, {int? id}) => OweRecord.create(
    id: id ?? nextId++,
    amount: amountOf(cents),
    date: date,
    description: null,
    oweType: OweType.debt,
  ).asRight();

  OweRecord iOweThem(int cents, DateTime date, {int? id}) => OweRecord.create(
    id: id ?? nextId++,
    amount: amountOf(cents),
    date: date,
    description: null,
    oweType: OweType.credit,
  ).asRight();

  PaymentRecord theyPaidMe(int cents, DateTime date, {int? id}) =>
      PaymentRecord(
        id: id ?? nextId++,
        amount: amountOf(cents),
        date: date,
        paymentMethod: PaymentMethod.pix,
      );

  MonthSummary summary(
    int year,
    int month,
    int recordCount,
    int notedCents, {
    bool showsYear = false,
  }) => MonthSummary(
    month: YearMonth(year, month),
    recordCount: recordCount,
    notedInMonth: Money(cents: notedCents),
    showsYear: showsYear,
  );

  setUp(() => nextId = 1);

  group('buildHistory', () {
    test('With no records, it returns an empty list', () {
      expect(buildHistory(const [], now: now), isEmpty);
    });

    test(
      'It puts each record under the header of its month, newest month first',
      () {
        final cinema = theyOweMe(4500, DateTime(2026, 12, 13));
        final lunch = theyOweMe(3200, DateTime(2026, 12, 9));
        final pizza = theyOweMe(15000, DateTime(2026, 11, 20));

        final history = buildHistory([pizza, lunch, cinema], now: now);

        expect(history, [
          MonthHeader(summary(2026, 12, 2, 7700)),
          RecordItem(cinema),
          RecordItem(lunch),
          MonthHeader(summary(2026, 11, 1, 15000)),
          RecordItem(pizza),
        ]);
      },
    );

    test(
      'Within a month, records go newest first, whatever the input order',
      () {
        final day5 = theyOweMe(100, DateTime(2026, 12, 5));
        final day9 = theyOweMe(200, DateTime(2026, 12, 9));
        final day7 = theyOweMe(300, DateTime(2026, 12, 7));

        final history = buildHistory([day5, day9, day7], now: now);

        expect(history.whereType<RecordItem>().map((item) => item.record), [
          day9,
          day7,
          day5,
        ]);
      },
    );

    test('Records on the same day go newest added first (higher id)', () {
      final first = theyOweMe(100, DateTime(2026, 12, 9), id: 10);
      final second = theyOweMe(200, DateTime(2026, 12, 9), id: 11);

      final history = buildHistory([first, second], now: now);

      expect(history.whereType<RecordItem>().map((item) => item.record), [
        second,
        first,
      ]);
    });

    test('It does not change the list it is given', () {
      final older = theyOweMe(100, DateTime(2026, 12, 5));
      final newer = theyOweMe(200, DateTime(2026, 12, 9));
      final records = [older, newer];

      buildHistory(records, now: now);

      expect(records, [older, newer]);
    });

    group('the months', () {
      test('The same month of different years are different months, and a '
          'month of another year shows its year', () {
        final thisDecember = theyOweMe(100, DateTime(2026, 12, 1));
        final lastDecember = theyOweMe(200, DateTime(2025, 12, 1));

        final history = buildHistory(
          [lastDecember, thisDecember],
          now: now,
          expandedMonths: {YearMonth(2025, 12)},
        );

        expect(history, [
          MonthHeader(summary(2026, 12, 1, 100)),
          RecordItem(thisDecember),
          MonthHeader(
            summary(2025, 12, 1, 200, showsYear: true),
            isCollapsible: true,
          ),
          RecordItem(lastDecember),
        ]);
      });

      test('Across a new year, January comes before the December before it, '
          'which is still open as the previous month and shows its year', () {
        final january = theyOweMe(100, DateTime(2027, 1, 3));
        final december = theyOweMe(200, DateTime(2026, 12, 20));

        final history = buildHistory([
          december,
          january,
        ], now: DateTime(2027, 1, 5));

        expect(history, [
          MonthHeader(summary(2027, 1, 1, 100)),
          RecordItem(january),
          MonthHeader(summary(2026, 12, 1, 200, showsYear: true)),
          RecordItem(december),
        ]);
      });

      test('It counts every record of the month, payments included', () {
        final history = buildHistory([
          theyOweMe(100, DateTime(2026, 12, 1)),
          iOweThem(100, DateTime(2026, 12, 2)),
          theyPaidMe(100, DateTime(2026, 12, 3)),
        ], now: now);

        expect((history.first as MonthHeader).summary.recordCount, 3);
      });
    });

    group('"anotado no mês"', () {
      test('is the sum of "Me deve" minus the sum of "Eu devo", without the '
          'payments', () {
        // The month of Ana Paula's example: 45 + 15 + 32 − 20 + 23, and the
        // R$ 300,00 she paid stays out of it.
        final history = buildHistory([
          theyOweMe(4500, DateTime(2026, 12, 13)),
          theyOweMe(1500, DateTime(2026, 12, 10)),
          theyOweMe(3200, DateTime(2026, 12, 9)),
          iOweThem(2000, DateTime(2026, 12, 8)),
          theyOweMe(2300, DateTime(2026, 12, 7)),
          theyPaidMe(30000, DateTime(2026, 12, 5)),
        ], now: now);

        expect(
          (history.first as MonthHeader).summary,
          summary(2026, 12, 6, 9500),
        );
      });

      test('is negative when "Eu devo" outweighs "Me deve"', () {
        final history = buildHistory([
          iOweThem(8000, DateTime(2026, 12, 13)),
        ], now: now);

        expect(
          (history.first as MonthHeader).summary.notedInMonth,
          const Money(cents: -8000),
        );
      });

      test('is zero in a month with only payments', () {
        final history = buildHistory([
          theyPaidMe(18000, DateTime(2026, 11, 3)),
        ], now: now);

        expect((history.first as MonthHeader).summary.notedInMonth, Money.zero);
      });
    });

    group('collapsing', () {
      final december = theyOweMe(100, DateTime(2026, 12, 9));
      final november = theyOweMe(200, DateTime(2026, 11, 9));
      final october = theyOweMe(300, DateTime(2026, 10, 9));
      final octoberPayment = theyPaidMe(300, DateTime(2026, 10, 2));
      final june = iOweThem(400, DateTime(2026, 6, 9));
      final records = [december, november, october, octoberPayment, june];

      test('The current and previous months are open, and each older month is '
          'one collapsed row without its records', () {
        final history = buildHistory(records, now: now);

        expect(history, [
          MonthHeader(summary(2026, 12, 1, 100)),
          RecordItem(december),
          MonthHeader(summary(2026, 11, 1, 200)),
          RecordItem(november),
          CollapsedMonth(summary(2026, 10, 2, 300)),
          CollapsedMonth(summary(2026, 6, 1, -400)),
        ]);
      });

      test('An expanded older month shows its header, which can collapse it '
          'again, and its records; the others stay collapsed', () {
        final history = buildHistory(
          records,
          now: now,
          expandedMonths: {YearMonth(2026, 10)},
        );

        expect(history.sublist(4), [
          MonthHeader(summary(2026, 10, 2, 300), isCollapsible: true),
          RecordItem(october),
          RecordItem(octoberPayment),
          CollapsedMonth(summary(2026, 6, 1, -400)),
        ]);
      });

      test('Expanding an open month changes nothing', () {
        expect(
          buildHistory(
            records,
            now: now,
            expandedMonths: {YearMonth(2026, 12), YearMonth(2026, 11)},
          ),
          buildHistory(records, now: now),
        );
      });

      test('With no previous month, an older month still collapses', () {
        final history = buildHistory([december, october], now: now);

        expect(history, [
          MonthHeader(summary(2026, 12, 1, 100)),
          RecordItem(december),
          CollapsedMonth(summary(2026, 10, 1, 300)),
        ]);
      });

      test('Without records this month, last month is still open', () {
        final history = buildHistory([november], now: DateTime(2026, 12, 1));

        expect(history, [
          MonthHeader(summary(2026, 11, 1, 200)),
          RecordItem(november),
        ]);
      });
    });

    test('A record made by a recurrence carries it; the others carry '
        'none', () {
      final streaming = RecurringOweRecord.create(
        id: 3,
        debtorId: 1,
        oweType: OweType.debt,
        amount: amountOf(1500),
        description: 'Streaming',
        rule: RecurrenceRule.create(
          startDate: DateTime(2026, 10, 10),
          dayOfMonth: 10,
          occurrences: null,
        ).asRight(),
      ).asRight();
      final december = OweRecord.create(
        id: 20,
        amount: amountOf(1500),
        description: 'Streaming',
        date: DateTime(2026, 12, 10),
        oweType: OweType.debt,
        recurrenceId: 3,
        recurrencePeriod: YearMonth(2026, 12),
      ).asRight();
      // Made by a recurrence that isn't in the list.
      final orphan = OweRecord.create(
        id: 21,
        amount: amountOf(900),
        description: 'Academia',
        date: DateTime(2026, 12, 8),
        oweType: OweType.debt,
        recurrenceId: 4,
        recurrencePeriod: YearMonth(2026, 12),
      ).asRight();
      final lunch = theyOweMe(3200, DateTime(2026, 12, 9), id: 22);

      final items = buildHistory(
        [december, lunch, orphan],
        now: now,
        recurrences: [streaming],
      );

      expect(items.whereType<RecordItem>(), [
        RecordItem(december, recurrence: streaming),
        RecordItem(lunch),
        RecordItem(orphan),
      ]);
    });

    test('Without [now], it takes the current month from the clock', () {
      final today = DateTime.now();
      final record = theyOweMe(100, today);

      expect(buildHistory([record]), [
        MonthHeader(
          MonthSummary(
            month: YearMonth.fromDate(today),
            recordCount: 1,
            notedInMonth: const Money(cents: 100),
            showsYear: false,
          ),
        ),
        RecordItem(record),
      ]);
    });
  });
}
