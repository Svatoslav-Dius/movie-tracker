import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  static const String _dbName = 'movie_tracker.db';
  static const int _dbVersion = 3;
  static const String watchlistTable = 'watchlist';
  static const String cachedMoviesTable = 'cached_movies';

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
            note TEXT,
            poster_path TEXT
          )
        ''');

        await _createCachedMoviesTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE $watchlistTable ADD COLUMN note TEXT');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE $watchlistTable ADD COLUMN poster_path TEXT',
          );
          await _createCachedMoviesTable(db);
        }
      },
    );
  }

  Future<void> _createCachedMoviesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $cachedMoviesTable (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        year INTEGER NOT NULL,
        genre TEXT NOT NULL,
        rating REAL NOT NULL,
        overview TEXT NOT NULL,
        poster_path TEXT,
        release_date TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        cached_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
