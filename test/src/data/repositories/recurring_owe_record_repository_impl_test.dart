import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/data_sources/recurring_owe_record_data_source.dart';
import 'package:owe_me/src/data/models/recurrence_generation_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:owe_me/src/data/repositories/recurring_owe_record_repository_impl.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

class MockRecurringOweRecordDataSource extends Mock
    implements RecurringOweRecordDataSource {}

void main() {
  late MockRecurringOweRecordDataSource mockDataSource;
  late RecurringOweRecordRepositoryImpl repository;

  final today = DateTime(2026, 12, 13);
  final debtor = Debtor.create(id: 3, nickname: 'Ana').asRight();

  RecurringOweRecord buildRecurrence({
    int? id = 7,
    OweType oweType = OweType.debt,
    YearMonth? lastGeneratedPeriod,
  }) {
    return RecurringOweRecord.create(
      id: id,
      debtorId: 3,
      oweType: oweType,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      rule: RecurrenceRule.create(
        startDate: DateTime(2026, 11, 10),
        dayOfMonth: 10,
        occurrences: null,
      ).asRight(),
      lastGeneratedPeriod: lastGeneratedPeriod,
    ).asRight();
  }

  const storedModel = RecurringOweRecordModel(
    id: 7,
    debtorId: 3,
    oweType: 'debt',
    amountInCents: 1500,
    description: 'Streaming',
    startDate: '2026-11-10T00:00:00.000',
    dayOfMonth: 10,
    occurrences: null,
    lastGeneratedPeriod: '2026-12',
    endedAt: null,
  );

  setUpAll(() {
    registerFallbackValue(
      const RecurrenceGenerationModel(recurrence: storedModel, records: []),
    );
    registerFallbackValue(<RecurrenceGenerationModel>[]);
    registerFallbackValue(storedModel);
  });

  setUp(() {
    mockDataSource = MockRecurringOweRecordDataSource();
    repository = RecurringOweRecordRepositoryImpl(
      recurringOweRecordDataSource: mockDataSource,
    );
  });

  group('addRecurringOweRecord', () {
    test(
      'It saves the generation and returns the recurrence with its new id',
      () async {
        when(() => mockDataSource.insertRecurrenceWithRecords(any()))
            .thenAnswer((_) async => 7);
        final generation = buildRecurrence(id: null)
            .generateDue(today)
            .asRight();

        final result = await repository.addRecurringOweRecord(generation);

        expect(
          result.asRight(),
          generation.recurrence.copyWith(id: 7).asRight(),
        );
        final model =
            verify(
                  () =>
                      mockDataSource.insertRecurrenceWithRecords(captureAny()),
                ).captured.single
                as RecurrenceGenerationModel;
        expect(model.recurrence.id, isNull);
        expect(model.recurrence.lastGeneratedPeriod, '2026-12');
        expect(model.records.map((r) => r.record.recurrencePeriod), [
          '2026-11',
          '2026-12',
        ]);
        expect(model.records.map((r) => r.record.debtorId), everyElement(3));
        expect(model.records.map((r) => r.balanceDeltaInCents), [1500, 1500]);
      },
    );

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.insertRecurrenceWithRecords(any()))
          .thenThrow(Exception('insert failed'));
      final generation = buildRecurrence(id: null).generateDue(today).asRight();

      final result = await repository.addRecurringOweRecord(generation);

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('saveGeneratedRecords', () {
    test(
      'It passes every generation with the balance change of each record',
      () async {
        when(() => mockDataSource.insertGeneratedRecords(any()))
            .thenAnswer((_) async => 3);
        final debt = buildRecurrence(
          id: 7,
          lastGeneratedPeriod: YearMonth(2026, 11),
        ).generateDue(today).asRight();
        final credit = buildRecurrence(
          id: 8,
          oweType: OweType.credit,
        ).generateDue(today).asRight();

        final result = await repository.saveGeneratedRecords([debt, credit]);

        expect(result.asRight(), 3);
        final models =
            verify(() => mockDataSource.insertGeneratedRecords(captureAny()))
                    .captured
                    .single
                as List<RecurrenceGenerationModel>;
        expect(models.map((m) => m.recurrence.id), [7, 8]);
        expect(models.first.recurrence.lastGeneratedPeriod, '2026-12');
        expect(models.first.records.single.record.recurrenceId, 7);
        expect(models.first.records.single.balanceDeltaInCents, 1500);
        expect(
          models.last.records.map((r) => r.balanceDeltaInCents),
          everyElement(-1500),
        );
      },
    );

    test(
      'A generation of an unsaved recurrence fails and saves nothing',
      () async {
        final generation = buildRecurrence(id: null)
            .generateDue(today)
            .asRight();

        final result = await repository.saveGeneratedRecords([generation]);

        expect(result.asLeft(), isA<RecurringOweRecordIdNotFoundFailure>());
        verifyZeroInteractions(mockDataSource);
      },
    );

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.insertGeneratedRecords(any()))
          .thenThrow(Exception('transaction failed'));

      final result = await repository.saveGeneratedRecords([
        buildRecurrence().generateDue(today).asRight(),
      ]);

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('editRecurringOweRecord', () {
    test('It saves the recurrence terms', () async {
      when(() => mockDataSource.updateRecurrenceTerms(any()))
          .thenAnswer((_) async {});

      final result = await repository.editRecurringOweRecord(
        buildRecurrence(lastGeneratedPeriod: YearMonth(2026, 12)),
      );

      expect(result.isRight(), isTrue);
      verify(() => mockDataSource.updateRecurrenceTerms(storedModel)).called(1);
    });

    test('A recurrence without an id fails', () async {
      final result = await repository.editRecurringOweRecord(
        buildRecurrence(id: null),
      );

      expect(result.asLeft(), isA<RecurringOweRecordIdNotFoundFailure>());
      verifyZeroInteractions(mockDataSource);
    });

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.updateRecurrenceTerms(any()))
          .thenThrow(Exception('update failed'));

      final result = await repository.editRecurringOweRecord(buildRecurrence());

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('endRecurringOweRecord', () {
    test('It saves the end date', () async {
      when(() => mockDataSource.updateRecurrenceEnd(any()))
          .thenAnswer((_) async {});
      final ended = buildRecurrence().end(today).asRight();

      final result = await repository.endRecurringOweRecord(ended);

      expect(result.isRight(), isTrue);
      final model =
          verify(() => mockDataSource.updateRecurrenceEnd(captureAny()))
                  .captured
                  .single
              as RecurringOweRecordModel;
      expect(model.endedAt, '2026-12-13T00:00:00.000');
    });

    test('A recurrence without an id fails', () async {
      final result = await repository.endRecurringOweRecord(
        buildRecurrence(id: null),
      );

      expect(result.asLeft(), isA<RecurringOweRecordIdNotFoundFailure>());
      verifyZeroInteractions(mockDataSource);
    });

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.updateRecurrenceEnd(any()))
          .thenThrow(Exception('update failed'));

      final result = await repository.endRecurringOweRecord(buildRecurrence());

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('loadDebtorRecurringOweRecords', () {
    test("It returns the person's recurrences as entities", () async {
      when(() => mockDataSource.queryRecurrencesByDebtorId(3))
          .thenAnswer((_) async => [storedModel]);

      final result = await repository.loadDebtorRecurringOweRecords(debtor);

      expect(result.asRight(), [
        buildRecurrence(lastGeneratedPeriod: YearMonth(2026, 12)),
      ]);
    });

    test('A person without an id fails', () async {
      final result = await repository.loadDebtorRecurringOweRecords(
        Debtor.create(nickname: 'Ana').asRight(),
      );

      expect(result.asLeft(), isA<DebtorIdNotFoundFailure>());
      verifyZeroInteractions(mockDataSource);
    });

    test('Corrupt data returns a DataIntegrityFailure', () async {
      const corrupt = RecurringOweRecordModel(
        id: 7,
        debtorId: 3,
        oweType: 'debt',
        amountInCents: 0,
        description: null,
        startDate: '2026-11-10T00:00:00.000',
        dayOfMonth: 10,
        occurrences: null,
        lastGeneratedPeriod: null,
        endedAt: null,
      );
      when(() => mockDataSource.queryRecurrencesByDebtorId(3))
          .thenAnswer((_) async => [corrupt]);

      final result = await repository.loadDebtorRecurringOweRecords(debtor);

      expect(result.asLeft(), isA<DataIntegrityFailure>());
    });

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.queryRecurrencesByDebtorId(3))
          .thenThrow(Exception('query failed'));

      final result = await repository.loadDebtorRecurringOweRecords(debtor);

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('loadUnendedRecurringOweRecords', () {
    test('It returns the recurrences not ended yet as entities', () async {
      when(() => mockDataSource.queryUnendedRecurrences())
          .thenAnswer((_) async => [storedModel]);

      final result = await repository.loadUnendedRecurringOweRecords();

      expect(result.asRight(), [
        buildRecurrence(lastGeneratedPeriod: YearMonth(2026, 12)),
      ]);
    });

    test('When the data source throws, it returns a DefaultFailure', () async {
      when(() => mockDataSource.queryUnendedRecurrences())
          .thenThrow(Exception('query failed'));

      final result = await repository.loadUnendedRecurringOweRecords();

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });
}
