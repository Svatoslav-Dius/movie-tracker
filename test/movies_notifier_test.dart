import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_tracker/data/repository/movie_repository.dart';
import 'package:movie_tracker/models/movie.dart';
import 'package:movie_tracker/providers/movies_provider.dart';

class MockMovieRepository extends Mock implements MovieRepository {}

void main() {
  late MockMovieRepository mockRepository;
  late StreamController<List<Movie>> cacheController;
  late ProviderContainer container;

  const page1Movies = [
    Movie(
      id: 1,
      title: 'Інтерстеллар',
      year: 2014,
      genre: 'Фантастика',
      rating: 8.7,
      overview: 'Космос',
    ),
  ];

  const page2Movies = [
    ...page1Movies,
    Movie(
      id: 2,
      title: 'Дюна: Частина друга',
      year: 2024,
      genre: 'Фантастика',
      rating: 8.6,
      overview: 'Арракіс',
    ),
  ];

  setUp(() {
    mockRepository = MockMovieRepository();
    cacheController = StreamController<List<Movie>>.broadcast();

    when(
      () => mockRepository.watchCachedMovies(),
    ).thenAnswer((_) => cacheController.stream);

    container = ProviderContainer(
      overrides: [movieRepositoryProvider.overrideWithValue(mockRepository)],
    );
  });

  tearDown(() async {
    container.dispose();
    await cacheController.close();
  });

  group('MoviesNotifier (ViewModel)', () {
    test('emits MoviesSuccess when repository provides cached data', () async {
      when(() => mockRepository.currentCachedMovies).thenReturn(page1Movies);
      when(
        () => mockRepository.loadCachedMovies(),
      ).thenAnswer((_) async => page1Movies);
      when(
        () => mockRepository.syncPopularMovies(page: 1),
      ).thenAnswer((_) async => const SyncResult(totalPages: 3));

      container.read(moviesProvider);
      await Future<void>.delayed(Duration.zero);

      final state = container.read(moviesProvider);
      expect(state, isA<MoviesSuccess>());
      final success = state as MoviesSuccess;
      expect(success.movies.length, 1);
      expect(success.movies.first.title, 'Інтерстеллар');
      expect(success.hasMore, isTrue);
      expect(success.currentPage, 1);
    });

    test(
      'emits MoviesError when cache is empty and token is missing',
      () async {
        when(() => mockRepository.currentCachedMovies).thenReturn(const []);
        when(
          () => mockRepository.loadCachedMovies(),
        ).thenAnswer((_) async => const []);
        when(() => mockRepository.syncPopularMovies(page: 1)).thenAnswer(
          (_) async => const SyncResult(
            missingToken: true,
            errorMessage: 'Додайте токен',
          ),
        );

        container.read(moviesProvider);
        await Future<void>.delayed(Duration.zero);

        final state = container.read(moviesProvider);
        expect(state, isA<MoviesError>());
        final error = state as MoviesError;
        expect(error.missingToken, isTrue);
        expect(error.message, 'Додайте токен');
      },
    );

    test(
      'loadNextPage fetches page 2 and updates movies and currentPage',
      () async {
        var cached = page1Movies;
        when(
          () => mockRepository.currentCachedMovies,
        ).thenAnswer((_) => cached);
        when(
          () => mockRepository.loadCachedMovies(),
        ).thenAnswer((_) async => cached);
        when(
          () => mockRepository.syncPopularMovies(page: 1),
        ).thenAnswer((_) async => const SyncResult(totalPages: 2));
        when(() => mockRepository.syncPopularMovies(page: 2)).thenAnswer((
          _,
        ) async {
          cached = page2Movies;
          return const SyncResult(totalPages: 2);
        });

        container.read(moviesProvider);
        await Future<void>.delayed(Duration.zero);

        await container.read(moviesProvider.notifier).loadNextPage();

        final state = container.read(moviesProvider) as MoviesSuccess;
        expect(state.currentPage, 2);
        expect(state.movies.length, 2);
        expect(state.hasMore, isFalse);
        verify(() => mockRepository.syncPopularMovies(page: 2)).called(1);

        // Повторний виклик на останній сторінці не має робити зайвий запит
        await container.read(moviesProvider.notifier).loadNextPage();
        verifyNever(() => mockRepository.syncPopularMovies(page: 3));
      },
    );

    test(
      'search updates activeQuery and resetSearch restores cached catalog',
      () async {
        when(() => mockRepository.currentCachedMovies).thenReturn(page1Movies);
        when(
          () => mockRepository.loadCachedMovies(),
        ).thenAnswer((_) async => page1Movies);
        when(
          () => mockRepository.syncPopularMovies(page: 1),
        ).thenAnswer((_) async => const SyncResult(totalPages: 2));
        when(
          () => mockRepository.searchMovies('Дюна'),
        ).thenAnswer((_) async => [page2Movies.last]);

        container.read(moviesProvider);
        await Future<void>.delayed(Duration.zero);

        await container.read(moviesProvider.notifier).search('Дюна');
        var state = container.read(moviesProvider) as MoviesSuccess;
        expect(state.activeQuery, 'Дюна');
        expect(state.movies.first.title, 'Дюна: Частина друга');

        container.read(moviesProvider.notifier).resetSearch();
        state = container.read(moviesProvider) as MoviesSuccess;
        expect(state.activeQuery, isEmpty);
        expect(state.movies.first.title, 'Інтерстеллар');
      },
    );
  });
}
