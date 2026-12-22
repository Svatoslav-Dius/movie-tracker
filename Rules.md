# Rules for Movie Tracker (Flutter / Dart)

1. Мова та фреймворк: Dart + Flutter. Для інтерфейсу використовувати Material 3 (`useMaterial3: true`).
2. Архітектура: Чітке розділення шарів — `models/`, `screens/`, `data/` (local + remote + repository), `providers/` (state management).
3. Навігація: Типізована маршрутизація через `go_router` із передачею `movieId`.
4. Локальне сховище та безпека: Локальна БД `sqflite` (таблиця `watchlist` і кеш фільмів) + збереження токенів TMDB виключно у `flutter_secure_storage`.
5. Мережа та Offline-First: TMDB API через `http`, патерн Single Source of Truth (UI читає з локальної БД, мережа синхронізує кеш).
6. Стан (State Management): Реактивне управління станом через Riverpod / StateNotifier (або Bloc) із явними станами Loading / Success / Error.
7. Фонові задачі та сповіщення: Локальні сповіщення через `flutter_local_notifications` із переходом до деталей фільму по кліку.
8. Тестування: Ізольовані Unit-тести бізнес-логіки та репозиторію за допомогою `flutter_test` + `mocktail`.