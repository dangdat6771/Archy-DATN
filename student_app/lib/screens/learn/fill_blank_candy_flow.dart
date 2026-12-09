import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import '../../widgets/candy_exercise_helpers.dart';
import 'listening_exercise_screen.dart' show TranscriptSentence;

class FillBlankCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final List<ExerciseQuestion> questions;
  final List<TranscriptSentence> sentencesEn;
  final List<TranscriptSentence> sentencesVi;
  final Duration totalDuration;
  final String? audioUrl;

  const FillBlankCandyFlow({
    super.key,
    this.exercise,
    this.prototypeLesson,
    required this.questions,
    required this.sentencesEn,
    required this.sentencesVi,
    required this.totalDuration,
    this.audioUrl,
  });

  @override
  State<FillBlankCandyFlow> createState() => _FillBlankCandyFlowState();
}

class _FillBlankCandyFlowState extends State<FillBlankCandyFlow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Candy Pastel Colors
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

  static const List<Color> _beadColors = [
    Color(0xFF8B6CF6),
    Color(0xFFFF8BC8),
    Color(0xFF6BC4FF),
    Color(0xFF34CDB0),
    Color(0xFFFFC84A),
    Color(0xFFFF8BA0),
    Color(0xFFA88BFF),
  ];

  final AudioPlayer _player = AudioPlayer();
  late AnimationController _floatCtrl;
  Timer? _simTimer;

  // Stage: 0 = M07a (Intro), 1 = M07b..e (Quiz), 2 = M11b (Result)
  int _stage = 0;

  // Quiz indices
  List<int> _activeQueue = []; // Cho phép luyện toàn bộ hoặc chỉ luyện câu sai
  int _queuePos = 0;
  int get _qIdx => _activeQueue.isNotEmpty ? _activeQueue[_queuePos] : 0;

  // Per-question state
  final Map<int, List<String?>> _slotValuesByQ = {};
  final Map<int, List<bool>> _slotOkByQ = {};
  final Map<int, List<String>> _wordPoolByQ = {};
  int _activeSlot = 0;
  bool _showViMeaning = false;
  bool _hasCheckedCurrent = false;
  bool _showFeedbackSheet = false;
  int _streak = 0;

  // Audio segment state
  bool _isPlaying = false;
  bool _isSlow = false; // false = 1.0x, true = 0.75x
  double _segProgress = 0.0;
  int _currentListens = 0;
  int _totalListens = 0;
  int _slowUses = 0;
  bool _isSubmitting = false;
  bool _syncSaved = false;
  String? _syncError;
  String? _lastSubmissionId;
  String? _sessionAttemptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _initQuestionData();
    _initAudioPlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initDraftSession());
  }

  Future<void> _initDraftSession() async {
    final exId = widget.exercise?.id ?? '';
    if (exId.isEmpty) return;
    final snap = await AttemptSessionService.instance.startOrResume(exerciseId: exId);
    if (!mounted || snap == null) return;
    _sessionAttemptId = snap.id;

    if (snap.resumable && snap.hasProgress) {
      final action = await showCandyResumeDialog(
        context,
        answeredCount: snap.answeredCount,
        totalItems: snap.totalItems > 0 ? snap.totalItems : widget.questions.length,
        allAnswered: snap.allAnswered,
      );
      if (!mounted) return;
      if (action == CandyResumeAction.restart) {
        final fresh = await AttemptSessionService.instance.startOrResume(
          exerciseId: exId,
          forceRestart: true,
        );
        if (mounted) {
          setState(() {
            _sessionAttemptId = fresh?.id;
            _initQuestionData();
            _stage = 0;
            _queuePos = 0;
          });
        }
        return;
      }

      setState(() {
        for (int i = 0; i < widget.questions.length; i++) {
          final q = widget.questions[i];
          final qid = q.qid.isNotEmpty ? q.qid : 'q${i + 1}';
          final saved = snap.answersByQid[qid];
          if (saved != null && saved.answer['values'] is List) {
            final vals = (saved.answer['values'] as List).map((e) => e.toString()).toList();
            final curSlots = _slotValuesByQ[i];
            if (curSlots != null) {
              for (int b = 0; b < curSlots.length && b < vals.length; b++) {
                curSlots[b] = vals[b];
              }
            }
          }
        }
        _stage = 1;
        if (widget.questions.isNotEmpty) {
          _queuePos = snap.currentIndex.clamp(0, widget.questions.length - 1);
        }
      });

      if (action == CandyResumeAction.submitNow) {
        await _submitAndShowResult();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _stopPlayback();
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty && _stage != 2) {
        AttemptSessionService.instance.flush(
          exerciseId: exId,
          attemptId: _sessionAttemptId,
          currentIndex: _queuePos,
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _simTimer?.cancel();
    _floatCtrl.dispose();
    _player.dispose();
    super.dispose();
  }

  void _initQuestionData() {
    final total = widget.questions.length;
    _activeQueue = List.generate(total, (i) => i);
    _queuePos = 0;

    // Thu thập tất cả đáp án trong bài để làm nguồn từ gây nhiễu tự nhiên
    final allAnswers = <String>{};
    for (final q in widget.questions) {
      for (final a in q.correctAnswers) {
        if (a.trim().isNotEmpty) allAnswers.add(a.trim());
      }
    }

    const fallbackDistractors = [
      'modern',
      'wooden',
      'tower',
      'boats',
      'glass',
      'concrete',
      'buildings',
      'smoke',
      'wind',
      'stone',
      'arches',
      'gardens',
    ];

    for (int i = 0; i < total; i++) {
      final q = widget.questions[i];
      final blankCount = _getBlankCount(q);
      _slotValuesByQ[i] = List<String?>.filled(blankCount, null);

      // Xây dựng khay từ vựng (Candy Word Pool) cho câu i
      final pool = <String>[];
      for (final ans in q.correctAnswers) {
        final trimmed = ans.trim();
        if (trimmed.isNotEmpty && !pool.contains(trimmed)) {
          pool.add(trimmed);
        }
      }
      // Nếu question.options có sẵn danh sách từ (do backend/admin truyền)
      for (final opt in q.options) {
        final trimmed = opt.trim();
        if (trimmed.isNotEmpty && !pool.contains(trimmed)) {
          pool.add(trimmed);
        }
      }
      // Bổ sung từ gây nhiễu để khay luôn có 4–5 viên kẹo từ vựng
      final targetPoolSize = blankCount >= 2 ? 5 : 4;
      for (final d in allAnswers) {
        if (pool.length >= targetPoolSize) break;
        if (!pool.any((w) => w.toLowerCase() == d.toLowerCase())) {
          pool.add(d);
        }
      }
      for (final d in fallbackDistractors) {
        if (pool.length >= targetPoolSize) break;
        if (!pool.any((w) => w.toLowerCase() == d.toLowerCase())) {
          pool.add(d);
        }
      }

      // Xáo trộn vị trí nhẹ nhàng nhưng cố định theo câu để sinh viên dễ nhìn
      final seeded = List<String>.from(pool);
      final rng = math.Random(i * 37 + 13);
      seeded.shuffle(rng);
      _wordPoolByQ[i] = seeded;
    }
  }

  void _initAudioPlayer() {
    SmoothAudioService.configurePlayer(_player);
    SmoothAudioService.prefetch(widget.audioUrl);
    _player.onPositionChanged.listen((pos) {
      if (!mounted || !_isPlaying) return;
      final seg = _getCurrentSegment();
      final segDur = math.max(1000, seg.endMs - seg.startMs);
      final elapsed = pos.inMilliseconds - seg.startMs;
      final p = (elapsed / segDur).clamp(0.0, 1.0);
      setState(() => _segProgress = p);

      if (pos.inMilliseconds >= seg.endMs) {
        _finishSegmentPlayback();
      }
    });

    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      _finishSegmentPlayback();
    });
  }

  int _getBlankCount(ExerciseQuestion q) {
    final byPrompt = '___'.allMatches(q.prompt).length;
    if (byPrompt > 0) return byPrompt.clamp(1, 2);
    if (q.correctAnswers.length > 1) return q.correctAnswers.length.clamp(1, 2);
    return 1;
  }

  TranscriptSentence _getSegmentAt(int index) {
    if (index >= 0 && index < widget.sentencesEn.length) {
      return widget.sentencesEn[index];
    }
    final totalMs = widget.totalDuration.inMilliseconds > 0
        ? widget.totalDuration.inMilliseconds
        : 28000;
    final count = math.max(1, widget.questions.length);
    final step = (totalMs / count).round();
    final start = index * step;
    final end = (index == count - 1) ? totalMs : (start + step);
    return TranscriptSentence(
      index: index,
      speaker: '',
      text: widget.questions[index].prompt,
      fullLine: widget.questions[index].prompt,
      startMs: start,
      endMs: end,
    );
  }

  TranscriptSentence _getCurrentSegment() => _getSegmentAt(_qIdx);

  String _getVietnameseMeaning(int index) {
    final q = widget.questions[index];
    if (q.promptVi != null && q.promptVi!.trim().isNotEmpty) {
      return q.promptVi!.trim();
    }
    if (q.explanation.trim().isNotEmpty) {
      return q.explanation.replaceFirst(RegExp(r'^Dịch nghĩa:\s*', caseSensitive: false), '').trim();
    }
    if (index >= 0 && index < widget.sentencesVi.length) {
      return widget.sentencesVi[index].fullLine;
    }
    return 'Nghe kỹ đoạn phát âm và kéo từ phù hợp vào ô trống.';
  }

  String _formatMmSs(int ms) {
    final totalSec = math.max(0, (ms / 1000).round());
    final m = (totalSec ~/ 60).toString();
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatTwoDigitMmSs(int ms) {
    final totalSec = math.max(0, (ms / 1000).round());
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _playCurrentSegment() async {
    _simTimer?.cancel();
    final seg = _getCurrentSegment();
    final rate = _isSlow ? 0.75 : 1.0;

    setState(() {
      _isPlaying = true;
      _segProgress = 0.0;
      if (_isSlow) _slowUses++;
    });

    final url = widget.audioUrl;
    if (url != null && url.trim().isNotEmpty) {
      try {
        final target = Duration(milliseconds: seg.startMs);
        await SmoothAudioService.playFrom(
          _player,
          url,
          position: target,
          rate: rate,
        );
        return;
      } catch (_) {
        // Fallback sang bộ đếm thời gian mượt nếu file audio offline
      }
    }

    // Fallback mô phỏng sóng âm theo đúng thời lượng đoạn cắt
    final segMs = math.max(2500, seg.endMs - seg.startMs);
    final scaledMs = (segMs / rate).round();
    const tickMs = 60;
    int elapsed = 0;
    _simTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      elapsed += tickMs;
      final p = (elapsed / scaledMs).clamp(0.0, 1.0);
      setState(() => _segProgress = p);
      if (p >= 1.0) {
        timer.cancel();
        _finishSegmentPlayback();
      }
    });
  }

  Future<void> _stopPlayback({bool resetProgress = false}) async {
    _simTimer?.cancel();
    try {
      await _player.pause();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      if (resetProgress) _segProgress = 0.0;
    });
  }

  Future<void> _finishSegmentPlayback() async {
    _simTimer?.cancel();
    try {
      await _player.pause();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _segProgress = 1.0;
      _currentListens++;
      _totalListens++;
    });
  }

  void _toggleSlowRate() {
    setState(() {
      _isSlow = !_isSlow;
    });
    if (_isPlaying) {
      _playCurrentSegment();
    }
  }

  void _persistCurrentSlotsDraft() {
    final exId = widget.exercise?.id ?? '';
    if (exId.isEmpty || _qIdx >= widget.questions.length) return;
    final q = widget.questions[_qIdx];
    final slots = _slotValuesByQ[_qIdx] ?? const [];
    final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
    final cleanVals = slots.map((w) => (w ?? '').trim()).toList();
    AttemptSessionService.instance.saveAnswer(
      exerciseId: exId,
      attemptId: _sessionAttemptId,
      qid: qid,
      answer: {'value': cleanVals.join(', '), 'values': cleanVals},
      currentIndex: _queuePos,
    );
  }

  void _assignWordToSlot(String word, int targetSlot) {
    if (_hasCheckedCurrent) return;
    final slots = _slotValuesByQ[_qIdx]!;
    if (targetSlot < 0 || targetSlot >= slots.length) return;

    setState(() {
      // Nếu từ này đang nằm ở một ô khác thì gỡ ra trước
      final existingIdx = slots.indexOf(word);
      if (existingIdx != -1) {
        slots[existingIdx] = null;
      }
      slots[targetSlot] = word;

      // Nhảy sang ô trống tiếp theo nếu có
      final nextEmpty = slots.indexWhere((w) => w == null || w.isEmpty);
      _activeSlot = nextEmpty != -1 ? nextEmpty : targetSlot;
    });
    _persistCurrentSlotsDraft();
  }

  void _clearSlot(int slotIdx) {
    if (_hasCheckedCurrent) return;
    final slots = _slotValuesByQ[_qIdx]!;
    if (slotIdx < 0 || slotIdx >= slots.length) return;
    setState(() {
      slots[slotIdx] = null;
      _activeSlot = slotIdx;
    });
    _persistCurrentSlotsDraft();
  }

  String _norm(String s) {
    return s
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  bool _isSlotMatch(String studentWord, ExerciseQuestion q, int slotIdx) {
    final normStudent = _norm(studentWord);
    if (normStudent.isEmpty) return false;
    if (slotIdx < q.correctAnswers.length) {
      if (_norm(q.correctAnswers[slotIdx]) == normStudent) return true;
    } else if (q.correctAnswers.isNotEmpty) {
      if (_norm(q.correctAnswers.first) == normStudent) return true;
    }
    // Hỗ trợ các biến thể đáp án hợp lệ (acceptedVariants, VD: metres / meters)
    if (q.acceptedVariants.any((v) => _norm(v) == normStudent)) {
      return true;
    }
    return false;
  }

  void _checkCurrentAnswer() {
    if (_hasCheckedCurrent) return;
    final q = widget.questions[_qIdx];
    final slots = _slotValuesByQ[_qIdx]!;
    if (slots.any((w) => w == null || w.trim().isEmpty)) return;

    _stopPlayback();

    final okList = List<bool>.generate(
      slots.length,
      (b) => _isSlotMatch(slots[b] ?? '', q, b),
    );
    final allOk = okList.every((x) => x);

    setState(() {
      _slotOkByQ[_qIdx] = okList;
      _hasCheckedCurrent = true;
      _showFeedbackSheet = true;
      _streak = allOk ? (_streak + 1) : 0;
    });

    final exId = widget.exercise?.id ?? '';
    if (exId.isNotEmpty) {
      final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
      final cleanVals = slots.map((w) => (w ?? '').trim()).toList();
      AttemptSessionService.instance.saveAnswer(
        exerciseId: exId,
        attemptId: _sessionAttemptId,
        qid: qid,
        answer: {'value': cleanVals.join(', '), 'values': cleanVals},
        currentIndex: _queuePos,
      );
    }
  }

  void _goToNextOrResult() {
    setState(() {
      _showFeedbackSheet = false;
    });

    if (_queuePos < _activeQueue.length - 1) {
      setState(() {
        _queuePos++;
        _activeSlot = 0;
        _hasCheckedCurrent = false;
        _showViMeaning = false;
        _currentListens = 0;
        _segProgress = 0.0;
      });
    } else {
      _submitAndShowResult();
    }
  }

  Future<void> _submitAndShowResult() async {
    _stopPlayback(resetProgress: true);
    setState(() => _isSubmitting = true);

    if (widget.exercise != null) {
      try {
        final submissionAnswers = <Map<String, dynamic>>[];
        for (int i = 0; i < widget.questions.length; i++) {
          final q = widget.questions[i];
          final slots = _slotValuesByQ[i] ?? [];
          final cleanVals = slots.map((w) => (w ?? '').trim()).toList();
          submissionAnswers.add({
            'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
            'value': cleanVals.join(', '),
            'values': cleanVals,
          });
        }

        _lastSubmissionId ??= 'sub_${DateTime.now().millisecondsSinceEpoch}';
        if (_sessionAttemptId != null && _sessionAttemptId!.isNotEmpty) {
          await AttemptSessionService.instance.submit(
            exerciseId: widget.exercise!.id,
            attemptId: _sessionAttemptId!,
          );
        } else {
          await ApiClient().post(
            ApiEndpoints.listeningAttempt,
            body: {
              'exerciseId': widget.exercise!.id,
              'submissionId': _lastSubmissionId,
              'answers': submissionAnswers,
            },
          );
        }

        if (mounted) {
          await context.read<ProgressProvider>().loadDashboard();
          _syncSaved = true;
          _syncError = null;
        }
      } catch (e) {
        debugPrint('Lỗi nộp bài nghe điền từ: $e');
        _syncSaved = false;
        _syncError = e.toString().replaceFirst('ApiException: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _stage = 2; // M11b Result View
    });
  }

  Future<void> _retrySyncToServer() async {
    if (widget.exercise == null) return;
    setState(() => _syncError = null);
    try {
      final submissionAnswers = <Map<String, dynamic>>[];
      for (int i = 0; i < widget.questions.length; i++) {
        final q = widget.questions[i];
        final slots = _slotValuesByQ[i] ?? [];
        final cleanVals = slots.map((w) => (w ?? '').trim()).toList();
        submissionAnswers.add({
          'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
          'value': cleanVals.join(', '),
          'values': cleanVals,
        });
      }
      await ApiClient().post(
        ApiEndpoints.listeningAttempt,
        body: {
          'exerciseId': widget.exercise!.id,
          'submissionId':
              _lastSubmissionId ?? 'sub_${DateTime.now().millisecondsSinceEpoch}',
          'answers': submissionAnswers,
        },
      );
      if (mounted) {
        await context.read<ProgressProvider>().loadDashboard();
        setState(() {
          _syncSaved = true;
          _syncError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _syncSaved = false;
          _syncError = e.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  void _restartAll() {
    final total = widget.questions.length;
    setState(() {
      for (int i = 0; i < total; i++) {
        final blankCount = _getBlankCount(widget.questions[i]);
        _slotValuesByQ[i] = List<String?>.filled(blankCount, null);
      }
      _slotOkByQ.clear();
      _activeQueue = List.generate(total, (i) => i);
      _queuePos = 0;
      _activeSlot = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
      _showViMeaning = false;
      _currentListens = 0;
      _totalListens = 0;
      _slowUses = 0;
      _streak = 0;
      _stage = 1;
    });
  }

  void _retryWrongQuestions(List<int> wrongIndices) {
    if (wrongIndices.isEmpty) return;
    setState(() {
      for (final idx in wrongIndices) {
        final blankCount = _getBlankCount(widget.questions[idx]);
        _slotValuesByQ[idx] = List<String?>.filled(blankCount, null);
        _slotOkByQ.remove(idx);
      }
      _activeQueue = List<int>.from(wrongIndices);
      _queuePos = 0;
      _activeSlot = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
      _showViMeaning = false;
      _currentListens = 0;
      _stage = 1;
    });
  }

  int get _answeredQuestionsCount {
    int count = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final slots = _slotValuesByQ[i];
      if (slots != null && slots.any((w) => w != null && w.trim().isNotEmpty)) {
        count++;
      }
    }
    return count;
  }

  Future<void> _handleExitRequest() async {
    final answered = _answeredQuestionsCount;
    final total = widget.questions.length;
    if (_stage == 2 || answered == 0) {
      await _stopPlayback();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final action = await showCandyPauseExitSheet(
      context,
      answeredCount: answered,
      totalItems: total,
    );
    if (!mounted) return;
    if (action == CandyExitAction.submitNow) {
      await _submitAndShowResult();
      return;
    }
    if (action == CandyExitAction.exit) {
      await _stopPlayback();
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty) {
        await AttemptSessionService.instance.flush(
          exerciseId: exId,
          attemptId: _sessionAttemptId,
          currentIndex: _queuePos,
        );
      }
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldConfirmExit = _stage == 1 && _answeredQuestionsCount > 0;
    return PopScope(
      canPop: !shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleExitRequest();
      },
      child: Container(
        decoration: const BoxDecoration(
          color: kBg,
          gradient: RadialGradient(
            center: Alignment(-0.75, -0.85),
            radius: 1.4,
            colors: [
              Color(0xFFFFEEF4),
              Color(0xFFF3EEFF),
              Color(0xFFFBF9FF),
            ],
          ),
        ),
        child: _stage == 0
            ? _buildM07aIntroScreen(context)
            : _stage == 1
                ? _buildM07bQuizScreen(context)
                : _buildM11bResultScreen(context),
      ),
    );
  }

  // ===========================================================================
  // M07a · MÀN HÌNH BẮT ĐẦU (MASCOT + 7 HẠT CÂU CẮT TỪ AUDIO CHỦ ĐỀ)
  // ===========================================================================
  Widget _buildM07aIntroScreen(BuildContext context) {
    final totalQuestions = widget.questions.length;
    final totalBlanks = widget.questions.fold<int>(
      0,
      (sum, q) => sum + _getBlankCount(q),
    );
    final rawTitle = widget.exercise?.title ??
        widget.prototypeLesson?.title ??
        'Dragon Bridge';
    final cleanTitle = rawTitle
        .replaceFirst(RegExp(r'^Nghe và điền từ\s*[-·]\s*', caseSensitive: false), '')
        .trim();

    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildCandyIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
                  ],
                ),
                child: const Center(
                  child: Text('🐉', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero Mascot Card
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kGrape.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned(
                        top: 4,
                        left: 12,
                        child: Text('✨', style: TextStyle(fontSize: 18)),
                      ),
                      const Positioned(
                        top: 28,
                        right: 16,
                        child: Text('🎵', style: TextStyle(fontSize: 16)),
                      ),
                      const Positioned(
                        bottom: 48,
                        left: 18,
                        child: Text('💜', style: TextStyle(fontSize: 15)),
                      ),
                      Column(
                        children: [
                          // Mascot Circle
                          AnimatedBuilder(
                            animation: _floatCtrl,
                            builder: (ctx, child) {
                              return Transform.translate(
                                offset: Offset(0, -4 * _floatCtrl.value),
                                child: child,
                              );
                            },
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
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
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Text('🦉', style: TextStyle(fontSize: 54)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Speech bubble
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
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
                              'Nghe rồi kéo từ vào ô nhé! 🎧',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: kGrapeDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Text(
                            cleanTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // 3 mini tags
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _buildMiniHeroTag('🎬 $totalQuestions câu'),
                              _buildMiniHeroTag('🧩 $totalBlanks ô trống'),
                              _buildMiniHeroTag('⏱ 3 phút'),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Audio Cut Beads Bar (🎧 ✂️ 1 2 3 4 5 6 7)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: kGrapeSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Center(
                          child: Text('🎧', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text('✂️', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            math.min(7, math.max(1, totalQuestions)),
                            (i) {
                              final c = _beadColors[i % _beadColors.length];
                              return Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3 Feature Tiles (🎧 Nghe câu · 🐢 Nghe chậm · 🧲 Kéo thả từ)
                Row(
                  children: [
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🎧',
                        bg: kGrapeSoft,
                        label: 'Nghe câu',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🐢',
                        bg: kSunSoft,
                        label: 'Nghe chậm',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🧲',
                        bg: kMintSoft,
                        label: 'Kéo thả từ',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Bottom 3D Button
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: _buildCandy3DButton(
            label: 'Bắt đầu 🚀',
            onTap: () {
              setState(() {
                _stage = 1;
                _queuePos = 0;
                _activeSlot = 0;
                _hasCheckedCurrent = false;
                _showFeedbackSheet = false;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMiniHeroTag(String text) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: kGrapeDark,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required String emoji,
    required Color bg,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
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

  // ===========================================================================
  // M07b + M07c + M07d + M07e · MÀN HÌNH NGHE TỪNG CÂU & KÉO TỪ VÀO CHỖ TRỐNG
  // ===========================================================================
  Widget _buildM07bQuizScreen(BuildContext context) {
    final q = widget.questions[_qIdx];
    final seg = _getCurrentSegment();
    final slots = _slotValuesByQ[_qIdx]!;
    final slotOks = _slotOkByQ[_qIdx];
    final pool = _wordPoolByQ[_qIdx] ?? const [];
    final allFilled = slots.every((w) => w != null && w.trim().isNotEmpty);
    final totalInQueue = math.max(1, _activeQueue.length);
    final progressRatio = ((_queuePos + 1) / totalInQueue).clamp(0.0, 1.0);
    final segDurMs = math.max(1000, seg.endMs - seg.startMs);
    final curElapsedMs = (_segProgress * segDurMs).round();

    final allCurrentCorrect =
        slotOks != null && slotOks.isNotEmpty && slotOks.every((x) => x);

    return Stack(
      children: [
        Column(
          children: [
            // 1. Top Progress Track Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              child: Row(
                children: [
                  _buildCandyIconButton(
                    icon: Icons.close_rounded,
                    onTap: _handleExitRequest,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECE6FB),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progressRatio,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFA88BFF),
                                  kGrape,
                                  kPink,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '${_queuePos + 1}/$totalInQueue',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: kGrape,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Main Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  6,
                  20,
                  _showFeedbackSheet ? 260 : 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sân khấu Audio của riêng câu hiện tại
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kGrape.withValues(alpha: 0.18),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Top chips: ✂️ 00:00–00:04 & 🎧 lượt nghe
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                height: 28,
                                padding: const EdgeInsets.symmetric(horizontal: 11),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text('✂️', style: TextStyle(fontSize: 12)),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${_formatTwoDigitMmSs(seg.startMs)}–${_formatTwoDigitMmSs(seg.endMs)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: kGrapeDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                height: 28,
                                padding: const EdgeInsets.symmetric(horizontal: 11),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Center(
                                  child: Text(
                                    '🎧 $_currentListens',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: kGrapeDark,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          // Big 3D Round Play Button
                          GestureDetector(
                            onTap: () {
                              if (_isPlaying) {
                                _stopPlayback();
                              } else {
                                _playCurrentSegment();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const RadialGradient(
                                  center: Alignment(-0.3, -0.35),
                                  radius: 0.9,
                                  colors: [
                                    Color(0xFFB9A3FF),
                                    kGrape,
                                    kGrapeDark,
                                  ],
                                ),
                                boxShadow: [
                                  const BoxShadow(
                                    color: Color(0xFF5A3FCB),
                                    offset: Offset(0, 6),
                                  ),
                                  BoxShadow(
                                    color: kGrape.withValues(alpha: 0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 42,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Candy Pill Waveform (22 bars)
                          SizedBox(
                            height: 30,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(22, (i) {
                                final active = (i / 22) < _segProgress;
                                final h = 8.0 +
                                    (math.sin((i + 1) * 1.7 + _qIdx).abs() * 18.0) +
                                    ((i * 5) % 4);
                                return Container(
                                  width: 7,
                                  height: h.clamp(8.0, 30.0),
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    gradient: active
                                        ? const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [kPink, kGrape],
                                          )
                                        : null,
                                    color: active
                                        ? null
                                        : kGrape.withValues(alpha: 0.22),
                                  ),
                                );
                              }),
                            ),
                          ),

                          const SizedBox(height: 4),
                          Text(
                            '${_formatMmSs(curElapsedMs)} / ${_formatMmSs(segDurMs)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: kMute,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // 2 Cute Pill Controls: ↺ Nghe lại & 🐢 Chậm 0.75x
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildAudioControlPill(
                                iconWidget: const Icon(
                                  Icons.replay_rounded,
                                  size: 17,
                                  color: kGrape,
                                ),
                                iconBg: kGrapeSoft,
                                label: 'Nghe lại',
                                isActive: false,
                                onTap: _playCurrentSegment,
                              ),
                              const SizedBox(width: 10),
                              _buildAudioControlPill(
                                iconWidget: const Text(
                                  '🐢',
                                  style: TextStyle(fontSize: 15),
                                ),
                                iconBg: _isSlow ? Colors.white : kSunSoft,
                                label: 'Chậm',
                                badgeText: '0.75x',
                                isActive: _isSlow,
                                onTap: _toggleSlowRate,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Thẻ câu có ô thả từ (Drop Target Card)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: _hasCheckedCurrent
                                    ? (allCurrentCorrect
                                        ? const Color(0xFFBDEFE4)
                                        : const Color(0xFFFFD0DA))
                                    : const Color(0xFFEFE9FB),
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 34),
                                child: _buildInteractiveSentenceWithDropSlots(q),
                              ),
                              if (_showViMeaning) ...[
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kSkySoft,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    '💡 ${_getVietnameseMeaning(_qIdx)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2A6C96),
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Sticker Câu X
                        Positioned(
                          top: -12,
                          left: 16,
                          child: Transform.rotate(
                            angle: -0.06,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _hasCheckedCurrent
                                    ? (allCurrentCorrect ? kMint : kPeach)
                                    : kSun,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: _hasCheckedCurrent
                                        ? (allCurrentCorrect ? kMintDark : kPeachDark)
                                        : kSunDark,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Text(
                                'Câu ${_qIdx + 1}${_hasCheckedCurrent && allCurrentCorrect ? " ✓" : ""}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: _hasCheckedCurrent
                                      ? Colors.white
                                      : const Color(0xFF5B4100),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Nút 👀 xem nghĩa tiếng Việt
                        Positioned(
                          top: 12,
                          right: 12,
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _showViMeaning = !_showViMeaning),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _showViMeaning ? kSky : kSkySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Text('👀', style: TextStyle(fontSize: 16)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Khay viên kẹo từ vựng để KÉO THẢ vào ô trống (Candy Word Tray)
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFE2D9FA),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '🧲 Kéo từ thả vào ô trống',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: kMute,
                                ),
                              ),
                              Text(
                                allFilled
                                    ? 'Đã điền đủ ✨'
                                    : (slots.length > 1
                                        ? 'Đang chọn ô số ${_activeSlot + 1}'
                                        : 'Chạm hoặc kéo vào ô ①'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: kGrape,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: List.generate(pool.length, (i) {
                              final word = pool[i];
                              final isUsed = slots.contains(word);
                              return _buildDraggableWordChip(
                                word: word,
                                colorIndex: i,
                                isUsed: isUsed,
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. Bottom Check Button
            if (!_showFeedbackSheet)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                child: _buildCandy3DButton(
                  label: 'Kiểm tra ✨',
                  enabled: allFilled && !_hasCheckedCurrent,
                  onTap: _checkCurrentAnswer,
                ),
              ),
          ],
        ),

        // 4. Dim overlay + M07d / M07e Feedback Bottom Sheet
        if (_showFeedbackSheet) ...[
          Positioned.fill(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                color: kInk.withValues(alpha: 0.22),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildCandyFeedbackSheet(q),
          ),
        ],
      ],
    );
  }

  Widget _buildAudioControlPill({
    required Widget iconWidget,
    required Color iconBg,
    required String label,
    String? badgeText,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 42,
        padding: const EdgeInsets.only(left: 6, right: 14),
        decoration: BoxDecoration(
          color: isActive ? kSun : Colors.white,
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: isActive ? kSunDark : const Color(0xFFE3DAF7),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Center(child: iconWidget),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isActive ? const Color(0xFF5B4100) : kInk,
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white : kSunSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: kSunDark,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveSentenceWithDropSlots(ExerciseQuestion q) {
    final parts = q.prompt.split('___');
    final slots = _slotValuesByQ[_qIdx]!;
    final slotOks = _slotOkByQ[_qIdx];

    final spans = <InlineSpan>[];
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(
          TextSpan(
            text: parts[i],
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w700,
              color: kInk,
              height: 2.0,
            ),
          ),
        );
      }

      if (i < parts.length - 1 && i < slots.length) {
        final bIdx = i;
        final currentVal = slots[bIdx];
        final isSlotChecked = _hasCheckedCurrent && slotOks != null && bIdx < slotOks.length;
        final isSlotOk = isSlotChecked ? slotOks[bIdx] : false;

        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: DragTarget<String>(
              onWillAcceptWithDetails: (details) => !_hasCheckedCurrent,
              onAcceptWithDetails: (details) {
                _assignWordToSlot(details.data, bIdx);
              },
              builder: (context, candidateData, rejectedData) {
                final isHovering = candidateData.isNotEmpty;
                final isSecond = bIdx == 1;
                final hasWord = currentVal != null && currentVal.isNotEmpty;
                final isSelectedSlot = !_hasCheckedCurrent && _activeSlot == bIdx && !hasWord;

                Color bg = isSecond ? const Color(0xFFFFF0F7) : kGrapeSoft;
                Color border = isSecond ? const Color(0xFFFFB8DC) : const Color(0xFFC7B6FF);
                Color textCol = isSecond ? const Color(0xFFC83E8B) : kGrapeDark;
                Color badgeCol = isSecond ? kPink : kGrape;

                if (isSlotChecked) {
                  if (isSlotOk) {
                    bg = kMintSoft;
                    border = kMint;
                    textCol = kMintDark;
                    badgeCol = kMint;
                  } else {
                    bg = kPeachSoft;
                    border = kPeach;
                    textCol = kPeachDark;
                    badgeCol = kPeach;
                  }
                } else if (isHovering || isSelectedSlot) {
                  bg = Colors.white;
                  border = isSecond ? kPink : kGrape;
                } else if (hasWord) {
                  bg = Colors.white;
                  border = isSecond ? kPink : kGrape;
                }

                final displayWord = isSlotChecked && isSlotOk && bIdx < q.correctAnswers.length
                    ? q.correctAnswers[bIdx]
                    : (currentVal ?? '');

                return GestureDetector(
                  onTap: () {
                    if (_hasCheckedCurrent) return;
                    if (hasWord) {
                      _clearSlot(bIdx);
                    } else {
                      setState(() => _activeSlot = bIdx);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
                    padding: const EdgeInsets.only(left: 6, right: 11, top: 5, bottom: 5),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: border,
                        width: (isHovering || isSelectedSlot || hasWord || isSlotChecked) ? 2.2 : 1.8,
                      ),
                      boxShadow: isHovering
                          ? [
                              BoxShadow(
                                color: badgeCol.withValues(alpha: 0.28),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: badgeCol,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${bIdx + 1}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          displayWord.isNotEmpty ? displayWord : 'Kéo vào',
                          style: TextStyle(
                            fontSize: displayWord.isNotEmpty ? 15.5 : 12,
                            fontWeight: FontWeight.w800,
                            color: displayWord.isNotEmpty
                                ? textCol
                                : textCol.withValues(alpha: 0.55),
                            decoration: (isSlotChecked && !isSlotOk)
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (!_hasCheckedCurrent && hasWord) ...[
                          const SizedBox(width: 5),
                          Container(
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              color: isSecond ? const Color(0xFFFFE6F3) : kGrapeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.close_rounded,
                                size: 11,
                                color: textCol,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      }
    }

    return RichText(
      text: TextSpan(children: spans),
    );
  }

  Widget _buildDraggableWordChip({
    required String word,
    required int colorIndex,
    required bool isUsed,
  }) {
    final borderColors = [
      const Color(0xFFE5DCFC),
      const Color(0xFFFFD2EA),
      const Color(0xFFCBE8FF),
      const Color(0xFFC7F3E8),
    ];
    final shadowColors = [
      const Color(0xFFDDD2FA),
      const Color(0xFFF9C4E1),
      const Color(0xFFB6DDFC),
      const Color(0xFFAEEAD9),
    ];

    final bCol = borderColors[colorIndex % borderColors.length];
    final sCol = shadowColors[colorIndex % shadowColors.length];

    final chipVisual = AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isUsed ? 0.3 : 1.0,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: bCol, width: 2.2),
          boxShadow: isUsed
              ? null
              : [
                  BoxShadow(color: sCol, offset: const Offset(0, 4)),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '⋮⋮',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: Color(0xFFC2B6EA),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              word,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: kInk,
              ),
            ),
          ],
        ),
      ),
    );

    if (isUsed || _hasCheckedCurrent) {
      return chipVisual;
    }

    return Draggable<String>(
      data: word,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.rotate(
          angle: -0.06,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: kGrape, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: kGrape.withValues(alpha: 0.45),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '⋮⋮',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: kGrape,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  word,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: kGrapeDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.25, child: chipVisual),
      child: GestureDetector(
        onTap: () => _assignWordToSlot(word, _activeSlot),
        child: chipVisual,
      ),
    );
  }

  // ===========================================================================
  // M07d (ĐÚNG 🎉) & M07e (SAI 💪) · BOTTOM SHEET PHẢN HỒI DỄ THƯƠNG
  // ===========================================================================
  Widget _buildCandyFeedbackSheet(ExerciseQuestion q) {
    final slots = _slotValuesByQ[_qIdx]!;
    final slotOks = _slotOkByQ[_qIdx] ?? List<bool>.filled(slots.length, false);
    final allOk = slotOks.every((x) => x);
    final anyOk = slotOks.any((x) => x);
    final isLast = _queuePos >= _activeQueue.length - 1;

    final okTitles = ['Giỏi quá!', 'Tuyệt vời!', 'Chuẩn luôn!', 'Xuất sắc!'];
    final title = allOk
        ? okTitles[_qIdx % okTitles.length]
        : (anyOk ? 'Gần đúng rồi!' : 'Thử nghe lại nhé!');

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: allOk
                  ? [const Color(0xFFE3FBF4), Colors.white]
                  : [const Color(0xFFFFEDF1), Colors.white],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: allOk ? kMintDark : kPeachDark,
                ),
              ),
              const SizedBox(height: 12),

              // Danh sách các viên từ đối chiếu ① ②
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: List.generate(slots.length, (b) {
                  final isOk = b < slotOks.length && slotOks[b];
                  final studentWord = slots[b] ?? '';
                  final correctWord = b < q.correctAnswers.length
                      ? q.correctAnswers[b]
                      : (q.correctAnswers.firstOrNull ?? '');

                  return Container(
                    height: 42,
                    padding: const EdgeInsets.only(left: 6, right: 14),
                    decoration: BoxDecoration(
                      color: isOk ? kMintSoft : kPeachSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isOk ? kMint : kPeach,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${b + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isOk)
                          Text(
                            correctWord,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: kMintDark,
                            ),
                          )
                        else ...[
                          Text(
                            studentWord,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: kPeachDark.withValues(alpha: 0.75),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5),
                            child: Text(
                              '→',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: kMute,
                              ),
                            ),
                          ),
                          Text(
                            correctWord,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: kMintDark,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ),

              if (allOk && _streak >= 2) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: kSunSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '🔥 $_streak câu liên tiếp',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8A5A00),
                    ),
                  ),
                ),
              ],

              if (!allOk) ...[
                const SizedBox(height: 10),
                Text(
                  _getVietnameseMeaning(_qIdx),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kMute,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              if (allOk)
                _buildCandy3DButton(
                  label: isLast
                      ? (_isSubmitting ? 'Đang lưu...' : 'Xem kết quả 🏆')
                      : 'Tiếp tục →',
                  isMint: true,
                  onTap: _isSubmitting ? () {} : _goToNextOrResult,
                )
              else
                Row(
                  children: [
                    GestureDetector(
                      onTap: _playCurrentSegment,
                      child: Container(
                        width: 68,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(color: Color(0xFFE3DAF7), offset: Offset(0, 5)),
                          ],
                        ),
                        child: const Icon(
                          Icons.replay_rounded,
                          color: kGrapeDark,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildCandy3DButton(
                        label: isLast
                            ? (_isSubmitting ? 'Đang lưu...' : 'Xem kết quả')
                            : 'Tiếp tục →',
                        isPeach: true,
                        onTap: _isSubmitting ? () {} : _goToNextOrResult,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),

        // Floating Mascot Avatar Badge at top center of sheet
        Positioned(
          top: -42,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: [
                    BoxShadow(
                      color: kInk.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/mascot.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Text(
                        allOk ? '🥳' : '💪',
                        style: const TextStyle(fontSize: 40),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black12, blurRadius: 6),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      allOk ? '🥳' : '💪',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // M11b · MÀN HÌNH KẾT QUẢ DỄ THƯƠNG (3 NGÔI SAO + VIÊN TỪ KHÓA + LUYỆN CÂU SAI)
  // ===========================================================================
  Widget _buildM11bResultScreen(BuildContext context) {
    int totalBlanks = 0;
    int correctBlanks = 0;
    int perfectSentences = 0;
    final wrongQuestionIndices = <int>[];

    for (int i = 0; i < widget.questions.length; i++) {
      final q = widget.questions[i];
      final bCount = _getBlankCount(q);
      totalBlanks += bCount;

      final oks = _slotOkByQ[i] ?? List<bool>.filled(bCount, false);
      final okCount = oks.where((x) => x).length;
      correctBlanks += okCount;
      if (oks.isNotEmpty && oks.every((x) => x)) {
        perfectSentences++;
      } else {
        wrongQuestionIndices.add(i);
      }
    }

    final ratio = totalBlanks > 0 ? (correctBlanks / totalBlanks) : 1.0;
    final stars = ratio >= 0.9 ? 3 : (ratio >= 0.6 ? 2 : (ratio > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Tai thính ghê! 🎧'
        : (stars == 2 ? 'Làm tốt lắm! 💪' : 'Nghe lại nhé! 🌱');

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildCandySyncBanner(
                  syncSaved: _syncSaved,
                  syncError: _syncError,
                  onRetry: _retrySyncToServer,
                ),
                // 3 Stars Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(3, (i) {
                    final earned = i < stars;
                    final size = i == 1 ? 42.0 : 32.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Opacity(
                        opacity: earned ? 1.0 : 0.25,
                        child: Text('⭐', style: TextStyle(fontSize: size)),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),

                // Hero Score Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/mascot.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Text('🦉', style: TextStyle(fontSize: 44)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '$correctBlanks',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            TextSpan(
                              text: '/$totalBlanks',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: kMute,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          praise,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 3 Stat Pills: ✅ câu đúng · 🎧 lượt nghe · 🐢 lần nghe chậm
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildResultStatPill('✅ $perfectSentences/${widget.questions.length}'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🎧 $_totalListens'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🐢 $_slowUses'),
                  ],
                ),

                const SizedBox(height: 16),

                // Danh sách các viên từ của từng câu
                ...List.generate(widget.questions.length, (i) {
                  final q = widget.questions[i];
                  final bCount = _getBlankCount(q);
                  final slots = _slotValuesByQ[i] ?? List<String?>.filled(bCount, null);
                  final oks = _slotOkByQ[i] ?? List<bool>.filled(bCount, false);
                  final allGood = oks.isNotEmpty && oks.every((x) => x);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: allGood ? Colors.white : const Color(0xFFFFF6F8),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: allGood
                              ? const Color(0xFFEFE9FB)
                              : const Color(0xFFFFDCE4),
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: allGood ? kMint : kPeach,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: List.generate(bCount, (b) {
                              final isOk = b < oks.length && oks[b];
                              final userW = slots[b] ?? '—';
                              final targetW = b < q.correctAnswers.length
                                  ? q.correctAnswers[b]
                                  : (q.correctAnswers.firstOrNull ?? '');
                              if (isOk) {
                                return _buildWordPillTag(targetW, isWrong: false);
                              } else {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildWordPillTag(userW, isWrong: true),
                                    const SizedBox(width: 4),
                                    _buildWordPillTag(targetW, isWrong: false),
                                  ],
                                );
                              }
                            }),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            _queuePos = _activeQueue.indexOf(i) != -1
                                ? _activeQueue.indexOf(i)
                                : 0;
                            _playCurrentSegment();
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: kGrapeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: kGrape,
                              size: 20,
                            ),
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

        // Bottom CTAs
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            children: [
              _buildCandy3DButton(
                label: 'Học tiếp ✨',
                onTap: () => Navigator.of(context).pop(),
              ),
              if (wrongQuestionIndices.isNotEmpty) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => _retryWrongQuestions(wrongQuestionIndices),
                  child: Text(
                    '↺ Luyện lại ${wrongQuestionIndices.length} câu sai',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: kGrapeDark,
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _restartAll,
                  child: const Text(
                    '↺ Làm lại bài này',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: kMute,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultStatPill(String text) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 3)),
        ],
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: kInk,
          ),
        ),
      ),
    );
  }

  Widget _buildWordPillTag(String text, {required bool isWrong}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWrong ? kPeachSoft : kMintSoft,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: isWrong ? kPeachDark : kMintDark,
          decoration: isWrong ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }

  // ===========================================================================
  // SHARED CANDY BUTTONS
  // ===========================================================================
  Widget _buildCandyIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
          ],
        ),
        child: Icon(icon, color: kMute, size: 22),
      ),
    );
  }

  Widget _buildCandy3DButton({
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
    bool isMint = false,
    bool isPeach = false,
  }) {
    List<Color> gradColors = [const Color(0xFFA084FF), kGrape];
    Color shadowCol = const Color(0xFF5A3FCB);

    if (!enabled) {
      gradColors = [const Color(0xFFECE7F7), const Color(0xFFECE7F7)];
      shadowCol = const Color(0xFFDCD5EC);
    } else if (isMint) {
      gradColors = [const Color(0xFF52DDC2), kMint];
      shadowCol = kMintDark;
    } else if (isPeach) {
      gradColors = [const Color(0xFFFFA3B4), kPeach];
      shadowCol = kPeachDark;
    }

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradColors,
          ),
          boxShadow: [
            BoxShadow(color: shadowCol, offset: const Offset(0, 5)),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: enabled ? Colors.white : const Color(0xFFB9B2CF),
            ),
          ),
        ),
      ),
    );
  }
}
