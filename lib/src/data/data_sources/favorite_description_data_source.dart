import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:sqflite/sqflite.dart';

abstract class FavoriteDescriptionDataSource {
  /// Saves [favoriteDescription] and returns its new row id.
  Future<int> insertFavoriteDescription(
    FavoriteDescriptionModel favoriteDescription,
  );
  Future<bool> queryFavoriteDescriptionExists(
    FavoriteDescriptionModel favoriteDescription,
  );

  /// The person's favorite debts, most used first: see
  /// [FavoriteDescriptionDataSourceImpl.usageOrderedQuery].
  Future<List<FavoriteDescriptionModel>> queryFavoriteDebtsByDebtorId(
    int debtorId,
  );

  /// The person's favorite credits, most used first: see
  /// [FavoriteDescriptionDataSourceImpl.usageOrderedQuery].
  Future<List<FavoriteDescriptionModel>> queryFavoriteCreditsByDebtorId(
    int debtorId,
  );

  /// Deletes the favorite with [id]. The records that use its text keep it.
  Future<void> deleteFavoriteDescription(int id);
}

class FavoriteDescriptionDataSourceImpl
    implements FavoriteDescriptionDataSource {
  /// A person's favorites of one type, ordered by how many of their records
  /// of that type use the favorite's text, then by the latest of those
  /// records, then newest favorite first (`docs/design/proposta.md` §3.3 and
  /// §7.3). The count comes from the records, so the order needs no column of
  /// its own. Arguments: the debtor id, then the type's name.
  static const usageOrderedQuery =
      'SELECT f.id, f.debtor_id, f.description, f.favorite_type '
      'FROM ${FavoriteDescriptionModel.table} f '
      'LEFT JOIN ${OweRecordModel.table} r '
      'ON r.debtor_id = f.debtor_id '
      'AND r.owe_type = f.favorite_type '
      'AND r.description = f.description '
      'WHERE f.debtor_id = ? AND f.favorite_type = ? '
      'GROUP BY f.id '
      'ORDER BY COUNT(r.id) DESC, MAX(r.date) DESC, f.id DESC';

  final OweMeDatabase _oweMeDatabase;

  FavoriteDescriptionDataSourceImpl({required this._oweMeDatabase});

  @override
  Future<int> insertFavoriteDescription(
    FavoriteDescriptionModel favoriteDescription,
  ) async {
    final db = await _oweMeDatabase.database;
    final Map<String, dynamic> descriptionMap = favoriteDescription.toMap();
    return db.insert(
      FavoriteDescriptionModel.table,
      descriptionMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<bool> queryFavoriteDescriptionExists(
    FavoriteDescriptionModel favoriteDescription,
  ) {
    final db = _oweMeDatabase.database;
    return db.then((database) async {
      final List<Map<String, dynamic>> maps = await database.query(
        FavoriteDescriptionModel.table,
        where: 'description = ? AND debtor_id = ? AND favorite_type = ?',
        whereArgs: [
          favoriteDescription.description,
          favoriteDescription.debtorId,
          favoriteDescription.favoriteType,
        ],
      );
      return maps.isNotEmpty;
    });
  }

  @override
  Future<List<FavoriteDescriptionModel>> queryFavoriteDebtsByDebtorId(
    int debtorId,
  ) async {
    return await _queryFavoriteDescriptionsByDebtorIdAndFavoriteType(
      debtorId,
      OweType.debt,
    );
  }

  @override
  Future<List<FavoriteDescriptionModel>> queryFavoriteCreditsByDebtorId(
    int debtorId,
  ) async {
    return await _queryFavoriteDescriptionsByDebtorIdAndFavoriteType(
      debtorId,
      OweType.credit,
    );
  }

  Future<List<FavoriteDescriptionModel>>
  _queryFavoriteDescriptionsByDebtorIdAndFavoriteType(
    int debtorId,
    OweType favoriteType,
  ) async {
    final db = await _oweMeDatabase.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery(
      usageOrderedQuery,
      [debtorId, favoriteType.name],
    );
    return maps.map(FavoriteDescriptionModel.fromMap).toList();
  }

  @override
  Future<void> deleteFavoriteDescription(int id) async {
    final db = await _oweMeDatabase.database;
    await db.delete(
      FavoriteDescriptionModel.table,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
