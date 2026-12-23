import 'package:flutter/material.dart';
import '../data/local/watchlist_dao.dart';
import '../data/local/watchlist_entity.dart';
import '../models/movie.dart';
import '../navigation/navigation_routes.dart';
import '../widgets/token_dialog.dart';

class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _savedQuery = '';
  String? _errorText;
  List<Movie> _filteredMovies = mockMovies;

  void _performSearch() {
    final query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _errorText = 'Введіть назву або жанр фільму для пошуку';
      });
      return;
    }

    final lowerQuery = query.toLowerCase();
    final results = mockMovies.where((movie) {
      return movie.title.toLowerCase().contains(lowerQuery) ||
          movie.genre.toLowerCase().contains(lowerQuery);
    }).toList();

    setState(() {
      _errorText = null;
      _savedQuery = query;
      _filteredMovies = results;
    });
  }

  void _resetSearch() {
    _searchController.clear();
    setState(() {
      _errorText = null;
      _savedQuery = '';
      _filteredMovies = mockMovies;
    });
  }

  void _openMovieDetails(Movie movie) {
    MovieDetailRoute(
      movieId: movie.id,
      meta: MovieTransitionMeta(
        sourceLabel: _savedQuery.isEmpty
            ? 'Загальний каталог'
            : 'Результати пошуку',
        searchQuery: _savedQuery.isEmpty ? null : _savedQuery,
      ),
    ).push(context);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dao = WatchlistDao.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎬 Каталог фільмів'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => showTmdbTokenDialog(context),
            tooltip: 'TMDB Bearer Token',
            icon: const Icon(Icons.key_outlined),
          ),
          StreamBuilder<List<WatchlistEntity>>(
            stream: dao.watchAll(),
            initialData: dao.currentItems,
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _performSearch(),
              onChanged: (_) {
                setState(() {
                  if (_errorText != null) _errorText = null;
                });
              },
              decoration: InputDecoration(
                labelText: 'Пошук фільму (назва або жанр)',
                hintText: 'Наприклад: Інтерстеллар або Фантастика',
                prefixIcon: const Icon(Icons.search),
                errorText: _errorText,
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
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _performSearch,
              icon: const Icon(Icons.movie_filter),
              label: const Text('Знайти'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_savedQuery.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Пошук: "$_savedQuery" (знайдено: ${_filteredMovies.length})',
                        style: TextStyle(
                          color: colorScheme.onPrimaryContainer,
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
              child: StreamBuilder<List<WatchlistEntity>>(
                stream: dao.watchAll(),
                initialData: dao.currentItems,
                builder: (context, snapshot) {
                  final savedIds = (snapshot.data ?? const [])
                      .map((e) => e.movieId)
                      .toSet();

                  if (_filteredMovies.isEmpty) {
                    return Center(
                      child: Text(
                        'За запитом "$_savedQuery" нічого не знайдено.',
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: _filteredMovies.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final movie = _filteredMovies[index];
                      final isSaved = savedIds.contains(movie.id);

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          onTap: () => _openMovieDetails(movie),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: Text(
                              movie.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          title: Text(
                            '${movie.title} (${movie.year})',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${movie.genre} • ${movie.overview}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              isSaved ? Icons.bookmark : Icons.bookmark_border,
                              color: isSaved ? colorScheme.primary : null,
                            ),
                            tooltip: isSaved
                                ? 'Видалити зі списку перегляду'
                                : 'Додати до списку перегляду',
                            onPressed: () => dao.toggleMovie(movie),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
