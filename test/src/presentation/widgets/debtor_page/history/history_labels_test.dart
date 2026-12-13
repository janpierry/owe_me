import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_labels.dart';

void main() {
  MonthSummary summary(
    int year,
    int month, {
    int recordCount = 4,
    bool showsYear = false,
  }) => MonthSummary(
    month: YearMonth(year, month),
    recordCount: recordCount,
    notedInMonth: Money.zero,
    showsYear: showsYear,
  );

  group('HistoryLabels', () {
    test('names every month in pt-BR, capitalized', () {
      expect(
        [for (var m = 1; m <= 12; m++) HistoryLabels.month(summary(2026, m))],
        [
          'Janeiro',
          'Fevereiro',
          'Março',
          'Abril',
          'Maio',
          'Junho',
          'Julho',
          'Agosto',
          'Setembro',
          'Outubro',
          'Novembro',
          'Dezembro',
        ],
      );
    });

    test('adds the year to a month of another year', () {
      expect(
        HistoryLabels.month(summary(2025, 12, showsYear: true)),
        'Dezembro de 2025',
      );
    });

    test('counts records in the singular and the plural', () {
      expect(HistoryLabels.recordCount(1), '1 anotação');
      expect(HistoryLabels.recordCount(6), '6 anotações');
    });

    test('reads a collapsed month as an action', () {
      expect(
        HistoryLabels.expandMonth(summary(2026, 10)),
        'Mostrar 4 anotações de outubro',
      );
      expect(
        HistoryLabels.expandMonth(
          summary(2025, 3, recordCount: 1, showsYear: true),
        ),
        'Mostrar 1 anotação de março de 2025',
      );
    });

    group('day', () {
      final now = DateTime(2026, 12, 13, 9);

      test('is "Hoje" for any time of today', () {
        expect(HistoryLabels.day(DateTime(2026, 12, 13), now: now), 'Hoje');
        expect(
          HistoryLabels.day(DateTime(2026, 12, 13, 23, 59), now: now),
          'Hoje',
        );
      });

      test('is the short weekday and the day for other days', () {
        // 7 to 13 December 2026 run Monday to Sunday.
        expect(
          [
            for (var day = 7; day <= 12; day++)
              HistoryLabels.day(DateTime(2026, 12, day), now: now),
          ],
          ['Seg, 7', 'Ter, 8', 'Qua, 9', 'Qui, 10', 'Sex, 11', 'Sáb, 12'],
        );
        expect(HistoryLabels.day(DateTime(2026, 11, 29), now: now), 'Dom, 29');
      });

      test('the same day of another month or year is not today', () {
        expect(HistoryLabels.day(DateTime(2026, 11, 13), now: now), 'Sex, 13');
        expect(HistoryLabels.day(DateTime(2025, 12, 13), now: now), 'Sáb, 13');
      });
    });
  });
}
