import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/owe_record_data_source.dart';
import 'package:owe_me/src/data/data_sources/payment_record_data_source.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:sqflite/sqflite.dart';

/// Each write of a record also adds [balanceDeltaInCents] to its person's
/// stored balance, in the same transaction. The balance is never overwritten:
/// recurring records may have been added to it in the background since the
/// person was loaded.
abstract class MonetaryRecordDataSource {
  /// Inserts the record and sets its person's balance, in one transaction,
  /// and returns the record's id. A new record (no id) gets one from SQLite;
  /// a record that already has one, as a deleted record put back by
  /// "Desfazer", keeps it.
  Future<int> insertMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  );
  Future<void> updateMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  );
  Future<void> deleteMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  );
  Future<List<MonetaryRecordModel>> queryMonetaryRecordsByDebtorId(
    int debtorId,
  );

  /// The payment with the latest date, from anyone; null before the first.
  /// See [PaymentRecordDataSource.queryLatestPaymentRecord].
  Future<PaymentRecordModel?> queryLatestPaymentRecord();
}

class MonetaryRecordDataSourceImpl implements MonetaryRecordDataSource {
  final OweMeDatabase _oweMeDatabase;
  final OweRecordDataSource _oweRecordDataSource;
  final PaymentRecordDataSource _paymentRecordDataSource;

  MonetaryRecordDataSourceImpl({
    required this._oweMeDatabase,
    required this._oweRecordDataSource,
    required this._paymentRecordDataSource,
  });

  @override
  Future<int> insertMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  ) async {
    final db = await _oweMeDatabase.database;

    return db.transaction((txn) async {
      final dataMap = monetaryRecordModel.toMap();

      // Without an id, SQLite assigns the next one.
      if (dataMap['id'] == null) dataMap.remove('id');

      // Insert monetary record
      final id = await txn.insert(
        monetaryRecordModel.tableName,
        dataMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await _addToBalance(
        txn,
        debtorId: monetaryRecordModel.debtorId,
        deltaInCents: balanceDeltaInCents,
      );
      return id;
    });
  }

  @override
  Future<void> updateMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  ) async {
    final db = await _oweMeDatabase.database;

    await db.transaction((txn) async {
      // Editing a record never changes which recurrence month it stands for,
      // so the link set when it was created is left as stored.
      final dataMap = monetaryRecordModel.toMap()
        ..remove('recurrence_id')
        ..remove('recurrence_period');

      // Update monetary record
      await txn.update(
        monetaryRecordModel.tableName,
        dataMap,
        where: 'id = ?',
        whereArgs: [monetaryRecordModel.id],
      );

      await _addToBalance(
        txn,
        debtorId: monetaryRecordModel.debtorId,
        deltaInCents: balanceDeltaInCents,
      );
    });
  }

  @override
  Future<void> deleteMonetaryRecordAndUpdateDebtor(
    MonetaryRecordModel monetaryRecordModel,
    int balanceDeltaInCents,
  ) async {
    final db = await _oweMeDatabase.database;

    await db.transaction((txn) async {
      // Remove monetary record
      await txn.delete(
        monetaryRecordModel.tableName,
        where: 'id = ?',
        whereArgs: [monetaryRecordModel.id],
      );

      await _addToBalance(
        txn,
        debtorId: monetaryRecordModel.debtorId,
        deltaInCents: balanceDeltaInCents,
      );
    });
  }

  /// Adds [deltaInCents] to the person's stored balance.
  Future<void> _addToBalance(
    Transaction txn, {
    required int debtorId,
    required int deltaInCents,
  }) async {
    await txn.rawUpdate(
      'UPDATE ${DebtorModel.table} '
      'SET total_debt_in_cents = total_debt_in_cents + ? '
      'WHERE id = ?',
      [deltaInCents, debtorId],
    );
  }

  @override
  Future<List<MonetaryRecordModel>> queryMonetaryRecordsByDebtorId(
    int debtorId,
  ) async {
    final oweRecordModels = await _oweRecordDataSource
        .queryOweRecordsByDebtorId(debtorId);
    final paymentRecordModels = await _paymentRecordDataSource
        .queryPaymentRecordsByDebtorId(debtorId);
    //TODO Open/Closed Principle problem - Handle future problem, what if there are more types of monetary records?

    final List<MonetaryRecordModel> monetaryRecordsModels = [
      ...oweRecordModels,
      ...paymentRecordModels,
    ];
    return monetaryRecordsModels;
  }

  @override
  Future<PaymentRecordModel?> queryLatestPaymentRecord() {
    return _paymentRecordDataSource.queryLatestPaymentRecord();
  }
}
