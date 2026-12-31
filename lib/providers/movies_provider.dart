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
  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;

  const MoviesSuccess({
    required this.movies,
    this.isOffline = false,
    this.isSyncing = false,
    this.infoBanner,
    this.activeQuery = '',
    this.currentPage = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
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
  bool _isLoadingMore = false;
  int _currentPage = 1;
  int _totalPages = 1;
  String? _infoBanner;

  MovieRepository get _repository => ref.read(movieRepositoryProvider);

  bool get _hasMore => !_isOffline && _currentPage < _totalPages;

  @override
  MoviesUiState build() {
    _cacheSub?.cancel();
    _cacheSub = _repository.watchCachedMovies().listen(_onCacheUpdated);
    ref.onDispose(() => _cacheSub?.cancel());

    final initialCached = _repository.currentCachedMovies;
    Future.microtask(syncPopular);

    if (initialCached.isNotEmpty) {
      return MoviesSuccess(
        movies: initialCached,
        isSyncing: true,
        currentPage: _currentPage,
        hasMore: _hasMore,
      );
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
        currentPage: _currentPage,
        hasMore: _hasMore,
        isLoadingMore: _isLoadingMore,
      );
    }
  }

  Future<void> syncPopular() async {
    _activeQuery = '';
    _isSyncing = true;
    _isLoadingMore = false;
    _currentPage = 1;

    final cached = await _repository.loadCachedMovies();
    if (cached.isNotEmpty) {
      state = MoviesSuccess(
        movies: cached,
        isOffline: _isOffline,
        isSyncing: true,
        currentPage: _currentPage,
        hasMore: _hasMore,
      );
    } else {
      state = const MoviesLoading();
    }

    final result = await _repository.syncPopularMovies(page: 1);
    _isSyncing = false;
    _isOffline = result.isOffline;
    _infoBanner = result.errorMessage;
    if (result.isSuccess) {
      _currentPage = 1;
      _totalPages = result.totalPages;
    }

    final updatedCache = _repository.currentCachedMovies;
    if (updatedCache.isNotEmpty) {
      state = MoviesSuccess(
        movies: updatedCache,
        isOffline: _isOffline,
        isSyncing: false,
        infoBanner: _infoBanner,
        currentPage: _currentPage,
        hasMore: _hasMore,
      );
    } else {
      state = MoviesError(
        result.errorMessage ?? 'Не вдалося завантажити фільми.',
        missingToken: result.missingToken,
      );
    }
  }

  /// Пагінація (Infinite Scroll): завантажує наступну сторінку популярних фільмів
  Future<void> loadNextPage() async {
    if (_activeQuery.isNotEmpty || _isSyncing || _isLoadingMore || !_hasMore) {
      return;
    }

    final currentMovies = _repository.currentCachedMovies;
    if (currentMovies.isEmpty) return;

    _isLoadingMore = true;
    state = MoviesSuccess(
      movies: currentMovies,
      isOffline: _isOffline,
      isSyncing: false,
      infoBanner: _infoBanner,
      currentPage: _currentPage,
      hasMore: _hasMore,
      isLoadingMore: true,
    );

    final nextPage = _currentPage + 1;
    final result = await _repository.syncPopularMovies(page: nextPage);
    _isLoadingMore = false;

    if (result.isSuccess) {
      _currentPage = nextPage;
      _totalPages = result.totalPages;
      _isOffline = false;
      _infoBanner = null;
    } else {
      _isOffline = result.isOffline;
      _infoBanner = result.errorMessage;
    }

    state = MoviesSuccess(
      movies: _repository.currentCachedMovies,
      isOffline: _isOffline,
      isSyncing: false,
      infoBanner: _infoBanner,
      currentPage: _currentPage,
      hasMore: _hasMore,
      isLoadingMore: false,
    );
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
      currentPage: 1,
      hasMore: false,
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
      currentPage: 1,
      hasMore: false,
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
        currentPage: _currentPage,
        hasMore: _hasMore,
        isLoadingMore: _isLoadingMore,
      );
    } else {
      syncPopular();
    }
  }
}
