import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:sqflite/sqflite.dart';

/// The database schema, and how it grows one version at a time.
///
/// A fresh install creates version 1 and then runs every upgrade step. So a
/// new database and one upgraded from an older app end up with the same
/// schema, and the upgrade steps run on every fresh install too, not only on
/// the rare real upgrade.
///
/// Rules for a new version:
/// - bump [version];
/// - add a step to [upgrade];
/// - never change the steps that already shipped.
abstract final class OweMeSchema {
  /// Version 1: the MVP (1.0.0). Version 2: monthly recurrences (2.0.0).
  static const int version = 2;

  /// Creates the current schema in an empty database.
  static Future<void> create(DatabaseExecutor db) async {
    await _createVersion1(db);
    await upgrade(db, from: 1);
  }

  /// Brings a database at version [from] up to [version], adding to what is
  /// there and keeping every row.
  static Future<void> upgrade(DatabaseExecutor db, {required int from}) async {
    if (from < 2) await _addRecurrences(db);
  }

  /// The MVP's schema, exactly as 1.0.0 created it.
  static Future<void> _createVersion1(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE ${DebtorModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nickname TEXT NOT NULL,
        total_debt_in_cents INTEGER NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE ${OweRecordModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        debtor_id INTEGER NOT NULL,
        amount_in_cents INTEGER NOT NULL,
        description TEXT,
        date TEXT NOT NULL,
        owe_type INTEGER NOT NULL,
        FOREIGN KEY (debtor_id) REFERENCES debtors(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE ${PaymentRecordModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        debtor_id INTEGER NOT NULL,
        amount_in_cents INTEGER NOT NULL,
        date TEXT NOT NULL,
        payment_type TEXT NOT NULL,
        FOREIGN KEY (debtor_id) REFERENCES debtors(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE ${FavoriteDescriptionModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        debtor_id INTEGER NOT NULL,
        description TEXT NOT NULL,
        favorite_type TEXT NOT NULL,
        FOREIGN KEY (debtor_id) REFERENCES debtors(id) ON DELETE CASCADE
      );
    ''');
  }

  /// Version 2: monthly recurrences (#67).
  static Future<void> _addRecurrences(DatabaseExecutor db) async {
    // A rule that creates an owe record every month. Deleting the person
    // deletes their recurrences too.
    await db.execute('''
      CREATE TABLE ${RecurringOweRecordModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        debtor_id INTEGER NOT NULL,
        owe_type TEXT NOT NULL,
        amount_in_cents INTEGER NOT NULL,
        description TEXT,
        start_date TEXT NOT NULL,
        day_of_month INTEGER NOT NULL,
        occurrences INTEGER,
        last_generated_period TEXT,
        ended_at TEXT,
        FOREIGN KEY (debtor_id) REFERENCES debtors(id) ON DELETE CASCADE
      );
    ''');

    // recurrence_id and recurrence_period are set on the records a recurrence
    // created; recurrence_period is the month, as YYYY-MM. Existing records
    // get NULL in both: the user added them directly. SQLite only lets a
    // column with REFERENCES be added when its default is NULL, which it is.
    await db.execute('''
      ALTER TABLE ${OweRecordModel.table}
        ADD COLUMN recurrence_id INTEGER
          REFERENCES ${RecurringOweRecordModel.table}(id) ON DELETE SET NULL;
    ''');
    await db.execute('''
      ALTER TABLE ${OweRecordModel.table}
        ADD COLUMN recurrence_period TEXT;
    ''');

    // One record per recurrence and month: this is what makes creating due
    // records idempotent. Records the user adds directly have NULLs here, and
    // SQLite treats NULLs as distinct, so the index never blocks them.
    await db.execute('''
      CREATE UNIQUE INDEX owe_records_recurrence_period_unique
        ON ${OweRecordModel.table} (recurrence_id, recurrence_period);
    ''');
  }
}
