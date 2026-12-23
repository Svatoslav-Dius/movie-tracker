import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  static const String _dbName = 'movie_tracker.db';
  static const int _dbVersion = 2;
  static const String watchlistTable = 'watchlist';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $watchlistTable (
            movie_id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            year INTEGER NOT NULL,
            genre TEXT NOT NULL,
            rating REAL NOT NULL,
            overview TEXT NOT NULL,
            added_at INTEGER NOT NULL,
            note TEXT
          )
        ''');
      },
      // Міграція схеми з версії 1 до версії 2 (додавання поля note)
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE $watchlistTable ADD COLUMN note TEXT');
        }
      },
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
