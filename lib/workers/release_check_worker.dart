import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import '../data/local/movie_dao.dart';
import '../data/remote/movie_dto.dart';
import '../data/remote/tmdb_api_service.dart';
import '../data/security/secure_storage.dart';
import '../models/movie.dart';
import '../services/notification_service.dart';

const String checkNewReleasesTask = 'checkNewReleasesTask';
const String _periodicTaskUniqueName = 'dailyMovieReleasesCheck';
const String _oneTimeTaskUniqueName = 'oneTimeMovieReleaseCheck';

/// Точка входу для фонового Android WorkManager (працює в окремому ізоляті)
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await NotificationService.instance.init(bindTapHandler: false);

    try {
      await ReleaseCheckWorker.checkAndNotifyNewRelease();
      return true;
    } catch (_) {
      return false;
    }
  });
}

class ReleaseCheckWorker {
  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
  }

  /// Планування періодичної фонової перевірки нових релізів (раз на добу)
  static Future<void> schedulePeriodicCheck() async {
    await Workmanager().registerPeriodicTask(
      _periodicTaskUniqueName,
      checkNewReleasesTask,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }

  /// Одноразовий запуск фонової перевірки через WorkManager (для тестування в UI)
  static Future<void> triggerOneTimeCheck() async {
    await Workmanager().registerOneOffTask(
      '${_oneTimeTaskUniqueName}_${DateTime.now().millisecondsSinceEpoch}',
      checkNewReleasesTask,
      initialDelay: const Duration(seconds: 2),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  /// Основна логіка перевірки нового релізу: TMDB -> SQLite кеш -> Сповіщення
  static Future<Movie> checkAndNotifyNewRelease() async {
    final token = await SecureStorage.instance.getTmdbToken();

    if (token != null) {
      try {
        final response = await TmdbApiService().getNowPlayingMovies(
          token: token,
          page: 1,
        );
        if (response.results.isNotEmpty) {
          final latestMovie = response.results.first.toEntity();
          // Зберігаємо фільм у локальну БД, щоб екран деталей завжди міг його відкрити
          await MovieDao.instance.upsertAll([latestMovie], orderOffset: -1);
          await NotificationService.instance.showNewReleaseNotification(
            latestMovie,
            fromCache: false,
          );
          return latestMovie;
        }
      } catch (_) {
        // Якщо офлайн або помилка мережі — переходимо до локального кешу
      }
    }

    final cached = await MovieDao.instance.getAll();
    final fallbackMovie = cached.isNotEmpty ? cached.first : mockMovies.first;
    await NotificationService.instance.showNewReleaseNotification(
      fallbackMovie,
      fromCache: true,
    );
    return fallbackMovie;
  }
}
