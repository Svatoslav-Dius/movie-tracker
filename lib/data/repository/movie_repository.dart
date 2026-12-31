import '../../models/movie.dart';
import '../local/movie_dao.dart';
import '../remote/movie_dto.dart';
import '../remote/tmdb_api_service.dart';
import '../security/secure_storage.dart';

class SyncResult {
  final bool isOffline;
  final bool missingToken;
  final String? errorMessage;
  final int totalPages;

  const SyncResult({
    this.isOffline = false,
    this.missingToken = false,
    this.errorMessage,
    this.totalPages = 1,
  });

  bool get isSuccess => !isOffline && !missingToken && errorMessage == null;
}

class MovieRepository {
  final TmdbApiService _apiService;
  final MovieDao _movieDao;
  final SecureStorage _secureStorage;

  MovieRepository({
    TmdbApiService? apiService,
    MovieDao? movieDao,
    SecureStorage? secureStorage,
  }) : _apiService = apiService ?? TmdbApiService(),
       _movieDao = movieDao ?? MovieDao.instance,
       _secureStorage = secureStorage ?? SecureStorage.instance;

  /// Єдине джерело правди для UI — потік із локальної БД SQLite
  Stream<List<Movie>> watchCachedMovies() => _movieDao.watchAll();

  List<Movie> get currentCachedMovies => _movieDao.currentMovies;

  Future<List<Movie>> loadCachedMovies() async {
    await _movieDao.refresh();
    return _movieDao.currentMovies;
  }

  /// Фонова синхронізація популярних фільмів TMDB -> SQLite
  Future<SyncResult> syncPopularMovies({int page = 1}) async {
    final token = await _secureStorage.getTmdbToken();
    if (token == null) {
      return const SyncResult(
        missingToken: true,
        errorMessage:
            'Додайте TMDB Bearer Token (іконка ключа вгорі), щоб завантажити каталог фільмів.',
      );
    }

    try {
      final response = await _apiService.getPopularMovies(
        token: token,
        page: page,
      );
      final entities = response.results.map((dto) => dto.toEntity()).toList();
      await _movieDao.upsertAll(
        entities,
        replaceCache: page == 1,
        orderOffset: (page - 1) * 20,
      );
      return SyncResult(totalPages: response.totalPages);
    } on TmdbApiException catch (e) {
      return SyncResult(errorMessage: e.message);
    } catch (_) {
      // Немає інтернету -> додаток продовжує працювати з локального кешу SQLite
      return const SyncResult(
        isOffline: true,
        errorMessage: 'Немає підключення до Інтернету. Показано локальний кеш.',
      );
    }
  }

  /// Онлайн-пошук через TMDB API з кешуванням результатів (у разі офлайну — фільтрація кешу)
  Future<List<Movie>> searchMovies(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return _movieDao.currentMovies;

    final token = await _secureStorage.getTmdbToken();
    if (token != null) {
      try {
        final response = await _apiService.searchMovies(
          token: token,
          query: trimmed,
        );
        final entities = response.results.map((dto) => dto.toEntity()).toList();
        if (entities.isNotEmpty) {
          await _movieDao.upsertAll(entities, orderOffset: 500);
        }
        return entities;
      } catch (_) {
        // Якщо офлайн — переходимо до локального пошуку по кешу
      }
    }

    final lower = trimmed.toLowerCase();
    return _movieDao.currentMovies.where((movie) {
      return movie.title.toLowerCase().contains(lower) ||
          movie.genre.toLowerCase().contains(lower);
    }).toList();
  }
}
