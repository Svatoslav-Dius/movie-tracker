import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  SecureStorage._internal();
  static final SecureStorage instance = SecureStorage._internal();

  static const String _tmdbTokenKey = 'tmdb_bearer_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  Future<void> saveTmdbToken(String token) async {
    await _storage.write(key: _tmdbTokenKey, value: token.trim());
  }

  Future<String?> getTmdbToken() async {
    final token = await _storage.read(key: _tmdbTokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token.trim();
  }

  Future<void> deleteTmdbToken() async {
    await _storage.delete(key: _tmdbTokenKey);
  }

  /// Повертає замаскований вигляд токена для безпечного відображення в UI
  Future<String?> getMaskedToken() async {
    final token = await getTmdbToken();
    if (token == null) return null;
    if (token.length <= 8) return '••••••••';
    return '${token.substring(0, 4)}••••••${token.substring(token.length - 4)}';
  }
}
