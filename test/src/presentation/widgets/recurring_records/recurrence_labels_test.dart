import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_repetition.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';

void main() {
  // "Today": 13 December 2026.
  final today = DateTime(2026, 12, 13);

  setUpAll(initializeIntlLocale);

  RecurringOweRecord recurrence({int? occurrences}) =>
      RecurringOweRecord.create(
        id: 3,
        debtorId: 1,
        oweType: OweType.debt,
        amount: RecordAmount.create(const Money(cents: 28990)).asRight(),
        description: 'Geladeira',
        rule: RecurrenceRule.create(
          startDate: DateTime(2026, 12, 12),
          dayOfMonth: 12,
          occurrences: occurrences,
        ).asRight(),
      ).asRight();

  OweRecord recordOf(YearMonth period) => OweRecord.create(
    id: 9,
    amount: RecordAmount.create(const Money(cents: 28990)).asRight(),
    description: 'Geladeira',
    date: DateTime(period.year, period.month, 12),
    oweType: OweType.debt,
    recurrenceId: 3,
    recurrencePeriod: period,
  ).asRight();

  test('months: "1 mês", "10 meses"', () {
    expect(RecurrenceLabels.months(1), '1 mês');
    expect(RecurrenceLabels.months(10), '10 meses');
  });

  test('rule: the day, then how long (AnotarResumoRepete)', () {
    expect(
      RecurrenceLabels.rule(dayOfMonth: 12, occurrences: 10),
      'Todo dia 12 · por 10 meses',
    );
    expect(
      RecurrenceLabels.rule(dayOfMonth: 10, occurrences: null),
      'Todo dia 10 · sem data para acabar',
    );
  });

  group('occurrence', () {
    test('"todo mês" when the recurrence has no end', () {
      expect(
        RecurrenceLabels.occurrence(recordOf(YearMonth(2027, 2)), recurrence()),
        'todo mês',
      );
    });

    test('which one of how many, counted from the first month', () {
      expect(
        RecurrenceLabels.occurrence(
          recordOf(YearMonth(2026, 12)),
          recurrence(occurrences: 10),
        ),
        '1 de 10',
      );
      expect(
        RecurrenceLabels.occurrence(
          recordOf(YearMonth(2027, 9)),
          recurrence(occurrences: 10),
        ),
        '10 de 10',
      );
    });

    test('null when the recurrence is not known', () {
      expect(
        RecurrenceLabels.occurrence(recordOf(YearMonth(2026, 12)), null),
        isNull,
      );
    });
  });

  test('dates in pt-BR', () {
    expect(
      RecurrenceLabels.dayAndMonth(DateTime(2027, 1, 10)),
      '10 de janeiro',
    );
    expect(
      RecurrenceLabels.fullDate(DateTime(2027, 9, 12)),
      '12 de setembro de 2027',
    );
    expect(
      RecurrenceLabels.date(DateTime(2026, 11, 15), today: today),
      '15 de novembro',
    );
    expect(
      RecurrenceLabels.date(DateTime(2025, 11, 15), today: today),
      '15 de novembro de 2025',
    );
  });

  group('monthRange', () {
    test('months of this year, without the year', () {
      expect(
        RecurrenceLabels.monthRange(
          YearMonth(2026, 10),
          YearMonth(2026, 12),
          today: today,
        ),
        'outubro a dezembro',
      );
    });

    test('a single month is just its name', () {
      expect(
        RecurrenceLabels.monthRange(
          YearMonth(2026, 12),
          YearMonth(2026, 12),
          today: today,
        ),
        'dezembro',
      );
    });

    test('across two years, both with their year', () {
      expect(
        RecurrenceLabels.monthRange(
          YearMonth(2026, 11),
          YearMonth(2027, 1),
          today: DateTime(2027, 1, 20),
        ),
        'novembro de 2026 a janeiro de 2027',
      );
    });
  });

  group('the review', () {
    String currency(int cents) =>
        MoneyFormatter.toStringCurrency(Money(cents: cents));

    test('the "Repetir" row: "Não repete", or the rule', () {
      expect(
        RecurrenceLabels.repetition(const NoRepetition(), dayOfMonth: 12),
        'Não repete',
      );
      expect(
        RecurrenceLabels.repetition(
          const MonthlyRepetition(months: 10),
          dayOfMonth: 12,
        ),
        'Todo dia 12 · por 10 meses',
      );
      expect(
        RecurrenceLabels.repetition(const MonthlyRepetition(), dayOfMonth: 12),
        'Todo dia 12 · sem data para acabar',
      );
    });

    test('the sheet warns about days a month can lack (29 to 31)', () {
      expect(
        RecurrenceLabels.sheetExplanation(28),
        'A cada mês, no dia 28, o app cria esta anotação de novo. Ela aparece '
        'quando você abrir o app.',
      );
      expect(
        RecurrenceLabels.sheetExplanation(31),
        endsWith('Nos meses sem dia 31, entra no último dia do mês.'),
      );
    });

    test('under the stepper: the last date and the total', () {
      expect(
        RecurrenceLabels.lastOccurrence(
          lastDate: DateTime(2027, 9, 12),
          total: const Money(cents: 289900),
        ),
        'Última: 12 de setembro de 2027 · total ${currency(289900)}',
      );
    });

    group('the note under the balance', () {
      test('with an end (AnotarResumoRepete)', () {
        expect(
          RecurrenceLabels.repetitionNote(
            recurrence(occurrences: 10),
            createdNow: 1,
          ),
          'Depois, mais ${currency(28990)} todo dia 12, até 12 de setembro de '
          '2027 (10 de 10).',
        );
      });

      test('with no end', () {
        expect(
          RecurrenceLabels.repetitionNote(recurrence(), createdNow: 1),
          'Depois, mais ${currency(28990)} todo dia 12, sem data para acabar.',
        );
      });

      test('dated months ago: how many are created now', () {
        expect(
          RecurrenceLabels.repetitionNote(recurrence(), createdNow: 3),
          'Depois, mais ${currency(28990)} todo dia 12, sem data para acabar. '
          'Vai criar 3 anotações agora.',
        );
      });

      test('every one due already: all are created now', () {
        expect(
          RecurrenceLabels.repetitionNote(
            recurrence(occurrences: 3),
            createdNow: 3,
          ),
          'Vai criar as 3 anotações agora, até 12 de fevereiro de 2027.',
        );
      });
    });
  });
}
