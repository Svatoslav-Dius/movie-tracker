import '../../models/movie.dart';

class MoviePageResponseDto {
  final int page;
  final int totalPages;
  final List<MovieDto> results;

  const MoviePageResponseDto({
    required this.page,
    required this.totalPages,
    required this.results,
  });

  factory MoviePageResponseDto.fromJson(Map<String, dynamic> json) {
    final rawList = json['results'] as List<dynamic>? ?? const [];
    final List<MovieDto> parsedResults = [];

    for (final item in rawList) {
      if (item is Map<String, dynamic>) {
        parsedResults.add(MovieDto.fromJson(item));
      }
    }

    return MoviePageResponseDto(
      page: (json['page'] as num?)?.toInt() ?? 1,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
      results: parsedResults,
    );
  }
}

class MovieDto {
  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? releaseDate;
  final double voteAverage;
  final List<int> genreIds;

  const MovieDto({
    required this.id,
    required this.title,
    required this.overview,
    this.posterPath,
    this.releaseDate,
    required this.voteAverage,
    required this.genreIds,
  });

  factory MovieDto.fromJson(Map<String, dynamic> json) {
    final rawGenres = json['genre_ids'] as List<dynamic>? ?? const [];
    final List<int> parsedGenres = [];

    for (final item in rawGenres) {
      if (item is num) {
        parsedGenres.add(item.toInt());
      }
    }

    return MovieDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : (json['original_title'] as String? ?? 'Без назви'),
      overview: (json['overview'] as String?)?.trim().isNotEmpty == true
          ? (json['overview'] as String).trim()
          : 'Опис українською тимчасово відсутній.',
      posterPath: json['poster_path'] as String?,
      releaseDate: json['release_date'] as String?,
      voteAverage: (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      genreIds: parsedGenres,
    );
  }
}

const Map<int, String> _tmdbGenresUk = {
  28: 'Бойовик',
  12: 'Пригоди',
  16: 'Анімація',
  35: 'Комедія',
  80: 'Кримінал',
  99: 'Документальний',
  18: 'Драма',
  10751: 'Сімейний',
  14: 'Фентезі',
  36: 'Історичний',
  27: 'Жахи',
  10402: 'Музика',
  9648: 'Детектив',
  10749: 'Мелодрама',
  878: 'Фантастика',
  53: 'Трилер',
  10752: 'Військовий',
  37: 'Вестерн',
};

/// Mapper-розширення для безпечної конвертації DTO з TMDB API у модель/сутність БД
extension MovieDtoMapper on MovieDto {
  Movie toEntity() {
    final parsedYear = (releaseDate != null && releaseDate!.length >= 4)
        ? int.tryParse(releaseDate!.substring(0, 4)) ?? 0
        : 0;

    final List<String> genres = [];
    for (final id in genreIds) {
      final name = _tmdbGenresUk[id];
      if (name != null) {
        genres.add(name);
        if (genres.length == 2) break;
      }
    }

    return Movie(
      id: id,
      title: title,
      year: parsedYear,
      genre: genres.isNotEmpty ? genres.join(', ') : 'Кіно',
      rating: double.parse(voteAverage.toStringAsFixed(1)),
      overview: overview,
      posterPath: posterPath,
      releaseDate: releaseDate,
    );
  }
}
