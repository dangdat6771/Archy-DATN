import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api_client.dart';
import '../constants/api_endpoints.dart';

class SavedAnswerEntry {
  final String qid;
  final Map<String, dynamic> answer;
  final int clientRev;

  SavedAnswerEntry({
    required this.qid,
    required this.answer,
    required this.clientRev,
  });

  factory SavedAnswerEntry.fromJson(Map<String, dynamic> json) {
    final rawAns = json['answer'];
    return SavedAnswerEntry(
      qid: json['qid']?.toString() ?? '',
      answer: rawAns is Map<String, dynamic>
          ? Map<String, dynamic>.from(rawAns)
          : <String, dynamic>{'value': rawAns},
      clientRev: (json['clientRev'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'qid': qid,
        'answer': answer,
        'clientRev': clientRev,
      };
}

class SpeakingTakeEntry {
  final String id;
  final String itemId;
  final int takeNo;
  final String targetText;
  final String? audioUrl;
  final String scoringStatus; // pending | scoring | scored | failed
  final String transcript;
  final Map<String, dynamic>? result;

  SpeakingTakeEntry({
    required this.id,
    required this.itemId,
    required this.takeNo,
    required this.targetText,
    this.audioUrl,
    required this.scoringStatus,
    required this.transcript,
    this.result,
  });

  int get scorePercent =>
      (result?['overallScore'] as num?)?.toInt() ??
      (result?['percent'] as num?)?.toInt() ??
      0;

  bool get isScored => scoringStatus == 'scored';

  factory SpeakingTakeEntry.fromJson(Map<String, dynamic> json) {
    return SpeakingTakeEntry(
      id: json['id']?.toString() ?? '',
      itemId: json['itemId']?.toString() ?? '',
      takeNo: (json['takeNo'] as num?)?.toInt() ?? 1,
      targetText: json['targetText']?.toString() ?? '',
      audioUrl: json['audioUrl']?.toString(),
      scoringStatus: json['scoringStatus']?.toString() ?? 'pending',
      transcript: json['transcript']?.toString() ?? '',
      result: json['result'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['result'])
          : null,
    );
  }
}

class AttemptSessionSnapshot {
  final String id;
  final String exerciseId;
  final String topicId;
  final String exerciseTitle;
  final String topicTitle;
  final String skill;
  final String type;
  final String status;
  final bool resumable;
  final bool allAnswered;
  final int currentIndex;
  final int totalItems;
  final int answeredCount;
  final DateTime? expiresAt;
  final DateTime? lastActivityAt;
  final Map<String, dynamic>? contentSnapshot;
  final Map<String, SavedAnswerEntry> answersByQid;
  final List<SpeakingTakeEntry> takes;

  AttemptSessionSnapshot({
    required this.id,
    required this.exerciseId,
    required this.topicId,
    required this.exerciseTitle,
    required this.topicTitle,
    required this.skill,
    required this.type,
    required this.status,
    required this.resumable,
    required this.allAnswered,
    required this.currentIndex,
    required this.totalItems,
    required this.answeredCount,
    this.expiresAt,
    this.lastActivityAt,
    this.contentSnapshot,
    required this.answersByQid,
    required this.takes,
  });

  bool get hasProgress => answersByQid.isNotEmpty || takes.isNotEmpty || answeredCount > 0;

  bool get hasScoredTake => takes.any((t) => t.isScored);

  String get remainingTimeLabel {
    if (expiresAt == null) return '24 giờ';
    final diff = expiresAt!.difference(DateTime.now());
    if (diff.isNegative) return 'Sắp hết hạn';
    if (diff.inHours >= 1) return 'còn ${diff.inHours} giờ';
    final mins = diff.inMinutes.clamp(1, 59);
    return 'còn $mins phút';
  }

  factory AttemptSessionSnapshot.fromJson(
    Map<String, dynamic> raw, {
    bool? resumableOverride,
  }) {
    final att = raw['attempt'] is Map<String, dynamic>
        ? raw['attempt'] as Map<String, dynamic>
        : raw;
    final map = <String, SavedAnswerEntry>{};
    if (att['answers'] is List) {
      for (final item in att['answers']) {
        if (item is Map<String, dynamic>) {
          final entry = SavedAnswerEntry.fromJson(item);
          if (entry.qid.isNotEmpty) map[entry.qid] = entry;
        }
      }
    }
    final takesList = <SpeakingTakeEntry>[];
    if (att['takes'] is List) {
      for (final item in att['takes']) {
        if (item is Map<String, dynamic>) {
          takesList.add(SpeakingTakeEntry.fromJson(item));
        }
      }
    }

    final total = (att['totalItems'] as num?)?.toInt() ?? 0;
    final answered = (att['answeredCount'] as num?)?.toInt() ?? map.length;

    return AttemptSessionSnapshot(
      id: att['id']?.toString() ?? '',
      exerciseId: att['exerciseId']?.toString() ?? '',
      topicId: att['topicId']?.toString() ?? '',
      exerciseTitle: att['exerciseTitle']?.toString() ?? 'Bài luyện tập',
      topicTitle: att['topicTitle']?.toString() ?? '',
      skill: att['skill']?.toString() ?? 'listening',
      type: att['type']?.toString() ?? 'listening_general',
      status: att['status']?.toString() ?? 'in_progress',
      resumable: resumableOverride ?? (raw['resumable'] == true),
      allAnswered:
          att['allAnswered'] == true || (total > 0 && answered >= total),
      currentIndex: (att['currentIndex'] as num?)?.toInt() ?? 0,
      totalItems: total,
      answeredCount: answered,
      expiresAt: att['expiresAt'] != null
          ? DateTime.tryParse(att['expiresAt'].toString())
          : null,
      lastActivityAt: att['lastActivityAt'] != null
          ? DateTime.tryParse(att['lastActivityAt'].toString())
          : null,
      contentSnapshot: att['contentSnapshot'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(att['contentSnapshot'])
          : null,
      answersByQid: map,
      takes: takesList,
    );
  }
}

/// Quản lý phiên làm bài dở:
/// - Lưu từng câu ngay lập tức vào máy (outbox SharedPreferences) + đồng bộ server
/// - Mất mạng vẫn giữ nguyên trong outbox, tự flush khi chuyển nền / quay lại / trước khi nộp
/// - Server là nguồn sự thật (merge theo clientRev)
class AttemptSessionService {
  static final AttemptSessionService instance = AttemptSessionService._();
  AttemptSessionService._();

  static const String _outboxPrefix = 'archy_draft_outbox_v1_';
  final ApiClient _api = ApiClient();

  String _outboxKey(String exerciseId) => '$_outboxPrefix$exerciseId';

  Future<Map<String, dynamic>> _readLocalOutbox(String exerciseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_outboxKey(exerciseId));
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeLocalOutbox(String exerciseId, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_outboxKey(exerciseId), jsonEncode(data));
    } catch (e) {
      debugPrint('[AttemptSession] Local outbox write error: $e');
    }
  }

  Future<void> clearLocalOutbox(String exerciseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_outboxKey(exerciseId));
    } catch (_) {}
  }

  /// Xóa toàn bộ nháp cục bộ trên máy khi đăng xuất (dữ liệu trên server vẫn giữ)
  Future<void> clearAllLocalDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith(_outboxPrefix)).toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  /// Bắt đầu hoặc kiểm tra lượt đang mở cho bài tập
  Future<AttemptSessionSnapshot?> startOrResume({
    required String exerciseId,
    bool forceRestart = false,
  }) async {
    if (exerciseId.isEmpty) return null;
    if (forceRestart) {
      await clearLocalOutbox(exerciseId);
    }

    final local = await _readLocalOutbox(exerciseId);
    final clientAttemptId = local['clientAttemptId']?.toString() ??
        'cli_${exerciseId}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final resp = await _api.post(
        ApiEndpoints.attemptStart,
        body: {
          'exerciseId': exerciseId,
          'clientAttemptId': forceRestart ? null : clientAttemptId,
          'forceRestart': forceRestart,
        },
      );
      if (resp is Map<String, dynamic> && resp['success'] == true && resp['data'] is Map<String, dynamic>) {
        var snap = AttemptSessionSnapshot.fromJson(resp['data'] as Map<String, dynamic>);

        // Nếu còn ops chưa gửi trong outbox của đúng bài này -> đồng bộ lên server ngay
        final pendingOps = (local['ops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
        if (!forceRestart && pendingOps.isNotEmpty && snap.id.isNotEmpty) {
          final syncedSnap = await flush(
            exerciseId: exerciseId,
            attemptId: snap.id,
            currentIndex: (local['currentIndex'] as num?)?.toInt(),
          );
          if (syncedSnap != null) {
            snap = syncedSnap;
          }
        }
        return snap;
      }
    } catch (e) {
      debugPrint('[AttemptSession] startOrResume offline fallback: $e');
      // Offline fallback: khôi phục từ outbox cục bộ nếu có
      final ops = (local['ops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      if (!forceRestart && ops.isNotEmpty) {
        final map = <String, SavedAnswerEntry>{};
        for (final op in ops) {
          final entry = SavedAnswerEntry.fromJson(op);
          if (entry.qid.isNotEmpty) map[entry.qid] = entry;
        }
        return AttemptSessionSnapshot(
          id: local['attemptId']?.toString() ?? '',
          exerciseId: exerciseId,
          topicId: '',
          exerciseTitle: 'Bài luyện tập',
          topicTitle: '',
          skill: 'listening',
          type: 'listening_general',
          status: 'in_progress',
          resumable: true,
          allAnswered: false,
          currentIndex: (local['currentIndex'] as num?)?.toInt() ?? 0,
          totalItems: map.length,
          answeredCount: map.length,
          answersByQid: map,
          takes: const [],
        );
      }
    }
    return null;
  }

  /// Lưu ngay 1 câu trả lời: ghi vào outbox máy trước, rồi gửi PUT lên server
  Future<void> saveAnswer({
    required String exerciseId,
    String? attemptId,
    required String qid,
    required Map<String, dynamic> answer,
    int? currentIndex,
  }) async {
    if (exerciseId.isEmpty || qid.isEmpty) return;
    final rev = DateTime.now().millisecondsSinceEpoch;

    // 1. Lưu ngay vào máy để không mất khi tắt app đột ngột / hết pin / mất mạng
    final local = await _readLocalOutbox(exerciseId);
    final ops = (local['ops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    ops.removeWhere((o) => o['qid']?.toString() == qid);
    ops.add({'qid': qid, 'answer': answer, 'clientRev': rev});

    await _writeLocalOutbox(exerciseId, {
      'attemptId': attemptId ?? local['attemptId'],
      'clientAttemptId': local['clientAttemptId'] ?? 'cli_${exerciseId}_$rev',
      'currentIndex': currentIndex ?? local['currentIndex'] ?? 0,
      'ops': ops,
      'updatedAt': DateTime.now().toIso8601String(),
    });

    // 2. Đồng bộ lên server ngay (nếu có mạng và đã có attemptId)
    final effectiveId = attemptId ?? local['attemptId']?.toString();
    if (effectiveId == null || effectiveId.isEmpty) return;
    try {
      await _api.put(
        ApiEndpoints.attemptAnswer(effectiveId, qid),
        body: {
          'answer': answer,
          'clientRev': rev,
          if (currentIndex != null) 'currentIndex': currentIndex,
        },
      );
      // Xóa op đã đồng bộ thành công khỏi outbox
      final latest = await _readLocalOutbox(exerciseId);
      final latestOps = (latest['ops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
      latestOps.removeWhere(
        (o) => o['qid']?.toString() == qid && ((o['clientRev'] as num?)?.toInt() ?? 0) <= rev,
      );
      if (latestOps.isEmpty) {
        await clearLocalOutbox(exerciseId);
      } else {
        latest['ops'] = latestOps;
        await _writeLocalOutbox(exerciseId, latest);
      }
    } catch (e) {
      debugPrint('[AttemptSession] saveAnswer queued offline ($qid): $e');
    }
  }

  /// Đẩy toàn bộ hàng đợi offline lên server (gọi khi chuyển nền, quay lại, trước khi nộp)
  Future<AttemptSessionSnapshot?> flush({
    required String exerciseId,
    String? attemptId,
    int? currentIndex,
  }) async {
    if (exerciseId.isEmpty) return null;
    final local = await _readLocalOutbox(exerciseId);
    final effectiveId = attemptId ?? local['attemptId']?.toString();
    final ops = (local['ops'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    if (effectiveId == null || effectiveId.isEmpty || ops.isEmpty) return null;

    try {
      final resp = await _api.post(
        ApiEndpoints.attemptSync(effectiveId),
        body: {
          'ops': ops,
          if (currentIndex != null) 'currentIndex': currentIndex,
        },
      );
      if (resp is Map<String, dynamic> && resp['success'] == true) {
        await clearLocalOutbox(exerciseId);
        if (resp['data'] is Map<String, dynamic>) {
          return AttemptSessionSnapshot.fromJson(
            resp['data'] as Map<String, dynamic>,
            resumableOverride: true,
          );
        }
      }
    } catch (e) {
      debugPrint('[AttemptSession] flush deferred (still offline): $e');
    }
    return null;
  }

  /// Tải lên 1 bản thu nói -> lưu ngay thành take -> server chấm nền bất đồng bộ
  Future<SpeakingTakeEntry?> uploadSpeakingTake({
    required String exerciseId,
    required String attemptId,
    required String itemId,
    required String targetText,
    String? audioBase64,
    String mimeType = 'audio/wav',
    double durationSec = 0,
    String transcript = '',
    int? currentIndex,
  }) async {
    if (attemptId.isEmpty) return null;
    try {
      final resp = await _api.post(
        ApiEndpoints.attemptSpeakingTakes(attemptId),
        body: {
          'itemId': itemId,
          'targetText': targetText,
          if (audioBase64 != null) 'audioBase64': audioBase64,
          'mimeType': mimeType,
          'durationSec': durationSec,
          'transcript': transcript,
          if (currentIndex != null) 'currentIndex': currentIndex,
        },
      );
      if (resp is Map<String, dynamic> && resp['success'] == true && resp['data'] is Map<String, dynamic>) {
        return SpeakingTakeEntry.fromJson(resp['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[AttemptSession] uploadSpeakingTake error: $e');
    }
    return null;
  }

  /// Chuyển lượt đang mở sang bỏ dở (khi chọn Làm lại từ đầu)
  Future<void> abandon({required String exerciseId, String? attemptId}) async {
    await clearLocalOutbox(exerciseId);
    if (attemptId == null || attemptId.isEmpty) return;
    try {
      await _api.post(
        ApiEndpoints.attemptAbandon(attemptId),
        body: {'reason': 'restart'},
      );
    } catch (e) {
      debugPrint('[AttemptSession] abandon error: $e');
    }
  }

  /// Nộp bài từ lượt đang mở (flush outbox trước rồi mới submit)
  Future<Map<String, dynamic>?> submit({
    required String exerciseId,
    required String attemptId,
  }) async {
    if (attemptId.isEmpty) return null;
    await flush(exerciseId: exerciseId, attemptId: attemptId);
    final resp = await _api.post(ApiEndpoints.attemptSubmit(attemptId));
    if (resp is Map<String, dynamic> && resp['success'] == true) {
      await clearLocalOutbox(exerciseId);
      return resp['data'] is Map<String, dynamic>
          ? resp['data'] as Map<String, dynamic>
          : resp;
    }
    return null;
  }

  /// Lấy danh sách tất cả lượt đang làm dở (dùng cho thông báo Trang chủ, huy hiệu bài tập, Lịch sử)
  Future<List<AttemptSessionSnapshot>> fetchOpenAttempts() async {
    try {
      final resp = await _api.get(ApiEndpoints.attemptOpen);
      if (resp is Map<String, dynamic> && resp['success'] == true && resp['data'] is List) {
        return (resp['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => AttemptSessionSnapshot.fromJson(e, resumableOverride: true))
            .where((s) => s.hasProgress)
            .toList();
      }
    } catch (e) {
      debugPrint('[AttemptSession] fetchOpenAttempts error: $e');
    }
    return [];
  }
}
