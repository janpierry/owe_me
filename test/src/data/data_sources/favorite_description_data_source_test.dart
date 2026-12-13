import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/favorite_description_data_source.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:sqflite/sqflite.dart';

class MockOweMeDatabase extends Mock implements OweMeDatabase {}

class MockDatabase extends Mock implements Database {}

void main() {
  late MockOweMeDatabase oweMeDatabase;
  late MockDatabase database;
  late FavoriteDescriptionDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(<String, Object?>{});
    registerFallbackValue(<Object?>[]);
  });

  setUp(() {
    oweMeDatabase = MockOweMeDatabase();
    database = MockDatabase();
    dataSource = FavoriteDescriptionDataSourceImpl(
      oweMeDatabase: oweMeDatabase,
    );
    when(() => oweMeDatabase.database).thenAnswer((_) async => database);
  });

  group('the usage-ordered query', () {
    const query = FavoriteDescriptionDataSourceImpl.usageOrderedQuery;

    test('counts the person\'s records of the same type and text', () {
      expect(query, contains('LEFT JOIN owe_records r'));
      expect(query, contains('r.debtor_id = f.debtor_id'));
      expect(query, contains('r.owe_type = f.favorite_type'));
      expect(query, contains('r.description = f.description'));
      expect(query, contains('GROUP BY f.id'));
    });

    test('puts the most used first, then the latest used, then the newest', () {
      expect(
        query,
        endsWith('ORDER BY COUNT(r.id) DESC, MAX(r.date) DESC, f.id DESC'),
      );
    });
  });

  group('loading', () {
    final rows = [
      {
        'id': 3,
        'debtor_id': 1,
        'description': 'Pizza',
        'favorite_type': 'debt',
      },
      {
        'id': 1,
        'debtor_id': 1,
        'description': 'Almoço',
        'favorite_type': 'debt',
      },
    ];

    test(
      'runs the usage-ordered query for debts and keeps its order',
      () async {
        when(() => database.rawQuery(any(), any()))
            .thenAnswer((_) async => rows);

        final favorites = await dataSource.queryFavoriteDebtsByDebtorId(1);

        verify(
          () => database.rawQuery(
            FavoriteDescriptionDataSourceImpl.usageOrderedQuery,
            [1, 'debt'],
          ),
        ).called(1);
        expect(favorites.map((favorite) => favorite.description), [
          'Pizza',
          'Almoço',
        ]);
      },
    );

    test('runs the same query for credits', () async {
      when(() => database.rawQuery(any(), any()))
          .thenAnswer((_) async => const []);

      await dataSource.queryFavoriteCreditsByDebtorId(1);

      verify(
        () => database.rawQuery(
          FavoriteDescriptionDataSourceImpl.usageOrderedQuery,
          [1, 'credit'],
        ),
      ).called(1);
    });
  });

  test('inserting returns the new row id', () async {
    when(
      () => database.insert(
        any(),
        any(),
        conflictAlgorithm: any(named: 'conflictAlgorithm'),
      ),
    ).thenAnswer((_) async => 12);

    final id = await dataSource.insertFavoriteDescription(
      const FavoriteDescriptionModel(
        id: null,
        debtorId: 1,
        description: 'Almoço',
        favoriteType: 'debt',
      ),
    );

    expect(id, 12);
  });

  test('deleting removes the row with the id', () async {
    when(
      () => database.delete(
        any(),
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
      ),
    ).thenAnswer((_) async => 1);

    await dataSource.deleteFavoriteDescription(7);

    verify(
      () => database.delete(
        FavoriteDescriptionModel.table,
        where: 'id = ?',
        whereArgs: [7],
      ),
    ).called(1);
  });
}
