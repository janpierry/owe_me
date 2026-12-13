import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';

abstract class PaymentRecordDataSource {
  Future<List<PaymentRecordModel>> queryPaymentRecordsByDebtorId(int debtorId);

  /// The payment with the latest date, from anyone; of two on the same date,
  /// the one saved last. Null before the first payment.
  Future<PaymentRecordModel?> queryLatestPaymentRecord();
}

class PaymentRecordDataSourceImpl implements PaymentRecordDataSource {
  final OweMeDatabase _oweMeDatabase;

  PaymentRecordDataSourceImpl({required this._oweMeDatabase});

  @override
  Future<List<PaymentRecordModel>> queryPaymentRecordsByDebtorId(
    int debtorId,
  ) async {
    final db = await _oweMeDatabase.database;
    final List<Map<String, dynamic>> maps = await db.query(
      PaymentRecordModel.table,
      where: 'debtor_id = ?',
      whereArgs: [debtorId],
    );
    return List.generate(maps.length, (i) {
      return PaymentRecordModel.fromMap(maps[i]);
    });
  }

  @override
  Future<PaymentRecordModel?> queryLatestPaymentRecord() async {
    final db = await _oweMeDatabase.database;
    // Dates are stored as ISO 8601 text, which sorts in date order.
    final maps = await db.query(
      PaymentRecordModel.table,
      orderBy: 'date DESC, id DESC',
      limit: 1,
    );
    return maps.isEmpty ? null : PaymentRecordModel.fromMap(maps.single);
  }
}
