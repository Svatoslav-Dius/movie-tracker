import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Базовий клас для всіх типізованих маршрутів додатку
abstract class AppRoute {
  const AppRoute();

  String get location;
  Object? get extra => null;

  void go(BuildContext context) => context.go(location, extra: extra);
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: extra);
}

/// Кастомний data-клас для передачі додаткових метаданих переходу (AI-завдання)
class MovieTransitionMeta {
  final String sourceLabel;
  final String? searchQuery;

  const MovieTransitionMeta({required this.sourceLabel, this.searchQuery});
}

/// 1. Головний екран каталогу фільмів
class CatalogRoute extends AppRoute {
  static const String path = '/';

  const CatalogRoute();

  @override
  String get location => path;
}

/// 2. Екран деталей фільму з типізованим movieId (int) та кастомним об'єктом meta
class MovieDetailRoute extends AppRoute {
  static const String path = '/movie/:movieId';
  static const String movieIdParam = 'movieId';

  final int movieId;
  final MovieTransitionMeta? meta;

  const MovieDetailRoute({required this.movieId, this.meta});

  @override
  String get location => '/movie/$movieId';

  @override
  Object? get extra => meta;

  /// Безпечне розпакування параметрів зі стану роутера (аналог toRoute<T>())
  static MovieDetailRoute fromState(GoRouterState state) {
    final rawId = state.pathParameters[movieIdParam];
    final parsedId = int.tryParse(rawId ?? '') ?? -1;
    final rawExtra = state.extra;

    return MovieDetailRoute(
      movieId: parsedId,
      meta: rawExtra is MovieTransitionMeta ? rawExtra : null,
    );
  }
}

/// 3. Екран списку перегляду (Watchlist — буде підключений до БД у Лаб 3)
class WatchlistRoute extends AppRoute {
  static const String path = '/watchlist';

  const WatchlistRoute();

  @override
  String get location => path;
}
