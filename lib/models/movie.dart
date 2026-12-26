class Movie {
  final int id;
  final String title;
  final int year;
  final String genre;
  final double rating;
  final String overview;
  final String? posterPath;
  final String? releaseDate;

  const Movie({
    required this.id,
    required this.title,
    required this.year,
    required this.genre,
    required this.rating,
    required this.overview,
    this.posterPath,
    this.releaseDate,
  });

  String? get posterUrl {
    if (posterPath == null || posterPath!.isEmpty) return null;
    if (posterPath!.startsWith('http')) return posterPath;
    return 'https://image.tmdb.org/t/p/w500$posterPath';
  }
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
];
