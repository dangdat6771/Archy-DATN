import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

class GeneralListeningCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final List<ExerciseQuestion> questions;
  final List<TranscriptSentence> sentencesEn;
  final List<TranscriptSentence> sentencesVi;
  final Duration totalDuration;
  final String? audioUrl;
  final bool autoReturnOnComplete;

  const GeneralListeningCandyFlow({
    super.key,
    this.exercise,
    this.prototypeLesson,
    required this.questions,
    required this.sentencesEn,
    required this.sentencesVi,
    required this.totalDuration,
    this.audioUrl,
    this.autoReturnOnComplete = false,
  });

  @override
  State<GeneralListeningCandyFlow> createState() =>
      _GeneralListeningCandyFlowState();
}

class _GeneralListeningCandyFlowState extends State<GeneralListeningCandyFlow>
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

  static const List<Color> _letterColors = [
    Color(0xFF8B6CF6), // A - Grape
    Color(0xFFFF8BC8), // B - Pink
    Color(0xFF6BC4FF), // C - Sky
    Color(0xFFFFC84A), // D - Sun
  ];

  final AudioPlayer _player = AudioPlayer();
  final ScrollController _listenScrollCtrl = ScrollController();
  final GlobalKey _listenViewportKey = GlobalKey();
  final Map<int, GlobalKey> _sentenceKeys = {};
  int _lastAutoScrolledIdx = -1;
  DateTime? _lastUserScrollAt;
  late AnimationController _floatCtrl;
  Timer? _simTimer;

  // Stage: 0 = M06 (Nghe bài học & Bong bóng lời thoại), 1 = M06a..d (Trắc nghiệm), 2 = M11a (Kết quả)
  int _stage = 0;

  // Transcript mode: 'both' (EN+VI), 'en' (Chỉ EN), 'hide' (Ẩn chữ)
  String _tsMode = 'both';

  // Audio state
  Duration _duration = const Duration(seconds: 28);
  Duration _position = Duration.zero;
  bool _isPlaying = false;
  bool _isSlow = false; // false = 1.0x, true = 0.75x
  int _totalListens = 0;
  int _slowUses = 0;

  // Quiz state
  List<int> _activeQueue = [];
  int _queuePos = 0;
  int get _qIdx => _activeQueue.isNotEmpty ? _activeQueue[_queuePos] : 0;

  final Map<int, int> _selectedOptIdxByQ = {};
  final Map<int, bool> _isCorrectByQ = {};
  bool _hasAnsweredCurrent = false;
  bool _showFeedbackSheet = false;
  bool _showQuestionVi = true;
  int _streak = 0;
  bool _isSubmitting = false;
  bool _syncSaved = false;
  String? _syncError;
  String? _lastSubmissionId;
  String? _sessionAttemptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _duration = widget.totalDuration.inSeconds > 0
        ? widget.totalDuration
        : const Duration(seconds: 28);
    _activeQueue = List.generate(widget.questions.length, (i) => i);

    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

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
            _selectedOptIdxByQ.clear();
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
          if (saved != null) {
            final idx = (saved.answer['selectedIndex'] as num?)?.toInt();
            if (idx != null) _selectedOptIdxByQ[i] = idx;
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
      _stopAudio();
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
    _listenScrollCtrl.dispose();
    _player.dispose();
    super.dispose();
  }

  void _initAudioPlayer() {
    SmoothAudioService.configurePlayer(_player);
    SmoothAudioService.prefetch(widget.audioUrl);
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
      });
    });

    _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });

    _player.onDurationChanged.listen((dur) {
      if (!mounted || dur.inMilliseconds <= 0) return;
      setState(() => _duration = dur);
    });

    // Khi nghe hết audio: tự động quay về 00:00
    _player.onPlayerComplete.listen((_) async {
      _simTimer?.cancel();
      if (!mounted) return;
      try {
        await _player.seek(Duration.zero);
        await _player.pause();
      } catch (_) {}
      setState(() {
        _position = Duration.zero;
        _isPlaying = false;
        _totalListens++;
      });
    });

    _preloadAudioDuration();
  }

  /// Tải sẵn metadata thời lượng thực của file audio để chia mốc highlight khớp ngay từ giây đầu
  Future<void> _preloadAudioDuration() async {
    final url = widget.audioUrl?.trim();
    if (url == null || url.isEmpty) return;
    try {
      if (url.startsWith('http')) {
        await _player.setSourceUrl(url);
      } else {
        await _player.setSourceAsset(url.replaceFirst('assets/', ''));
      }
      final realDur = await _player.getDuration();
      if (mounted && realDur != null && realDur.inMilliseconds > 0) {
        setState(() => _duration = realDur);
      }
    } catch (_) {
      // Bỏ qua nếu thiết bị chỉ đọc duration sau khi play
    }
  }

  /// Tính lại mốc startMs / endMs của từng câu theo ĐÚNG thời lượng thực tế `_duration`
  /// của file audio và trọng số độ dài âm tiết/ký tự + khoảng nghỉ dấu câu.
  List<TranscriptSentence> _getSyncedSentences() {
    final raw = widget.sentencesEn;
    if (raw.isEmpty) return const [];

    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return raw;

    // Ước lượng độ dài đọc thực tế của mỗi câu: kết hợp ký tự chữ (phản ánh số âm tiết),
    // dấu phẩy (nghỉ ngắn) và dấu chấm/hỏi/chấm than (nghỉ kết câu).
    final weights = <double>[];
    double totalWeight = 0;
    for (final s in raw) {
      final cleanText = s.text.trim();
      final letters = cleanText.replaceAll(RegExp(r'[^A-Za-z0-9À-ỹ]'), '').length;
      final commas = RegExp(r'[,;:]').allMatches(cleanText).length;
      final stops = RegExp(r'[.!?]').allMatches(cleanText).length;
      final w = math.max(6.0, letters * 1.0 + commas * 4.5 + stops * 7.5);
      weights.add(w);
      totalWeight += w;
    }

    if (totalWeight <= 0) return raw;

    // Trừ khoảng lặng nhỏ ở đầu (~150ms) và cuối (~250ms) thường có trong file audio/TTS
    final leadInMs = totalMs > 3000 ? 150 : 0;
    final tailOutMs = totalMs > 3000 ? 250 : 0;
    final speechMs = math.max(500, totalMs - leadInMs - tailOutMs);

    final synced = <TranscriptSentence>[];
    int cursor = leadInMs;
    for (int i = 0; i < raw.length; i++) {
      final s = raw[i];
      final isFirst = i == 0;
      final isLast = i == raw.length - 1;
      final alloc = ((weights[i] / totalWeight) * speechMs).round();
      final start = isFirst ? 0 : cursor;
      final end = isLast ? totalMs : (cursor + alloc);
      synced.add(
        TranscriptSentence(
          index: s.index,
          speaker: s.speaker,
          text: s.text,
          fullLine: s.fullLine,
          startMs: start,
          endMs: end,
        ),
      );
      cursor = end;
    }
    return synced;
  }

  String _formatTime(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatTwoDigitTime(int ms) {
    final totalSec = math.max(0, (ms / 1000).round());
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      _simTimer?.cancel();
      try {
        await _player.pause();
      } catch (_) {}
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    // Nếu ở cuối bài thì tua về đầu
    if (_duration > Duration.zero && _position >= _duration) {
      _position = Duration.zero;
      try {
        await _player.seek(Duration.zero);
      } catch (_) {}
    }

    await _startAudioAt(_position);
  }

  Future<void> _replayFromStart() async {
    await _startAudioAt(Duration.zero);
  }

  Future<void> _seekToSentence(TranscriptSentence s) async {
    await _startAudioAt(Duration(milliseconds: s.startMs));
  }

  Future<void> _startAudioAt(Duration target) async {
    _simTimer?.cancel();
    final rate = _isSlow ? 0.75 : 1.0;

    setState(() {
      _position = target;
      _isPlaying = true;
      if (_isSlow) _slowUses++;
    });

    final url = widget.audioUrl;
    if (url != null && url.trim().isNotEmpty) {
      try {
        await SmoothAudioService.playFrom(
          _player,
          url,
          position: target,
          rate: rate,
        );
        return;
      } catch (_) {
        // Fallback sang bộ đếm mô phỏng nếu offline
      }
    }

    // Fallback bộ đếm mô phỏng
    const tickMs = 80;
    _simTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      final addMs = (tickMs * rate).round();
      final nextMs = _position.inMilliseconds + addMs;
      if (nextMs >= _duration.inMilliseconds) {
        timer.cancel();
        setState(() {
          _position = Duration.zero;
          _isPlaying = false;
          _totalListens++;
        });
      } else {
        setState(() {
          _position = Duration(milliseconds: nextMs);
        });
      }
    });
  }

  Future<void> _stopAudio() async {
    _simTimer?.cancel();
    try {
      await _player.pause();
    } catch (_) {}
    if (mounted) setState(() => _isPlaying = false);
  }

  void _toggleSlowRate() async {
    final nextSlow = !_isSlow;
    setState(() {
      _isSlow = nextSlow;
      if (nextSlow) _slowUses++;
    });
    try {
      await _player.setPlaybackRate(nextSlow ? 0.75 : 1.0);
    } catch (_) {}
  }

  int _getActiveSentenceIndex(List<TranscriptSentence> syncedSentences) {
    if (syncedSentences.isEmpty) return -1;
    if (!_isPlaying && _position == Duration.zero) return -1;
    final posMs = _position.inMilliseconds;
    for (int i = 0; i < syncedSentences.length; i++) {
      final s = syncedSentences[i];
      if (posMs >= s.startMs && posMs < s.endMs) return i;
    }
    return syncedSentences.length - 1;
  }

  bool _isOptionCorrect(ExerciseQuestion q, int optIdx) {
    final optEn = q.getOptionEn(optIdx).trim().toLowerCase();
    final letter = String.fromCharCode(65 + optIdx).toLowerCase();
    return q.correctAnswers.any((c) {
      final normC = c.trim().toLowerCase();
      return normC == optEn ||
          normC == letter ||
          (normC == 'a' && optIdx == 0) ||
          (normC == 'b' && optIdx == 1) ||
          (normC == 'c' && optIdx == 2) ||
          (normC == 'd' && optIdx == 3);
    });
  }

  int _findCorrectOptionIndex(ExerciseQuestion q) {
    for (int i = 0; i < q.options.length; i++) {
      if (_isOptionCorrect(q, i)) return i;
    }
    return 0;
  }

  void _onSelectOption(int optIdx) {
    if (_hasAnsweredCurrent) return;
    final q = widget.questions[_qIdx];
    final isOk = _isOptionCorrect(q, optIdx);

    _stopAudio();
    setState(() {
      _selectedOptIdxByQ[_qIdx] = optIdx;
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty && _qIdx < widget.questions.length) {
        final q = widget.questions[_qIdx];
        final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
        AttemptSessionService.instance.saveAnswer(
          exerciseId: exId,
          attemptId: _sessionAttemptId,
          qid: qid,
          answer: {
            'selectedIndex': optIdx,
            'value': q.getOptionEn(optIdx),
          },
          currentIndex: _queuePos,
        );
      }
      _isCorrectByQ[_qIdx] = isOk;
      _hasAnsweredCurrent = true;
      _showFeedbackSheet = true;
      _streak = isOk ? (_streak + 1) : 0;
    });
  }

  void _onNextQuestionOrFinish() {
    setState(() {
      _showFeedbackSheet = false;
    });

    if (_queuePos < _activeQueue.length - 1) {
      setState(() {
        _queuePos++;
        _hasAnsweredCurrent = false;
        _showQuestionVi = true;
      });
    } else {
      _submitAndShowResult();
    }
  }

  Future<void> _submitAndShowResult() async {
    await _stopAudio();
    _lastSubmissionId ??= 'sub_${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      _isSubmitting = true;
      _syncSaved = false;
      _syncError = null;
    });

    await _syncAttemptToServer();

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _stage = 2;
    });
  }

  Future<void> _syncAttemptToServer() async {
    if (widget.exercise == null) return;
    try {
      final submissionAnswers = <Map<String, dynamic>>[];
      for (int i = 0; i < widget.questions.length; i++) {
        final q = widget.questions[i];
        final chosenIdx = _selectedOptIdxByQ[i];
        final val = chosenIdx != null ? q.getOptionEn(chosenIdx) : '';
        submissionAnswers.add({
          'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
          'value': val,
        });
      }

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
            'submissionId':
                _lastSubmissionId ?? 'sub_${DateTime.now().millisecondsSinceEpoch}',
            'answers': submissionAnswers,
          },
        );
      }

      if (mounted) {
        await context.read<ProgressProvider>().loadDashboard();
        setState(() {
          _syncSaved = true;
          _syncError = null;
        });
      }
    } catch (e) {
      debugPrint('Lỗi nộp bài nghe hiểu tổng quát: $e');
      if (mounted) {
        setState(() {
          _syncSaved = false;
          _syncError = e.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  void _restartAll() {
    setState(() {
      _selectedOptIdxByQ.clear();
      _isCorrectByQ.clear();
      _activeQueue = List.generate(widget.questions.length, (i) => i);
      _queuePos = 0;
      _hasAnsweredCurrent = false;
      _showFeedbackSheet = false;
      _streak = 0;
      _stage = 0;
    });
  }

  void _retryWrongQuestions(List<int> wrongIndices) {
    if (wrongIndices.isEmpty) return;
    setState(() {
      for (final idx in wrongIndices) {
        _selectedOptIdxByQ.remove(idx);
        _isCorrectByQ.remove(idx);
      }
      _activeQueue = List<int>.from(wrongIndices);
      _queuePos = 0;
      _hasAnsweredCurrent = false;
      _showFeedbackSheet = false;
      _stage = 1;
    });
  }

  Future<void> _handleExitRequest() async {
    final answered = _selectedOptIdxByQ.length;
    final total = widget.questions.length;
    if (_stage == 2 || answered == 0) {
      await _stopAudio();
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
      await _stopAudio();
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
    final shouldConfirmExit = _stage != 2 && _selectedOptIdxByQ.isNotEmpty;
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
            ? _buildM06ListenScreen(context)
            : _stage == 1
                ? _buildM06aQuizScreen(context)
                : _buildM11aResultScreen(context),
      ),
    );
  }

  GlobalKey _keyForSentence(int index) {
    return _sentenceKeys.putIfAbsent(index, () => GlobalKey());
  }

  void _scheduleAutoScrollForActiveSentence(int activeIdx) {
    if (_stage != 0 || _tsMode == 'hide' || !_isPlaying) return;
    if (activeIdx < 0 || activeIdx == _lastAutoScrolledIdx) return;

    // Nếu sinh viên vừa tự kéo xem đoạn khác trong vòng 2.5 giây thì tạm không giật màn hình
    if (_lastUserScrollAt != null &&
        DateTime.now().difference(_lastUserScrollAt!) <
            const Duration(milliseconds: 2500)) {
      return;
    }

    _lastAutoScrolledIdx = activeIdx;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _stage != 0 || _tsMode == 'hide') return;
      _ensureSentenceFullyVisible(activeIdx);
    });
  }

  void _ensureSentenceFullyVisible(int idx) {
    final itemCtx = _sentenceKeys[idx]?.currentContext;
    final viewportCtx = _listenViewportKey.currentContext;
    if (itemCtx == null) return;

    // Kiểm tra xem toàn bộ khung câu đang highlight có nằm gọn trong vùng nhìn thấy không
    if (viewportCtx != null) {
      final itemBox = itemCtx.findRenderObject() as RenderBox?;
      final viewportBox = viewportCtx.findRenderObject() as RenderBox?;
      if (itemBox != null &&
          viewportBox != null &&
          itemBox.hasSize &&
          viewportBox.hasSize) {
        final itemTop = itemBox.localToGlobal(Offset.zero).dy;
        final itemBottom = itemTop + itemBox.size.height;
        final vpTop = viewportBox.localToGlobal(Offset.zero).dy;
        final vpBottom = vpTop + viewportBox.size.height;

        // Nếu câu đã hiển thị trọn vẹn trong khung nhìn (có lề an toàn) thì giữ nguyên
        if (itemTop >= vpTop + 8 && itemBottom <= vpBottom - 16) {
          return;
        }
      }
    }

    // Tự động cuộn mượt để đưa câu đang đọc vào vị trí dễ nhìn (khoảng 30% từ đỉnh khung)
    Scrollable.ensureVisible(
      itemCtx,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      alignment: 0.3,
    );
  }

  // ===========================================================================
  // M06 · MÀN HÌNH NGHE BÀI HỌC & BONG BÓNG LỜI THOẠI (CANDY PASTEL)
  // ===========================================================================
  Widget _buildM06ListenScreen(BuildContext context) {
    final rawTitle = widget.exercise?.title ??
        widget.prototypeLesson?.title ??
        'Dragon Bridge';
    final cleanTitle = rawTitle
        .replaceFirst(
          RegExp(r'^Nghe hiểu tổng quát\s*[-·]\s*', caseSensitive: false),
          '',
        )
        .trim();

    final progressRatio = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final syncedSentences = _getSyncedSentences();
    final activeIdx = _getActiveSentenceIndex(syncedSentences);
    _scheduleAutoScrollForActiveSentence(activeIdx);
    final totalQuestions = widget.questions.length;

    return Column(
      children: [
        // Top Appbar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: Row(
            children: [
              _buildCandyIconButton(
                icon: Icons.chevron_left_rounded,
                onTap: () {
                  _stopAudio();
                  Navigator.of(context).pop();
                },
              ),
              Expanded(
                child: Text(
                  '$cleanTitle 🐉',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
              ),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
                  ],
                ),
                child: const Center(
                  child: Text('🎧', style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),

        // Fixed Top Audio Stage & Transcript Toggle Bar (không bị cuộn mất)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Candy Audio Stage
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
                          _buildStageMiniChip('🎧 Audio chủ đề'),
                          _buildStageMiniChip('⏱ ${_formatTime(_duration)}'),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Big 3D Round Play Button
                      GestureDetector(
                        onTap: _togglePlayPause,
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

                      // Candy Pill Waveform (24 bars)
                      SizedBox(
                        height: 30,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(24, (i) {
                            final active = (i / 24) <= progressRatio;
                            final h = 8.0 +
                                (math.sin((i + 1) * 1.7).abs() * 18.0) +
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
                        '${_formatTime(_position)} / ${_formatTime(_duration)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: kMute,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 2 Pill Buttons: ↺ Nghe lại & 🐢 Chậm 0.75x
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
                            onTap: _replayFromStart,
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

                // Transcript Toggle Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '💬 Chạm câu để nghe',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: kMute,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFECE6F8),
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildTsModeChip('EN+VI', 'both'),
                          _buildTsModeChip('EN', 'en'),
                          _buildTsModeChip('Ẩn chữ', 'hide'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),

        // Scrollable Bubble Transcript ONLY (tự động cuộn theo câu đang highlight)
        Expanded(
          key: _listenViewportKey,
          child: NotificationListener<UserScrollNotification>(
            onNotification: (n) {
              if (n.direction != ScrollDirection.idle) {
                _lastUserScrollAt = DateTime.now();
              }
              return false;
            },
            child: SingleChildScrollView(
              controller: _listenScrollCtrl,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                if (_tsMode == 'hide')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFEFE9FB),
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Column(
                      children: [
                        Text('🙈', style: TextStyle(fontSize: 36)),
                        SizedBox(height: 8),
                        Text(
                          'Đang ẩn lời thoại để luyện tai nghe!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: kInk,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...List.generate(syncedSentences.length, (i) {
                    final sEn = syncedSentences[i];
                    final sVi = i < widget.sentencesVi.length
                        ? widget.sentencesVi[i]
                        : null;
                    final isActive = i == activeIdx;

                    return GestureDetector(
                      key: _keyForSentence(i),
                      onTap: () {
                        _lastUserScrollAt = null;
                        _lastAutoScrolledIdx = i;
                        _seekToSentence(sEn);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFFFFFDF2)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: isActive ? kSun : Colors.transparent,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isActive
                                  ? const Color(0xFFF5DF9E)
                                  : const Color(0xFFEFE9FB),
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '#${i + 1} · ${_formatTwoDigitTime(sEn.startMs)}${isActive && _isPlaying ? " · 🔊 Đang đọc" : ""}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isActive
                                        ? const Color(0xFFB87B00)
                                        : kMute,
                                  ),
                                ),
                                Text(
                                  isActive && _isPlaying ? '⏸' : '▶',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isActive
                                        ? const Color(0xFFB87B00)
                                        : kMute,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sEn.fullLine,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: kInk,
                                height: 1.4,
                              ),
                            ),
                            if (_tsMode == 'both' &&
                                sVi != null &&
                                sVi.fullLine.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                sVi.fullLine,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: kMute,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        ),

        // Bottom 3D Button: Trả lời X câu hỏi 🚀
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: _buildCandy3DButton(
            label: 'Trả lời $totalQuestions câu hỏi 🚀',
            onTap: () {
              _stopAudio();
              setState(() {
                _stage = 1;
                _queuePos = 0;
                _hasAnsweredCurrent = false;
                _showFeedbackSheet = false;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStageMiniChip(String text) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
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

  Widget _buildTsModeChip(String label, String mode) {
    final isSelected = _tsMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _tsMode = mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? kGrape : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isSelected ? Colors.white : kMute,
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // M06a + M06b + M06c + M06d · MÀN HÌNH CÂU HỎI & THẺ KẸO ĐÁP ÁN A/B/C/D
  // ===========================================================================
  Widget _buildM06aQuizScreen(BuildContext context) {
    final q = widget.questions[_qIdx];
    final totalInQueue = math.max(1, _activeQueue.length);
    final progressRatio = ((_queuePos + 1) / totalInQueue).clamp(0.0, 1.0);
    final chosenOptIdx = _selectedOptIdxByQ[_qIdx];
    final isCurrentCorrect = _isCorrectByQ[_qIdx] ?? false;
    final letters = ['A', 'B', 'C', 'D'];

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

            // 2. Question Card & 4 Candy Option Cards
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  6,
                  20,
                  _showFeedbackSheet ? 250 : 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mini Audio Replay Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildAudioControlPill(
                          iconWidget: Icon(
                            _isPlaying
                                ? Icons.pause_rounded
                                : Icons.volume_up_rounded,
                            size: 16,
                            color: kGrape,
                          ),
                          iconBg: kGrapeSoft,
                          label: _isPlaying ? 'Đang phát...' : 'Nghe lại',
                          isActive: false,
                          onTap: () {
                            if (_isPlaying) {
                              _stopAudio();
                            } else if (_qIdx < widget.sentencesEn.length) {
                              _seekToSentence(widget.sentencesEn[_qIdx]);
                            } else {
                              _replayFromStart();
                            }
                          },
                        ),
                        _buildStageMiniChip(
                          _streak >= 2 ? '🔥 $_streak câu đúng' : '🧭 Ý chính',
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Question Card with Sticker & 👀 Peek button
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: _hasAnsweredCurrent
                                    ? (isCurrentCorrect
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
                                child: Text(
                                  q.prompt,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: kInk,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                              if (_showQuestionVi &&
                                  q.promptVi != null &&
                                  q.promptVi!.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kSkySoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    q.promptVi!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2A6C96),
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
                                color: _hasAnsweredCurrent
                                    ? (isCurrentCorrect ? kMint : kPeach)
                                    : kSun,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: _hasAnsweredCurrent
                                        ? (isCurrentCorrect ? kMintDark : kPeachDark)
                                        : kSunDark,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Text(
                                'Câu ${_qIdx + 1}${_hasAnsweredCurrent && isCurrentCorrect ? " ✓" : ""}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: _hasAnsweredCurrent
                                      ? Colors.white
                                      : const Color(0xFF5B4100),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 👀 Toggle Vietnamese Question Translation
                        if (q.promptVi != null && q.promptVi!.trim().isNotEmpty)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: GestureDetector(
                              onTap: () => setState(
                                () => _showQuestionVi = !_showQuestionVi,
                              ),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _showQuestionVi ? kSky : kSkySoft,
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

                    // 4 Candy Option Cards (A, B, C, D)
                    ...List.generate(q.options.length, (optIdx) {
                      final optEn = q.getOptionEn(optIdx);
                      final optVi = q.getOptionVi(optIdx);
                      final letter = optIdx < letters.length
                          ? letters[optIdx]
                          : '${optIdx + 1}';
                      final baseBadgeCol =
                          _letterColors[optIdx % _letterColors.length];

                      final isChosen = chosenOptIdx == optIdx;
                      final isThisRight = _isOptionCorrect(q, optIdx);

                      Color bg = Colors.white;
                      Color borderCol = const Color(0xFFEDE7FF);
                      Color shadowCol = const Color(0xFFEDE7FF);
                      Color badgeBg = baseBadgeCol;
                      Color badgeTextCol = optIdx == 3
                          ? const Color(0xFF5B4100)
                          : Colors.white;
                      Color textCol = kInk;
                      double opacity = 1.0;
                      String markChar = '';
                      Color markBg = Colors.transparent;

                      if (_hasAnsweredCurrent) {
                        if (isChosen && isCurrentCorrect) {
                          bg = kMintSoft;
                          borderCol = kMint;
                          shadowCol = const Color(0xFFBDEFE4);
                          badgeBg = kMint;
                          badgeTextCol = Colors.white;
                          textCol = kMintDark;
                          markChar = '✓';
                          markBg = kMint;
                        } else if (isChosen && !isCurrentCorrect) {
                          bg = kPeachSoft;
                          borderCol = kPeach;
                          shadowCol = const Color(0xFFFFD0DA);
                          badgeBg = kPeach;
                          badgeTextCol = Colors.white;
                          textCol = kPeachDark;
                          markChar = '✕';
                          markBg = kPeach;
                        } else if (!isCurrentCorrect && isThisRight) {
                          bg = kMintSoft;
                          borderCol = kMint;
                          shadowCol = const Color(0xFFBDEFE4);
                          badgeBg = kMint;
                          badgeTextCol = Colors.white;
                          textCol = kMintDark;
                          markChar = '✓';
                          markBg = kMint;
                        } else {
                          opacity = 0.45;
                        }
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Opacity(
                          opacity: opacity,
                          child: GestureDetector(
                            onTap: () => _onSelectOption(optIdx),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              constraints: const BoxConstraints(minHeight: 58),
                              padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: borderCol, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: shadowCol,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        letter,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          color: badgeTextCol,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          optEn,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: textCol,
                                            decoration: (_hasAnsweredCurrent &&
                                                    isChosen &&
                                                    !isCurrentCorrect)
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                        if (optVi.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            optVi,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: kMute,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: markBg,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: markChar.isNotEmpty
                                            ? markBg
                                            : const Color(0xFFE5DCFC),
                                        width: 2,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        markChar,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),

        // 3. Bottom Feedback Sheet (M06b Đúng / M06c Sai)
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

  Widget _buildCandyFeedbackSheet(ExerciseQuestion q) {
    final isOk = _isCorrectByQ[_qIdx] ?? false;
    final chosenIdx = _selectedOptIdxByQ[_qIdx] ?? 0;
    final rightIdx = _findCorrectOptionIndex(q);
    final chosenLetter = String.fromCharCode(65 + chosenIdx);
    final rightLetter = String.fromCharCode(65 + rightIdx);
    final chosenText = q.getOptionEn(chosenIdx);
    final rightText = q.getOptionEn(rightIdx);
    final isLast = _queuePos >= _activeQueue.length - 1;

    final okTitles = ['Chuẩn luôn!', 'Giỏi quá!', 'Tuyệt vời!', 'Xuất sắc!'];
    final title = isOk
        ? okTitles[_qIdx % okTitles.length]
        : 'Suýt đúng rồi!';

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
              colors: isOk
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
                  color: isOk ? kMintDark : kPeachDark,
                ),
              ),
              const SizedBox(height: 12),

              // Pill hiển thị đáp án đối chiếu
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                          isOk ? rightLetter : chosenLetter,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: isOk
                          ? Text(
                              rightText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: kMintDark,
                              ),
                            )
                          : RichText(
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: chosenText,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: kPeachDark.withValues(alpha: 0.75),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: ' → ',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: kMute,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '$rightLetter · $rightText',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: kMintDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),

              if (q.explanation.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '💡 ${q.explanation}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: kMute,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              if (isOk)
                _buildCandy3DButton(
                  label: isLast
                      ? (_isSubmitting ? 'Đang lưu...' : 'Xem kết quả 🏆')
                      : 'Câu tiếp theo →',
                  isMint: true,
                  onTap: _isSubmitting ? () {} : _onNextQuestionOrFinish,
                )
              else
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_qIdx < widget.sentencesEn.length) {
                          _seekToSentence(widget.sentencesEn[_qIdx]);
                        } else {
                          _replayFromStart();
                        }
                      },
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
                        onTap: _isSubmitting ? () {} : _onNextQuestionOrFinish,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),

        // Mascot Avatar Badge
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
                        isOk ? '🥳' : '💪',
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
                      isOk ? '🥳' : '💪',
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
  // M11a · MÀN HÌNH KẾT QUẢ NGHE HIỂU TỔNG QUÁT (3 NGÔI SAO + MASCOT)
  // ===========================================================================
  Widget _buildM11aResultScreen(BuildContext context) {
    final total = widget.questions.length;
    int correctCount = 0;
    final wrongIndices = <int>[];

    for (int i = 0; i < total; i++) {
      if (_isCorrectByQ[i] == true) {
        correctCount++;
      } else {
        wrongIndices.add(i);
      }
    }

    final ratio = total > 0 ? (correctCount / total) : 1.0;
    final stars = ratio >= 0.9 ? 3 : (ratio >= 0.6 ? 2 : (ratio > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Nắm ý chính siêu đỉnh! 🎧'
        : (stars == 2 ? 'Nghe hiểu tốt lắm! 💪' : 'Nghe lại lần nữa nhé! 🌱');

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
                  isPathway: widget.autoReturnOnComplete,
                  onRetry: _syncAttemptToServer,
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
                              text: '$correctCount',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            TextSpan(
                              text: '/$total',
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

                // 3 Stat Pills
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildResultStatPill('✅ $correctCount/$total'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🎧 ${_totalListens > 0 ? _totalListens : 1}'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🐢 $_slowUses'),
                  ],
                ),

                const SizedBox(height: 16),

                // Danh sách tóm tắt từng câu trả lời
                ...List.generate(total, (i) {
                  final q = widget.questions[i];
                  final isGood = _isCorrectByQ[i] == true;
                  final chosenIdx = _selectedOptIdxByQ[i];
                  final rightIdx = _findCorrectOptionIndex(q);
                  final chosenText =
                      chosenIdx != null ? q.getOptionEn(chosenIdx) : '—';
                  final rightText = q.getOptionEn(rightIdx);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isGood ? Colors.white : const Color(0xFFFFF6F8),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: isGood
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
                            color: isGood ? kMint : kPeach,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isGood)
                                Text(
                                  chosenText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: kPeachDark,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              Text(
                                rightText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: kMintDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isGood ? kMintSoft : kPeachSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            isGood ? '✓' : '✕',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isGood ? kMintDark : kPeachDark,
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

        // Bottom Buttons
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            children: [
              _buildCandy3DButton(
                label: widget.autoReturnOnComplete ? 'Tiếp theo ➔' : 'Học tiếp ✨',
                onTap: () {
                  if (widget.autoReturnOnComplete) {
                    final pct = total > 0 ? ((correctCount * 100) / total).round() : 100;
                    Navigator.of(context).pop(pct);
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              ),
              if (wrongIndices.isNotEmpty) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => _retryWrongQuestions(wrongIndices),
                  child: Text(
                    '↺ Luyện lại ${wrongIndices.length} câu sai',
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

  // ===========================================================================
  // SHARED CANDY CONTROLS
  // ===========================================================================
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
        height: 40,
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
              width: 28,
              height: 28,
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
