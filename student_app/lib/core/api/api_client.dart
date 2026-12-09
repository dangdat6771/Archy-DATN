import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../storage/storage_service.dart';
import '../constants/api_endpoints.dart';

class ApiException implements Exception {
  final String message;
  final String? code;
  final int statusCode;

  ApiException({
    required this.message,
    this.code,
    required this.statusCode,
  });

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  final StorageService _storage = StorageService();
  final http.Client _httpClient = http.Client();

  // Single-flight lock: ngăn nhiều request song song cùng gọi /auth/refresh gây revoke token xoay vòng
  Future<bool>? _refreshFuture;

  // Callback to notify UI when session is terminated (refresh expired or reused)
  void Function()? onSessionExpired;

  Future<Map<String, String>> _buildHeaders({bool requiresAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (requiresAuth) {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<dynamic> get(String url, {bool requiresAuth = true}) async {
    return _sendRequest(() async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      return await _httpClient
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 15));
    }, url, 'GET', requiresAuth: requiresAuth);
  }

  Future<dynamic> post(
    String url, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _sendRequest(() async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      return await _httpClient
          .post(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
    }, url, 'POST', body: body, requiresAuth: requiresAuth);
  }

  Future<dynamic> patch(
    String url, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _sendRequest(() async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      return await _httpClient
          .patch(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
    }, url, 'PATCH', body: body, requiresAuth: requiresAuth);
  }

  Future<dynamic> put(
    String url, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _sendRequest(() async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      return await _httpClient
          .put(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
    }, url, 'PUT', body: body, requiresAuth: requiresAuth);
  }

  Future<dynamic> delete(
    String url, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _sendRequest(() async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      return await _httpClient
          .delete(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
    }, url, 'DELETE', body: body, requiresAuth: requiresAuth);
  }

  Future<dynamic> _sendRequest(
    Future<http.Response> Function() requestFn,
    String url,
    String method, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    try {
      final response = await requestFn();
      return await _processResponse(response, url, method, body: body, requiresAuth: requiresAuth);
    } on SocketException {
      throw ApiException(
        message: 'Không thể kết nối đến máy chủ backend. Vui lòng kiểm tra kết nối mạng.',
        statusCode: 0,
        code: 'NETWORK_ERROR',
      );
    } on TimeoutException {
      throw ApiException(
        message: 'Yêu cầu tới máy chủ bị quá thời gian chờ (Timeout).',
        statusCode: 408,
        code: 'TIMEOUT',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'Đã xảy ra sự cố: ${e.toString()}',
        statusCode: 500,
        code: 'UNKNOWN_ERROR',
      );
    }
  }

  Future<dynamic> _processResponse(
    http.Response response,
    String url,
    String method, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    Map<String, dynamic> data = {};
    try {
      if (response.body.isNotEmpty) {
        data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      }
    } catch (_) {}

    // Check if token expired / missing and auto refresh once (single-flight)
    if (response.statusCode == 401 && requiresAuth && !url.contains('/auth/login') && !url.contains('/auth/refresh')) {
      final refreshed = await _refreshTokenSingleFlight();
      if (refreshed) {
        // Retry the original request with the fresh access token
        final retryHeaders = await _buildHeaders(requiresAuth: true);
        http.Response retryResponse;
        if (method == 'GET') {
          retryResponse = await _httpClient.get(Uri.parse(url), headers: retryHeaders);
        } else if (method == 'POST') {
          retryResponse = await _httpClient.post(
            Uri.parse(url),
            headers: retryHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
        } else if (method == 'DELETE') {
          retryResponse = await _httpClient.delete(
            Uri.parse(url),
            headers: retryHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
        } else {
          retryResponse = await _httpClient.patch(
            Uri.parse(url),
            headers: retryHeaders,
            body: body != null ? jsonEncode(body) : null,
          );
        }
        return _processResponse(retryResponse, url, method, requiresAuth: false);
      } else {
        await _storage.clearAll();
        onSessionExpired?.call();
        throw ApiException(
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
          statusCode: 401,
          code: 'SESSION_EXPIRED',
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final errorMessage = data['error']?['message'] ?? 'Lỗi máy chủ (${response.statusCode})';
    final errorCode = data['error']?['code'];
    throw ApiException(
      message: errorMessage,
      statusCode: response.statusCode,
      code: errorCode,
    );
  }

  Future<bool> _refreshTokenSingleFlight() {
    _refreshFuture ??= _attemptRefreshToken().whenComplete(() {
      _refreshFuture = null;
    });
    return _refreshFuture!;
  }

  Future<bool> _attemptRefreshToken() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final response = await _httpClient.post(
        Uri.parse(ApiEndpoints.refresh),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'refreshToken': refreshToken,
          'clientType': 'mobile',
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final newAccessToken = data['data']?['accessToken'];
        final newRefreshToken = data['data']?['refreshToken'];
        if (newAccessToken != null && newRefreshToken != null) {
          await _storage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
          );
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
