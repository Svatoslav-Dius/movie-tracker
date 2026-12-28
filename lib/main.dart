import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/local/movie_dao.dart';
import 'data/local/watchlist_dao.dart';
import 'navigation/app_navigation.dart';
import 'services/notification_service.dart';
import 'workers/release_check_worker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([
    WatchlistDao.instance.refresh(),
    MovieDao.instance.refresh(),
    NotificationService.instance.init(),
    ReleaseCheckWorker.init(),
  ]);

  await NotificationService.instance.requestPermission();
  await ReleaseCheckWorker.schedulePeriodicCheck();

  runApp(const ProviderScope(child: MovieTrackerApp()));

  // Якщо додаток відкрито кліком на сповіщення з вимкненого стану — переходимо до деталей
  WidgetsBinding.instance.addPostFrameCallback((_) {
    NotificationService.instance.processPendingNotification();
  });
}

class MovieTrackerApp extends StatelessWidget {
  const MovieTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Movie Tracker',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE50914),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F111A),
      ),
    );
  }
}
