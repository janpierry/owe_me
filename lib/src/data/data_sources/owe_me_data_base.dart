import 'package:owe_me/src/data/data_sources/owe_me_schema.dart';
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
      version: OweMeSchema.version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onCreate(Database db, int version) => OweMeSchema.create(db);

  // Runs once, the first time a newer app opens a database an older one made
  // (e.g. 2.0.0 over 1.0.0). sqflite runs it in a transaction, so a failed
  // step leaves the old database as it was.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) =>
      OweMeSchema.upgrade(db, from: oldVersion);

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
