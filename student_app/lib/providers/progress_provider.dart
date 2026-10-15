import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../models/progress_summary_model.dart';
import '../models/recommendation_model.dart';

class ProgressProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  ProgressSummaryModel? _summary;
  RecommendationModel? _recommendation;
  bool _isLoading = false;
  bool _isDeleting = false;
  String? _errorMessage;

  ProgressSummaryModel? get summary => _summary;
  RecommendationModel? get recommendation => _recommendation;
  bool get isLoading => _isLoading;
  bool get isDeleting => _isDeleting;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
      ]);
    } catch (e) {
      _errorMessage = 'Không thể tải dữ liệu tiến độ: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSummaryInternal() async {
    try {
      final res = await _api.get(ApiEndpoints.progressSummary);
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        _summary = ProgressSummaryModel.fromJson(data);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  Future<void> loadRecommendationInternal() async {
    try {
      final res = await _api.get(ApiEndpoints.nextRecommendation);
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        _recommendation = RecommendationModel.fromJson(data);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  Future<bool> deleteAttempt(String attemptId) async {
    _isDeleting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _api.delete(ApiEndpoints.attemptDetail(attemptId));
      // Reload summary and recommendation dynamically
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
      ]);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Xóa lần luyện tập thất bại: ${e.toString()}';
      return false;
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAllAttempts() async {
    _isDeleting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _api.delete(
        ApiEndpoints.attempts,
        body: {'confirm': true},
      );
      // Reload summary and recommendation dynamically
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
      ]);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Xóa toàn bộ lịch sử thất bại: ${e.toString()}';
      return false;
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
  }
}
