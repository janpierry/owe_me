import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/generate_due_recurring_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

class MockRecurringOweRecordRepository extends Mock
    implements RecurringOweRecordRepository {}

void main() {
  late MockRecurringOweRecordRepository mockRepository;
  late GenerateDueRecurringRecords usecase;

  final today = DateTime(2026, 12, 13);

  RecurringOweRecord buildRecurrence({
    required int id,
    required DateTime startDate,
    int? occurrences,
    YearMonth? lastGeneratedPeriod,
  }) {
    return RecurringOweRecord.create(
      id: id,
      debtorId: 3,
      oweType: OweType.debt,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      rule: RecurrenceRule.create(
        startDate: startDate,
        dayOfMonth: startDate.day,
        occurrences: occurrences,
      ).asRight(),
      lastGeneratedPeriod: lastGeneratedPeriod,
    ).asRight();
  }

  setUpAll(() {
    registerFallbackValue(<RecurrenceGeneration>[]);
  });

  setUp(() {
    mockRepository = MockRecurringOweRecordRepository();
    usecase = GenerateDueRecurringRecords(repository: mockRepository);
  });

  void stubLoad(List<RecurringOweRecord> recurrences) {
    when(() => mockRepository.loadUnendedRecurringOweRecords())
        .thenAnswer((_) async => Right(recurrences));
  }

  void stubSave() {
    when(() => mockRepository.saveGeneratedRecords(any())).thenAnswer((
      invocation,
    ) async {
      final generations =
          invocation.positionalArguments.first as List<RecurrenceGeneration>;
      return Right(
        generations.fold<int>(0, (sum, g) => sum + g.records.length),
      );
    });
  }

  List<RecurrenceGeneration> capturedGenerations() {
    return verify(() => mockRepository.saveGeneratedRecords(captureAny()))
            .captured
            .single
        as List<RecurrenceGeneration>;
  }

  group('GenerateDueRecurringRecords UseCase', () {
    test(
      'Catch-up: it saves every missed month and returns how many it created',
      () async {
        stubLoad([
          buildRecurrence(
            id: 1,
            startDate: DateTime(2026, 7, 10),
            lastGeneratedPeriod: YearMonth(2026, 8),
          ),
        ]);
        stubSave();

        final result = await usecase(today: today);

        expect(result.asRight(), 4);
        final generation = capturedGenerations().single;
        expect(generation.records.map((record) => record.recurrencePeriod), [
          YearMonth(2026, 9),
          YearMonth(2026, 10),
          YearMonth(2026, 11),
          YearMonth(2026, 12),
        ]);
        expect(generation.recurrence.lastGeneratedPeriod, YearMonth(2026, 12));
      },
    );

    test(
      'It saves every recurrence with due months in a single call',
      () async {
        stubLoad([
          buildRecurrence(
            id: 1,
            startDate: DateTime(2026, 10, 10),
            lastGeneratedPeriod: YearMonth(2026, 11),
          ),
          buildRecurrence(
            id: 2,
            startDate: DateTime(2026, 11, 5),
            lastGeneratedPeriod: YearMonth(2026, 11),
          ),
        ]);
        stubSave();

        final result = await usecase(today: today);

        expect(result.asRight(), 2);
        expect(capturedGenerations().map((g) => g.recurrence.id), [1, 2]);
      },
    );

    test('Recurrences with nothing due are left out of the save', () async {
      stubLoad([
        // Already created this month.
        buildRecurrence(
          id: 1,
          startDate: DateTime(2026, 10, 10),
          lastGeneratedPeriod: YearMonth(2026, 12),
        ),
        // Due later this month.
        buildRecurrence(
          id: 2,
          startDate: DateTime(2026, 10, 20),
          lastGeneratedPeriod: YearMonth(2026, 11),
        ),
        // Due now.
        buildRecurrence(
          id: 3,
          startDate: DateTime(2026, 10, 1),
          lastGeneratedPeriod: YearMonth(2026, 11),
        ),
      ]);
      stubSave();

      await usecase(today: today);

      expect(capturedGenerations().map((g) => g.recurrence.id), [3]);
    });

    test('Occurrences limit: it creates only up to the last period', () async {
      stubLoad([
        buildRecurrence(
          id: 1,
          startDate: DateTime(2026, 9, 10),
          occurrences: 3,
          lastGeneratedPeriod: YearMonth(2026, 9),
        ),
      ]);
      stubSave();

      final result = await usecase(today: today);

      expect(result.asRight(), 2);
      expect(
        capturedGenerations().single.records.map((r) => r.recurrencePeriod),
        [YearMonth(2026, 10), YearMonth(2026, 11)],
      );
    });

    test('When nothing is due, it saves nothing and returns 0', () async {
      stubLoad([
        buildRecurrence(
          id: 1,
          startDate: DateTime(2026, 9, 10),
          occurrences: 2,
          lastGeneratedPeriod: YearMonth(2026, 10),
        ),
      ]);

      final result = await usecase(today: today);

      expect(result.asRight(), 0);
      verifyNever(() => mockRepository.saveGeneratedRecords(any()));
    });

    test('When there are no recurrences, it returns 0', () async {
      stubLoad([]);

      final result = await usecase(today: today);

      expect(result.asRight(), 0);
      verifyNever(() => mockRepository.saveGeneratedRecords(any()));
    });

    test('Idempotent: a second run after the first creates nothing', () async {
      final recurrence = buildRecurrence(
        id: 1,
        startDate: DateTime(2026, 10, 10),
      );
      stubLoad([recurrence]);
      stubSave();
      await usecase(today: today);
      final firstRun = capturedGenerations().single;

      // The second run loads what the first one saved.
      stubLoad([firstRun.recurrence]);
      final result = await usecase(today: today);

      expect(firstRun.records, hasLength(3));
      expect(result.asRight(), 0);
      verifyNever(() => mockRepository.saveGeneratedRecords(any()));
    });

    test(
      'When loading fails, it returns the failure and saves nothing',
      () async {
        const failure = DefaultFailure('load failed');
        when(() => mockRepository.loadUnendedRecurringOweRecords())
            .thenAnswer((_) async => const Left(failure));

        final result = await usecase(today: today);

        expect(result, const Left(failure));
        verifyNever(() => mockRepository.saveGeneratedRecords(any()));
      },
    );

    test('When saving fails, it returns the failure', () async {
      const failure = DefaultFailure('save failed');
      stubLoad([buildRecurrence(id: 1, startDate: DateTime(2026, 12, 1))]);
      when(() => mockRepository.saveGeneratedRecords(any()))
          .thenAnswer((_) async => const Left(failure));

      final result = await usecase(today: today);

      expect(result, const Left(failure));
    });
  });
}
