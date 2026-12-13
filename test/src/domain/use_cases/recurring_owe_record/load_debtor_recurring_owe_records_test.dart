import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';

class MockRecurringOweRecordRepository extends Mock
    implements RecurringOweRecordRepository {}

void main() {
  late MockRecurringOweRecordRepository mockRepository;
  late LoadDebtorRecurringOweRecords usecase;

  final debtor = Debtor.create(id: 3, nickname: 'Ana').asRight();

  setUp(() {
    mockRepository = MockRecurringOweRecordRepository();
    usecase = LoadDebtorRecurringOweRecords(repository: mockRepository);
  });

  group('LoadDebtorRecurringOweRecords UseCase', () {
    test("It returns the person's recurrences from the repository", () async {
      final recurrences = [
        RecurringOweRecord.create(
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
        ).asRight(),
      ];
      when(() => mockRepository.loadDebtorRecurringOweRecords(debtor))
          .thenAnswer((_) async => Right(recurrences));

      final result = await usecase(debtor);

      expect(result.asRight(), recurrences);
      verify(() => mockRepository.loadDebtorRecurringOweRecords(debtor))
          .called(1);
      verifyNoMoreInteractions(mockRepository);
    });

    test('When the repository fails, it returns the failure', () async {
      const failure = DefaultFailure('load failed');
      when(() => mockRepository.loadDebtorRecurringOweRecords(debtor))
          .thenAnswer((_) async => const Left(failure));

      final result = await usecase(debtor);

      expect(result, const Left(failure));
    });
  });
}
