import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

class MockRecurringOweRecordRepository extends Mock
    implements RecurringOweRecordRepository {}

void main() {
  late MockRecurringOweRecordRepository mockRepository;
  late EndRecurringOweRecord usecase;

  final today = DateTime(2026, 12, 13, 18, 5);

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
    usecase = EndRecurringOweRecord(repository: mockRepository);
  });

  group('EndRecurringOweRecord UseCase', () {
    test('It saves and returns the recurrence ended today', () async {
      when(() => mockRepository.endRecurringOweRecord(any()))
          .thenAnswer((_) async => const Right(null));

      final result = await usecase(recurrence: buildRecurrence(), today: today);

      final ended = result.asRight();
      expect(ended.endedAt, DateTime(2026, 12, 13));
      expect(ended.lastGeneratedPeriod, YearMonth(2026, 12));
      verify(() => mockRepository.endRecurringOweRecord(ended)).called(1);
      verifyNoMoreInteractions(mockRepository);
    });

    test('An ended recurrence fails and saves nothing', () async {
      final result = await usecase(
        recurrence: buildRecurrence(endedAt: DateTime(2026, 11, 2)),
        today: today,
      );

      expect(result.asLeft(), isA<RecurringOweRecordAlreadyEndedFailure>());
      verifyZeroInteractions(mockRepository);
    });

    test('When saving fails, it returns the failure', () async {
      const failure = DefaultFailure('update failed');
      when(() => mockRepository.endRecurringOweRecord(any()))
          .thenAnswer((_) async => const Left(failure));

      final result = await usecase(recurrence: buildRecurrence(), today: today);

      expect(result, const Left(failure));
    });
  });
}
