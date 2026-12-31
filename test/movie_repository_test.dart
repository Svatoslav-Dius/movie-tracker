import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_tracker/data/local/movie_dao.dart';
import 'package:movie_tracker/data/remote/movie_dto.dart';
import 'package:movie_tracker/data/remote/tmdb_api_service.dart';
import 'package:movie_tracker/data/repository/movie_repository.dart';
import 'package:movie_tracker/data/security/secure_storage.dart';
import 'package:movie_tracker/models/movie.dart';

class MockTmdbApiService extends Mock implements TmdbApiService {}

class MockMovieDao extends Mock implements MovieDao {}

class MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late MockTmdbApiService mockApi;
  late MockMovieDao mockDao;
  late MockSecureStorage mockStorage;
  late MovieRepository repository;

  const sampleDto = MovieDto(
    id: 101,
    title: 'Інтерстеллар',
    overview: 'Подорож крізь космос.',
    posterPath: '/poster.jpg',
    releaseDate: '2014-11-07',
    voteAverage: 8.67,
    genreIds: [878, 18],
  );

  setUp(() {
    mockApi = MockTmdbApiService();
    mockDao = MockMovieDao();
    mockStorage = MockSecureStorage();
    repository = MovieRepository(
      apiService: mockApi,
      movieDao: mockDao,
      secureStorage: mockStorage,
    );
  });

  group('MovieRepository', () {
    test('returns missingToken when TMDB token is not saved', () async {
      when(() => mockStorage.getTmdbToken()).thenAnswer((_) async => null);

      final result = await repository.syncPopularMovies(page: 1);

      expect(result.missingToken, isTrue);
      expect(result.isSuccess, isFalse);
      verifyNever(() => mockApi.getPopularMovies(token: any(named: 'token')));
    });

    test(
      'syncPopularMovies page 1 replaces local cache and returns totalPages',
      () async {
        when(
          () => mockStorage.getTmdbToken(),
        ).thenAnswer((_) async => 'valid_token');
        when(
          () => mockApi.getPopularMovies(token: 'valid_token', page: 1),
        ).thenAnswer(
          (_) async => const MoviePageResponseDto(
            page: 1,
            totalPages: 5,
            results: [sampleDto],
          ),
        );
        when(
          () => mockDao.upsertAll(
            any(),
            replaceCache: any(named: 'replaceCache'),
            orderOffset: any(named: 'orderOffset'),
          ),
        ).thenAnswer((_) async {});

        final result = await repository.syncPopularMovies(page: 1);

        expect(result.isSuccess, isTrue);
        expect(result.totalPages, 5);
        verify(
          () => mockDao.upsertAll(
            any(
              that: isA<List<Movie>>().having(
                (list) => list.first.genre,
                'mapped genre',
                'Фантастика, Драма',
              ),
            ),
            replaceCache: true,
            orderOffset: 0,
          ),
        ).called(1);
      },
    );

    test(
      'syncPopularMovies page 2 appends to cache with orderOffset 20',
      () async {
        when(
          () => mockStorage.getTmdbToken(),
        ).thenAnswer((_) async => 'valid_token');
        when(
          () => mockApi.getPopularMovies(token: 'valid_token', page: 2),
        ).thenAnswer(
          (_) async => const MoviePageResponseDto(
            page: 2,
            totalPages: 5,
            results: [sampleDto],
          ),
        );
        when(
          () => mockDao.upsertAll(
            any(),
            replaceCache: any(named: 'replaceCache'),
            orderOffset: any(named: 'orderOffset'),
          ),
        ).thenAnswer((_) async {});

        final result = await repository.syncPopularMovies(page: 2);

        expect(result.isSuccess, isTrue);
        verify(
          () => mockDao.upsertAll(any(), replaceCache: false, orderOffset: 20),
        ).called(1);
      },
    );

    test(
      'returns isOffline=true when network call throws generic exception',
      () async {
        when(
          () => mockStorage.getTmdbToken(),
        ).thenAnswer((_) async => 'valid_token');
        when(
          () => mockApi.getPopularMovies(token: 'valid_token', page: 1),
        ).thenThrow(Exception('SocketException: No Internet'));

        final result = await repository.syncPopularMovies(page: 1);

        expect(result.isOffline, isTrue);
        expect(result.isSuccess, isFalse);
        expect(result.errorMessage, contains('локальний кеш'));
      },
    );

    test('returns API error message on TmdbApiException (401)', () async {
      when(
        () => mockStorage.getTmdbToken(),
      ).thenAnswer((_) async => 'bad_token');
      when(
        () => mockApi.getPopularMovies(token: 'bad_token', page: 1),
      ).thenThrow(const TmdbApiException('Недійсний токен', statusCode: 401));

      final result = await repository.syncPopularMovies(page: 1);

      expect(result.isOffline, isFalse);
      expect(result.errorMessage, 'Недійсний токен');
    });

    test(
      'searchMovies falls back to local cache filtering when offline',
      () async {
        when(
          () => mockStorage.getTmdbToken(),
        ).thenAnswer((_) async => 'valid_token');
        when(
          () => mockApi.searchMovies(token: 'valid_token', query: 'Дюна'),
        ).thenThrow(Exception('Offline'));
        when(() => mockDao.currentMovies).thenReturn(mockMovies);

        final results = await repository.searchMovies('Дюна');

        expect(results.length, 1);
        expect(results.first.title, 'Дюна: Частина друга');
      },
    );
  });
}
