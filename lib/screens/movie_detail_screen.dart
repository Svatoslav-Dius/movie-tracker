import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/local/movie_dao.dart';
import '../data/local/watchlist_dao.dart';
import '../data/local/watchlist_entity.dart';
import '../models/movie.dart';
import '../navigation/navigation_routes.dart';
import '../widgets/rating_bar.dart';

class MovieDetailScreen extends StatelessWidget {
  final int movieId;
  final MovieTransitionMeta? meta;

  const MovieDetailScreen({super.key, required this.movieId, this.meta});

  Movie? _findMovieById(int id) {
    final fromCache = MovieDao.instance.findByIdSync(id);
    if (fromCache != null) return fromCache;

    for (final item in WatchlistDao.instance.currentItems) {
      if (item.movieId == id) return item.toMovie();
    }

    for (final movie in mockMovies) {
      if (movie.id == id) return movie;
    }
    return null;
  }

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      const CatalogRoute().go(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = _findMovieById(movieId);
    final colorScheme = Theme.of(context).colorScheme;
    final dao = WatchlistDao.instance;

    if (movie == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Фільм не знайдено')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Фільм із ID #$movieId не знайдено.'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _navigateBack(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Повернутися до каталогу'),
              ),
            ],
          ),
        ),
      );
    }

    final posterUrl = movie.posterUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text(movie.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Назад',
          onPressed: () => _navigateBack(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 320,
                child: posterUrl != null
                    ? CachedNetworkImage(
                        imageUrl: posterUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: const Color(0xFF1D2030),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        errorWidget: (_, __, ___) =>
                            _detailPosterPlaceholder(colorScheme, movie.id),
                      )
                    : _detailPosterPlaceholder(colorScheme, movie.id),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              movie.title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            RatingBar(ratingOutOfTen: movie.rating, starSize: 22),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (movie.year > 0)
                  Chip(
                    avatar: const Icon(Icons.calendar_today, size: 16),
                    label: Text('${movie.year}'),
                  ),
                Chip(
                  avatar: const Icon(Icons.category_outlined, size: 16),
                  label: Text(movie.genre),
                ),
                Chip(
                  avatar: const Icon(Icons.tag, size: 16),
                  label: Text('TMDB #${movie.id}'),
                ),
              ],
            ),
            if (meta != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  meta!.searchQuery != null && meta!.searchQuery!.isNotEmpty
                      ? 'Джерело переходу: ${meta!.sourceLabel} (запит: "${meta!.searchQuery}")'
                      : 'Джерело переходу: ${meta!.sourceLabel}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Опис',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              movie.overview,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<WatchlistEntity>>(
              stream: dao.watchAll(),
              initialData: dao.currentItems,
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                final isSaved = items.any((item) => item.movieId == movie.id);

                return FilledButton.icon(
                  onPressed: () async {
                    final added = await dao.toggleMovie(movie);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            added
                                ? 'Додано до списку перегляду'
                                : 'Видалено зі списку перегляду',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_add_outlined,
                  ),
                  label: Text(
                    isSaved
                        ? 'У списку перегляду (видалити)'
                        : 'Додати до списку перегляду',
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _navigateBack(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Назад до каталогу'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailPosterPlaceholder(ColorScheme colorScheme, int id) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer,
            colorScheme.surfaceContainerHighest,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.movie_creation_outlined,
              size: 64,
              color: colorScheme.onPrimaryContainer,
            ),
            const SizedBox(height: 8),
            Text('Movie ID: #$id'),
          ],
        ),
      ),
    );
  }
}
