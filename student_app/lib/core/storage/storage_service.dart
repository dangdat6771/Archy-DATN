import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _keyAccessToken = 'archy_access_token';
  static const String _keyRefreshToken = 'archy_refresh_token';
  static const String _keyUserData = 'archy_user_data';

  bool _useFallback = false;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      if (!_useFallback) {
        await _secureStorage.write(key: _keyAccessToken, value: accessToken);
        await _secureStorage.write(key: _keyRefreshToken, value: refreshToken);
        return;
      }
    } catch (_) {
      _useFallback = true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccessToken, accessToken);
    await prefs.setString(_keyRefreshToken, refreshToken);
  }

  Future<void> saveAccessToken(String accessToken) async {
    try {
      if (!_useFallback) {
        await _secureStorage.write(key: _keyAccessToken, value: accessToken);
        return;
      }
    } catch (_) {
      _useFallback = true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccessToken, accessToken);
  }

  Future<String?> getAccessToken() async {
    try {
      if (!_useFallback) {
        final token = await _secureStorage.read(key: _keyAccessToken);
        if (token != null) return token;
      }
    } catch (_) {
      _useFallback = true;
    }

    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAccessToken);
  }

  Future<String?> getRefreshToken() async {
    try {
      if (!_useFallback) {
        final token = await _secureStorage.read(key: _keyRefreshToken);
        if (token != null) return token;
      }
    } catch (_) {
      _useFallback = true;
    }

    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRefreshToken);
  }

  Future<void> saveUserData(String userJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserData, userJson);
  }

  Future<String?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserData);
  }

  Future<void> clearAll() async {
    try {
      if (!_useFallback) {
        await _secureStorage.deleteAll();
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccessToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyUserData);
  }
}
