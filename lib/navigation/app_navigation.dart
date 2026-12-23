import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/movie_detail_screen.dart';
import '../screens/movie_search_screen.dart';
import '../screens/watchlist_screen.dart';
import 'navigation_routes.dart';

/// Плавна горизонтальна анімація переходу між екранами (Slide-in / Slide-out)
CustomTransitionPage<void> _buildSlideTransitionPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final offsetAnimation = animation.drive(
        Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      );

      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: CatalogRoute.path,
  routes: [
    GoRoute(
      path: CatalogRoute.path,
      builder: (context, state) => const MovieSearchScreen(),
    ),
    GoRoute(
      path: MovieDetailRoute.path,
      pageBuilder: (context, state) {
        final route = MovieDetailRoute.fromState(state);
        return _buildSlideTransitionPage(
          key: state.pageKey,
          child: MovieDetailScreen(movieId: route.movieId, meta: route.meta),
        );
      },
    ),
    GoRoute(
      path: WatchlistRoute.path,
      pageBuilder: (context, state) {
        return _buildSlideTransitionPage(
          key: state.pageKey,
          child: const WatchlistScreen(),
        );
      },
    ),
  ],
);
