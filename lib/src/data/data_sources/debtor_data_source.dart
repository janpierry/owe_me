import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:sqflite/sqflite.dart';

abstract class DebtorDataSource {
  Future<List<DebtorModel>> queryAllDebtors();
  Future<int> insertDebtor(DebtorModel debtor);

  /// Saves [debtor]'s nickname. The balance is left as stored: the record
  /// writes move it.
  Future<void> updateDebtor(DebtorModel debtor);
  Future<void> deleteDebtor(int debtorId);

  /// Whether a saved debtor other than [excludingId] has [nickname], compared
  /// as [Debtor.nicknamesMatch] does.
  Future<bool> nicknameExists(String nickname, {int? excludingId});
}

class DebtorDataSourceImpl implements DebtorDataSource {
  final OweMeDatabase _oweMeDatabase;

  DebtorDataSourceImpl({required this._oweMeDatabase});

  @override
  Future<List<DebtorModel>> queryAllDebtors() async {
    final db = await _oweMeDatabase.database;
    final List<Map<String, dynamic>> maps = await db.query(DebtorModel.table);
    return List.generate(maps.length, (i) {
      return DebtorModel.fromMap(maps[i]);
    });
  }

  @override
  Future<int> insertDebtor(DebtorModel debtor) async {
    final db = await _oweMeDatabase.database;
    final Map<String, dynamic> debtorMap = debtor.toMap();
    return await db.insert(
      DebtorModel.table,
      debtorMap,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateDebtor(DebtorModel debtor) async {
    final db = await _oweMeDatabase.database;
    // Only the record writes move the balance, by adding to it: a person
    // loaded before recurring records were created in the background would
    // otherwise write the old balance back.
    final Map<String, dynamic> debtorMap = debtor.toMap()
      ..remove('total_debt_in_cents');
    await db.update(
      DebtorModel.table,
      debtorMap,
      where: 'id = ?',
      whereArgs: [debtor.id],
    );
  }

  @override
  Future<void> deleteDebtor(int debtorId) async {
    final db = await _oweMeDatabase.database;
    await db.delete(DebtorModel.table, where: 'id = ?', whereArgs: [debtorId]);
  }

  @override
  Future<bool> nicknameExists(String nickname, {int? excludingId}) async {
    final db = await _oweMeDatabase.database;
    // The comparison runs in Dart, not in SQL: SQLite's LOWER() and NOCASE
    // fold only ASCII letters, so "ÁLVARO" would not match "Álvaro". The table
    // holds a few dozen people at most, so reading their nicknames is cheap.
    final rows = await db.query(
      DebtorModel.table,
      columns: ['nickname'],
      where: excludingId == null ? null : 'id != ?',
      whereArgs: excludingId == null ? null : [excludingId],
    );
    return rows.any(
      (row) => Debtor.nicknamesMatch(row['nickname'] as String, nickname),
    );
  }
}
