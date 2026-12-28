import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../data/local/movie_dao.dart';
import '../models/movie.dart';
import '../navigation/app_navigation.dart';
import '../navigation/navigation_routes.dart';

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  static const String channelId = 'movie_releases_channel';
  static const String channelName = 'Нові релізи фільмів';
  static const String channelDescription =
      'Фонові сповіщення про нові фільми в прокаті з TMDB';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  int? _pendingMovieId;

  Future<void> init({bool bindTapHandler = true}) async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: bindTapHandler
          ? _onNotificationTapped
          : null,
    );

    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.high,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(channel);

    // Перевіряємо, чи додаток був запущений із вимкненого стану кліком по сповіщенню
    if (bindTapHandler) {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        final payload = launchDetails?.notificationResponse?.payload;
        _pendingMovieId = int.tryParse(payload ?? '');
      }
    }

    _initialized = true;
  }

  /// Запит системного дозволу на сповіщення для Android 13+
  Future<bool> requestPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await androidPlugin?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> showNewReleaseNotification(
    Movie movie, {
    bool fromCache = false,
  }) async {
    if (!_initialized) {
      await init(bindTapHandler: false);
    }

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'Новий реліз',
      styleInformation: BigTextStyleInformation(
        '⭐ ${movie.rating.toStringAsFixed(1)} • ${movie.genre}. ${movie.overview}',
      ),
    );

    final details = NotificationDetails(android: androidDetails);
    final subtitle = fromCache
        ? 'Нагадування з кешу • ⭐ ${movie.rating.toStringAsFixed(1)}'
        : 'Новий реліз у кіно! ⭐ ${movie.rating.toStringAsFixed(1)} • Натисніть для деталей';

    await _plugin.show(
      movie.id,
      '🎬 ${movie.title}',
      subtitle,
      details,
      payload: movie.id.toString(),
    );
  }

  /// Обробник кліку, коли додаток активний або згорнутий у фон
  void _onNotificationTapped(NotificationResponse response) {
    final movieId = int.tryParse(response.payload ?? '');
    if (movieId != null) {
      _navigateToMovieDetails(movieId);
    }
  }

  /// Викликається після побудови першого кадру (для холодного запуску зі сповіщення)
  Future<void> processPendingNotification() async {
    final movieId = _pendingMovieId;
    if (movieId == null) return;
    _pendingMovieId = null;
    await _navigateToMovieDetails(movieId);
  }

  Future<void> _navigateToMovieDetails(int movieId) async {
    // Оновлюємо кеш із SQLite на випадок, якщо фільм додав фоновий Worker
    await MovieDao.instance.refresh();

    final route = MovieDetailRoute(
      movieId: movieId,
      meta: const MovieTransitionMeta(
        sourceLabel: 'Push-сповіщення (Новий реліз)',
      ),
    );

    appRouter.push(route.location, extra: route.extra);
  }
}
