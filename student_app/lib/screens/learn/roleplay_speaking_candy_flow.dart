import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/prototype/prototype_data.dart';
import '../../core/services/ai_student_service.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/services/voice_recorder_service.dart';
import '../../widgets/candy_exercise_helpers.dart';
import 'free_ai_roleplay_screen.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';

class RoleplaySpeakingCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;

  const RoleplaySpeakingCandyFlow({
    super.key,
    this.exercise,
    this.prototypeLesson,
  });

  @override
  State<RoleplaySpeakingCandyFlow> createState() =>
      _RoleplaySpeakingCandyFlowState();
}

enum ChatRecordState {
  idle,       // Chờ sinh viên bấm Micro ghi âm cho lượt hiện tại
  recording,  // Đang thu âm (hiện bong bóng sóng âm trực tiếp trong khung chat)
  processing, // Đang gửi STT & chấm điểm
}

class _RoleplaySpeakingCandyFlowState extends State<RoleplaySpeakingCandyFlow>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Candy Pastel Messenger Palette
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPink = Color(0xFFFF8BC8);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunDark = Color(0xFFE9A91B);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kSky = Color(0xFF6BC4FF);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final ApiClient _api = ApiClient();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final VoiceRecorderService _voiceRecorder = VoiceRecorderService();
  final ScrollController _chatScrollCtrl = ScrollController();

  late AnimationController _pulseCtrl;
  Timer? _recordTimer;
  Timer? _ampTimer;
  Timer? _clipTimer;
  Timer? _nextTurnTimer;
  double _liveMicAmplitude = 0.0;

  // Stage: -1 = Chọn chế độ (Kịch bản vs Tự do AI), 0 = Nói theo kịch bản, 1 = Tổng kết
  int _stage = -1;
  SavedAiRoleplayDraft? _savedAiDraftToday;
  AttemptSessionSnapshot? _scriptedSessionSnap;
  String? _scriptedAttemptId;

  List<RoleplayTurn> _turns = [];
  int _activeTurnIdx = 0; // Các lượt từ 0.._activeTurnIdx đang hiển thị trong khung chat
  int? _retryingTurnIdx;  // Nếu sinh viên bấm "↺ Nói lại" một lượt cụ thể
  ChatRecordState _recState = ChatRecordState.idle;

  int? _playingTurnIdxA;
  bool _isSlowPlayingA = false;
  double _audioProgressA = 1.0;

  bool _showComposerFullEn = false;
  final Map<int, bool> _showTranslationByTurnA = {};

  int _recordSeconds = 0;

  // Kết quả các câu nói của Sinh viên (Bên B) hiển thị ngay trong luồng tin nhắn
  final Map<int, int> _turnScoresB = {};
  final Map<int, String> _turnTranscriptsB = {};
  final Map<int, List<String>> _turnMatchedKeywordsB = {};
  final Map<int, String?> _turnAudioUrlsB = {};
  final Map<int, String?> _turnLocalAudioPathsB = {};
  final Map<int, String> _turnAiFeedbackB = {};
  late final String _aiRoleplaySessionId =
      'rp_${DateTime.now().millisecondsSinceEpoch}';
  String _aiRoleplayMode = 'ai'; // 'ai' | 'scripted'
  AiQuotaBucket? _aiRoleplayQuota;
  bool _shownFallbackNotice = false;
  bool _loadingHint = false;

  int get _currentTargetTurnIdx => _retryingTurnIdx ?? _activeTurnIdx;

  RoleplayTurn get _currentTargetTurn => _turns.isNotEmpty
      ? _turns[_currentTargetTurnIdx.clamp(0, _turns.length - 1)]
      : _defaultTurns.first;

  bool get _isAllTurnsCompleted =>
      _turns.isNotEmpty && _turnTranscriptsB.length >= _turns.length;

  static final List<RoleplayTurn> _defaultTurns = [
    RoleplayTurn(
      turnIndex: 1,
      role: 'interviewer',
      speaker: 'Prof. Alex · Bên A',
      question:
          'What is the modern architectural symbol of Da Nang City, and what material is it made of?',
      line:
          'What is the modern architectural symbol of Da Nang City, and what material is it made of?',
      translation:
          'Biểu tượng kiến trúc hiện đại của Đà Nẵng là gì, và nó làm bằng vật liệu gì?',
      audioUrl:
          '/api/v1/audio/a1111111-1111-4111-8111-111111111101',
      englishPrefix: 'It is',
      vietnameseRest:
          'Cầu Rồng với con rồng thép màu vàng lớn bắc qua sông Hàn.',
      hint:
          'It is ... [Cầu Rồng với con rồng thép màu vàng lớn bắc qua sông Hàn.]',
      suggestedAnswer:
          'It is the Dragon Bridge with a big yellow steel dragon across the Han River.',
      keywords: ['Dragon Bridge', 'yellow steel dragon', 'Han River'],
      maxSeconds: 30,
    ),
    RoleplayTurn(
      turnIndex: 2,
      role: 'interviewer',
      speaker: 'Prof. Alex · Bên A',
      question:
          'What happens on weekend nights at the bridge, and what buildings stand behind it?',
      line:
          'What happens on weekend nights at the bridge, and what buildings stand behind it?',
      translation:
          'Điều gì diễn ra vào tối cuối tuần tại cầu, và phía sau cầu có những công trình gì?',
      audioUrl:
          '/api/v1/audio/a1111111-1111-4111-8111-111111111102',
      englishPrefix: 'On weekend nights,',
      vietnameseRest:
          'rồng phun lửa và nước, phía sau là những tòa nhà cao tầng tường kính.',
      hint:
          'On weekend nights, ... [rồng phun lửa và nước, phía sau là những tòa nhà cao tầng tường kính.]',
      suggestedAnswer:
          'On weekend nights, the dragon can breathe fire and water, and behind it are high-rise buildings with glass walls.',
      keywords: [
        'breathe fire and water',
        'high-rise buildings',
        'glass walls'
      ],
      maxSeconds: 30,
    ),
    RoleplayTurn(
      turnIndex: 3,
      role: 'interviewer',
      speaker: 'Prof. Alex · Bên A',
      question:
          'What can tourists see along the riverbank, and how does the Han River Bridge work at night?',
      line:
          'What can tourists see along the riverbank, and how does the Han River Bridge work at night?',
      translation:
          'Du khách thấy gì dọc bờ sông, và cầu Sông Hàn hoạt động thế nào vào ban đêm?',
      audioUrl:
          '/api/v1/audio/a1111111-1111-4111-8111-111111111103',
      englishPrefix: 'There are',
      vietnameseRest:
          'công viên xanh và quán cà phê gỗ, còn ban đêm cầu Sông Hàn quay cho thuyền lớn qua.',
      hint:
          'There are ... [công viên xanh và quán cà phê gỗ, còn ban đêm cầu Sông Hàn quay cho thuyền lớn qua.]',
      suggestedAnswer:
          'There are green parks and a wooden cafe, and at night the Han River Bridge can rotate for big boats to pass.',
      keywords: ['green parks', 'wooden cafe', 'rotate', 'big boats'],
      maxSeconds: 30,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTurns();
    _loadAiQuota();
    _loadSavedAiDraft();
    _loadScriptedOpenSession();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
      lowerBound: 0.94,
      upperBound: 1.06,
    )..repeat(reverse: true);

    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playingTurnIdxA = null;
        _audioProgressA = 1.0;
      });
    });
  }

  Future<void> _loadSavedAiDraft() async {
    final exId = widget.exercise?.id ?? '';
    final draft = await SavedAiRoleplayDraft.loadToday(exId);
    if (!mounted) return;
    setState(() => _savedAiDraftToday = draft);
  }

  Future<void> _loadScriptedOpenSession() async {
    final exId = widget.exercise?.id ?? '';
    if (exId.isEmpty) return;
    try {
      final open = await AttemptSessionService.instance.fetchOpenAttempts();
      AttemptSessionSnapshot? match;
      for (final a in open) {
        if (a.exerciseId == exId) {
          match = a;
          break;
        }
      }
      if (match != null) {
        final hasScriptTurns = match.answersByQid.keys
            .any((k) => k.startsWith('script_turn_'));
        if (hasScriptTurns && mounted) {
          setState(() {
            _scriptedSessionSnap = match;
            _scriptedAttemptId = match!.id.isNotEmpty ? match.id : null;
          });
        }
      }
    } catch (_) {}
  }

  int get _scriptedSavedCount {
    final snap = _scriptedSessionSnap;
    if (snap == null) return 0;
    return snap.answersByQid.keys
        .where((k) => k.startsWith('script_turn_'))
        .length;
  }

  void _restoreScriptedFromSnapshot(AttemptSessionSnapshot snap) {
    _turnTranscriptsB.clear();
    _turnScoresB.clear();
    _turnAiFeedbackB.clear();
    _turnAudioUrlsB.clear();
    int highestDone = -1;
    snap.answersByQid.forEach((qid, entry) {
      if (!qid.startsWith('script_turn_')) return;
      final idx = (entry.answer['turnIndex'] as num?)?.toInt() ??
          int.tryParse(qid.replaceFirst('script_turn_', ''));
      if (idx == null || idx < 0 || idx >= _turns.length) return;
      _turnTranscriptsB[idx] = entry.answer['transcript']?.toString() ?? '';
      _turnScoresB[idx] = (entry.answer['score'] as num?)?.toInt() ?? 0;
      final fb = entry.answer['feedback']?.toString() ?? '';
      if (fb.isNotEmpty) _turnAiFeedbackB[idx] = fb;
      final au = entry.answer['audioUrl']?.toString() ?? '';
      if (au.isNotEmpty) _turnAudioUrlsB[idx] = au;
      if (idx > highestDone) highestDone = idx;
    });
    _activeTurnIdx = (highestDone + 1).clamp(0, _turns.length - 1);
  }

  Future<void> _enterScriptedMode() async {
    final exId = widget.exercise?.id ?? '';
    final savedCount = _scriptedSavedCount;

    if (_scriptedSessionSnap != null && savedCount > 0) {
      final action = await showCandyResumeDialog(
        context,
        answeredCount: savedCount,
        totalItems: _turns.length,
        allAnswered: savedCount >= _turns.length,
        extraNote: 'Các lượt kịch bản bạn đã nói vẫn được giữ nguyên!',
      );
      if (!mounted) return;
      if (action == CandyResumeAction.restart) {
        if (exId.isNotEmpty) {
          await AttemptSessionService.instance.abandon(
            exerciseId: exId,
            attemptId: _scriptedAttemptId,
          );
          await AttemptSessionService.instance.clearLocalOutbox(exId);
        }
        setState(() {
          _scriptedSessionSnap = null;
          _scriptedAttemptId = null;
          _turnTranscriptsB.clear();
          _turnScoresB.clear();
          _turnAiFeedbackB.clear();
          _turnAudioUrlsB.clear();
          _activeTurnIdx = 0;
          _retryingTurnIdx = null;
          _stage = 0;
          _aiRoleplayMode = 'scripted';
        });
      } else {
        setState(() {
          _restoreScriptedFromSnapshot(_scriptedSessionSnap!);
          _stage = action == CandyResumeAction.submitNow ? 1 : 0;
          _aiRoleplayMode = 'scripted';
        });
        if (action == CandyResumeAction.submitNow) {
          if (exId.isNotEmpty) {
            await AttemptSessionService.instance.abandon(
              exerciseId: exId,
              attemptId: _scriptedAttemptId,
            );
            await AttemptSessionService.instance.clearLocalOutbox(exId);
          }
          return;
        }
      }
    } else {
      setState(() {
        _stage = 0;
        _aiRoleplayMode = 'scripted';
      });
    }

    // Không tự động phát audio khi mới vào bài — sinh viên chủ động bấm nút Nghe.
  }

  Future<void> _openFreeAiMode({bool forceNew = false}) async {
    final remaining = _aiRoleplayQuota?.remaining ?? 2;
    final hasDraft = !forceNew && _savedAiDraftToday != null;

    if (!hasDraft && remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Bạn đã dùng hết 2/2 phiên AI hôm nay (mở lại lúc 00:00 ngày mai). Hãy luyện tiếp bằng Chế độ Kịch bản nhé!',
          ),
        ),
      );
      return;
    }

    // Dùng Candy Resume Modal giữa màn hình (nền mờ) thống nhất toàn app
    SavedAiRoleplayDraft? draftToUse;
    if (hasDraft) {
      final action = await showCandyResumeDialog(
        context,
        answeredCount: _savedAiDraftToday!.turnsUsed,
        totalItems: _savedAiDraftToday!.maxTurns,
        allAnswered: false,
        extraNote: 'Tiếp tục phiên AI đang dở hôm nay sẽ KHÔNG trừ thêm lượt AI!',
      );
      if (!mounted) return;
      if (action == CandyResumeAction.resume) {
        draftToUse = _savedAiDraftToday;
      } else {
        if (remaining <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(
                'Bạn đã hết lượt AI mới hôm nay — hãy chọn tiếp tục phiên đang dở để không mất lượt nhé!',
              ),
            ),
          );
          return;
        }
        await SavedAiRoleplayDraft.clearToday(widget.exercise?.id ?? '');
        draftToUse = null;
      }
    }

    if (!mounted) return;
    final firstTurn = _turns.isNotEmpty ? _turns.first : _defaultTurns.first;
    final speakerName = firstTurn.speaker
        .replaceFirst(RegExp(r'^Bên A\s*[•·-]\s*'), '')
        .trim();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FreeAiRoleplayScreen(
          exercise: widget.exercise,
          topicTitle: widget.exercise?.title ??
              widget.prototypeLesson?.title ??
              'Architecture English',
          scenario: widget.exercise?.speaking?.scenario ?? '',
          personaName: speakerName.isNotEmpty ? speakerName : 'Alex',
          openingPromptEn:
              firstTurn.question.isNotEmpty ? firstTurn.question : firstTurn.line,
          openingPromptVi: firstTurn.translation,
          resumeDraft: draftToUse,
          onSwitchToScripted: _enterScriptedMode,
        ),
      ),
    );

    if (!mounted) return;
    await _loadAiQuota();
    await _loadSavedAiDraft();
    await _loadScriptedOpenSession();
  }

  void _loadTurns() {
    final configured = widget.exercise?.speaking?.roleplayTurns;
    if (configured != null && configured.isNotEmpty) {
      // Kịch bản hội thoại tối đa 10 lượt đối thoại A - B
      _turns = List.from(configured.take(10));
    } else {
      _turns = List.from(_defaultTurns);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _recordTimer?.cancel();
      _ampTimer?.cancel();
      _clipTimer?.cancel();
      _nextTurnTimer?.cancel();
      _audioPlayer.pause();
      if (_recState == ChatRecordState.recording) {
        _voiceRecorder.cancelRecording();
        if (mounted) {
          setState(() {
            _recState = ChatRecordState.idle;
            _playingTurnIdxA = null;
          });
        }
      } else if (mounted && _playingTurnIdxA != null) {
        setState(() => _playingTurnIdxA = null);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordTimer?.cancel();
    _ampTimer?.cancel();
    _clipTimer?.cancel();
    _nextTurnTimer?.cancel();
    _voiceRecorder.cancelRecording();
    for (final path in _turnLocalAudioPathsB.values) {
      if (path != null && path.isNotEmpty && path != 'mock_recording.wav') {
        try {
          final f = File(path);
          if (f.existsSync()) f.deleteSync();
        } catch (_) {}
      }
    }
    _chatScrollCtrl.dispose();
    _pulseCtrl.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollCtrl.hasClients) return;
      _chatScrollCtrl.animateTo(
        _chatScrollCtrl.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String? _resolveTurnAudioUrl(RoleplayTurn turn) {
    // Mỗi câu hội thoại của Bên A là một file audio riêng biệt, không kế thừa audio chủ đề
    final raw = turn.audioUrl.trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final base = ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '');
    return '$base${raw.startsWith('/') ? '' : '/'}$raw';
  }

  Future<void> _playStudentSideBAudio(int turnIdx) async {
    // 1. Ưu tiên phát ngay file WAV ghi âm thật của sinh viên vừa thu trên thiết bị
    final localPath = _turnLocalAudioPathsB[turnIdx];
    if (localPath != null && localPath.trim().isNotEmpty && localPath != 'mock_recording.wav') {
      try {
        _clipTimer?.cancel();
        await SmoothAudioService.configurePlayer(_audioPlayer);
        SmoothAudioService.clearLoaded(_audioPlayer);
        await _audioPlayer.stop();
        await _audioPlayer.play(DeviceFileSource(localPath));
        return;
      } catch (_) {}
    }

    // 2. Phát từ URL Cloudflare R2 nếu có
    final r2Raw = _turnAudioUrlsB[turnIdx];
    if (r2Raw != null && r2Raw.trim().isNotEmpty) {
      final trimmed = r2Raw.trim();
      final url = (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
          ? trimmed
          : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed';
      try {
        _clipTimer?.cancel();
        await SmoothAudioService.playFrom(_audioPlayer, url, rate: 1.0);
        return;
      } catch (_) {}
    }
    await _playSideAAudio(turnIdx, slow: false);
  }

  Future<void> _playSideAAudio(int turnIdx, {bool slow = false}) async {
    _clipTimer?.cancel();
    if (turnIdx < 0 || turnIdx >= _turns.length) return;
    final turn = _turns[turnIdx];

    setState(() {
      _playingTurnIdxA = turnIdx;
      _isSlowPlayingA = slow;
      _audioProgressA = 0.2;
    });

    final url = _resolveTurnAudioUrl(turn);
    if (url != null && url.isNotEmpty) {
      try {
        await SmoothAudioService.playFrom(
          _audioPlayer,
          url,
          rate: slow ? 0.75 : 1.0,
        );
        return;
      } catch (_) {}
    }

    // Fallback mô phỏng sóng âm cho bong bóng Bên A
    final totalTicks = slow ? 22 : 16;
    int tick = 0;
    _clipTimer = Timer.periodic(const Duration(milliseconds: 110), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      tick++;
      setState(() {
        _audioProgressA = (tick / totalTicks).clamp(0.0, 1.0);
      });
      if (tick >= totalTicks) {
        timer.cancel();
        setState(() {
          _playingTurnIdxA = null;
          _audioProgressA = 1.0;
        });
      }
    });
  }

  String _getEnglishStarter(RoleplayTurn turn) {
    if (turn.englishPrefix.trim().isNotEmpty) {
      return turn.englishPrefix.trim();
    }
    if (turn.suggestedAnswer.trim().isNotEmpty) {
      final words = turn.suggestedAnswer.trim().split(RegExp(r'\s+'));
      return words.take(words.length >= 2 ? 2 : 1).join(' ');
    }
    return 'It is';
  }

  String _getVietnameseRest(RoleplayTurn turn) {
    if (turn.vietnameseRest.trim().isNotEmpty) {
      return turn.vietnameseRest.trim();
    }
    if (turn.hint.trim().isNotEmpty) {
      return turn.hint.trim();
    }
    return 'Cầu Rồng với con rồng thép màu vàng lớn bắc qua sông Hàn.';
  }

  String _getRemainderEnglishAnswer(RoleplayTurn turn) {
    final full = turn.suggestedAnswer.trim();
    final starter = _getEnglishStarter(turn);
    if (full.toLowerCase().startsWith(starter.toLowerCase())) {
      return full.substring(starter.length).trim();
    }
    return full;
  }

  void _startRecording() async {
    _clipTimer?.cancel();
    await _audioPlayer.stop();
    _recordTimer?.cancel();
    _ampTimer?.cancel();

    // Xóa file thu âm cũ của lượt này nếu sinh viên bấm thu lại
    final oldPath = _turnLocalAudioPathsB[_currentTargetTurnIdx];
    if (oldPath != null && oldPath.isNotEmpty && oldPath != 'mock_recording.wav') {
      try {
        final f = File(oldPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      _turnLocalAudioPathsB[_currentTargetTurnIdx] = null;
    }

    final filePath = await _voiceRecorder.startRecording();
    if (filePath == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng cấp quyền Microphone để thu âm giọng nói của bạn.'),
          backgroundColor: kPeachDark,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _playingTurnIdxA = null;
      _recState = ChatRecordState.recording;
      _recordSeconds = 0;
      _liveMicAmplitude = 0.0;
    });
    _scrollToBottom();

    _ampTimer = Timer.periodic(const Duration(milliseconds: 110), (_) async {
      final amp = await _voiceRecorder.getAmplitude();
      if (mounted && _recState == ChatRecordState.recording) {
        setState(() {
          _liveMicAmplitude = amp;
        });
      }
    });

    final maxSec =
        _currentTargetTurn.maxSeconds > 0 ? _currentTargetTurn.maxSeconds : 30;
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _recordSeconds++;
      });
      if (_recordSeconds >= maxSec) {
        _stopAndSubmitRecording();
      }
    });
  }

  Future<void> _stopAndSubmitRecording() async {
    _recordTimer?.cancel();
    _ampTimer?.cancel();
    final targetIdx = _currentTargetTurnIdx;
    final turn = _turns[targetIdx];
    final modelAns = turn.suggestedAnswer.isNotEmpty
        ? turn.suggestedAnswer
        : 'It is the Dragon Bridge with a big yellow steel dragon across the Han River.';

    setState(() {
      _recState = ChatRecordState.processing;
      _liveMicAmplitude = 0.0;
    });

    final recResult = await _voiceRecorder.stopRecording();
    if (recResult.filePath != null && recResult.filePath!.isNotEmpty) {
      _turnLocalAudioPathsB[targetIdx] = recResult.filePath;
    }

    int score = 0;
    String? r2AudioUrl;
    String recognizedTranscript = '';
    String serverFeedback = '';
    List<String> matchedKws = [];

    try {
      final subId =
          'sub_rp_${DateTime.now().millisecondsSinceEpoch}_t${turn.turnIndex}';
      final exId =
          widget.exercise?.id ?? '60373ebd-89cf-4b16-ac97-bb47d782aea8';

      final hasRealAudio =
          recResult.audioBase64 != null && recResult.audioBase64!.isNotEmpty;

      final res = await _api.post(
        ApiEndpoints.speakingAttempt,
        body: {
          'submissionId': subId,
          'exerciseId': exId,
          'turnIndex': turn.turnIndex,
          'sentenceIndex': turn.turnIndex,
          'transcript': hasRealAudio ? '' : modelAns,
          'targetSentence': modelAns,
          'targetText': modelAns,
          'durationSec': _recordSeconds > 0
              ? _recordSeconds
              : ((recResult.durationMs / 1000).round().clamp(1, 30)),
          if (hasRealAudio) 'audioBase64': recResult.audioBase64,
          if (hasRealAudio) 'mimeType': recResult.mimeType,
          if (hasRealAudio) 'hasVoice': recResult.hasVoice,
        },
      );

      final data = res['data'];
      if (data is Map<String, dynamic>) {
        final attemptMap = data['attempt'] is Map<String, dynamic>
            ? data['attempt'] as Map<String, dynamic>
            : data;
        final attempt = AttemptModel.fromJson(attemptMap);
        score = attempt.speaking?.percent ??
            attempt.score;
        r2AudioUrl = attempt.audioUrl ?? attempt.speaking?.audioUrl;
        final sttText = attempt.speaking?.transcript?.trim() ?? '';
        recognizedTranscript = sttText;
        serverFeedback = attempt.speaking?.feedbackText?.trim() ?? '';
        if (attempt.speaking != null &&
            attempt.speaking!.matchedKeywords.isNotEmpty) {
          matchedKws = List<String>.from(attempt.speaking!.matchedKeywords);
        } else {
          matchedKws = [];
        }
      }
    } catch (e) {
      if (!mounted) return;
      final errMsg = e.toString().replaceFirst('ApiException: ', '');
      setState(() {
        _recState = ChatRecordState.idle;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Không thể gửi bài nói lên máy chủ ($errMsg). Vui lòng kiểm tra mạng và thử nói lại.',
          ),
          backgroundColor: kPeachDark,
        ),
      );
      return;
    }

    if (!mounted) return;
    context.read<ProgressProvider>().loadDashboard();

    // Chế độ Nói theo kịch bản KHÔNG tiêu tốn lượt AI (dành trọn 2 phiên AI/ngày cho chế độ Nói tự do với AI)
    if (serverFeedback.isNotEmpty) {
      _turnAiFeedbackB[targetIdx] = serverFeedback;
    } else if (score >= 80) {
      _turnAiFeedbackB[targetIdx] =
          'Tuyệt vời! Bạn đã nói rất khớp kịch bản và rõ ràng.';
    } else if (score >= 50) {
      _turnAiFeedbackB[targetIdx] =
          'Khá tốt! Hãy chú ý thêm các từ khóa gợi ý để câu hoàn chỉnh hơn.';
    } else {
      _turnAiFeedbackB[targetIdx] =
          'Chưa nhận diện được câu tiếng Anh phù hợp. Hãy nhìn gợi ý và bấm "Nói lại" bằng tiếng Anh nhé!';
    }

    final displayTranscript = recognizedTranscript.isNotEmpty
        ? recognizedTranscript
        : '(Chưa nghe rõ câu tiếng Anh)';
    final passedTurn = score >= 50;

    // Lưu câu nói của Sinh viên (Bên B) để hiển thị ngay bong bóng bên phải trong khung chat
    setState(() {
      _turnScoresB[targetIdx] = score;
      _turnTranscriptsB[targetIdx] = displayTranscript;
      _turnMatchedKeywordsB[targetIdx] = matchedKws;
      _turnAudioUrlsB[targetIdx] = r2AudioUrl;
      _recState = ChatRecordState.idle;
      _retryingTurnIdx = passedTurn ? null : targetIdx;
      _showComposerFullEn = false;
    });
    _scrollToBottom();

    // Lưu tiến độ dở của Chế độ Kịch bản vào AttemptSessionService (hiện trên Home & Lịch sử -> Đang làm dở)
    final exIdForDraft = widget.exercise?.id ?? '';
    if (exIdForDraft.isNotEmpty) {
      if (_scriptedAttemptId == null) {
        final started = await AttemptSessionService.instance
            .startOrResume(exerciseId: exIdForDraft);
        if (started != null && started.id.isNotEmpty) {
          _scriptedAttemptId = started.id;
        }
      }
      await AttemptSessionService.instance.saveAnswer(
        exerciseId: exIdForDraft,
        attemptId: _scriptedAttemptId,
        qid: 'script_turn_$targetIdx',
        answer: {
          'mode': 'scripted',
          'turnIndex': targetIdx,
          'transcript': displayTranscript,
          'score': score,
          'feedback': _turnAiFeedbackB[targetIdx] ?? '',
          'audioUrl': r2AudioUrl ?? '',
        },
        currentIndex: targetIdx,
      );
      if (_isAllTurnsCompleted) {
        await AttemptSessionService.instance.abandon(
          exerciseId: exIdForDraft,
          attemptId: _scriptedAttemptId,
        );
        await AttemptSessionService.instance.clearLocalOutbox(exIdForDraft);
        _scriptedAttemptId = null;
        _scriptedSessionSnap = null;
      }
    }

    // Chỉ tự động sang câu tiếp theo của Bên A khi sinh viên nói đạt (>= 50%)
    if (passedTurn &&
        targetIdx == _activeTurnIdx &&
        _activeTurnIdx < _turns.length - 1) {
      _nextTurnTimer?.cancel();
      _nextTurnTimer = Timer(const Duration(milliseconds: 550), () {
        if (!mounted) return;
        setState(() {
          _activeTurnIdx++;
        });
        _scrollToBottom();
      });
    }
  }

  void _retryTurnB(int turnIdx) {
    _recordTimer?.cancel();
    setState(() {
      _turnTranscriptsB.remove(turnIdx);
      _turnScoresB.remove(turnIdx);
      _retryingTurnIdx = turnIdx;
      _recState = ChatRecordState.idle;
      _showComposerFullEn = false;
    });
    _scrollToBottom();
  }

  Future<void> _confirmRestartWholeConversation() async {
    if (_turnTranscriptsB.isEmpty && _stage == 0) {
      _restartWholeConversation();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Làm lại toàn bộ hội thoại?',
          style: TextStyle(fontWeight: FontWeight.w900, color: kInk),
        ),
        content: const Text(
          'Toàn bộ các lượt bạn đã nói trong phiên này sẽ được đặt lại từ đầu. Bạn chắc chắn chứ?',
          style: TextStyle(color: kMute, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy', style: TextStyle(color: kMute)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kGrape,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Làm lại từ đầu'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _restartWholeConversation();
    }
  }

  void _restartWholeConversation() {
    _recordTimer?.cancel();
    _clipTimer?.cancel();
    _nextTurnTimer?.cancel();
    setState(() {
      _stage = 0;
      _activeTurnIdx = 0;
      _retryingTurnIdx = null;
      _recState = ChatRecordState.idle;
      _turnScoresB.clear();
      _turnTranscriptsB.clear();
      _turnMatchedKeywordsB.clear();
      _turnAudioUrlsB.clear();
      _showComposerFullEn = false;
    });
  }

  Future<void> _loadAiQuota() async {
    final quota = await AiStudentService.instance.getQuota();
    if (!mounted || quota == null) return;
    setState(() {
      _aiRoleplayQuota = quota.roleplaySessions;
      if (!quota.geminiConfigured || quota.roleplaySessions.remaining <= 0) {
        _aiRoleplayMode = 'scripted';
      }
    });
  }

  Future<void> _openAiHintSheet() async {
    if (_loadingHint || _turns.isEmpty) return;
    setState(() => _loadingHint = true);
    final curTurn = _currentTargetTurn;
    final hint = await AiStudentService.instance.roleplayHint(
      topicTitle: widget.exercise?.title ?? widget.prototypeLesson?.title ?? '',
      aiLastMessage: curTurn.question.isNotEmpty ? curTurn.question : curTurn.line,
      expectedSample: curTurn.suggestedAnswer,
    );
    if (!mounted) return;
    setState(() => _loadingHint = false);
    if (hint == null) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(ctx).padding.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFFDFBFF),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCD3F5),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '💡 Gợi ý cách trả lời',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đơn giản (dễ nói)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: kMintDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hint.simpleEn,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  if (hint.simpleVi.isNotEmpty)
                    Text(
                      hint.simpleVi,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: kMute,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kGrapeSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tự nhiên hơn ✨',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: kGrapeDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hint.naturalEn,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  if (hint.naturalVi.isNotEmpty)
                    Text(
                      hint.naturalVi,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: kMute,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleRoleplayExitRequest() async {
    if (_stage == -1 || _stage == 1 || _turnScoresB.isEmpty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final action = await showCandyPauseExitSheet(
      context,
      answeredCount: _turnScoresB.length,
      totalItems: _turns.length,
    );
    if (!mounted) return;
    if (action == CandyExitAction.submitNow) {
      setState(() => _stage = 1);
      return;
    }
    if (action == CandyExitAction.exit) {
      await _voiceRecorder.cancelRecording();
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty && _scriptedAttemptId != null) {
        await AttemptSessionService.instance.flush(
          exerciseId: exId,
          attemptId: _scriptedAttemptId,
          currentIndex: _activeTurnIdx,
        );
      }
      if (mounted) {
        context.read<ProgressProvider>().loadDashboard();
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.8, -0.85),
            radius: 1.2,
            colors: [Color(0xFFFFEBF3), kBg],
          ),
        ),
        child: SafeArea(
          child: _stage == -1
              ? _buildRoleplayModeSelector()
              : (_stage == 0
                  ? _buildUnifiedChatScreenM08r()
                  : _buildResultStageM11r()),
        ),
      ),
    );
  }

  Widget _buildRoleplayModeSelector() {
    final remaining = _aiRoleplayQuota?.remaining ?? 2;
    final limit = _aiRoleplayQuota?.limit ?? 2;
    final hasDraft = _savedAiDraftToday != null;
    final aiLocked = remaining <= 0 && !hasDraft;
    final scriptedSaved = _scriptedSavedCount;

    return Column(
      children: [
        // 1. Minimalist Candy Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              _buildCtIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFECE6F8),
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🎭 Hội thoại nhập vai',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: aiLocked ? const Color(0xFFF1F5F9) : kGrapeSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: aiLocked
                        ? const Color(0xFFE2E8F0)
                        : kGrape.withValues(alpha: 0.3),
                    width: 1.4,
                  ),
                ),
                child: Center(
                  child: Text(
                    '✨ $remaining/$limit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: aiLocked ? kMute : kGrapeDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Airy, Visual-First Content (ít chữ, mềm mại, dễ thương, gọn trên 1 màn hình)
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              children: [
                // Mascot Archy nổi bồng bềnh giữa vầng hào quang pastel
                SizedBox(
                  height: 122,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 116,
                        height: 116,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              kGrape.withValues(alpha: 0.22),
                              kPink.withValues(alpha: 0.14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        top: 10,
                        right: 92,
                        child: Text('✨', style: TextStyle(fontSize: 18)),
                      ),
                      const Positioned(
                        bottom: 14,
                        left: 96,
                        child: Text('💬', style: TextStyle(fontSize: 17)),
                      ),
                      ScaleTransition(
                        scale: _pulseCtrl,
                        child: Container(
                          width: 90,
                          height: 90,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: kGrape.withValues(alpha: 0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/mascot.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Text(
                                  '🦉',
                                  style: TextStyle(fontSize: 40),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),
                const Text(
                  'Chọn kiểu nói bạn thích!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chạm vào thẻ để bắt đầu ngay nhé ✨',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kMute.withValues(alpha: 0.9),
                  ),
                ),

                const SizedBox(height: 24),

                // CARD 1 — Theo kịch bản (Mint Pastel Pillow Card)
                _buildCuteModePillowCard(
                  emoji: '🎭',
                  title: 'Theo kịch bản',
                  subtitle: 'Audio chuẩn · ${_turns.length} lượt',
                  badgeText: scriptedSaved > 0
                      ? '⚡ Tiếp tục $scriptedSaved/${_turns.length}'
                      : '♾️ Không giới hạn',
                  badgeBg: scriptedSaved > 0
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFDFFAF1),
                  badgeFg: scriptedSaved > 0
                      ? const Color(0xFFB45309)
                      : kMintDark,
                  cardGradient: const [Color(0xFFF2FFFA), Colors.white],
                  borderColor: kMint.withValues(alpha: 0.45),
                  shadowColor: const Color(0xFFC9F4E7),
                  orbGradient: const [Color(0xFF56E4C7), Color(0xFF1EB89A)],
                  orbShadow: const Color(0xFF158D75),
                  actionIcon: Icons.play_arrow_rounded,
                  locked: false,
                  onTap: _enterScriptedMode,
                ),

                const SizedBox(height: 16),

                // CARD 2 — Nói với AI (Grape-Pink Pastel Pillow Card)
                _buildCuteModePillowCard(
                  emoji: '🤖',
                  title: 'Nói với AI',
                  subtitle: aiLocked
                      ? 'Mở lại lúc 00:00 ngày mai'
                      : 'Tự do 5 lượt · Sửa lỗi ngay',
                  badgeText: hasDraft
                      ? '⚡ Tiếp tục ${_savedAiDraftToday!.turnsUsed}/${_savedAiDraftToday!.maxTurns}'
                      : (aiLocked
                          ? '🌙 Hết $limit/$limit hôm nay'
                          : '✨ Còn $remaining/$limit hôm nay'),
                  badgeBg: hasDraft
                      ? const Color(0xFFFEF3C7)
                      : (aiLocked ? const Color(0xFFF1F5F9) : kGrapeSoft),
                  badgeFg: hasDraft
                      ? const Color(0xFFB45309)
                      : (aiLocked ? kMute : kGrapeDark),
                  cardGradient: aiLocked
                      ? const [Color(0xFFF8FAFC), Colors.white]
                      : const [Color(0xFFF7F1FF), Color(0xFFFFF4FA)],
                  borderColor: aiLocked
                      ? const Color(0xFFCBD5E1)
                      : kGrape.withValues(alpha: 0.45),
                  shadowColor: aiLocked
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFE0D4FF),
                  orbGradient: aiLocked
                      ? const [Color(0xFF94A3B8), Color(0xFF64748B)]
                      : const [Color(0xFFA78BFA), Color(0xFF7C3AED)],
                  orbShadow: aiLocked
                      ? const Color(0xFF475569)
                      : const Color(0xFF5B21B6),
                  actionIcon: aiLocked
                      ? Icons.lock_clock_rounded
                      : Icons.auto_awesome_rounded,
                  locked: aiLocked,
                  onTap: () => _openFreeAiMode(),
                ),

                const SizedBox(height: 24),

                // Dòng ghi chú siêu gọn ở cuối
                Text(
                  '⭐ Hoàn thành chế độ nào cũng tính tiến độ bài học',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kMute.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCuteModePillowCard({
    required String emoji,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeBg,
    required Color badgeFg,
    required List<Color> cardGradient,
    required Color borderColor,
    required Color shadowColor,
    required List<Color> orbGradient,
    required Color orbShadow,
    required IconData actionIcon,
    required bool locked,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: locked ? 0.68 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: cardGradient,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              // Glossy 3D Emoji Orb
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: orbGradient,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: orbShadow,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 14),

              // Minimal, crisp text column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: kMute,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Cute tactile 3D Play Orb on right
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: orbGradient,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: orbShadow,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  actionIcon,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== M08r–M10r: MÀN HÌNH CHAT ĐỐI THOẠI NHẬP VAI DUY NHẤT ====================
  Widget _buildUnifiedChatScreenM08r() {
    final speakerName = _turns.isNotEmpty
        ? _turns.first.speaker.replaceFirst(RegExp(r'^Bên A\s*[•·-]\s*'), '')
        : 'Prof. Alex';
    final topicTitle = (widget.exercise?.titleVi?.isNotEmpty == true)
        ? widget.exercise!.titleVi!
        : 'Đối thoại Cầu Rồng Đà Nẵng';
    final completedCount = _turnTranscriptsB.length;
    final total = _turns.length;

    return Column(
      children: [
        // 1. Header khung chat Messenger (.rp-chat-head)
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            border: const Border(
              bottom: BorderSide(color: Color(0xFFEDE6FB), width: 1.5),
            ),
          ),
          child: Row(
            children: [
              _buildCtIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: _handleRoleplayExitRequest,
              ),
              const SizedBox(width: 10),
              // Avatar Bên A + chấm online
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFE2D5FA),
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child:
                        const Text('👨‍🏫', style: TextStyle(fontSize: 21)),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: kMint,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$speakerName · Bên A',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    Text(
                      _isAllTurnsCompleted
                          ? '✅ Đã hoàn thành $total/$total lượt đối thoại'
                          : _aiRoleplayMode == 'ai'
                              ? '🤖 AI Roleplay · còn ${_aiRoleplayQuota?.remaining ?? 2}/${_aiRoleplayQuota?.limit ?? 2} lượt'
                              : '📜 Kịch bản mẫu · $topicTitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _isAllTurnsCompleted ? kMintDark : kGrapeDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Nút gợi ý cách trả lời với AI
              GestureDetector(
                onTap: _openAiHintSheet,
                child: Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(
                    color: kSunSoft,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: kSun, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _loadingHint ? '...' : '💡 Gợi ý',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF7A5200),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Nút làm lại cuộc trò chuyện
              _buildCtIconButton(
                icon: Icons.refresh_rounded,
                onTap: _confirmRestartWholeConversation,
              ),
              const SizedBox(width: 6),
              // Huy hiệu lượt hiện tại
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: _isAllTurnsCompleted ? kMintSoft : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFECE6F8),
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  _isAllTurnsCompleted
                      ? '$total/$total ✓'
                      : '${math.min(total, completedCount + 1)}/$total',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: _isAllTurnsCompleted ? kMintDark : kGrape,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Luồng tin nhắn đối thoại Bên A (trái) – Bên B (phải) trong 1 màn hình (.rp-chat-stream)
        Expanded(
          child: ListView(
            controller: _chatScrollCtrl,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            children: [
              // Viên kẹo bối cảnh ở đầu cuộc trò chuyện
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: kSunSoft,
                    borderRadius: BorderRadius.circular(99),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFF2DC9B),
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '📍 $topicTitle',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8A5A00),
                    ),
                  ),
                ),
              ),

              // Hiển thị lần lượt các cặp tin nhắn Bên A & Bên B từ lượt 0.._activeTurnIdx
              for (int i = 0; i <= _activeTurnIdx && i < _turns.length; i++) ...[
                _buildSideAMessageBubble(i, _turns[i]),
                const SizedBox(height: 12),

                if (_turnTranscriptsB.containsKey(i)) ...[
                  _buildSideBRecordedBubble(i, _turns[i]),
                  const SizedBox(height: 14),
                ] else if (i == _currentTargetTurnIdx &&
                    (_recState == ChatRecordState.recording ||
                        _recState == ChatRecordState.processing)) ...[
                  _buildSideBRecordingLiveBubble(_turns[i]),
                  const SizedBox(height: 14),
                ],
              ],
            ],
          ),
        ),

        // 3. Khay Gợi ý trả lời nửa Anh nửa Việt & Nút Micro cố định ở đáy khung chat (.rp-composer)
        _buildStickyChatComposer(),
      ],
    );
  }

  // Bong bóng tin nhắn Bên A (bên trái) kèm nút phát audio câu thoại
  Widget _buildSideAMessageBubble(int idx, RoleplayTurn turn) {
    final isPlaying = _playingTurnIdxA == idx;
    final showVi = _showTranslationByTurnA[idx] ?? false;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFFE2D5FA),
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Text('👨‍🏫', style: TextStyle(fontSize: 17)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: isPlaying
                  ? const LinearGradient(
                      colors: [Color(0xFFF6F2FF), Color(0xFFFFF0F7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: isPlaying ? null : Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(6),
              ),
              border: Border.all(
                color: isPlaying ? kGrape : const Color(0xFFE6DDFA),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isPlaying
                      ? const Color(0xFFD5C6FF)
                      : const Color(0xFFE6DDFA),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thanh phát Audio câu thoại Bên A (.aud)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: kGrapeSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => _playSideAAudio(idx, slow: false),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                            color: kGrape,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: kGrapeDark,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isPlaying
                                ? Icons.volume_up_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildCandyWaveBars(
                          count: 13,
                          progress: isPlaying ? _audioProgressA : 1.0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '0:04',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: kGrapeDark,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Lời thoại tiếng Anh của Bên A
                Text(
                  turn.question,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                    height: 1.38,
                  ),
                ),

                if (showVi && turn.translation.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Color(0xFFE5DCFC),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Text(
                      '🇻🇳 ${turn.translation}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: kMute,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 7),

                // Hàng nút nhỏ: 🐢 0.75x & 👀 Dịch
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _playSideAAudio(idx, slow: true),
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        decoration: BoxDecoration(
                          color: (isPlaying && _isSlowPlayingA)
                              ? kSun
                              : const Color(0xFFF5F1FF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '🐢 0.75x',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (turn.translation.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() {
                          _showTranslationByTurnA[idx] = !showVi;
                        }),
                        child: Container(
                          height: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: showVi ? kSun : const Color(0xFFF5F1FF),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            showVi ? '🇻🇳 Ẩn dịch' : '👀 Dịch',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color:
                                  showVi ? const Color(0xFF5B4100) : kGrapeDark,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 34),
      ],
    );
  }

  // Bong bóng câu nói của Sinh viên (Bên B - bên phải) hiển thị ngay sau khi ghi âm xong
  Widget _buildSideBRecordedBubble(int idx, RoleplayTurn turn) {
    final starter = _getEnglishStarter(turn);
    final rawSpoken = (_turnTranscriptsB[idx] ?? '').trim();
    final fullSpoken = rawSpoken.isNotEmpty ? rawSpoken : turn.suggestedAnswer.trim();
    final startsWithStarter =
        fullSpoken.toLowerCase().startsWith(starter.toLowerCase());
    final restEn = startsWithStarter
        ? fullSpoken.substring(starter.length).trim()
        : fullSpoken;
    final score = _turnScoresB[idx] ?? 0;
    final isPassed = score >= 50;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 34),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isPassed
                    ? const [Color(0xFF42D7B9), Color(0xFF24B89B)]
                    : const [Color(0xFFFF9B6A), Color(0xFFEF6B4A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomLeft: Radius.circular(22),
                bottomRight: Radius.circular(6),
              ),
              boxShadow: [
                BoxShadow(
                  color: isPassed
                      ? const Color(0xFF17947B)
                      : const Color(0xFFC84B2F),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Câu nói của sinh viên (hiển thị chính xác câu nhận diện được từ Micro)
                RichText(
                  text: TextSpan(
                    children: [
                      if (startsWithStarter)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Container(
                            margin: const EdgeInsets.only(right: 5),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              starter,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      TextSpan(
                        text: restEn,
                        style: const TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                if ((_turnAiFeedbackB[idx] ?? '').isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '✨ ${_turnAiFeedbackB[idx]}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],

                // Thanh trạng thái điểm khớp & nút Nói lại ngay trên bong bóng tin nhắn
                Container(
                  padding: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          isPassed ? '🌟 Khớp $score%' : '⚠️ Khớp $score% · Nói lại',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: isPassed ? kMintDark : const Color(0xFFC84B2F),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _playStudentSideBAudio(idx),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                '🔊 Nghe',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          GestureDetector(
                            onTap: () => _retryTurnB(idx),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                '↺ Nói lại',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: kMintSoft,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFFBDEFE4),
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Text('🧑‍🎓', style: TextStyle(fontSize: 17)),
        ),
      ],
    );
  }

  // Bong bóng Bên B đang ghi âm trực tiếp trong khung chat (M09r)
  Widget _buildSideBRecordingLiveBubble(RoleplayTurn turn) {
    final starter = _getEnglishStarter(turn);
    final isProc = _recState == ChatRecordState.processing;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 48),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F3),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomLeft: Radius.circular(22),
                bottomRight: Radius.circular(6),
              ),
              border: Border.all(color: kPeach, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFFFD0DA),
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isProc
                      ? '✨ Đang nhận diện giọng nói (STT)…'
                      : '🔴 Đang thu âm Micro… 00:${_recordSeconds.toString().padLeft(2, '0')} (${(100 * _liveMicAmplitude).round()}%)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: kPeachDark,
                  ),
                ),
                const SizedBox(height: 6),
                _buildCandyWaveBars(
                  count: 14,
                  progress: isProc ? 0.75 : (0.25 + _liveMicAmplitude * 0.75).clamp(0.2, 1.0),
                  activeColor: kPeach,
                ),
                const SizedBox(height: 4),
                Text(
                  '“$starter …”',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: kPeachSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const Text('🎙️', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }

  // Khay gợi ý trả lời nửa Anh – nửa Việt & Nút thu âm cố định ở đáy khung chat (.rp-composer)
  Widget _buildStickyChatComposer() {
    if (_isAllTurnsCompleted && _retryingTurnIdx == null) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: Color(0xFFEDE6FB), width: 2)),
        ),
        child: _buildCt3DButton(
          label: 'Xem tổng kết 3 sao 🏆 ➔',
          styleType: 'mint',
          onTap: () => setState(() => _stage = 1),
        ),
      );
    }

    final turn = _currentTargetTurn;
    final starter = _getEnglishStarter(turn);
    final viRest = _getVietnameseRest(turn);
    final isRecording = _recState == ChatRecordState.recording;
    final isProcessing = _recState == ChatRecordState.processing;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: const Border(
          top: BorderSide(color: Color(0xFFEDE6FB), width: 2),
        ),
        boxShadow: [
          BoxShadow(
            color: kInk.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Hộp gợi ý nửa Anh – nửa Việt cho lượt trả lời hiện tại (.rp-prompt-box)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isRecording
                    ? const [Color(0xFFFFF5F7), Color(0xFFFFFBEB)]
                    : const [Color(0xFFF2FCF9), Color(0xFFFFFBEB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isRecording
                    ? const Color(0xFFFFB8C8)
                    : const Color(0xFF9EE6D4),
                width: 1.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '🧑‍🎓 Gợi ý lượt nói #${_currentTargetTurnIdx + 1} của bạn (Bên B)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: kMintDark,
                      ),
                    ),
                    if (turn.suggestedAnswer.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(
                            () => _showComposerFullEn = !_showComposerFullEn),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: _showComposerFullEn
                                ? kMint
                                : const Color(0xFFF5F1FF),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _showComposerFullEn ? 'Ẩn câu EN' : '📖 Xem câu EN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: _showComposerFullEn
                                  ? Colors.white
                                  : kGrapeDark,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    // Viên kẹo 1-2 từ tiếng Anh đầu
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF52DDC2), kMint],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: const [
                          BoxShadow(
                            color: kMintDark,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        starter,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Các từ còn lại hiển thị gợi ý bằng tiếng Việt
                    Text(
                      '… $viRest',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8A5A00),
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
                if (turn.keywords.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: List.generate(turn.keywords.length, (kIdx) {
                      final kw = turn.keywords[kIdx];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                              color: const Color(0xFFDCCBFF), width: 1.2),
                        ),
                        child: Text(
                          '${kIdx == 0 ? '🔑 ' : ''}$kw',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
                if (_showComposerFullEn && turn.suggestedAnswer.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: kMintSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🇬🇧 “${turn.suggestedAnswer}”',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF158770),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Nút Micro thu âm để gửi tin nhắn giọng nói vào khung chat (.rp-mic-btn)
          ScaleTransition(
            scale: isRecording
                ? _pulseCtrl
                : const AlwaysStoppedAnimation<double>(1.0),
            child: GestureDetector(
              onTap: isProcessing
                  ? null
                  : (isRecording ? _stopAndSubmitRecording : _startRecording),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isRecording
                        ? const [Color(0xFFFFA3B4), kPeach]
                        : const [Color(0xFF52DDC2), kMint],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: isRecording ? kPeachDark : kMintDark,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isProcessing
                          ? 'Đang gửi câu nói vào đoạn chat…'
                          : isRecording
                              ? 'Đang ghi âm… chạm để gửi câu nói'
                              : 'Bấm Micro nói từ “$starter…”',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== M11r: MÀN KẾT QUẢ 3 NGÔI SAO ====================
  Widget _buildResultStageM11r() {
    final scores = _turnScoresB.values.toList();
    final avgScore = scores.isNotEmpty
        ? (scores.reduce((a, b) => a + b) / scores.length).round()
        : 94;
    final stars = avgScore >= 85 ? 3 : (avgScore >= 60 ? 2 : 1);
    final totalKws =
        _turns.fold<int>(0, (sum, t) => sum + t.keywords.length);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(3, (i) {
                    final active = i < stars;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Opacity(
                        opacity: active ? 1.0 : 0.3,
                        child: Text(
                          '⭐',
                          style: TextStyle(fontSize: i == 1 ? 42 : 34),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Column(
                    children: [
                      _buildMascotAvatar(size: 90),
                      const SizedBox(height: 10),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '$avgScore',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                                letterSpacing: -1.5,
                              ),
                            ),
                            const TextSpan(
                              text: '%',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: kMute,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFEADFFF),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Đối đáp tự nhiên quá! 🎭',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildStatPill('💬 ${_turns.length}/${_turns.length} lượt'),
                    _buildStatPill('🔑 $totalKws/$totalKws từ'),
                    _buildStatPill('☁️ R2 Audio'),
                  ],
                ),
                const SizedBox(height: 16),
                ...List.generate(_turns.length, (i) {
                  final t = _turns[i];
                  final starter = _getEnglishStarter(t);
                  final pills = [starter, ...t.keywords.take(2)];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFEFE9FB),
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: kMint,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: pills.map((p) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kMintSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  p,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: kMintDark,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _playSideAAudio(i, slow: false),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: kGrapeSoft,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.play_arrow_rounded,
                                color: kGrape, size: 18),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
          child: Column(
            children: [
              _buildCt3DButton(
                label: 'Hoàn tất ✨',
                styleType: 'grape',
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() => _stage = 0),
                child: const Text(
                  '↺ Xem lại đoạn chat',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: kMute,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== SHARED CANDY HELPERS ====================
  Widget _buildMascotAvatar({required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 5),
        boxShadow: [
          BoxShadow(
            color: kGrape.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/mascot.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: kGrapeSoft,
            alignment: Alignment.center,
            child: Text('🎭', style: TextStyle(fontSize: size * 0.48)),
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill(String text) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFEFE9FB),
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: kInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCandyWaveBars({
    required int count,
    required double progress,
    Color? activeColor,
  }) {
    return SizedBox(
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final isOn = (i / count) < progress;
          final h = 6.0 + ((math.sin((i + 1) * 1.7) * 12).abs());
          return Container(
            width: 4.5,
            height: h.clamp(6.0, 19.0),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: isOn
                  ? LinearGradient(
                      colors: activeColor != null
                          ? [kPink, activeColor]
                          : const [kPink, kGrape],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : null,
              color: isOn ? null : kGrape.withValues(alpha: 0.2),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCtIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFFECE6F8),
              offset: Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: kMute, size: 19),
      ),
    );
  }

  Widget _buildCt3DButton({
    required String label,
    required String styleType,
    required VoidCallback onTap,
  }) {
    List<Color> grad;
    Color shadow;
    if (styleType == 'mint') {
      grad = const [Color(0xFF52DDC2), kMint];
      shadow = kMintDark;
    } else if (styleType == 'peach') {
      grad = const [Color(0xFFFFA3B4), kPeach];
      shadow = kPeachDark;
    } else {
      grad = const [Color(0xFFA084FF), kGrape];
      shadow = const Color(0xFF5A3FCB);
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: grad,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
