import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../../models/movie.dart';
import 'app_database.dart';
import 'watchlist_entity.dart';

class WatchlistDao {
  WatchlistDao._internal(this._appDatabase);
  static final WatchlistDao instance = WatchlistDao._internal(
    AppDatabase.instance,
  );

  final AppDatabase _appDatabase;
  final StreamController<List<WatchlistEntity>> _controller =
      StreamController<List<WatchlistEntity>>.broadcast();

  List<WatchlistEntity> _currentItems = const [];

  /// Поточний кеш для початкового стану StreamBuilder (без миготіння UI)
  List<WatchlistEntity> get currentItems => _currentItems;

  /// Реактивний потік даних (аналог Flow<List<WatchlistEntity>>)
  Stream<List<WatchlistEntity>> watchAll() => _controller.stream;

  bool isSavedSync(int movieId) =>
      _currentItems.any((item) => item.movieId == movieId);

  Future<List<WatchlistEntity>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.watchlistTable,
      orderBy: 'added_at DESC',
    );
    return rows.map(WatchlistEntity.fromMap).toList();
  }

  Future<void> refresh() async {
    _currentItems = await getAll();
    if (!_controller.isClosed) {
      _controller.add(_currentItems);
    }
  }

  Future<void> insert(WatchlistEntity item) async {
    final db = await _appDatabase.database;
    await db.insert(
      AppDatabase.watchlistTable,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await refresh();
  }

  Future<void> deleteByMovieId(int movieId) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.watchlistTable,
      where: 'movie_id = ?',
      whereArgs: [movieId],
    );
    await refresh();
  }

  Future<bool> toggleMovie(Movie movie) async {
    if (isSavedSync(movie.id)) {
      await deleteByMovieId(movie.id);
      return false;
    } else {
      await insert(WatchlistEntity.fromMovie(movie));
      return true;
    }
  }
}
