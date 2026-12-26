import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repository/movie_repository.dart';
import '../models/movie.dart';

sealed class MoviesUiState {
  const MoviesUiState();
}

final class MoviesLoading extends MoviesUiState {
  const MoviesLoading();
}

final class MoviesSuccess extends MoviesUiState {
  final List<Movie> movies;
  final bool isOffline;
  final bool isSyncing;
  final String? infoBanner;
  final String activeQuery;

  const MoviesSuccess({
    required this.movies,
    this.isOffline = false,
    this.isSyncing = false,
    this.infoBanner,
    this.activeQuery = '',
  });
}

final class MoviesError extends MoviesUiState {
  final String message;
  final bool missingToken;

  const MoviesError(this.message, {this.missingToken = false});
}

final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  return MovieRepository();
});

final moviesProvider = NotifierProvider<MoviesNotifier, MoviesUiState>(
  MoviesNotifier.new,
);

class MoviesNotifier extends Notifier<MoviesUiState> {
  StreamSubscription<List<Movie>>? _cacheSub;
  String _activeQuery = '';
  bool _isOffline = false;
  bool _isSyncing = false;
  String? _infoBanner;

  MovieRepository get _repository => ref.read(movieRepositoryProvider);

  @override
  MoviesUiState build() {
    _cacheSub?.cancel();
    _cacheSub = _repository.watchCachedMovies().listen(_onCacheUpdated);
    ref.onDispose(() => _cacheSub?.cancel());

    final initialCached = _repository.currentCachedMovies;
    // Запускаємо фонову синхронізацію після побудови початкового стану
    Future.microtask(syncPopular);

    if (initialCached.isNotEmpty) {
      return MoviesSuccess(movies: initialCached, isSyncing: true);
    }
    return const MoviesLoading();
  }

  void _onCacheUpdated(List<Movie> cachedMovies) {
    if (_activeQuery.isNotEmpty) return;
    if (cachedMovies.isNotEmpty) {
      state = MoviesSuccess(
        movies: cachedMovies,
        isOffline: _isOffline,
        isSyncing: _isSyncing,
        infoBanner: _infoBanner,
      );
    }
  }

  Future<void> syncPopular() async {
    _activeQuery = '';
    _isSyncing = true;

    final cached = await _repository.loadCachedMovies();
    if (cached.isNotEmpty) {
      state = MoviesSuccess(
        movies: cached,
        isOffline: _isOffline,
        isSyncing: true,
      );
    } else {
      state = const MoviesLoading();
    }

    final result = await _repository.syncPopularMovies(page: 1);
    _isSyncing = false;
    _isOffline = result.isOffline;
    _infoBanner = result.errorMessage;

    final updatedCache = _repository.currentCachedMovies;
    if (updatedCache.isNotEmpty) {
      state = MoviesSuccess(
        movies: updatedCache,
        isOffline: _isOffline,
        isSyncing: false,
        infoBanner: _infoBanner,
      );
    } else {
      state = MoviesError(
        result.errorMessage ?? 'Не вдалося завантажити фільми.',
        missingToken: result.missingToken,
      );
    }
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      resetSearch();
      return;
    }

    _activeQuery = trimmed;
    final previousMovies = _repository.currentCachedMovies;
    state = MoviesSuccess(
      movies: previousMovies,
      isOffline: _isOffline,
      isSyncing: true,
      activeQuery: trimmed,
    );

    final results = await _repository.searchMovies(trimmed);
    state = MoviesSuccess(
      movies: results,
      isOffline: _isOffline,
      isSyncing: false,
      infoBanner: _isOffline
          ? 'Пошук виконано по локальному кешу (офлайн)'
          : null,
      activeQuery: trimmed,
    );
  }

  void resetSearch() {
    _activeQuery = '';
    final cached = _repository.currentCachedMovies;
    if (cached.isNotEmpty) {
      state = MoviesSuccess(
        movies: cached,
        isOffline: _isOffline,
        isSyncing: false,
        infoBanner: _infoBanner,
      );
    } else {
      syncPopular();
    }
  }
}
