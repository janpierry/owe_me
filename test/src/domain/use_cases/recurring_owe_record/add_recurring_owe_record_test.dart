import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

class MockRecurringOweRecordRepository extends Mock
    implements RecurringOweRecordRepository {}

void main() {
  late MockRecurringOweRecordRepository mockRepository;
  late AddRecurringOweRecord usecase;

  final today = DateTime(2026, 12, 13, 10, 30);
  final debtor = Debtor.create(
    id: 3,
    nickname: 'Ana',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  OweRecord buildFirstRecord({
    DateTime? date,
    OweType oweType = OweType.debt,
    int cents = 28990,
  }) {
    return OweRecord.create(
      id: null,
      amount: RecordAmount.create(Money(cents: cents)).asRight(),
      date: date ?? DateTime(2026, 12, 12, 15, 40),
      description: 'Geladeira',
      oweType: oweType,
    ).asRight();
  }

  setUpAll(() {
    registerFallbackValue(
      RecurrenceGeneration(
        recurrence: RecurringOweRecord.startingWith(
          firstRecord: buildFirstRecord(),
          debtorId: 3,
          occurrences: null,
        ).asRight(),
        records: const [],
      ),
    );
  });

  setUp(() {
    mockRepository = MockRecurringOweRecordRepository();
    usecase = AddRecurringOweRecord(repository: mockRepository);
  });

  void stubSave() {
    when(() => mockRepository.addRecurringOweRecord(any()))
        .thenAnswer((invocation) async {
          final generation =
              invocation.positionalArguments.first as RecurrenceGeneration;
          return generation.recurrence.copyWith(id: 42);
        });
  }

  RecurrenceGeneration capturedGeneration() {
    return verify(() => mockRepository.addRecurringOweRecord(captureAny()))
            .captured
            .single
        as RecurrenceGeneration;
  }

  group('AddRecurringOweRecord UseCase', () {
    test(
      'It saves the recurrence with its first record, created now',
      () async {
        stubSave();

        await usecase(
          firstRecord: buildFirstRecord(),
          recordDebtor: debtor,
          occurrences: 10,
          today: today,
        );

        final generation = capturedGeneration();
        final recurrence = generation.recurrence;
        expect(recurrence.id, isNull);
        expect(recurrence.debtorId, 3);
        expect(recurrence.rule.dayOfMonth, 12);
        expect(recurrence.rule.occurrences, 10);
        expect(recurrence.lastGeneratedPeriod, YearMonth(2026, 12));
        expect(generation.records, hasLength(1));
        final first = generation.records.single;
        expect(first.date, DateTime(2026, 12, 12));
        expect(first.recurrencePeriod, YearMonth(2026, 12));
        expect(first.description, 'Geladeira');
      },
    );

    test(
      'It returns the person with the first record added to the balance',
      () async {
        stubSave();

        final result = await usecase(
          firstRecord: buildFirstRecord(),
          recordDebtor: debtor,
          occurrences: 10,
          today: today,
        );

        expect(result.asRight().totalDebt, const Money(cents: 9500 + 28990));
        expect(result.asRight().id, 3);
      },
    );

    test('A first record dated today keeps its time, so it sorts with the '
        'records saved earlier today', () async {
      stubSave();

      await usecase(
        firstRecord: buildFirstRecord(date: today),
        recordDebtor: debtor,
        occurrences: 10,
        today: today,
      );

      final first = capturedGeneration().records.single;
      expect(first.date, today);
      expect(first.recurrencePeriod, YearMonth(2026, 12));
    });

    test('A later month that falls today starts at midnight: only the first '
        'record is the one being added now', () async {
      stubSave();

      await usecase(
        firstRecord: buildFirstRecord(date: DateTime(2026, 11, 13)),
        recordDebtor: debtor,
        occurrences: null,
        today: today,
      );

      expect(capturedGeneration().records.map((record) => record.date), [
        DateTime(2026, 11, 13),
        DateTime(2026, 12, 13),
      ]);
    });

    test('A start in an earlier month creates every month since', () async {
      stubSave();

      final result = await usecase(
        firstRecord: buildFirstRecord(
          date: DateTime(2026, 10, 10),
          cents: 1500,
        ),
        recordDebtor: debtor,
        occurrences: null,
        today: today,
      );

      final generation = capturedGeneration();
      expect(generation.records.map((record) => record.date), [
        DateTime(2026, 10, 10),
        DateTime(2026, 11, 10),
        DateTime(2026, 12, 10),
      ]);
      expect(generation.recurrence.lastGeneratedPeriod, YearMonth(2026, 12));
      expect(result.asRight().totalDebt, const Money(cents: 9500 + 3 * 1500));
    });

    test('A credit lowers the balance', () async {
      stubSave();

      final result = await usecase(
        firstRecord: buildFirstRecord(oweType: OweType.credit, cents: 2000),
        recordDebtor: debtor,
        occurrences: null,
        today: today,
      );

      expect(result.asRight().totalDebt, const Money(cents: 9500 - 2000));
    });

    test('A start in the future fails and saves nothing', () async {
      final result = await usecase(
        firstRecord: buildFirstRecord(date: DateTime(2026, 12, 14)),
        recordDebtor: debtor,
        occurrences: null,
        today: today,
      );

      expect(result.asLeft(), isA<RecurrenceStartDateInFutureFailure>());
      verifyZeroInteractions(mockRepository);
    });

    test('Invalid occurrences fail and save nothing', () async {
      final result = await usecase(
        firstRecord: buildFirstRecord(),
        recordDebtor: debtor,
        occurrences: 1,
        today: today,
      );

      expect(result.asLeft(), isA<RecurringOweRecordValidationFailure>());
      expect(
        result.asLeft().cause,
        isA<RecurrenceOccurrencesBelowMinimumFailure>(),
      );
      verifyZeroInteractions(mockRepository);
    });

    test('A person without an id fails and saves nothing', () async {
      final unsaved = Debtor.create(nickname: 'Ana').asRight();

      final result = await usecase(
        firstRecord: buildFirstRecord(),
        recordDebtor: unsaved,
        occurrences: null,
        today: today,
      );

      expect(result.asLeft(), isA<DebtorIdNotFoundFailure>());
      verifyZeroInteractions(mockRepository);
    });

    test('When saving fails, it returns the failure', () async {
      const failure = DefaultFailure('insert failed');
      when(() => mockRepository.addRecurringOweRecord(any()))
          .thenAnswer((_) async => const Left(failure));

      final result = await usecase(
        firstRecord: buildFirstRecord(),
        recordDebtor: debtor,
        occurrences: null,
        today: today,
      );

      expect(result, const Left(failure));
    });
  });
}
