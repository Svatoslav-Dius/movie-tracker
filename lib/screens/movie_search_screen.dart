import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local/watchlist_dao.dart';
import '../data/local/watchlist_entity.dart';
import '../models/movie.dart';
import '../navigation/navigation_routes.dart';
import '../providers/movies_provider.dart';
import '../widgets/background_sync_sheet.dart';
import '../widgets/movie_shimmer.dart';
import '../widgets/rating_bar.dart';
import '../widgets/token_dialog.dart';

class MovieSearchScreen extends ConsumerStatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  ConsumerState<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends ConsumerState<MovieSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(moviesProvider.notifier).loadNextPage();
    }
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() => _errorText = 'Введіть назву або жанр фільму для пошуку');
      return;
    }
    setState(() => _errorText = null);
    ref.read(moviesProvider.notifier).search(query);
  }

  void _resetSearch() {
    _searchController.clear();
    setState(() => _errorText = null);
    ref.read(moviesProvider.notifier).resetSearch();
  }

  Future<void> _openTokenSettings() async {
    final changed = await showTmdbTokenDialog(context);
    if (changed && mounted) {
      ref.read(moviesProvider.notifier).syncPopular();
    }
  }

  void _openMovieDetails(Movie movie, String activeQuery) {
    MovieDetailRoute(
      movieId: movie.id,
      meta: MovieTransitionMeta(
        sourceLabel: activeQuery.isEmpty
            ? 'Популярні TMDB'
            : 'Результати пошуку',
        searchQuery: activeQuery.isEmpty ? null : activeQuery,
      ),
    ).push(context);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(moviesProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final watchlistDao = WatchlistDao.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎬 Каталог фільмів'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => showBackgroundSyncSheet(context),
            tooltip: 'Фонові сповіщення',
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            onPressed: _openTokenSettings,
            tooltip: 'TMDB Bearer Token',
            icon: const Icon(Icons.key_outlined),
          ),
          StreamBuilder<List<WatchlistEntity>>(
            stream: watchlistDao.watchAll(),
            initialData: watchlistDao.currentItems,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return IconButton(
                onPressed: () => const WatchlistRoute().push(context),
                tooltip: 'Список перегляду',
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.bookmarks_outlined),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _performSearch(),
                    onChanged: (_) {
                      setState(() {
                        if (_errorText != null) _errorText = null;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Пошук фільму (TMDB / кеш)',
                      prefixIcon: const Icon(Icons.search),
                      errorText: _errorText,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: _resetSearch,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _performSearch,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Знайти'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: switch (uiState) {
                MoviesLoading() => const MovieGridShimmer(),
                MoviesError(:final message, :final missingToken) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          missingToken
                              ? Icons.vpn_key_outlined
                              : Icons.cloud_off,
                          size: 56,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: missingToken
                              ? _openTokenSettings
                              : () => ref
                                    .read(moviesProvider.notifier)
                                    .syncPopular(),
                          icon: Icon(missingToken ? Icons.key : Icons.refresh),
                          label: Text(
                            missingToken
                                ? 'Ввести TMDB Bearer Token'
                                : 'Спробувати знову',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                MoviesSuccess(
                  :final movies,
                  :final isOffline,
                  :final isSyncing,
                  :final infoBanner,
                  :final activeQuery,
                  :final currentPage,
                  :final hasMore,
                  :final isLoadingMore,
                ) =>
                  Column(
                    children: [
                      if (isSyncing)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      if (infoBanner != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: isOffline
                                ? Colors.amber.withValues(alpha: 0.18)
                                : colorScheme.errorContainer.withValues(
                                    alpha: 0.45,
                                  ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isOffline
                                  ? Colors.amber.withValues(alpha: 0.5)
                                  : colorScheme.error.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isOffline ? Icons.wifi_off : Icons.info_outline,
                                size: 18,
                                color: isOffline
                                    ? Colors.amber
                                    : colorScheme.error,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  infoBanner,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (activeQuery.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Пошук: "$activeQuery" (${movies.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _resetSearch,
                                child: const Text('Скинути'),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: movies.isEmpty
                            ? const Center(child: Text('Фільмів не знайдено.'))
                            : RefreshIndicator(
                                onRefresh: () => ref
                                    .read(moviesProvider.notifier)
                                    .syncPopular(),
                                child: StreamBuilder<List<WatchlistEntity>>(
                                  stream: watchlistDao.watchAll(),
                                  initialData: watchlistDao.currentItems,
                                  builder: (context, snapshot) {
                                    final savedIds = (snapshot.data ?? const [])
                                        .map((e) => e.movieId)
                                        .toSet();

                                    return CustomScrollView(
                                      controller: _scrollController,
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      slivers: [
                                        SliverGrid(
                                          delegate: SliverChildBuilderDelegate((
                                            context,
                                            index,
                                          ) {
                                            final movie = movies[index];
                                            final isSaved = savedIds.contains(
                                              movie.id,
                                            );

                                            return _MovieGridCard(
                                              movie: movie,
                                              isSaved: isSaved,
                                              onTap: () => _openMovieDetails(
                                                movie,
                                                activeQuery,
                                              ),
                                              onToggleWatchlist: () =>
                                                  watchlistDao.toggleMovie(
                                                    movie,
                                                  ),
                                            );
                                          }, childCount: movies.length),
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 2,
                                                crossAxisSpacing: 12,
                                                mainAxisSpacing: 12,
                                                childAspectRatio: 0.58,
                                              ),
                                        ),
                                        SliverToBoxAdapter(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 18,
                                            ),
                                            child: _buildPaginationFooter(
                                              context,
                                              activeQuery: activeQuery,
                                              currentPage: currentPage,
                                              hasMore: hasMore,
                                              isLoadingMore: isLoadingMore,
                                              totalLoaded: movies.length,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationFooter(
    BuildContext context, {
    required String activeQuery,
    required int currentPage,
    required bool hasMore,
    required bool isLoadingMore,
    required int totalLoaded,
  }) {
    if (activeQuery.isNotEmpty) {
      return const SizedBox(height: 8);
    }

    if (isLoadingMore) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            'Завантаження сторінки ${currentPage + 1}...',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    }

    if (hasMore) {
      return Center(
        child: Text(
          'Завантажено: $totalLoaded (стор. $currentPage) • Прокрутіть нижче',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    return Center(
      child: Text(
        'Усі доступні фільми завантажено ($totalLoaded)',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _MovieGridCard extends StatelessWidget {
  final Movie movie;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleWatchlist;

  const _MovieGridCard({
    required this.movie,
    required this.isSaved,
    required this.onTap,
    required this.onToggleWatchlist,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final posterUrl = movie.posterUrl;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (posterUrl != null)
                    CachedNetworkImage(
                      imageUrl: posterUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(
                        color: const Color(0xFF1D2030),
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, _, _) =>
                          _PosterFallback(title: movie.title),
                    )
                  else
                    _PosterFallback(title: movie.title),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        iconSize: 20,
                        icon: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_border,
                          color: isSaved ? colorScheme.primary : Colors.white,
                        ),
                        onPressed: onToggleWatchlist,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    movie.year > 0
                        ? '${movie.year} •${movie.genre}'
                        : movie.genre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  RatingBar(ratingOutOfTen: movie.rating, starSize: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  final String title;

  const _PosterFallback({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1E2235),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.movie_outlined, size: 42, color: Colors.white54),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
