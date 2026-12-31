import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:movie_tracker/data/repository/movie_repository.dart';
import 'package:movie_tracker/main.dart';
import 'package:movie_tracker/models/movie.dart';
import 'package:movie_tracker/providers/movies_provider.dart';

class MockMovieRepository extends Mock implements MovieRepository {}

void main() {
  testWidgets('MovieTrackerApp renders catalog screen title and movies', (
    tester,
  ) async {
    final mockRepo = MockMovieRepository();
    when(
      () => mockRepo.watchCachedMovies(),
    ).thenAnswer((_) => const Stream.empty());
    when(() => mockRepo.currentCachedMovies).thenReturn(mockMovies);
    when(() => mockRepo.loadCachedMovies()).thenAnswer((_) async => mockMovies);
    when(
      () => mockRepo.syncPopularMovies(page: 1),
    ).thenAnswer((_) async => const SyncResult(totalPages: 1));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [movieRepositoryProvider.overrideWithValue(mockRepo)],
        child: const MovieTrackerApp(),
      ),
    );
    await tester.pump();

    expect(find.text('🎬 Каталог фільмів'), findsOneWidget);
    expect(find.text('Інтерстеллар'), findsWidgets);
    expect(find.text('Дюна: Частина друга'), findsWidgets);
  });
}
