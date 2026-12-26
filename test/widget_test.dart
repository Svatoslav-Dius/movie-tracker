import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_tracker/main.dart';

void main() {
  testWidgets('MovieTrackerApp renders catalog title', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MovieTrackerApp()));
    expect(find.text('🎬 Каталог фільмів'), findsOneWidget);
  });
}
