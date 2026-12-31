# 🎬 Movie Tracker (Каталог фільмів)

Кросплатформний мобільний застосунок на **Flutter (Dart)** для перегляду популярних фільмів і новинок кіно через **TMDB API**, пошуку, ведення локального списку перегляду (`Watchlist`), роботи в офлайн-режимі та отримання фонових сповіщень про нові релізи.

Проєкт реалізовано як наскрізний курс із 6 лабораторних робіт із дисципліни **«Розробка ПЗ під мобільні платформи»**.

---

## ✨ Основні можливості

* **Сучасний UI (Material 3 Dark Theme):** 2-колонкова сітка постерів, 5-зірковий компонент рейтингу `RatingBar` та анімований `MovieGridShimmer`-плейсхолдер.
* **Type-Safe навігація (`go_router`):** строго типізовані маршрути (`CatalogRoute`, `MovieDetailRoute`, `WatchlistRoute`), передача `movieId` і метаданих `MovieTransitionMeta` з горизонтальною анімацією `SlideTransition`.
* **Локальна БД та безпека (`sqflite` + `flutter_secure_storage`):** збереження списку перегляду (`watchlist`), офлайн-кеш фільмів (`cached_movies`) із міграціями схеми `v1 → v3`, а також шифроване зберігання **TMDB Bearer Token** через Android Keystore (AES-GCM).
* **Offline-First (Single Source of Truth):** інтерфейс читає дані з локальної БД SQLite, а мережевий шар синхронізує кеш у фоні; постери кешуються на диску через `cached_network_image`.
* **Пагінація (Infinite Scroll):** автоматичне підвантаження наступних сторінок каталогу TMDB при прокручуванні списку вниз.
* **Фонові задачі та Push-сповіщення (`workmanager` + `flutter_local_notifications`):** щоденна перевірка нових релізів `/3/movie/now_playing` із переходом до екрану деталей фільму по кліку на сповіщення.
* **Покриття Unit-тестами (`flutter_test` + `mocktail`):** ізольоване тестування бізнес-логіки `MovieRepository` та `MoviesNotifier`.

---

## 🏗 Архітектура (Offline-First MVVM / Riverpod)

Застосунок побудовано за принципом **Single Source of Truth** та **Unidirectional Data Flow (UDF)**:

```mermaid
flowchart TB
    UI["Screens & Widgets (Material 3)<br/>MovieSearchScreen / MovieDetailScreen / WatchlistScreen"]
    VM["State Management (Riverpod)<br/>MoviesNotifier + sealed MoviesUiState"]
    REPO["Offline-First Repository<br/>MovieRepository"]
    API["Remote Data Source<br/>TmdbApiService (HTTP / TMDB API)"]
    DB["Local Database (SQLite / sqflite)<br/>cached_movies & watchlist"]
    SEC["Security Layer<br/>SecureStorage (Android Keystore)"]
    BG["Background & Notifications<br/>WorkManager + FlutterLocalNotifications"]

    UI -- "події користувача (search, refresh, loadNextPage)" --> VM
    VM -- "MoviesUiState (Loading / Success / Error)" --> UI
    VM --> REPO
    REPO -- "Single Source of Truth (Stream)" --> DB
    REPO -- "синхронізація" --> API
    REPO -- "читання Bearer Token" --> SEC
    BG -- "перевірка новинок" --> API
    BG -- "кешування релізу" --> DB
    BG -- "клік по Push -> MovieDetailRoute" --> UI
```

---

## 🛠 Технологічний стек

| Категорія | Технології / Пакети |
| :--- | :--- |
| **Фреймворк та мова** | Flutter, Dart 3, Material 3 |
| **Навігація** | `go_router` |
| **Управління станом** | `flutter_riverpod` (`Notifier`, `sealed class UiState`) |
| **Локальна БД** | `sqflite`, `path` |
| **Безпека** | `flutter_secure_storage` (Android Keystore) |
| **Мережа та зображення** | `http`, `cached_network_image`, TMDB REST API v3 |
| **Фонові задачі та сповіщення** | `workmanager`, `flutter_local_notifications` |
| **Тестування** | `flutter_test`, `mocktail` |

---

## 📂 Структура проєкту

```text
lib/
├── data/
│   ├── local/        # AppDatabase (міграції v1-v3), MovieDao, WatchlistDao, WatchlistEntity
│   ├── remote/       # TmdbApiService, MovieDto + MovieDtoMapper
│   ├── repository/   # MovieRepository (Offline-First Single Source of Truth)
│   └── security/     # SecureStorage (шифрування TMDB Bearer Token)
├── models/           # Доменна модель Movie
├── navigation/       # Type-Safe маршрути та GoRouter з анімаціями
├── providers/        # MoviesNotifier та sealed class MoviesUiState
├── screens/          # MovieSearchScreen, MovieDetailScreen, WatchlistScreen
├── services/         # NotificationService (NotificationChannel + tap navigation)
├── widgets/          # RatingBar, MovieGridShimmer, TokenDialog, BackgroundSyncSheet
├── workers/          # ReleaseCheckWorker (Android WorkManager)
└── main.dart         # Точка входу та ініціалізація сервісів
test/
├── movie_repository_test.dart
├── movies_notifier_test.dart
└── widget_test.dart
```

---

## 🚀 Інструкція із запуску

1. **Клонувати репозиторій та встановити залежності:**
   ```bash
   git clone https://github.com/Svatoslav-Dius/movie_tracker.git
   cd movie_tracker
   flutter pub get
   ```
2. **Запустити на Android-пристрої або емуляторі:**
   ```bash
   flutter run
   ```
3. **Додати TMDB Bearer Token:**
   Натисніть іконку ключа у верхній панелі застосунку та вставте свій **API Read Access Token** з [themoviedb.org](https://www.themoviedb.org/settings/api). Токен зберігається локально в зашифрованому вигляді.
4. **Запустити Unit-тести:**
   ```bash
   flutter test
   ```

---

## 🏷 Етапи розробки (Git Tags)

* `lab1` — Базовий UI на Material 3, екран пошуку, Mock-дані та `Rules.md`.
* `lab2` — Type-Safe навігація на `go_router`, екран деталей фільму, анімація `SlideTransition`.
* `lab3` — Локальна БД `sqflite` (`watchlist`), міграція схеми та `flutter_secure_storage`.
* `lab4` — TMDB API, Offline-First кешування, Riverpod, 2-колонкова сітка, `RatingBar` і `Shimmer`.
* `lab5` — Фонова перевірка нових релізів (`workmanager`) та локальні сповіщення з навігацією по кліку.
* `lab6` — Пагінація (Infinite Scroll), Unit-тести (`mocktail`) та підсумковий `README.md`.