import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class OweMeDatabase {
  OweMeDatabase._internal();

  static final OweMeDatabase _instance = OweMeDatabase._internal();

  factory OweMeDatabase() => _instance;

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'owe_me.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: _onConfigure,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DebtorModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nickname TEXT NOT NULL,
        total_debt_in_cents INTEGER NOT NULL
      );
    ''');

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
    // created; recurrence_period is the month, as YYYY-MM.
    await db.execute('''
      CREATE TABLE ${OweRecordModel.table} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        debtor_id INTEGER NOT NULL,
        amount_in_cents INTEGER NOT NULL,
        description TEXT,
        date TEXT NOT NULL,
        owe_type INTEGER NOT NULL,
        recurrence_id INTEGER,
        recurrence_period TEXT,
        FOREIGN KEY (debtor_id) REFERENCES debtors(id) ON DELETE CASCADE,
        FOREIGN KEY (recurrence_id)
          REFERENCES ${RecurringOweRecordModel.table}(id) ON DELETE SET NULL
      );
    ''');

    // One record per recurrence and month: this is what makes creating due
    // records idempotent. Records the user adds directly have NULLs here, and
    // SQLite treats NULLs as distinct, so the index never blocks them.
    await db.execute('''
      CREATE UNIQUE INDEX owe_records_recurrence_period_unique
        ON ${OweRecordModel.table} (recurrence_id, recurrence_period);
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

  Future _onConfigure(Database db) async {
    await db.execute("PRAGMA foreign_keys = ON");
  }

  Future closeDatabase() async {
    if (_db == null) return;

    final dbClient = await database;
    dbClient.close();
    _db = null;
  }
}
