import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

class MockRecurringOweRecordRepository extends Mock
    implements RecurringOweRecordRepository {}

void main() {
  late MockRecurringOweRecordRepository mockRepository;
  late EditRecurringOweRecord usecase;

  final newAmount = RecordAmount.create(const Money(cents: 1800)).asRight();

  RecurringOweRecord buildRecurrence({DateTime? endedAt}) {
    return RecurringOweRecord.create(
      id: 1,
      debtorId: 3,
      oweType: OweType.debt,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      rule: RecurrenceRule.create(
        startDate: DateTime(2026, 10, 10),
        dayOfMonth: 10,
        occurrences: null,
      ).asRight(),
      lastGeneratedPeriod: YearMonth(2026, 12),
      endedAt: endedAt,
    ).asRight();
  }

  setUpAll(() {
    registerFallbackValue(buildRecurrence());
  });

  setUp(() {
    mockRepository = MockRecurringOweRecordRepository();
    usecase = EditRecurringOweRecord(repository: mockRepository);
  });

  group('EditRecurringOweRecord UseCase', () {
    test('It saves and returns the recurrence with the new terms', () async {
      when(() => mockRepository.editRecurringOweRecord(any()))
          .thenAnswer((_) async => const Right(null));

      final result = await usecase(
        recurrence: buildRecurrence(),
        amount: newAmount,
        description: 'Streaming família',
        dayOfMonth: 20,
        occurrences: 6,
      );

      final edited = result.asRight();
      expect(edited.amount, newAmount);
      expect(edited.description, 'Streaming família');
      expect(edited.rule.dayOfMonth, 20);
      expect(edited.rule.occurrences, 6);
      expect(edited.lastGeneratedPeriod, YearMonth(2026, 12));
      verify(() => mockRepository.editRecurringOweRecord(edited)).called(1);
      verifyNoMoreInteractions(mockRepository);
    });

    test('An ended recurrence fails and saves nothing', () async {
      final result = await usecase(
        recurrence: buildRecurrence(endedAt: DateTime(2026, 12, 1)),
        amount: newAmount,
        description: 'Streaming',
        dayOfMonth: 10,
        occurrences: null,
      );

      expect(result.asLeft(), isA<RecurringOweRecordAlreadyEndedFailure>());
      verifyZeroInteractions(mockRepository);
    });

    test('Invalid terms fail and save nothing', () async {
      final result = await usecase(
        recurrence: buildRecurrence(),
        amount: newAmount,
        description: 'Streaming',
        dayOfMonth: 0,
        occurrences: null,
      );

      expect(result.asLeft(), isA<RecurringOweRecordValidationFailure>());
      verifyZeroInteractions(mockRepository);
    });

    test('When saving fails, it returns the failure', () async {
      const failure = DefaultFailure('update failed');
      when(() => mockRepository.editRecurringOweRecord(any()))
          .thenAnswer((_) async => const Left(failure));

      final result = await usecase(
        recurrence: buildRecurrence(),
        amount: newAmount,
        description: 'Streaming',
        dayOfMonth: 10,
        occurrences: null,
      );

      expect(result, const Left(failure));
    });
  });
}
