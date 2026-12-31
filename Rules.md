# Rules for Movie Tracker (Flutter / Dart)

1. Мова та фреймворк: Dart + Flutter. Для інтерфейсу використовувати Material 3 (`useMaterial3: true`).
2. Архітектура (MVVM + UDF): Чітке розділення шарів — `models/`, `data/` (`local`, `remote`, `repository`), `providers/` (ViewModel / Riverpod `Notifier`), `screens/` та `widgets/`. UI не звертається до мережі або БД напряму.
3. Обробка станів і помилок мережі: Усі стани завантаження, успіху та помилок мережі описувати через типізований `sealed class MoviesUiState` (`MoviesLoading`, `MoviesSuccess`, `MoviesError`).
4. Навігація: Типізована маршрутизація через `go_router` із передачею `movieId` та метаданих переходу.
5. Локальне сховище та безпека: Локальна БД `sqflite` (таблиці `watchlist` і `cached_movies` із міграціями) + збереження TMDB Bearer Token виключно у `flutter_secure_storage`.
6. Мережа та Offline-First: TMDB API через `http`, патерн Single Source of Truth (UI читає з локальної БД, мережа синхронізує кеш) та підтримка пагінації (Infinite Scroll).
7. Фонові задачі та сповіщення: Періодична перевірка нових релізів через `workmanager` та локальні сповіщення через `flutter_local_notifications` із переходом до деталей фільму по кліку.
8. Тестування: Завжди писати ізольовані Unit-тести для кожного `Repository` та `Notifier` (ViewModel), мокаючи зовнішні залежності за допомогою `mocktail` та запускаючи перевірку через `flutter test`.