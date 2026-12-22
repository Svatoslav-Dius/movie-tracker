class Movie {
  final int id;
  final String title;
  final int year;
  final String genre;
  final double rating;
  final String overview;

  const Movie({
    required this.id,
    required this.title,
    required this.year,
    required this.genre,
    required this.rating,
    required this.overview,
  });
}

const List<Movie> mockMovies = [
  Movie(
    id: 1,
    title: 'Інтерстеллар',
    year: 2014,
    genre: 'Фантастика',
    rating: 8.7,
    overview:
        'Команда дослідників вирушає крізь кротовину в космосі, щоб знайти новий дім для людства.',
  ),
  Movie(
    id: 2,
    title: 'Дюна: Частина друга',
    year: 2024,
    genre: 'Фантастика',
    rating: 8.6,
    overview:
        'Пол Атрід об’єднується з фрименами, щоб помститися змовникам, які знищили його родину.',
  ),
  Movie(
    id: 3,
    title: 'Початок',
    year: 2010,
    genre: 'Трилер',
    rating: 8.8,
    overview:
        'Досвідчений викрадач корпоративних таємниць отримує завдання вкоренити ідею у підсвідомість.',
  ),
  Movie(
    id: 4,
    title: 'Темний лицар',
    year: 2008,
    genre: 'Бойовик',
    rating: 9.0,
    overview:
        'Бетмен протистоїть анархісту Джокеру, який занурює Готем у хаос.',
  ),
  Movie(
    id: 5,
    title: 'Оппенгеймер',
    year: 2023,
    genre: 'Драма',
    rating: 8.3,
    overview:
        'Історія фізика Роберта Оппенгеймера та його ролі у створенні атомної бомби.',
  ),
  Movie(
    id: 6,
    title: 'Паразити',
    year: 2019,
    genre: 'Трилер',
    rating: 8.5,
    overview:
        'Бідна родина поступово влаштовується працювати в будинок заможних бізнесменів.',
  ),
  Movie(
    id: 7,
    title: 'Матриця',
    year: 1999,
    genre: 'Фантастика',
    rating: 8.7,
    overview:
        'Програміст дізнається, що реальний світ — це комп’ютерна симуляція, створена машинами.',
  ),
  Movie(
    id: 8,
    title: 'Людина-павук: Крізь Всесвіт',
    year: 2023,
    genre: 'Анімація',
    rating: 8.6,
    overview:
        'Майлз Моралес подорожує мультивсесвітом та зустрічає команду Людей-павуків.',
  ),
];
