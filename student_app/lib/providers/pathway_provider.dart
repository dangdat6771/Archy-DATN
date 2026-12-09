import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../models/pathway_models.dart';

class PathwayProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  PathwayTopicData? _topicPathway;
  List<PathwayTopicData>? _allTopicPathways;
  PathwayLessonDetailData? _lessonDetail;
  List<ReviewLessonItem> _reviewList = [];
  bool _isLoading = false;
  String? _errorMessage;

  PathwayTopicData? get topicPathway => _topicPathway;
  List<PathwayTopicData> get allTopicPathways => _allTopicPathways ?? const [];
  PathwayLessonDetailData? get lessonDetail => _lessonDetail;
  List<ReviewLessonItem> get reviewList => _reviewList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAllTopicPathways(List<String> topicIds) async {
    if (topicIds.isEmpty) {
      _allTopicPathways = [];
      notifyListeners();
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait(
        topicIds.map((id) async {
          try {
            final res = await _api.get(ApiEndpoints.pathwayTopic(id));
            final data = res['data'];
            if (data is Map<String, dynamic>) {
              return PathwayTopicData.fromJson(data);
            }
          } catch (_) {}
          return null;
        }),
      );
      final valid = results.whereType<PathwayTopicData>().toList();
      _allTopicPathways = valid;
      if (valid.isNotEmpty) {
        _topicPathway = valid.first;
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTopicPathway(String topicId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _api.get(ApiEndpoints.pathwayTopic(topicId));
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        _topicPathway = PathwayTopicData.fromJson(data);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadLessonDetail(String lessonId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _api.get(ApiEndpoints.pathwayLesson(lessonId));
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        _lessonDetail = PathwayLessonDetailData.fromJson(data);
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> submitStageListening(
    String stageId,
    Map<String, int> answers,
  ) async {
    final res = await _api.post(
      ApiEndpoints.pathwayStageListening(stageId),
      body: {'answers': answers},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> submitStageSpeaking(
    String stageId,
    List<Map<String, String>> items,
  ) async {
    final res = await _api.post(
      ApiEndpoints.pathwayStageSpeaking(stageId),
      body: {'items': items},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> syncStageExercise(
    String stageId, {
    required String skill,
    int? percent,
    String? tier,
  }) async {
    final res = await _api.post(
      ApiEndpoints.pathwayStageSync(stageId),
      body: {
        'skill': skill,
        'percent': ?percent,
        'tier': ?tier,
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<ChallengeExamData> fetchChallengeExam(String lessonId) async {
    final res = await _api.get(ApiEndpoints.pathwayChallenge(lessonId));
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return ChallengeExamData.fromJson(data);
  }

  Future<Map<String, dynamic>> submitChallengeExam(
    String lessonId, {
    String? attemptId,
    required Map<String, dynamic> listeningAnswers,
    required List<Map<String, dynamic>> speakingItems,
  }) async {
    final res = await _api.post(
      ApiEndpoints.pathwayChallengeSubmit(lessonId),
      body: {
        if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
        'listeningAnswers': listeningAnswers,
        'speakingItems': speakingItems,
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<RemediationData> fetchStageRemediation(String stageId) async {
    final res = await _api.get(ApiEndpoints.pathwayRemediation(stageId));
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return RemediationData.fromJson(data);
  }

  Future<Map<String, dynamic>> submitStageRemediation(
    String stageId, {
    required Map<String, int> listeningAnswers,
    required List<Map<String, String>> speakingItems,
  }) async {
    final res = await _api.post(
      ApiEndpoints.pathwayRemediationSubmit(stageId),
      body: {
        'listeningAnswers': listeningAnswers,
        'speakingItems': speakingItems,
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<void> loadReviewList() async {
    try {
      final res = await _api.get(ApiEndpoints.pathwayReviewList);
      final raw = res['data'] as List<dynamic>? ?? const [];
      _reviewList = raw
          .map((e) => ReviewLessonItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      notifyListeners();
    } catch (_) {}
  }
}
