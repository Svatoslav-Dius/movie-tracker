import 'dart:convert';
import 'package:http/http.dart' as http;
import 'movie_dto.dart';

class TmdbApiException implements Exception {
  final String message;
  final int? statusCode;

  const TmdbApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class TmdbApiService {
  static const String _host = 'api.themoviedb.org';

  final http.Client _client;

  TmdbApiService({http.Client? client}) : _client = client ?? http.Client();

  bool _isBearerToken(String token) => token.length > 40 || token.contains('.');

  Uri _buildUri(
    String path, {
    required String token,
    Map<String, String> queryParams = const {},
  }) {
    final params = <String, String>{'language': 'uk-UA', ...queryParams};
    if (!_isBearerToken(token)) {
      params['api_key'] = token;
    }
    return Uri.https(_host, path, params);
  }

  Map<String, String> _buildHeaders(String token) {
    final headers = <String, String>{'accept': 'application/json'};
    if (_isBearerToken(token)) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<MoviePageResponseDto> getPopularMovies({
    required String token,
    int page = 1,
  }) async {
    final uri = _buildUri(
      '/3/movie/popular',
      token: token,
      queryParams: {'page': '$page'},
    );
    return _fetchMoviePage(uri, token);
  }

  Future<MoviePageResponseDto> getNowPlayingMovies({
    required String token,
    int page = 1,
  }) async {
    final uri = _buildUri(
      '/3/movie/now_playing',
      token: token,
      queryParams: {'page': '$page'},
    );
    return _fetchMoviePage(uri, token);
  }

  Future<MoviePageResponseDto> searchMovies({
    required String token,
    required String query,
    int page = 1,
  }) async {
    final uri = _buildUri(
      '/3/search/movie',
      token: token,
      queryParams: {'query': query, 'page': '$page', 'include_adult': 'false'},
    );
    return _fetchMoviePage(uri, token);
  }

  Future<MoviePageResponseDto> _fetchMoviePage(Uri uri, String token) async {
    final response = await _client
        .get(uri, headers: _buildHeaders(token))
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 401) {
      throw const TmdbApiException(
        'Недійсний TMDB Bearer Token (401). Перевірте токен у налаштуваннях ключа.',
        statusCode: 401,
      );
    }

    if (response.statusCode != 200) {
      throw TmdbApiException(
        'Помилка TMDB API (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return MoviePageResponseDto.fromJson(decoded);
  }
}
