import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../core/services/attempt_session_service.dart';
import '../core/storage/storage_service.dart';
import '../models/user_model.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  mustChangePassword,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  final StorageService _storage = StorageService();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;
  bool _isSubmitting = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get mustChangePassword => _status == AuthStatus.mustChangePassword;
  bool get isSubmitting => _isSubmitting;

  AuthProvider() {
    _api.onSessionExpired = () {
      _status = AuthStatus.unauthenticated;
      _user = null;
      notifyListeners();
    };
  }

  Future<void> checkAuthStatus() async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      final token = await _storage.getAccessToken();
      if (token == null || token.isEmpty) {
        _status = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      final res = await _api.get(ApiEndpoints.me);
      if (res['data']?['user'] != null) {
        _user = UserModel.fromJson(res['data']['user']);
        await _storage.saveUserData(jsonEncode(_user!.toJson()));

        if (_user!.mustChangePassword) {
          _status = AuthStatus.mustChangePassword;
        } else {
          _status = AuthStatus.authenticated;
        }
      } else {
        await _storage.clearAll();
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      await _storage.clearAll();
      _status = AuthStatus.unauthenticated;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.post(
        ApiEndpoints.login,
        body: {
          'email': email.trim(),
          'password': password,
          'clientType': 'mobile',
        },
        requiresAuth: false,
      );

      final data = res['data'];
      final userJson = data?['user'];
      final accessToken = data?['accessToken'];
      final refreshToken = data?['refreshToken'];

      if (userJson == null || accessToken == null || refreshToken == null) {
        throw ApiException(message: 'Phản hồi đăng nhập không hợp lệ', statusCode: 500);
      }

      final userModel = UserModel.fromJson(userJson);

      if (userModel.role != 'student') {
        throw ApiException(
          message: 'Ứng dụng chỉ dành cho sinh viên. Quản trị viên vui lòng truy cập website admin.',
          statusCode: 403,
        );
      }

      await _storage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      await _storage.saveUserData(jsonEncode(userModel.toJson()));

      _user = userModel;

      if (_user!.mustChangePassword) {
        _status = AuthStatus.mustChangePassword;
      } else {
        _status = AuthStatus.authenticated;
      }

      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSubmitting = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Không thể đăng nhập: ${e.toString()}';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword(String currentPassword, String newPassword) async {
    _errorMessage = null;

    try {
      final res = await _api.post(
        ApiEndpoints.changePassword,
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'clientType': 'mobile',
        },
      );

      final data = res['data'];
      final accessToken = data?['accessToken'];
      final refreshToken = data?['refreshToken'];
      final userJson = data?['user'];

      if (accessToken != null && refreshToken != null) {
        await _storage.saveTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      }

      if (userJson != null) {
        _user = UserModel.fromJson(userJson);
        await _storage.saveUserData(jsonEncode(_user!.toJson()));
      }

      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Lỗi đổi mật khẩu: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiEndpoints.logout).catchError((_) {});
    } finally {
      await _storage.clearAll();
      await AttemptSessionService.instance.clearAllLocalDrafts();
      _user = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
