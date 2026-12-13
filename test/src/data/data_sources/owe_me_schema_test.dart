import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/owe_me_schema.dart';
import 'package:sqflite/sqflite.dart';

class MockDatabaseExecutor extends Mock implements DatabaseExecutor {}

/// Collapses whitespace so a statement can be matched on one line.
String _oneLine(String sql) => sql.replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  late MockDatabaseExecutor db;
  late List<String> executed;

  setUp(() {
    db = MockDatabaseExecutor();
    executed = [];
    when(() => db.execute(any())).thenAnswer((invocation) async {
      executed.add(_oneLine(invocation.positionalArguments.first as String));
    });
  });

  group('OweMeSchema', () {
    test('is at version 2, the first one with recurrences', () {
      expect(OweMeSchema.version, 2);
    });

    group('upgrade from version 1 (the MVP, 1.0.0)', () {
      test(
        'only adds: no statement drops, renames, deletes or updates',
        () async {
          await OweMeSchema.upgrade(db, from: 1);

          expect(executed, isNotEmpty);
          // Every step creates a table or an index, or adds a column. ("ON
          // DELETE CASCADE" inside a CREATE TABLE is a foreign key rule, not
          // a deletion.)
          for (final sql in executed) {
            expect(
              sql,
              matches(
                RegExp(
                  r'^(CREATE TABLE|CREATE UNIQUE INDEX|ALTER TABLE \w+ ADD COLUMN) ',
                ),
              ),
              reason: sql,
            );
          }
        },
      );

      test('creates the recurrences table, then adds the two columns, then '
          'the unique index', () async {
        await OweMeSchema.upgrade(db, from: 1);

        expect(executed, hasLength(4));
        expect(executed[0], startsWith('CREATE TABLE recurring_owe_records ('));
        expect(
          executed[1],
          'ALTER TABLE owe_records ADD COLUMN recurrence_id INTEGER '
          'REFERENCES recurring_owe_records(id) ON DELETE SET NULL;',
        );
        expect(
          executed[2],
          'ALTER TABLE owe_records ADD COLUMN recurrence_period TEXT;',
        );
        expect(
          executed[3],
          'CREATE UNIQUE INDEX owe_records_recurrence_period_unique '
          'ON owe_records (recurrence_id, recurrence_period);',
        );
      });
    });

    test('upgrade from the current version does nothing', () async {
      await OweMeSchema.upgrade(db, from: OweMeSchema.version);

      expect(executed, isEmpty);
    });

    group('create', () {
      test('builds the MVP tables first, then runs the upgrade steps, so a '
          'fresh install and an upgraded database match', () async {
        await OweMeSchema.create(db);

        final created = executed
            .where((sql) => sql.startsWith('CREATE TABLE'))
            .map((sql) => RegExp(r'CREATE TABLE (\w+)').firstMatch(sql)![1])
            .toList();
        expect(created, [
          'debtors',
          'owe_records',
          'payment_records',
          'favorite_descriptions',
          'recurring_owe_records',
        ]);

        final upgradeOnly = MockDatabaseExecutor();
        final upgradeStatements = <String>[];
        when(() => upgradeOnly.execute(any())).thenAnswer((invocation) async {
          upgradeStatements.add(
            _oneLine(invocation.positionalArguments.first as String),
          );
        });
        await OweMeSchema.upgrade(upgradeOnly, from: 1);

        expect(
          executed.sublist(executed.length - upgradeStatements.length),
          upgradeStatements,
        );
      });

      test('creates the MVP tables exactly as 1.0.0 did', () async {
        await OweMeSchema.create(db);

        expect(executed.take(4), [
          'CREATE TABLE debtors ( id INTEGER PRIMARY KEY AUTOINCREMENT, '
              'nickname TEXT NOT NULL, total_debt_in_cents INTEGER NOT NULL );',
          'CREATE TABLE owe_records ( id INTEGER PRIMARY KEY AUTOINCREMENT, '
              'debtor_id INTEGER NOT NULL, amount_in_cents INTEGER NOT NULL, '
              'description TEXT, date TEXT NOT NULL, '
              'owe_type INTEGER NOT NULL, FOREIGN KEY (debtor_id) '
              'REFERENCES debtors(id) ON DELETE CASCADE );',
          'CREATE TABLE payment_records ( id INTEGER PRIMARY KEY '
              'AUTOINCREMENT, debtor_id INTEGER NOT NULL, '
              'amount_in_cents INTEGER NOT NULL, date TEXT NOT NULL, '
              'payment_type TEXT NOT NULL, FOREIGN KEY (debtor_id) '
              'REFERENCES debtors(id) ON DELETE CASCADE );',
          'CREATE TABLE favorite_descriptions ( id INTEGER PRIMARY KEY '
              'AUTOINCREMENT, debtor_id INTEGER NOT NULL, '
              'description TEXT NOT NULL, favorite_type TEXT NOT NULL, '
              'FOREIGN KEY (debtor_id) REFERENCES debtors(id) '
              'ON DELETE CASCADE );',
        ]);
      });
    });
  });
}
