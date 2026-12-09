import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import '../../widgets/candy_exercise_helpers.dart';
import 'listening_exercise_screen.dart' show TranscriptSentence;

class WordOrderCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final List<ExerciseQuestion> questions;
  final List<TranscriptSentence> sentencesEn;
  final List<TranscriptSentence> sentencesVi;
  final Duration totalDuration;
  final String? audioUrl;

  const WordOrderCandyFlow({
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
  State<WordOrderCandyFlow> createState() => _WordOrderCandyFlowState();
}

class _WordOrderCandyFlowState extends State<WordOrderCandyFlow>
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
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final AudioPlayer _player = AudioPlayer();
  late AnimationController _floatCtrl;
  Timer? _simTimer;

  // Stage: 0 = M07w-start (Intro), 1 = M07w-sim..no (Quiz), 2 = M11w (Result)
  int _stage = 0;

  // Quiz indices
  List<int> _activeQueue = [];
  int _queuePos = 0;
  int get _qIdx => _activeQueue.isNotEmpty ? _activeQueue[_queuePos] : 0;

  // Per-question word order state
  // _targetTokensByQ[i] = ordered words of sentence i
  final Map<int, List<String>> _targetTokensByQ = {};
  // _scrambledTokenIndicesByQ[i] = shuffled indices [0..N-1] into _targetTokensByQ[i]
  final Map<int, List<int>> _scrambledTokenIndicesByQ = {};
  // _placedTokenIndicesByQ[i] = List<int?> of length N (stores tokenIdx placed in slot sIdx)
  final Map<int, List<int?>> _placedTokenIndicesByQ = {};
  // _slotOkByQ[i] = List<bool> of length N after checking
  final Map<int, List<bool>> _slotOkByQ = {};

  int _activeSlot = 0;
  bool _hasCheckedCurrent = false;
  bool _showFeedbackSheet = false;
  int _streak = 0;

  // Audio segment state (cắt từng câu giống Nghe điền từ còn thiếu)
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
          if (saved != null && saved.answer['placedIndices'] is List) {
            final indices = (saved.answer['placedIndices'] as List)
                .map((e) => (e as num?)?.toInt())
                .toList();
            final slots = _placedTokenIndicesByQ[i];
            if (slots != null) {
              for (int b = 0; b < slots.length && b < indices.length; b++) {
                slots[b] = indices[b];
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

  List<String> _extractTargetTokens(ExerciseQuestion q, int index) {
    if (q.correctAnswers.length >= 2) {
      final tokens = q.correctAnswers
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toList();
      if (tokens.length >= 2) return tokens;
    }

    String raw = q.prompt.trim();
    if (raw.isEmpty && q.correctAnswers.isNotEmpty) {
      raw = q.correctAnswers.first.trim();
    }
    if (raw.isEmpty && index >= 0 && index < widget.sentencesEn.length) {
      raw = widget.sentencesEn[index].text.trim();
    }
    final cleaned = raw.replaceAll(RegExp(r'[.!?]+$'), '').trim();
    if (cleaned.isEmpty) {
      return ['It', 'breathes', 'fire', 'and', 'water'];
    }
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList();
  }

  void _initQuestionData() {
    final total = widget.questions.length;
    _activeQueue = List.generate(total, (i) => i);
    _queuePos = 0;

    for (int i = 0; i < total; i++) {
      final q = widget.questions[i];
      final tokens = _extractTargetTokens(q, i);
      _targetTokensByQ[i] = tokens;
      _placedTokenIndicesByQ[i] = List<int?>.filled(tokens.length, null);

      final indices = List<int>.generate(tokens.length, (idx) => idx);
      final rng = math.Random(i * 41 + 19);
      indices.shuffle(rng);
      // Đảm bảo thứ tự bị xáo trộn khác câu gốc nếu câu có từ 2 từ trở lên
      if (indices.length > 1 &&
          List.generate(indices.length, (k) => indices[k] == k).every((x) => x)) {
        final tmp = indices[0];
        indices[0] = indices[1];
        indices[1] = tmp;
      }
      _scrambledTokenIndicesByQ[i] = indices;
    }
  }

  void _initAudioPlayer() {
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
      return q.explanation
          .replaceFirst(RegExp(r'^Dịch nghĩa:\s*', caseSensitive: false), '')
          .trim();
    }
    if (index >= 0 && index < widget.sentencesVi.length) {
      return widget.sentencesVi[index].fullLine;
    }
    return 'Nghe kỹ câu phát âm và xếp các ô từ theo đúng thứ tự.';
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
        // Fallback mô phỏng sóng âm theo thời lượng câu
      }
    }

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
    final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
    final tokens = _targetTokensByQ[_qIdx] ?? const [];
    final slots = _placedTokenIndicesByQ[_qIdx] ?? const [];
    final orderedWords = slots
        .map((tIdx) => (tIdx != null && tIdx >= 0 && tIdx < tokens.length) ? tokens[tIdx] : '')
        .where((w) => w.isNotEmpty)
        .toList();
    AttemptSessionService.instance.saveAnswer(
      exerciseId: exId,
      attemptId: _sessionAttemptId,
      qid: qid,
      answer: {
        'value': orderedWords.join(' '),
        'values': orderedWords,
        'placedIndices': slots,
      },
      currentIndex: _queuePos,
    );
  }

  void _placePoolTokenIntoSlot(int tokenIdx, int targetSlot) {
    if (_hasCheckedCurrent) return;
    final slots = _placedTokenIndicesByQ[_qIdx];
    if (slots == null || targetSlot < 0 || targetSlot >= slots.length) return;

    setState(() {
      final existingSlot = slots.indexOf(tokenIdx);
      if (existingSlot != -1) {
        slots[existingSlot] = null;
      }
      slots[targetSlot] = tokenIdx;

      final nextEmpty = slots.indexWhere((t) => t == null);
      _activeSlot = nextEmpty != -1 ? nextEmpty : targetSlot;
    });
    _persistCurrentSlotsDraft();
  }

  void _tapPoolToken(int tokenIdx) {
    if (_hasCheckedCurrent) return;
    final slots = _placedTokenIndicesByQ[_qIdx];
    if (slots == null || slots.contains(tokenIdx)) return;

    int targetSlot = _activeSlot;
    if (targetSlot < 0 ||
        targetSlot >= slots.length ||
        slots[targetSlot] != null) {
      targetSlot = slots.indexWhere((t) => t == null);
    }
    if (targetSlot == -1) return;

    _placePoolTokenIntoSlot(tokenIdx, targetSlot);
  }

  void _swapOrMoveSlot(int fromSlot, int toSlot) {
    if (_hasCheckedCurrent || fromSlot == toSlot) return;
    final slots = _placedTokenIndicesByQ[_qIdx];
    if (slots == null ||
        fromSlot < 0 ||
        fromSlot >= slots.length ||
        toSlot < 0 ||
        toSlot >= slots.length) {
      return;
    }

    setState(() {
      final tmp = slots[toSlot];
      slots[toSlot] = slots[fromSlot];
      slots[fromSlot] = tmp;

      final nextEmpty = slots.indexWhere((t) => t == null);
      _activeSlot = nextEmpty != -1 ? nextEmpty : toSlot;
    });
    _persistCurrentSlotsDraft();
  }

  void _clearSlot(int slotIdx) {
    if (_hasCheckedCurrent) return;
    final slots = _placedTokenIndicesByQ[_qIdx];
    if (slots == null || slotIdx < 0 || slotIdx >= slots.length) return;
    setState(() {
      slots[slotIdx] = null;
      _activeSlot = slotIdx;
    });
    _persistCurrentSlotsDraft();
  }

  String _normWord(String s) {
    return s
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  void _checkCurrentAnswer() {
    if (_hasCheckedCurrent) return;
    final tokens = _targetTokensByQ[_qIdx];
    final slots = _placedTokenIndicesByQ[_qIdx];
    if (tokens == null || slots == null || slots.any((t) => t == null)) return;

    _stopPlayback();

    final okList = List<bool>.generate(tokens.length, (sIdx) {
      final placedIdx = slots[sIdx];
      if (placedIdx == null || placedIdx < 0 || placedIdx >= tokens.length) {
        return false;
      }
      final placedWord = tokens[placedIdx];
      final expectedWord = tokens[sIdx];
      return _normWord(placedWord) == _normWord(expectedWord);
    });

    final allOk = okList.every((x) => x);

    setState(() {
      _slotOkByQ[_qIdx] = okList;
      _hasCheckedCurrent = true;
      _showFeedbackSheet = true;
      _streak = allOk ? (_streak + 1) : 0;
    });

    final exId = widget.exercise?.id ?? '';
    if (exId.isNotEmpty && _qIdx < widget.questions.length) {
      final q = widget.questions[_qIdx];
      final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
      final tokens = _targetTokensByQ[_qIdx] ?? const [];
      final slots = _placedTokenIndicesByQ[_qIdx] ?? const [];
      final orderedWords = slots
          .map((tIdx) => (tIdx != null && tIdx >= 0 && tIdx < tokens.length) ? tokens[tIdx] : '')
          .where((w) => w.isNotEmpty)
          .toList();
      AttemptSessionService.instance.saveAnswer(
        exerciseId: exId,
        attemptId: _sessionAttemptId,
        qid: qid,
        answer: {
          'value': orderedWords.join(' '),
          'values': orderedWords,
          'placedIndices': slots,
        },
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
          final tokens = _targetTokensByQ[i] ?? const [];
          final slots = _placedTokenIndicesByQ[i] ?? const [];
          final orderedWords = slots
              .map((tIdx) =>
                  (tIdx != null && tIdx >= 0 && tIdx < tokens.length)
                      ? tokens[tIdx]
                      : '')
              .where((w) => w.isNotEmpty)
              .toList();

          submissionAnswers.add({
            'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
            'value': orderedWords.join(' '),
            'values': orderedWords,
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
        debugPrint('Lỗi nộp bài nghe sắp xếp từ: $e');
        _syncSaved = false;
        _syncError = e.toString().replaceFirst('ApiException: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _stage = 2; // M11w Result View
    });
  }

  Future<void> _retrySyncToServer() async {
    if (widget.exercise == null) return;
    setState(() => _syncError = null);
    try {
      final submissionAnswers = <Map<String, dynamic>>[];
      for (int i = 0; i < widget.questions.length; i++) {
        final q = widget.questions[i];
        final tokens = _targetTokensByQ[i] ?? const [];
        final slots = _placedTokenIndicesByQ[i] ?? const [];
        final orderedWords = slots
            .map((tIdx) => (tIdx != null && tIdx >= 0 && tIdx < tokens.length)
                ? tokens[tIdx]
                : '')
            .where((w) => w.isNotEmpty)
            .toList();
        submissionAnswers.add({
          'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
          'value': orderedWords.join(' '),
          'values': orderedWords,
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
        final len = (_targetTokensByQ[i] ?? const []).length;
        _placedTokenIndicesByQ[i] = List<int?>.filled(len, null);
      }
      _slotOkByQ.clear();
      _activeQueue = List.generate(total, (i) => i);
      _queuePos = 0;
      _activeSlot = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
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
        final len = (_targetTokensByQ[idx] ?? const []).length;
        _placedTokenIndicesByQ[idx] = List<int?>.filled(len, null);
        _slotOkByQ.remove(idx);
      }
      _activeQueue = List<int>.from(wrongIndices);
      _queuePos = 0;
      _activeSlot = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
      _currentListens = 0;
      _stage = 1;
    });
  }

  int get _answeredQuestionsCount {
    int count = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final slots = _placedTokenIndicesByQ[i];
      if (slots != null && slots.any((t) => t != null)) {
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
            ? _buildM07wStartScreen(context)
            : _stage == 1
                ? _buildM07wQuizScreen(context)
                : _buildM11wResultScreen(context),
      ),
    );
  }

  // ===========================================================================
  // M07w-start · MÀN HÌNH BẮT ĐẦU (MASCOT + PREVIEW Ô TỪ SẠCH THEO THỨ TỰ CÂU)
  // ===========================================================================
  Widget _buildM07wStartScreen(BuildContext context) {
    final totalQuestions = widget.questions.length;
    final totalWords = _targetTokensByQ.values.fold<int>(
      0,
      (sum, list) => sum + list.length,
    );
    final rawTitle = widget.exercise?.title ??
        widget.prototypeLesson?.title ??
        'Dragon Bridge';
    final cleanTitle = rawTitle
        .replaceFirst(
          RegExp(
            r'^Nghe và sắp xếp( thứ tự)? từ( trong câu)?\s*[-·]\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    final previewWords = (_targetTokensByQ[0] != null &&
            _targetTokensByQ[0]!.isNotEmpty)
        ? _targetTokensByQ[0]!.take(6).toList()
        : const ['It', 'breathes', 'fire', 'and', 'water'];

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
                  child: Text('🧩', style: TextStyle(fontSize: 16)),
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
                              'Nghe rồi xếp các ô từ thành câu nhé! 🎧',
                              style: TextStyle(
                                fontSize: 13.5,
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

                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _buildMiniHeroTag('🎬 $totalQuestions câu'),
                              _buildMiniHeroTag('🧩 $totalWords ô từ'),
                              _buildMiniHeroTag('⏱ 3 phút'),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Preview các ô từ nằm theo thứ tự câu (chỉ hiện chữ, không icon/số)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
                    ],
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: previewWords.map((w) {
                      return Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: kGrape, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFD5C8FC),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          widthFactor: 1.0,
                          child: Text(
                            w,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 14),

                // 3 Feature Tiles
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
                        emoji: '🧩',
                        bg: kMintSoft,
                        label: 'Xếp ô từ',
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
  // M07w-sim / M07w-drag / M07w-ok / M07w-no · MÀN HÌNH NGHE TỪNG CÂU & XẾP TỪ
  // ===========================================================================
  Widget _buildM07wQuizScreen(BuildContext context) {
    final seg = _getCurrentSegment();
    final tokens = _targetTokensByQ[_qIdx] ?? const [];
    final scrambledIndices = _scrambledTokenIndicesByQ[_qIdx] ?? const [];
    final slots = _placedTokenIndicesByQ[_qIdx] ?? const [];
    final slotOks = _slotOkByQ[_qIdx];
    final allFilled = slots.isNotEmpty && slots.every((t) => t != null);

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
                  _showFeedbackSheet ? 270 : 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sân khấu Audio của riêng câu hiện tại (giống Nghe điền từ còn thiếu)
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

                    const SizedBox(height: 16),

                    // =========================================================
                    // KHUNG XẾP CÂU (wo-board & wo-slots):
                    // Các ô cần sắp xếp nằm theo thứ tự của một câu từ trái qua phải,
                    // CHỈ HIỆN TỪ (hoặc ô trống khi chưa đặt), KHÔNG hiện bất kỳ icon/số/nút nào
                    // =========================================================
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: _hasCheckedCurrent
                              ? (allCurrentCorrect ? kMint : kPeach)
                              : const Color(0xFFE6DDFA),
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _hasCheckedCurrent
                                ? (allCurrentCorrect
                                    ? const Color(0xFFBDEFE4)
                                    : const Color(0xFFFFD0DA))
                                : const Color(0xFFEBE3FB),
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 112),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFAF7FF), Color(0xFFF2ECFF)],
                          ),
                          border: Border.all(
                            color: const Color(0xFFD5C6FA),
                            width: 2,
                          ),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const spacing = 8.0;
                            final maxW = constraints.maxWidth;
                            // Tính số cột tối ưu (thường 4 cột trên điện thoại) để các ô trải đều 100% chiều ngang khung
                            final cols = maxW >= 290
                                ? 4
                                : (maxW >= 210 ? 3 : 2);
                            final slotWidth =
                                (maxW - spacing * (cols - 1)) / cols;

                            return Wrap(
                              spacing: spacing,
                              runSpacing: 8,
                              alignment: WrapAlignment.start,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: List.generate(tokens.length, (sIdx) {
                                return _buildSentenceOrderSlot(
                                  slotIdx: sIdx,
                                  tokens: tokens,
                                  slotWidth: slotWidth,
                                  placedTokenIdx:
                                      sIdx < slots.length ? slots[sIdx] : null,
                                  isChecked: _hasCheckedCurrent,
                                  isSlotOk: (slotOks != null &&
                                          sIdx < slotOks.length)
                                      ? slotOks[sIdx]
                                      : false,
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // =========================================================
                    // KHAY TỪ XÁO TRỘN (wo-pool):
                    // Các ô từ chỉ hiển thị chữ của từ, chạm hoặc kéo thả vào khung câu
                    // =========================================================
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFE4DCFA),
                          width: 2,
                        ),
                      ),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: List.generate(scrambledIndices.length, (i) {
                          final tokenIdx = scrambledIndices[i];
                          final word = (tokenIdx >= 0 && tokenIdx < tokens.length)
                              ? tokens[tokenIdx]
                              : '';
                          final isUsed = slots.contains(tokenIdx);
                          return _buildPoolWordTile(
                            tokenIdx: tokenIdx,
                            word: word,
                            colorIndex: i,
                            isUsed: isUsed,
                          );
                        }),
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

        // 4. Dim overlay + M07w-ok / M07w-no Feedback Bottom Sheet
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
            child: _buildCandyFeedbackSheet(),
          ),
        ],
      ],
    );
  }

  // Ô vị trí từ trong câu: Trải đều hết chiều ngang khung, CHỈ HIỆN CHỮ CỦA TỪ
  Widget _buildSentenceOrderSlot({
    required int slotIdx,
    required List<String> tokens,
    required double slotWidth,
    required int? placedTokenIdx,
    required bool isChecked,
    required bool isSlotOk,
  }) {
    final hasWord = placedTokenIdx != null &&
        placedTokenIdx >= 0 &&
        placedTokenIdx < tokens.length;
    final wordText = hasWord ? tokens[placedTokenIdx] : '';

    return DragTarget<Map<String, int>>(
      onWillAcceptWithDetails: (details) => !_hasCheckedCurrent,
      onAcceptWithDetails: (details) {
        final data = details.data;
        final poolIdx = data['fromPoolTokenIdx'];
        final slotFromIdx = data['fromSlotIdx'];
        if (poolIdx != null) {
          _placePoolTokenIntoSlot(poolIdx, slotIdx);
        } else if (slotFromIdx != null) {
          _swapOrMoveSlot(slotFromIdx, slotIdx);
        }
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        final isActiveEmpty =
            !isChecked && !hasWord && (_activeSlot == slotIdx || isHovering);

        if (!hasWord) {
          // Ô trống chưa đặt từ: chỉ là khung trống sạch sẽ, không số, không icon
          return GestureDetector(
            onTap: () {
              if (!_hasCheckedCurrent) {
                setState(() => _activeSlot = slotIdx);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: slotWidth,
              height: 42,
              decoration: BoxDecoration(
                color: isActiveEmpty
                    ? Colors.white.withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isActiveEmpty ? kGrape : const Color(0xFFCBB8FA),
                  width: isActiveEmpty ? 2.2 : 1.8,
                ),
                boxShadow: isActiveEmpty
                    ? [
                        BoxShadow(
                          color: kGrape.withValues(alpha: 0.16),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        }

        // Ô đã có từ: CHỈ HIỆN CHỮ CỦA TỪ (không số thứ tự, không ngôi sao, không nút x)
        Color bg = Colors.white;
        Color borderCol = kGrape;
        Color shadowCol = const Color(0xFFD5C8FC);
        Color textCol = kInk;

        if (isChecked) {
          if (isSlotOk) {
            bg = kMintSoft;
            borderCol = kMint;
            shadowCol = const Color(0xFF9BE8D7);
            textCol = kMintDark;
          } else {
            bg = kPeachSoft;
            borderCol = kPeach;
            shadowCol = const Color(0xFFFFC2CE);
            textCol = kPeachDark;
          }
        } else if (isHovering) {
          borderCol = kPink;
        }

        final filledChip = AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: slotWidth,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderCol, width: 2.2),
            boxShadow: [
              BoxShadow(color: shadowCol, offset: const Offset(0, 4)),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                wordText,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                color: textCol,
                decoration:
                    (isChecked && !isSlotOk) ? TextDecoration.lineThrough : null,
              ),
              ),
            ),
          ),
        );

        if (isChecked) {
          return filledChip;
        }

        // Cho phép chạm để gỡ từ về khay hoặc kéo thả sang ô khác để đổi chỗ
        return Draggable<Map<String, int>>(
          data: {'fromSlotIdx': slotIdx},
          feedback: Material(
            color: Colors.transparent,
            child: Transform.rotate(
              angle: -0.05,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGrape, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: kGrape.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  widthFactor: 1.0,
                  child: Text(
                    wordText,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: kGrapeDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: filledChip),
          child: GestureDetector(
            onTap: () => _clearSlot(slotIdx),
            child: filledChip,
          ),
        );
      },
    );
  }

  // Ô từ dưới khay từ xáo trộn: CHỈ HIỆN CHỮ CỦA TỪ
  Widget _buildPoolWordTile({
    required int tokenIdx,
    required String word,
    required int colorIndex,
    required bool isUsed,
  }) {
    final borderColors = [
      const Color(0xFFE5DCFC),
      const Color(0xFFFFD2EA),
      const Color(0xFFCBE8FF),
      const Color(0xFFC7F3E8),
      const Color(0xFFFFE59E),
    ];
    final shadowColors = [
      const Color(0xFFDDD2FA),
      const Color(0xFFF9C4E1),
      const Color(0xFFB6DDFC),
      const Color(0xFFAEEAD9),
      const Color(0xFFF3D078),
    ];

    final bCol = borderColors[colorIndex % borderColors.length];
    final sCol = shadowColors[colorIndex % shadowColors.length];

    final tileVisual = AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: isUsed ? 0.18 : 1.0,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bCol, width: 2.2),
          boxShadow: isUsed
              ? null
              : [
                  BoxShadow(color: sCol, offset: const Offset(0, 4)),
                ],
        ),
        child: Center(
          widthFactor: 1.0,
          child: Text(
            word,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
        ),
      ),
    );

    if (isUsed || _hasCheckedCurrent) {
      return tileVisual;
    }

    return Draggable<Map<String, int>>(
      data: {'fromPoolTokenIdx': tokenIdx},
      feedback: Material(
        color: Colors.transparent,
        child: Transform.rotate(
          angle: -0.05,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kGrape, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: kGrape.withValues(alpha: 0.42),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              widthFactor: 1.0,
              child: Text(
                word,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: kGrapeDark,
                ),
              ),
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.25, child: tileVisual),
      child: GestureDetector(
        onTap: () => _tapPoolToken(tokenIdx),
        child: tileVisual,
      ),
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

  // ===========================================================================
  // M07w-ok (ĐÚNG 🎉) & M07w-no (SAI 💪) · BOTTOM SHEET PHẢN HỒI
  // ===========================================================================
  Widget _buildCandyFeedbackSheet() {
    final tokens = _targetTokensByQ[_qIdx] ?? const [];
    final slotOks =
        _slotOkByQ[_qIdx] ?? List<bool>.filled(tokens.length, false);
    final allOk = slotOks.isNotEmpty && slotOks.every((x) => x);
    final isLast = _queuePos >= _activeQueue.length - 1;

    final okTitles = ['Chuẩn luôn!', 'Giỏi quá!', 'Tuyệt vời!', 'Xuất sắc!'];
    final title = allOk
        ? okTitles[_qIdx % okTitles.length]
        : 'Gần đúng rồi!';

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
              const SizedBox(height: 10),

              // Hiển thị chuỗi từ đúng theo thứ tự chuẩn của câu
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: List.generate(tokens.length, (idx) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: kMintSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kMint, width: 1.5),
                    ),
                    child: Text(
                      tokens[idx],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: kMintDark,
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 8),
              Text(
                _getVietnameseMeaning(_qIdx),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kMute,
                ),
              ),

              if (allOk && _streak >= 2) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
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
                            BoxShadow(
                              color: Color(0xFFE3DAF7),
                              offset: Offset(0, 5),
                            ),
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
  // M11w · MÀN HÌNH KẾT QUẢ 3 SAO (XẾP CÂU HOÀN CHỈNH + NGHE LẠI TỪNG CÂU)
  // ===========================================================================
  Widget _buildM11wResultScreen(BuildContext context) {
    final totalSentences = widget.questions.length;
    int perfectSentences = 0;
    int totalWords = 0;
    int correctWords = 0;
    final wrongQuestionIndices = <int>[];

    for (int i = 0; i < totalSentences; i++) {
      final tokens = _targetTokensByQ[i] ?? const [];
      totalWords += tokens.length;

      final oks = _slotOkByQ[i] ?? List<bool>.filled(tokens.length, false);
      final okCount = oks.where((x) => x).length;
      correctWords += okCount;

      if (oks.isNotEmpty && oks.every((x) => x)) {
        perfectSentences++;
      } else {
        wrongQuestionIndices.add(i);
      }
    }

    final ratio =
        totalSentences > 0 ? (perfectSentences / totalSentences) : 1.0;
    final stars = ratio >= 0.85 ? 3 : (ratio >= 0.55 ? 2 : (ratio > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Bậc thầy ghép câu! 🧩'
        : (stars == 2 ? 'Xếp câu rất khá! 💪' : 'Thử xếp lại nhé! 🌱');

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
                              text: '$perfectSentences',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            TextSpan(
                              text: '/$totalSentences',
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

                // 3 Stat Pills: ✅ câu chuẩn · 🧩 ô từ đúng · 🎧 lượt nghe
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildResultStatPill('✅ $perfectSentences/$totalSentences'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🧩 $correctWords/$totalWords'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🎧 $_totalListens'),
                  ],
                ),

                const SizedBox(height: 16),

                // Danh sách từng câu đã xếp kèm nút phát lại
                ...List.generate(totalSentences, (i) {
                  final tokens = _targetTokensByQ[i] ?? const [];
                  final oks =
                      _slotOkByQ[i] ?? List<bool>.filled(tokens.length, false);
                  final allGood = oks.isNotEmpty && oks.every((x) => x);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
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
                            spacing: 4,
                            runSpacing: 4,
                            children: List.generate(tokens.length, (tIdx) {
                              final isWordOk =
                                  tIdx < oks.length ? oks[tIdx] : false;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isWordOk ? kMintSoft : kPeachSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  tokens[tIdx],
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: isWordOk ? kMintDark : kPeachDark,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(width: 6),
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
                    '↺ Xếp lại ${wrongQuestionIndices.length} câu sai',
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
