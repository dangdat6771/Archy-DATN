import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../models/topic_model.dart';

class TopicProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  List<TopicModel> _topics = [];
  TopicModel? _selectedTopic;
  bool _isLoading = false;
  String? _errorMessage;

  List<TopicModel> get topics => _topics;
  TopicModel? get selectedTopic => _selectedTopic;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadTopics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.get(ApiEndpoints.topics);
      final data = res['data'];
      final rawItems = data is Map<String, dynamic>
          ? (data['topics'] ?? data['items'])
          : (data is List ? data : null);

      if (rawItems is List) {
        _topics = rawItems
            .whereType<Map<String, dynamic>>()
            .map((item) => TopicModel.fromJson(item))
            .toList();
        if (_selectedTopic != null) {
          final updated = _topics.where((t) => t.id == _selectedTopic!.id).firstOrNull;
          if (updated != null) {
            _selectedTopic = updated;
          }
        }
        debugPrint('[TopicProvider] Successfully loaded ${_topics.length} topics from backend: ${_topics.map((t) => t.title).toList()}');
      } else {
        _topics = [];
        debugPrint('[TopicProvider] Backend returned empty or non-list topics');
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
      debugPrint('[TopicProvider] ApiException loading topics: ${e.message} (status: ${e.statusCode})');
    } catch (e) {
      _errorMessage = 'Không thể tải danh sách chủ đề: ${e.toString()}';
      debugPrint('[TopicProvider] Unexpected error loading topics: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTopicDetail(String topicId, {bool silent = false}) async {
    if (_selectedTopic?.id != topicId) {
      _selectedTopic = null;
    }
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final res = await _api.get(ApiEndpoints.topicDetail(topicId));
      final topicData = res['data']?['topic'];
      if (topicData is Map<String, dynamic>) {
        _selectedTopic = TopicModel.fromJson(topicData);
      }
    } on ApiException catch (e) {
      if (!silent) _errorMessage = e.message;
    } catch (e) {
      if (!silent) _errorMessage = 'Không thể tải chi tiết chủ đề: ${e.toString()}';
    } finally {
      if (!silent) _isLoading = false;
      notifyListeners();
    }
  }

  void clearSelectedTopic() {
    _selectedTopic = null;
    notifyListeners();
  }
}
