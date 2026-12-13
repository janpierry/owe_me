import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/debtor_data_source.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:sqflite/sqflite.dart';

class MockOweMeDatabase extends Mock implements OweMeDatabase {}

class MockDatabase extends Mock implements Database {}

void main() {
  late DebtorDataSourceImpl dataSource;
  late MockOweMeDatabase mockOweMeDatabase;
  late MockDatabase mockDatabase;

  setUp(() {
    mockOweMeDatabase = MockOweMeDatabase();
    mockDatabase = MockDatabase();

    dataSource = DebtorDataSourceImpl(oweMeDatabase: mockOweMeDatabase);
    registerFallbackValue(<String, dynamic>{}); // for safety
  });

  group('getAllDebtors', () {
    test('should return a list of DebtorModel when query succeeds', () async {
      // Arrange
      final mockMapList = [
        {'id': 1, 'nickname': 'John', 'total_debt_in_cents': 0},
        {'id': 2, 'nickname': 'Jane', 'total_debt_in_cents': 1000},
      ];

      when(() => mockOweMeDatabase.database)
          .thenAnswer((_) async => mockDatabase);
      when(() => mockDatabase.query(DebtorModel.table))
          .thenAnswer((_) async => mockMapList);

      // Act
      final result = await dataSource.queryAllDebtors();

      // Assert
      expect(result, isA<List<DebtorModel>>());
      expect(result.length, 2);
      expect(
        result[0],
        const DebtorModel(id: 1, nickname: 'John', totalDebtInCents: 0),
      );
      expect(
        result[1],
        const DebtorModel(id: 2, nickname: 'Jane', totalDebtInCents: 1000),
      );

      verify(() => mockOweMeDatabase.database).called(1);
      verify(() => mockDatabase.query(DebtorModel.table)).called(1);
    });

    test('should return an empty list when no records are found', () async {
      when(() => mockOweMeDatabase.database)
          .thenAnswer((_) async => mockDatabase);
      when(() => mockDatabase.query(DebtorModel.table))
          .thenAnswer((_) async => []);

      final result = await dataSource.queryAllDebtors();

      expect(result, isEmpty);
    });

    test('should throw when database throws', () async {
      when(() => mockOweMeDatabase.database)
          .thenAnswer((_) async => mockDatabase);
      when(() => mockDatabase.query(DebtorModel.table))
          .thenThrow(Exception('DB error'));

      expect(() => dataSource.queryAllDebtors(), throwsException);
    });
  });

  group('nicknameExists', () {
    /// Makes the debtors table answer the nickname query with [nicknames],
    /// the rows left after the `where` filter.
    void givenSavedNicknames(List<String> nicknames) {
      when(() => mockOweMeDatabase.database)
          .thenAnswer((_) async => mockDatabase);
      when(
        () => mockDatabase.query(
          DebtorModel.table,
          columns: any(named: 'columns'),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer(
        (_) async => [
          for (final nickname in nicknames) {'nickname': nickname},
        ],
      );
    }

    test('is true when a saved debtor has the same nickname', () async {
      givenSavedNicknames(['Bia', 'Ana Paula']);

      expect(await dataSource.nicknameExists('Ana Paula'), isTrue);
    });

    test('ignores case and surrounding spaces', () async {
      givenSavedNicknames(['Ana Paula']);

      expect(await dataSource.nicknameExists('  ana PAULA '), isTrue);
    });

    test('ignores the case of accented letters, which SQLite LOWER() does not fold', () async {
      givenSavedNicknames(['Álvaro']);

      expect(await dataSource.nicknameExists('ÁLVARO'), isTrue);
    });

    test('is false when no saved debtor has the nickname', () async {
      givenSavedNicknames(['Bia', 'Ana Paula']);

      expect(await dataSource.nicknameExists('Ana'), isFalse);
    });

    test('reads every debtor when no id is excluded', () async {
      givenSavedNicknames([]);

      await dataSource.nicknameExists('Ana');

      verify(
        () => mockDatabase.query(
          DebtorModel.table,
          columns: ['nickname'],
          where: null,
          whereArgs: null,
        ),
      ).called(1);
    });

    test('leaves the excluded debtor out of the query', () async {
      givenSavedNicknames([]);

      await dataSource.nicknameExists('Ana', excludingId: 7);

      verify(
        () => mockDatabase.query(
          DebtorModel.table,
          columns: ['nickname'],
          where: 'id != ?',
          whereArgs: [7],
        ),
      ).called(1);
    });
  });

  group('updateDebtor', () {
    test('saves the nickname and leaves the balance as stored, which the '
        'record writes move', () async {
      when(() => mockOweMeDatabase.database)
          .thenAnswer((_) async => mockDatabase);
      when(
        () => mockDatabase.update(
          any(),
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      // The total in memory may be from before recurring records were added.
      await dataSource.updateDebtor(
        const DebtorModel(id: 3, nickname: 'Ana', totalDebtInCents: 9500),
      );

      final values =
          verify(
                () => mockDatabase.update(
                  DebtorModel.table,
                  captureAny(),
                  where: 'id = ?',
                  whereArgs: [3],
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(values['nickname'], 'Ana');
      expect(values.containsKey('total_debt_in_cents'), isFalse);
    });
  });
}
