import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/models/recurrence_generation_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:sqflite/sqflite.dart';

abstract class RecurringOweRecordDataSource {
  /// Inserts the recurrence of [generation] and its records, linked to the new
  /// recurrence, and adds the records to the person's balance, in one
  /// transaction. Returns the new recurrence's id.
  Future<int> insertRecurrenceWithRecords(RecurrenceGenerationModel generation);

  /// Inserts the records of every generation, adds the inserted ones to their
  /// person's balance and moves each recurrence's cursor forward, in one
  /// transaction. A record whose (recurrence, month) pair already exists is
  /// skipped by the unique index, so a repeated or concurrent run inserts
  /// nothing twice. Returns how many records were inserted.
  Future<int> insertGeneratedRecords(
    List<RecurrenceGenerationModel> generations,
  );

  /// Updates only the terms the user can edit (amount, description, day and
  /// limit), never the cursor or the end date.
  Future<void> updateRecurrenceTerms(RecurringOweRecordModel recurrence);

  /// Saves the end date, unless the recurrence was already ended.
  Future<void> updateRecurrenceEnd(RecurringOweRecordModel recurrence);

  Future<List<RecurringOweRecordModel>> queryRecurrencesByDebtorId(
    int debtorId,
  );

  Future<List<RecurringOweRecordModel>> queryUnendedRecurrences();
}

class RecurringOweRecordDataSourceImpl implements RecurringOweRecordDataSource {
  final OweMeDatabase _oweMeDatabase;

  RecurringOweRecordDataSourceImpl({required this._oweMeDatabase});

  @override
  Future<int> insertRecurrenceWithRecords(
    RecurrenceGenerationModel generation,
  ) async {
    final db = await _oweMeDatabase.database;

    return await db.transaction((txn) async {
      // Remove 'id' so SQLite can autoincrement it
      final recurrenceMap = generation.recurrence.toMap()..remove('id');
      final recurrenceId = await txn.insert(
        RecurringOweRecordModel.table,
        recurrenceMap,
      );

      await _insertRecordsAndUpdateBalances(
        txn,
        generation.records,
        recurrenceId: recurrenceId,
      );
      return recurrenceId;
    });
  }

  @override
  Future<int> insertGeneratedRecords(
    List<RecurrenceGenerationModel> generations,
  ) async {
    final db = await _oweMeDatabase.database;

    return await db.transaction((txn) async {
      var insertedCount = 0;
      for (final generation in generations) {
        final recurrence = generation.recurrence;
        insertedCount += await _insertRecordsAndUpdateBalances(
          txn,
          generation.records,
        );

        // The cursor only moves forward: a run that loaded an older cursor
        // must not move it back, or deleted records would come back.
        await txn.rawUpdate(
          'UPDATE ${RecurringOweRecordModel.table} '
          'SET last_generated_period = ? '
          'WHERE id = ? '
          'AND (last_generated_period IS NULL OR last_generated_period < ?)',
          [
            recurrence.lastGeneratedPeriod,
            recurrence.id,
            recurrence.lastGeneratedPeriod,
          ],
        );
      }
      return insertedCount;
    });
  }

  /// Inserts [records], linking them to [recurrenceId] when given, and adds
  /// each one actually inserted to its person's balance. Returns how many
  /// were inserted.
  Future<int> _insertRecordsAndUpdateBalances(
    Transaction txn,
    List<GeneratedOweRecordModel> records, {
    int? recurrenceId,
  }) async {
    var insertedCount = 0;
    for (final generated in records) {
      final record = generated.record;
      final recordMap = record.toMap()..remove('id');
      if (recurrenceId != null) {
        recordMap['recurrence_id'] = recurrenceId;
      }

      // 0 means the unique (recurrence_id, recurrence_period) index ignored
      // it: an earlier or concurrent run already created this month.
      final rowId = await txn.insert(
        OweRecordModel.table,
        recordMap,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (rowId == 0) {
        continue;
      }
      insertedCount++;

      // Relative update: this runs in the background, so it must not
      // overwrite a balance written since the person was loaded.
      await txn.rawUpdate(
        'UPDATE ${DebtorModel.table} '
        'SET total_debt_in_cents = total_debt_in_cents + ? '
        'WHERE id = ?',
        [generated.balanceDeltaInCents, record.debtorId],
      );
    }
    return insertedCount;
  }

  @override
  Future<void> updateRecurrenceTerms(RecurringOweRecordModel recurrence) async {
    final db = await _oweMeDatabase.database;
    await db.update(
      RecurringOweRecordModel.table,
      {
        'amount_in_cents': recurrence.amountInCents,
        'description': recurrence.description,
        'day_of_month': recurrence.dayOfMonth,
        'occurrences': recurrence.occurrences,
      },
      where: 'id = ?',
      whereArgs: [recurrence.id],
    );
  }

  @override
  Future<void> updateRecurrenceEnd(RecurringOweRecordModel recurrence) async {
    final db = await _oweMeDatabase.database;
    await db.update(
      RecurringOweRecordModel.table,
      {'ended_at': recurrence.endedAt},
      where: 'id = ? AND ended_at IS NULL',
      whereArgs: [recurrence.id],
    );
  }

  @override
  Future<List<RecurringOweRecordModel>> queryRecurrencesByDebtorId(
    int debtorId,
  ) async {
    final db = await _oweMeDatabase.database;
    final List<Map<String, dynamic>> maps = await db.query(
      RecurringOweRecordModel.table,
      where: 'debtor_id = ?',
      whereArgs: [debtorId],
      orderBy: 'id',
    );
    return maps.map(RecurringOweRecordModel.fromMap).toList();
  }

  @override
  Future<List<RecurringOweRecordModel>> queryUnendedRecurrences() async {
    final db = await _oweMeDatabase.database;
    final List<Map<String, dynamic>> maps = await db.query(
      RecurringOweRecordModel.table,
      where: 'ended_at IS NULL',
      orderBy: 'id',
    );
    return maps.map(RecurringOweRecordModel.fromMap).toList();
  }
}
