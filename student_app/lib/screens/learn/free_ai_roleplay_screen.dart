import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/ai_student_service.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/services/voice_recorder_service.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import '../../widgets/candy_exercise_helpers.dart';

class RoleplayMission {
  final String id;
  final String labelVi;
  final String descEn;

  const RoleplayMission({
    required this.id,
    required this.labelVi,
    required this.descEn,
  });

  Map<String, String> toPromptMap() => {
        'id': id,
        'description': '$labelVi ($descEn)',
      };
}

class FreeAiChatMessage {
  final String role; // 'assistant' | 'user'
  final String textEn;
  final String textVi;
  final int? score;
  final AiRoleplayRubric? rubric;
  final bool offTopic;
  final String? feedbackVi;
  final String? grammarFix;
  final String? naturalAlternative;
  final bool showTranslation;
  final bool revealText;

  const FreeAiChatMessage({
    required this.role,
    required this.textEn,
    this.textVi = '',
    this.score,
    this.rubric,
    this.offTopic = false,
    this.feedbackVi,
    this.grammarFix,
    this.naturalAlternative,
    this.showTranslation = false,
    this.revealText = false,
  });

  FreeAiChatMessage copyWith({bool? showTranslation, bool? revealText}) =>
      FreeAiChatMessage(
        role: role,
        textEn: textEn,
        textVi: textVi,
        score: score,
        rubric: rubric,
        offTopic: offTopic,
        feedbackVi: feedbackVi,
        grammarFix: grammarFix,
        naturalAlternative: naturalAlternative,
        showTranslation: showTranslation ?? this.showTranslation,
        revealText: revealText ?? this.revealText,
      );

  Map<String, dynamic> toJson() => {
        'role': role,
        'textEn': textEn,
        'textVi': textVi,
        if (score != null) 'score': score,
        if (rubric != null) 'rubric': rubric!.toJson(),
        'offTopic': offTopic,
        if (feedbackVi != null) 'feedbackVi': feedbackVi,
        if (grammarFix != null) 'grammarFix': grammarFix,
        if (naturalAlternative != null)
          'naturalAlternative': naturalAlternative,
      };

  factory FreeAiChatMessage.fromJson(Map<String, dynamic> json) {
    final sc = (json['score'] as num?)?.toInt();
    return FreeAiChatMessage(
      role: json['role']?.toString() ?? 'assistant',
      textEn: json['textEn']?.toString() ?? '',
      textVi: json['textVi']?.toString() ?? '',
      score: sc,
      rubric: json['rubric'] is Map<String, dynamic>
          ? AiRoleplayRubric.fromJson(
              json['rubric'] as Map<String, dynamic>,
              sc ?? 75,
            )
          : null,
      offTopic: json['offTopic'] == true,
      feedbackVi: json['feedbackVi']?.toString(),
      grammarFix: json['grammarFix']?.toString(),
      naturalAlternative: json['naturalAlternative']?.toString(),
    );
  }
}

class SavedAiRoleplayDraft {
  final String sessionId;
  final int turnsUsed;
  final int maxTurns;
  final List<int> scores;
  final List<String> completedMissionIds;
  final List<String> usedKeywords;
  final List<FreeAiChatMessage> messages;

  const SavedAiRoleplayDraft({
    required this.sessionId,
    required this.turnsUsed,
    required this.maxTurns,
    required this.scores,
    this.completedMissionIds = const [],
    this.usedKeywords = const [],
    required this.messages,
  });

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'turnsUsed': turnsUsed,
        'maxTurns': maxTurns,
        'scores': scores,
        'completedMissionIds': completedMissionIds,
        'usedKeywords': usedKeywords,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory SavedAiRoleplayDraft.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] is List ? json['messages'] as List : const [];
    final rawScores = json['scores'] is List ? json['scores'] as List : const [];
    return SavedAiRoleplayDraft(
      sessionId: json['sessionId']?.toString() ?? '',
      turnsUsed: (json['turnsUsed'] as num?)?.toInt() ?? 0,
      maxTurns: (json['maxTurns'] as num?)?.toInt() ?? 5,
      scores: rawScores.map((e) => (e as num).toInt()).toList(),
      completedMissionIds: (json['completedMissionIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      usedKeywords: (json['usedKeywords'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      messages: rawMsgs
          .whereType<Map<String, dynamic>>()
          .map(FreeAiChatMessage.fromJson)
          .toList(),
    );
  }

  static String storageKey(String exerciseId) {
    final now = DateTime.now();
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return 'archy_ai_rp_${exerciseId.isNotEmpty ? exerciseId : 'demo'}_$day';
  }

  static Future<SavedAiRoleplayDraft?> loadToday(String exerciseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey(exerciseId));
      if (raw == null || raw.isEmpty) return null;
      final parsed = SavedAiRoleplayDraft.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (parsed.sessionId.isEmpty ||
          parsed.turnsUsed <= 0 ||
          parsed.turnsUsed >= parsed.maxTurns) {
        return null;
      }
      return parsed;
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveToday(
    String exerciseId,
    SavedAiRoleplayDraft draft,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey(exerciseId), jsonEncode(draft.toJson()));
    } catch (_) {}
  }

  static Future<void> clearToday(String exerciseId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(storageKey(exerciseId));
    } catch (_) {}
  }
}

/// Màn hình Hội thoại tự do với AI chuẩn ESP (Mission-Based + TTS + Rubric 3 tiêu chí + Debrief)
class FreeAiRoleplayScreen extends StatefulWidget {
  final ExerciseModel? exercise;
  final String topicTitle;
  final String scenario;
  final String personaName;
  final String openingPromptEn;
  final String openingPromptVi;
  final SavedAiRoleplayDraft? resumeDraft;
  final VoidCallback? onSwitchToScripted;

  const FreeAiRoleplayScreen({
    super.key,
    this.exercise,
    required this.topicTitle,
    required this.scenario,
    required this.personaName,
    required this.openingPromptEn,
    required this.openingPromptVi,
    this.resumeDraft,
    this.onSwitchToScripted,
  });

  @override
  State<FreeAiRoleplayScreen> createState() => _FreeAiRoleplayScreenState();
}

class _FreeAiRoleplayScreenState extends State<FreeAiRoleplayScreen> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6B4CE0);
  static const Color kGrapeSoft = Color(0xFFEEE8FF);
  static const Color kMint = Color(0xFF2CC8A8);
  static const Color kMintDark = Color(0xFF17947B);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final ApiClient _api = ApiClient();
  final VoiceRecorderService _voiceRecorder = VoiceRecorderService();
  final ScrollController _scrollCtrl = ScrollController();
  final FlutterTts _tts = FlutterTts();

  late String _sessionId;
  String? _openAttemptId;
  int _turnsUsed = 0;
  int _maxTurns = 5;
  bool _isCompleted = false;

  bool _isRecording = false;
  bool _isProcessing = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  bool _hideAiTextMode = false; // Chế độ luyện nghe thuần (ẩn chữ AI)
  bool _missionExpanded = true;
  bool _isSpeakingTts = false;

  String? _warningBanner;
  bool _warningAllowsSwitch = false;

  int _hintUsedForTurn = -1;
  bool _loadingHint = false;
  AiRoleplayHintResult? _currentHint;

  AiQuotaBucket? _quota;
  final List<int> _scores = [];
  final List<FreeAiChatMessage> _messages = [];
  final Set<String> _completedMissions = {};
  final Set<String> _usedKeywords = {};

  late final List<RoleplayMission> _missions;
  late final List<String> _targetKeywords;

  String get _exId => widget.exercise?.id ?? '';

  @override
  void initState() {
    super.initState();
    _initMissionsAndKeywords();
    _initTts();

    if (widget.resumeDraft != null) {
      _sessionId = widget.resumeDraft!.sessionId;
      _turnsUsed = widget.resumeDraft!.turnsUsed;
      _maxTurns = widget.resumeDraft!.maxTurns;
      _scores.addAll(widget.resumeDraft!.scores);
      _completedMissions.addAll(widget.resumeDraft!.completedMissionIds);
      _usedKeywords.addAll(widget.resumeDraft!.usedKeywords);
      _messages.addAll(widget.resumeDraft!.messages);
      _missionExpanded = false;
    } else {
      _sessionId = 'rp_ai_${DateTime.now().millisecondsSinceEpoch}';
      final greetingEn = widget.openingPromptEn.trim().isNotEmpty
          ? widget.openingPromptEn.trim()
          : 'Hi! Let\'s talk about ${widget.topicTitle.isNotEmpty ? widget.topicTitle : 'architecture'}. What do you think about it?';
      final greetingVi = widget.openingPromptVi.trim().isNotEmpty
          ? widget.openingPromptVi.trim()
          : 'Chào bạn! Hãy cùng trò chuyện bằng tiếng Anh về chủ đề hôm nay nhé.';
      _messages.add(
        FreeAiChatMessage(
          role: 'assistant',
          textEn: greetingEn,
          textVi: greetingVi,
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _speakText(greetingEn, slow: false);
      });
    }
    _loadQuota();
  }

  void _initMissionsAndKeywords() {
    // 1. Trích xuất từ khóa mục tiêu từ bài tập Khoa Ngoại ngữ đã soạn
    final kwSet = <String>{};
    final exSpeaking = widget.exercise?.speaking;
    if (exSpeaking != null) {
      for (final kw in exSpeaking.keywords) {
        final clean = kw.trim();
        if (clean.isNotEmpty) kwSet.add(clean);
      }
      for (final t in exSpeaking.roleplayTurns) {
        for (final kw in t.keywords) {
          final clean = kw.trim();
          if (clean.isNotEmpty) kwSet.add(clean);
        }
      }
    }
    if (kwSet.isEmpty) {
      kwSet.addAll(['design', 'architecture', 'space', 'material', 'modern']);
    }
    _targetKeywords = kwSet.take(5).toList();

    // 2. Xây dựng 3 nhiệm vụ giao tiếp chuẩn ESP gắn với bài học
    final topic = widget.topicTitle.isNotEmpty
        ? widget.topicTitle
        : 'chủ đề kiến trúc';
    _missions = [
      RoleplayMission(
        id: 'm1',
        labelVi: 'Chào hỏi & mở đầu đúng bối cảnh $topic',
        descEn: 'Greet politely and respond to the opening question in context',
      ),
      RoleplayMission(
        id: 'm2',
        labelVi:
            'Vận dụng ít nhất 1–2 từ khóa mục tiêu (${_targetKeywords.take(2).join(', ')})',
        descEn:
            'Describe details or opinions using target architecture vocabulary',
      ),
      const RoleplayMission(
        id: 'm3',
        labelVi: 'Phản hồi tự nhiên câu hỏi nối tiếp & kết thúc lịch sự',
        descEn: 'Answer follow-up question clearly and wrap up politely',
      ),
    ];
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeakingTts = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _isSpeakingTts = false);
      });
    } catch (_) {}
  }

  Future<void> _speakText(String text, {bool slow = false}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.36 : 0.48);
      if (mounted) setState(() => _isSpeakingTts = true);
      await _tts.speak(clean);
    } catch (_) {
      if (mounted) setState(() => _isSpeakingTts = false);
    }
  }

  Future<void> _loadQuota() async {
    final q = await AiStudentService.instance.getQuota();
    if (!mounted || q == null) return;
    setState(() => _quota = q.roleplaySessions);
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _voiceRecorder.cancelRecording();
    _tts.stop();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 180,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _handleBack() async {
    await _tts.stop();
    if (_isRecording) {
      await _voiceRecorder.cancelRecording();
      _recordTimer?.cancel();
      setState(() => _isRecording = false);
    }
    if (_isCompleted || _turnsUsed == 0) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    await SavedAiRoleplayDraft.saveToday(
      _exId,
      SavedAiRoleplayDraft(
        sessionId: _sessionId,
        turnsUsed: _turnsUsed,
        maxTurns: _maxTurns,
        scores: List.from(_scores),
        completedMissionIds: _completedMissions.toList(),
        usedKeywords: _usedKeywords.toList(),
        messages: List.from(_messages),
      ),
    );
    if (!mounted) return;
    final action = await showCandyPauseExitSheet(
      context,
      answeredCount: _turnsUsed,
      totalItems: _maxTurns,
    );
    if (action == CandyExitAction.exit && mounted) {
      if (_exId.isNotEmpty && _openAttemptId != null) {
        await AttemptSessionService.instance.flush(
          exerciseId: _exId,
          attemptId: _openAttemptId,
          currentIndex: _turnsUsed,
        );
      }
      if (mounted) {
        context.read<ProgressProvider>().loadDashboard();
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _toggleMic() async {
    if (_isProcessing || _isCompleted) return;
    if (_isRecording) {
      await _stopAndSendToAi();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    await _tts.stop();
    setState(() {
      _isSpeakingTts = false;
      _warningBanner = null;
      _warningAllowsSwitch = false;
    });
    final filePath = await _voiceRecorder.startRecording();
    if (filePath == null) {
      if (!mounted) return;
      setState(() {
        _warningBanner =
            'Chưa cấp quyền Micro. Hãy bật quyền Micro để trò chuyện với AI nhé!';
      });
      return;
    }
    _recordSeconds = 0;
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordSeconds++);
      if (_recordSeconds >= 25) {
        _stopAndSendToAi();
      }
    });
    setState(() => _isRecording = true);
  }

  Future<void> _stopAndSendToAi() async {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      _isProcessing = true;
      _warningBanner = null;
    });

    final rec = await _voiceRecorder.stopRecording();
    final b64 = rec.audioBase64;

    if (b64 == null || b64.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _warningBanner =
            'Không thu được dữ liệu âm thanh. Hãy bấm micro và nói rõ bằng tiếng Anh nhé (không bị trừ lượt)!';
      });
      return;
    }

    final historyPayload = _messages
        .map((m) => {'role': m.role, 'text': m.textEn})
        .toList();

    final res = await AiStudentService.instance.roleplayTurn(
      exerciseId: _exId.isNotEmpty ? _exId : null,
      sessionId: _sessionId,
      turnIndex: _turnsUsed,
      audioBase64: b64,
      mimeType: rec.mimeType,
      hasVoice: rec.hasVoice,
      history: historyPayload,
      missions: _missions.map((m) => m.toPromptMap()).toList(),
      targetKeywords: _targetKeywords,
      topicTitle: widget.topicTitle,
      scenario: widget.scenario,
      personaName: widget.personaName,
    );

    if (!mounted) return;

    if (res == null) {
      setState(() {
        _isProcessing = false;
        _warningBanner =
            'Mất kết nối máy chủ AI. Lượt này KHÔNG bị trừ — bạn có thể bấm micro thử lại hoặc chuyển sang Nói theo kịch bản!';
        _warningAllowsSwitch = true;
      });
      return;
    }

    if (res.quota != null) {
      _quota = res.quota;
    }

    if (res.rejected) {
      final heard = res.studentTranscript.isNotEmpty
          ? ' (Micro nghe được: "${res.studentTranscript}")'
          : '';
      setState(() {
        _isProcessing = false;
        _warningBanner = '${res.fallbackNotice ?? res.feedbackVi}$heard';
        _warningAllowsSwitch =
            res.rejectionReason == 'daily_quota_exceeded' ||
                res.rejectionReason == 'ai_rate_limit' ||
                res.rejectionReason == 'ai_error' ||
                res.rejectionReason == 'ai_not_configured';
      });
      return;
    }

    final userMsg = FreeAiChatMessage(
      role: 'user',
      textEn: res.studentTranscript,
      score: res.score,
      rubric: res.rubric,
      offTopic: res.offTopic,
      feedbackVi: res.feedbackVi,
      grammarFix: res.grammarFix,
      naturalAlternative: res.naturalAlternative,
    );

    setState(() {
      _messages.add(userMsg);
      _scores.add(res.score);
      _completedMissions.addAll(res.completedMissionIds);
      _usedKeywords.addAll(res.usedKeywords);
      _turnsUsed = res.turnsUsed > 0 ? res.turnsUsed : (_turnsUsed + 1);
      _maxTurns = res.maxTurns > 0 ? res.maxTurns : 5;
      _currentHint = null;
      _missionExpanded = false; // Tự thu gọn thanh nhiệm vụ sau lượt 1 để chat rộng rãi
      if (res.aiReplyEn.isNotEmpty) {
        _messages.add(
          FreeAiChatMessage(
            role: 'assistant',
            textEn: res.aiReplyEn,
            textVi: res.aiReplyVi,
          ),
        );
      }
      _isProcessing = false;
      _isCompleted = res.isConversationDone || _turnsUsed >= _maxTurns;
    });
    _scrollToBottom();

    // Tự động đọc giọng tiếng Anh câu phản hồi của AI
    if (res.aiReplyEn.isNotEmpty) {
      _speakText(res.aiReplyEn, slow: false);
    }

    if (_isCompleted) {
      await SavedAiRoleplayDraft.clearToday(_exId);
      if (_exId.isNotEmpty) {
        await AttemptSessionService.instance.abandon(
          exerciseId: _exId,
          attemptId: _openAttemptId,
        );
        await AttemptSessionService.instance.clearLocalOutbox(_exId);
      }
      await _recordCompletedAiAttempt();
    } else {
      await SavedAiRoleplayDraft.saveToday(
        _exId,
        SavedAiRoleplayDraft(
          sessionId: _sessionId,
          turnsUsed: _turnsUsed,
          maxTurns: _maxTurns,
          scores: List.from(_scores),
          completedMissionIds: _completedMissions.toList(),
          usedKeywords: _usedKeywords.toList(),
          messages: List.from(_messages),
        ),
      );
      if (_exId.isNotEmpty) {
        if (_openAttemptId == null) {
          final started = await AttemptSessionService.instance
              .startOrResume(exerciseId: _exId);
          if (started != null && started.id.isNotEmpty) {
            _openAttemptId = started.id;
          }
        }
        await AttemptSessionService.instance.saveAnswer(
          exerciseId: _exId,
          attemptId: _openAttemptId,
          qid: 'ai_turn_$_turnsUsed',
          answer: {
            'mode': 'free_ai',
            'sessionId': _sessionId,
            'turnsUsed': _turnsUsed,
            'score': res.score,
          },
          currentIndex: _turnsUsed,
        );
      }
    }
  }

  Future<void> _recordCompletedAiAttempt() async {
    if (_exId.isEmpty) return;
    try {
      final combinedTranscript = _messages
          .where((m) => m.role == 'user')
          .map((m) => m.textEn)
          .join(' ');
      await _api.post(
        ApiEndpoints.speakingAttempt,
        body: {
          'submissionId': 'sub_ai_rp_${DateTime.now().millisecondsSinceEpoch}',
          'exerciseId': _exId,
          'transcript': combinedTranscript,
          'targetText': combinedTranscript,
          'durationSec': _turnsUsed * 8,
        },
      );
      if (mounted) {
        context.read<ProgressProvider>().loadDashboard();
      }
    } catch (_) {}
  }

  Future<void> _requestHint() async {
    if (_loadingHint || _isProcessing || _isRecording || _isCompleted) return;
    if (_hintUsedForTurn == _turnsUsed) return;

    final lastAi = _messages.lastWhere(
      (m) => m.role == 'assistant',
      orElse: () => const FreeAiChatMessage(role: 'assistant', textEn: ''),
    );

    setState(() => _loadingHint = true);
    final hint = await AiStudentService.instance.roleplayHint(
      topicTitle: widget.topicTitle,
      aiLastMessage: lastAi.textEn,
    );
    if (!mounted) return;
    setState(() {
      _loadingHint = false;
      if (hint != null) {
        _currentHint = hint;
        _hintUsedForTurn = _turnsUsed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userMessages = _messages.where((m) => m.role == 'user').toList();
    final avgScore = _scores.isEmpty
        ? 0
        : (_scores.reduce((a, b) => a + b) / _scores.length).round();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: Column(
            children: [
              // 1. Top bar + Hide AI Text toggle
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _handleBack,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFECE6F8),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          color: kInk,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🤖 ${widget.personaName} · AI Roleplay',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                          Text(
                            'Lượt $_turnsUsed/$_maxTurns · ${_quota != null ? 'Còn ${_quota!.remaining}/${_quota!.limit} phiên' : '2 phiên/ngày'}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: kMute,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Nút luyện nghe thuần (ẩn chữ AI)
                    GestureDetector(
                      onTap: () =>
                          setState(() => _hideAiTextMode = !_hideAiTextMode),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _hideAiTextMode ? kGrape : kGrapeSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          _hideAiTextMode ? '🙈 Đang ẩn chữ' : '🎧 Ẩn chữ AI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: _hideAiTextMode ? Colors.white : kGrapeDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Mission & Target Keywords Tracker (Collapsible Candy Panel)
              _buildMissionTracker(),

              // 3. Chat list + AI Debrief Report at bottom when completed
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  itemCount: _messages.length + (_isCompleted ? 1 : 0),
                  itemBuilder: (context, idx) {
                    if (_isCompleted && idx == _messages.length) {
                      return _buildDebriefReportCard(avgScore, userMessages);
                    }
                    final msg = _messages[idx];
                    return msg.role == 'assistant'
                        ? _buildAiBubble(idx, msg)
                        : _buildUserBubble(msg);
                  },
                ),
              ),

              // Warning banner (Vietnamese / silence / error)
              if (_warningBanner != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4ED),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFFB088),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠️ $_warningBanner',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF9A3412),
                          height: 1.35,
                        ),
                      ),
                      if (_warningAllowsSwitch &&
                          widget.onSwitchToScripted != null) ...[
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onSwitchToScripted?.call();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: kGrape,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              '🎭 Chuyển sang Nói theo kịch bản',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Hint card (max 1 per turn)
              if (_currentHint != null && !_isCompleted)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: kGrape.withValues(alpha: 0.35),
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '💡 Gợi ý câu trả lời tiếng Anh (bấm 🔊 để nghe):',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: kGrapeDark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      _buildHintLine(_currentHint!.simpleEn),
                      if (_currentHint!.naturalEn.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _buildHintLine(_currentHint!.naturalEn),
                      ],
                    ],
                  ),
                ),

              // Bottom mic + hint bar
              if (!_isCompleted)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x142E2950),
                        blurRadius: 16,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _hintUsedForTurn == _turnsUsed
                            ? null
                            : _requestHint,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: _hintUsedForTurn == _turnsUsed
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFFFF6DC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _hintUsedForTurn == _turnsUsed
                                  ? const Color(0xFFE2E8F0)
                                  : const Color(0xFFFFC84A),
                            ),
                          ),
                          child: Text(
                            _loadingHint
                                ? '⏳...'
                                : _hintUsedForTurn == _turnsUsed
                                    ? '💡 Đã gợi ý'
                                    : '💡 Gợi ý',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: _hintUsedForTurn == _turnsUsed
                                  ? kMute
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: _toggleMic,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 48,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _isRecording
                                    ? const [
                                        Color(0xFFFF6B8A),
                                        Color(0xFFE11D48)
                                      ]
                                    : _isProcessing
                                        ? const [
                                            Color(0xFFA78BFA),
                                            Color(0xFF8B5CF6)
                                          ]
                                        : const [kGrape, kGrapeDark],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isRecording
                                          ? const Color(0xFFE11D48)
                                          : kGrapeDark)
                                      .withValues(alpha: 0.35),
                                  offset: const Offset(0, 4),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _isRecording
                                        ? Icons.stop_rounded
                                        : _isProcessing
                                            ? Icons.auto_awesome_rounded
                                            : Icons.mic_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isRecording
                                        ? 'Dừng & Gửi AI (${_recordSeconds}s)'
                                        : _isProcessing
                                            ? 'AI đang chấm Rubric & trả lời...'
                                            : 'Bấm để nói tiếng Anh',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHintLine(String text) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '• $text',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: kInk,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _speakText(text, slow: false),
          child: const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Text('🔊', style: TextStyle(fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildMissionTracker() {
    final doneCount = _missions
        .where((m) => _completedMissions.contains(m.id))
        .length;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7DEFF), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFF0EAFC), offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _missionExpanded = !_missionExpanded),
            child: Row(
              children: [
                Text(
                  '🎯 Nhiệm vụ: $doneCount/${_missions.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: kGrapeDark,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '🔑 Từ khóa: ${_usedKeywords.length}/${_targetKeywords.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: kMintDark,
                  ),
                ),
                const Spacer(),
                Icon(
                  _missionExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: kMute,
                ),
              ],
            ),
          ),
          if (_missionExpanded) ...[
            const SizedBox(height: 8),
            ..._missions.map((m) {
              final done = _completedMissions.contains(m.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      done ? '✅ ' : '⬜ ',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Expanded(
                      child: Text(
                        m.labelVi,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: done ? FontWeight.w800 : FontWeight.w600,
                          color: done ? kMintDark : kInk,
                          decoration:
                              done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: _targetKeywords.map((kw) {
                final used = _usedKeywords.any(
                  (u) => u.toLowerCase() == kw.toLowerCase(),
                );
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: used
                        ? const Color(0xFFDFFAF1)
                        : const Color(0xFFF4F0FF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: used
                          ? kMint.withValues(alpha: 0.6)
                          : const Color(0xFFE0D5FF),
                    ),
                  ),
                  child: Text(
                    used ? '✓ $kw' : kw,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: used ? kMintDark : kGrapeDark,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiBubble(int idx, FreeAiChatMessage msg) {
    final hideText = _hideAiTextMode && !msg.revealText;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: kGrapeSoft,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Center(
              child: Text('🤖', style: TextStyle(fontSize: 16)),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                  bottomLeft: Radius.circular(6),
                ),
                border: Border.all(color: const Color(0xFFECE5FA), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFEFEAF8), offset: Offset(0, 3)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hideText)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _messages[idx] = msg.copyWith(revealText: true);
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F2FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '🎧 Đang ẩn chữ để luyện nghe · Chạm để hiện lời thoại',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      msg.textEn,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: kInk,
                        height: 1.4,
                      ),
                    ),
                  if (msg.showTranslation && msg.textVi.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      msg.textVi,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: kMute,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _buildMiniActionChip(
                        label: _isSpeakingTts ? '🔊 Đang đọc' : '🔊 Nghe',
                        onTap: () => _speakText(msg.textEn, slow: false),
                      ),
                      _buildMiniActionChip(
                        label: '🐢 0.75x',
                        onTap: () => _speakText(msg.textEn, slow: true),
                      ),
                      if (msg.textVi.isNotEmpty)
                        _buildMiniActionChip(
                          label: msg.showTranslation ? '🙈 Ẩn dịch' : '👀 Dịch',
                          onTap: () {
                            setState(() {
                              _messages[idx] = msg.copyWith(
                                  showTranslation: !msg.showTranslation);
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniActionChip({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: kGrapeSoft,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: kGrapeDark,
          ),
        ),
      ),
    );
  }

  Widget _buildUserBubble(FreeAiChatMessage msg) {
    final score = msg.score ?? 0;
    final good = !msg.offTopic && score >= 60;
    final r = msg.rubric;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 26),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: good
                ? const [Color(0xFF42D7B9), Color(0xFF24B89B)]
                : const [Color(0xFFFF9B6A), Color(0xFFEF6B4A)],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(6),
          ),
          boxShadow: [
            BoxShadow(
              color: good ? kMintDark : const Color(0xFFC84B2F),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.offTopic)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  '⚠️ Lạc đề — hãy bám sát nhiệm vụ bài học!',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            Text(
              msg.textEn,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.38,
              ),
            ),

            // 3-Criteria Rubric Pills
            if (r != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  _buildRubricPill('🎯 Ý ${r.task}%'),
                  _buildRubricPill('📚 Từ vựng ${r.vocab}%'),
                  _buildRubricPill('✏️ Ngữ pháp ${r.grammar}%'),
                ],
              ),
            ],

            if ((msg.feedbackVi ?? '').isNotEmpty ||
                (msg.grammarFix ?? '').isNotEmpty ||
                (msg.naturalAlternative ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((msg.feedbackVi ?? '').isNotEmpty)
                      Text(
                        '✨ ${msg.feedbackVi}',
                        style: const TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    if ((msg.grammarFix ?? '').isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '✏️ Sửa: ${msg.grammarFix}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFF8E1),
                        ),
                      ),
                    ],
                    if ((msg.naturalAlternative ?? '').isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '💬 Câu chuẩn: "${msg.naturalAlternative}"',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () =>
                                _speakText(msg.naturalAlternative!, slow: false),
                            child: Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                '🔊 Mẫu',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRubricPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          color: kInk,
        ),
      ),
    );
  }

  Widget _buildDebriefReportCard(
    int avgScore,
    List<FreeAiChatMessage> userMessages,
  ) {
    final rubrics = userMessages
        .map((m) => m.rubric)
        .whereType<AiRoleplayRubric>()
        .toList();
    final avgTask = rubrics.isEmpty
        ? avgScore
        : (rubrics.map((r) => r.task).reduce((a, b) => a + b) / rubrics.length)
            .round();
    final avgVocab = rubrics.isEmpty
        ? avgScore
        : (rubrics.map((r) => r.vocab).reduce((a, b) => a + b) / rubrics.length)
            .round();
    final avgGrammar = rubrics.isEmpty
        ? avgScore
        : (rubrics.map((r) => r.grammar).reduce((a, b) => a + b) /
                rubrics.length)
            .round();

    final doneMissions = _missions
        .where((m) => _completedMissions.contains(m.id))
        .length;
    final missedKeywords = _targetKeywords
        .where((kw) => !_usedKeywords
            .any((u) => u.toLowerCase() == kw.toLowerCase()))
        .toList();
    final bestFixes = userMessages
        .where((m) => (m.naturalAlternative ?? '').trim().isNotEmpty)
        .take(2)
        .toList();

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: kMint.withValues(alpha: 0.5), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFDCF7EF), offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                const Text('🏆', style: TextStyle(fontSize: 38)),
                const SizedBox(height: 4),
                const Text(
                  'Báo cáo Năng lực Giao tiếp AI',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tổng điểm $avgScore% · Nhiệm vụ $doneMissions/${_missions.length} ✅',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: kMintDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildRubricBar('🎯 Đúng nhiệm vụ & ngữ cảnh', avgTask, kGrape),
          const SizedBox(height: 6),
          _buildRubricBar('📚 Từ vựng chuyên ngành', avgVocab, kMint),
          const SizedBox(height: 6),
          _buildRubricBar(
              '✏️ Ngữ pháp & tự nhiên', avgGrammar, const Color(0xFFF59E0B)),

          if (_usedKeywords.isNotEmpty || missedKeywords.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              '🔑 Từ khóa Kiến trúc mục tiêu:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                ..._usedKeywords.map((kw) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDFFAF1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '✓ $kw',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: kMintDark,
                        ),
                      ),
                    )),
                ...missedKeywords.map((kw) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '+ Nên dùng: $kw',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    )),
              ],
            ),
          ],

          if (bestFixes.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              '✨ Mẫu câu tự nhiên đáng nhớ:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 6),
            ...bestFixes.map((m) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '"${m.naturalAlternative}"',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            _speakText(m.naturalAlternative!, slow: false),
                        child: const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Text('🔊', style: TextStyle(fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                )),
          ],

          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGrape,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Hoàn tất & Quay lại bài học',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRubricBar(String label, int value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: kInk,
              ),
            ),
            Text(
              '$value%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (value / 100).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: const Color(0xFFF1EEF8),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
