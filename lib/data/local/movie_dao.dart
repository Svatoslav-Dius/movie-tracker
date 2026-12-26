import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../../models/movie.dart';
import 'app_database.dart';

class MovieDao {
  MovieDao._internal(this._appDatabase);
  static final MovieDao instance = MovieDao._internal(AppDatabase.instance);

  final AppDatabase _appDatabase;
  final StreamController<List<Movie>> _controller =
      StreamController<List<Movie>>.broadcast();

  List<Movie> _currentMovies = const [];

  List<Movie> get currentMovies => _currentMovies;

  /// Єдине джерело правди (Single Source of Truth) для каталогу
  Stream<List<Movie>> watchAll() => _controller.stream;

  Movie? findByIdSync(int id) {
    for (final movie in _currentMovies) {
      if (movie.id == id) return movie;
    }
    return null;
  }

  Future<List<Movie>> getAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.cachedMoviesTable,
      orderBy: 'sort_order ASC, cached_at DESC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<void> refresh() async {
    _currentMovies = await getAll();
    if (!_controller.isClosed) {
      _controller.add(_currentMovies);
    }
  }

  Future<void> upsertAll(
    List<Movie> movies, {
    bool replaceCache = false,
    int orderOffset = 0,
  }) async {
    final db = await _appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      if (replaceCache) {
        await txn.delete(AppDatabase.cachedMoviesTable);
      }
      final batch = txn.batch();
      for (var i = 0; i < movies.length; i++) {
        final movie = movies[i];
        batch.insert(
          AppDatabase.cachedMoviesTable,
          {
            'id': movie.id,
            'title': movie.title,
            'year': movie.year,
            'genre': movie.genre,
            'rating': movie.rating,
            'overview': movie.overview,
            'poster_path': movie.posterPath,
            'release_date': movie.releaseDate,
            'sort_order': orderOffset + i,
            'cached_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });

    await refresh();
  }

  Movie _fromMap(Map<String, Object?> map) {
    return Movie(
      id: map['id'] as int,
      title: map['title'] as String,
      year: map['year'] as int,
      genre: map['genre'] as String,
      rating: (map['rating'] as num).toDouble(),
      overview: map['overview'] as String,
      posterPath: map['poster_path'] as String?,
      releaseDate: map['release_date'] as String?,
    );
  }
}
