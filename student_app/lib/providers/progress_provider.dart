import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../core/services/attempt_session_service.dart';
import '../models/attempt_model.dart';
import '../models/progress_summary_model.dart';
import '../models/recommendation_model.dart';

class ProgressProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  ProgressSummaryModel? _summary;
  RecommendationModel? _recommendation;
  List<AttemptSessionSnapshot> _openAttempts = [];
  List<Map<String, dynamic>> _abandonedAttempts = [];
  bool _isLoading = false;
  bool _isDeleting = false;
  String? _errorMessage;

  ProgressSummaryModel? get summary => _summary;
  RecommendationModel? get recommendation => _recommendation;
  List<AttemptSessionSnapshot> get openAttempts => _openAttempts;
  List<Map<String, dynamic>> get abandonedAttempts => _abandonedAttempts;
  bool get isLoading => _isLoading;
  bool get isDeleting => _isDeleting;
  String? get errorMessage => _errorMessage;

  AttemptSessionSnapshot? getOpenAttemptForExercise(String exerciseId) {
    if (exerciseId.isEmpty) return null;
    for (final a in _openAttempts) {
      if (a.exerciseId == exerciseId) return a;
    }
    return null;
  }

  /// Số ngày đã học trong tuần hiện tại
  int get activeDaysThisWeek {
    final s = _summary;
    if (s == null) return 0;
    return s.weeklyActivity.where((d) => d.isDone).length;
  }

  /// Tổng XP tích lũy từ lịch sử làm bài thực tế
  int get totalXp {
    final s = _summary;
    if (s == null) return 0;
    final fromAttempts = s.totalAttempts * 25;
    final fromAvg = (s.averagePercent * 0.5).round();
    final fromDays = activeDaysThisWeek * 15;
    return fromAttempts + fromAvg + fromDays;
  }

  int get learnerLevel => (totalXp ~/ 120) + 1;

  String get learnerRankTitle {
    final lv = learnerLevel;
    if (lv >= 8) return 'Kiến trúc sư Ngôn ngữ 🏆';
    if (lv >= 5) return 'Bậc thầy Giao tiếp 🌟';
    if (lv >= 3) return 'Người học Năng động 🚀';
    return 'Tân binh Kiến trúc 🌱';
  }

  bool isExerciseCompleted(String exerciseId) {
    if (exerciseId.isEmpty) return false;
    return _summary?.recent
            .any((r) => r.exerciseId == exerciseId && r.percent > 0) ??
        false;
  }

  int? getExercisePercent(String exerciseId) {
    if (exerciseId.isEmpty) return null;
    final matches =
        _summary?.recent.where((r) => r.exerciseId == exerciseId).toList() ??
            const [];
    if (matches.isEmpty) return null;
    // Lấy điểm cao nhất trong các lần làm bài đó
    int best = matches.first.percent;
    for (final m in matches) {
      if (m.percent > best) best = m.percent;
    }
    return best;
  }

  Future<AttemptModel?> fetchAttemptDetail(String attemptId) async {
    if (attemptId.isEmpty) return null;
    try {
      final res = await _api.get(ApiEndpoints.attemptDetail(attemptId));
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        return AttemptModel.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
        loadOpenAttemptsInternal(),
        loadAbandonedAttemptsInternal(),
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

  Future<void> loadOpenAttemptsInternal() async {
    try {
      _openAttempts = await AttemptSessionService.instance.fetchOpenAttempts();
    } catch (_) {}
  }

  Future<void> loadOpenAttempts() async {
    await loadOpenAttemptsInternal();
    notifyListeners();
  }

  Future<void> loadAbandonedAttemptsInternal() async {
    try {
      final res = await _api.get('${ApiEndpoints.attempts}?status=abandoned&limit=50');
      if (res is Map<String, dynamic> && res['data'] is List) {
        _abandonedAttempts = (res['data'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
      }
    } catch (_) {}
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
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
        loadOpenAttemptsInternal(),
        loadAbandonedAttemptsInternal(),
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
      await Future.wait([
        loadSummaryInternal(),
        loadRecommendationInternal(),
        loadOpenAttemptsInternal(),
        loadAbandonedAttemptsInternal(),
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
