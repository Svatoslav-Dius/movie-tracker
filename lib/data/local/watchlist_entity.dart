import '../../models/movie.dart';

class WatchlistEntity {
  final int movieId;
  final String title;
  final int year;
  final String genre;
  final double rating;
  final String overview;
  final int addedAt;
  final String? note;
  final String? posterPath;

  const WatchlistEntity({
    required this.movieId,
    required this.title,
    required this.year,
    required this.genre,
    required this.rating,
    required this.overview,
    required this.addedAt,
    this.note,
    this.posterPath,
  });

  factory WatchlistEntity.fromMovie(Movie movie, {String? note}) {
    return WatchlistEntity(
      movieId: movie.id,
      title: movie.title,
      year: movie.year,
      genre: movie.genre,
      rating: movie.rating,
      overview: movie.overview,
      addedAt: DateTime.now().millisecondsSinceEpoch,
      note: note,
      posterPath: movie.posterPath,
    );
  }

  Movie toMovie() {
    return Movie(
      id: movieId,
      title: title,
      year: year,
      genre: genre,
      rating: rating,
      overview: overview,
      posterPath: posterPath,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'movie_id': movieId,
      'title': title,
      'year': year,
      'genre': genre,
      'rating': rating,
      'overview': overview,
      'added_at': addedAt,
      'note': note,
      'poster_path': posterPath,
    };
  }

  factory WatchlistEntity.fromMap(Map<String, Object?> map) {
    return WatchlistEntity(
      movieId: map['movie_id'] as int,
      title: map['title'] as String,
      year: map['year'] as int,
      genre: map['genre'] as String,
      rating: (map['rating'] as num).toDouble(),
      overview: map['overview'] as String,
      addedAt: map['added_at'] as int,
      note: map['note'] as String?,
      posterPath: map['poster_path'] as String?,
    );
  }
}
