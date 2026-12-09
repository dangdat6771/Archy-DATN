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

class ImageChoiceCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final List<ExerciseQuestion> questions;
  final List<TranscriptSentence> sentencesEn;
  final List<TranscriptSentence> sentencesVi;
  final Duration totalDuration;
  final String? audioUrl;
  final bool autoReturnOnComplete;

  const ImageChoiceCandyFlow({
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
  State<ImageChoiceCandyFlow> createState() => _ImageChoiceCandyFlowState();
}

class _ImageChoiceCandyFlowState extends State<ImageChoiceCandyFlow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Candy Pastel 3D Palette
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
  static const Color kSky = Color(0xFF0891B2);
  static const Color kSkySoft = Color(0xFFECFEFF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  // Bộ ảnh mặc định thuộc Chủ đề Cầu Rồng nếu câu hỏi chưa có đủ 4 phương án ảnh
  static const List<ExerciseImageOption> kDefaultGallery = [
    ExerciseImageOption(
      id: 'A',
      label: 'The Dragon Bridge shaped like a golden steel dragon',
      labelVi: 'Cầu Rồng với kết cấu vòm rồng thép màu vàng',
      imageUrl:
          'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=800&q=80',
    ),
    ExerciseImageOption(
      id: 'B',
      label: 'Ships passing along the illuminated river at night',
      labelVi: 'Tàu thuyền di chuyển trên sông Hàn ban đêm',
      imageUrl:
          'https://images.unsplash.com/photo-1544551763-46a013bb70d5?auto=format&fit=crop&w=800&q=80',
    ),
    ExerciseImageOption(
      id: 'C',
      label: 'High-rise glass office tower',
      labelVi: 'Tòa tháp văn phòng mặt dựng kính',
      imageUrl:
          'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?auto=format&fit=crop&w=800&q=80',
    ),
    ExerciseImageOption(
      id: 'D',
      label: 'Architectural blueprint and scale model',
      labelVi: 'Bản vẽ kỹ thuật và mô hình tỷ lệ',
      imageUrl:
          'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
    ),
  ];

  final AudioPlayer _player = AudioPlayer();
  late AnimationController _floatCtrl;
  Timer? _simTimer;

  // Stage: 0 = Màn hình Bắt đầu (Intro), 1 = Sân khấu Nghe & Chọn hình 2x2 (Quiz), 2 = Tổng kết 3 Sao (Result)
  int _stage = 0;

  // Danh sách câu hỏi & hàng đợi làm bài
  List<int> _activeQueue = [];
  int _queuePos = 0;
  int get _qIdx => _activeQueue.isNotEmpty ? _activeQueue[_queuePos] : 0;

  // Lưu trữ phương án hình cho từng câu
  final Map<int, List<ExerciseImageOption>> _optionsByQ = {};
  final Map<int, String> _correctIdByQ = {};
  final Map<int, String?> _selectedIdByQ = {};
  final Map<int, bool> _isCorrectByQ = {};

  bool _hasCheckedCurrent = false;
  bool _showFeedbackSheet = false;
  bool _showSentenceHint = false;
  int _streak = 0;

  // Audio segment state (cắt từng câu hoặc phát audio riêng của câu)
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

    _initImageChoiceQuestions();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initDraftSession());

    _player.onPositionChanged.listen((pos) {
      if (!mounted || !_isPlaying) return;
      final q = _getCurrentQuestion();
      // Nếu câu có audio riêng thì tính theo thời lượng câu
      if (q.audioUrl != null && q.audioUrl!.isNotEmpty) {
        return;
      }
      final seg = _getCurrentSegment();
      final segDur = math.max(800, seg.endMs - seg.startMs);
      final elapsed = pos.inMilliseconds - seg.startMs;
      final p = (elapsed / segDur).clamp(0.0, 1.0);
      setState(() => _segProgress = p);

      if (pos.inMilliseconds >= seg.endMs) {
        _stopSegmentPlayback(completed: true);
      }
    });

    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      _stopSegmentPlayback(completed: true);
    });
  }

  void _initImageChoiceQuestions() {
    final total = widget.questions.length;
    _activeQueue = List.generate(total, (i) => i);
    _optionsByQ.clear();
    _correctIdByQ.clear();
    _selectedIdByQ.clear();
    _isCorrectByQ.clear();

    for (int i = 0; i < total; i++) {
      final q = widget.questions[i];
      List<ExerciseImageOption> opts = [];
      if (q.imageOptions.length >= 2) {
        opts = List.generate(q.imageOptions.length.clamp(2, 4).toInt(), (idx) {
          final item = q.imageOptions[idx];
          final letter = String.fromCharCode(65 + idx);
          return ExerciseImageOption(
            id: letter,
            label: item.label.isNotEmpty ? item.label : kDefaultGallery[idx % 4].label,
            labelVi: item.labelVi,
            imageUrl: item.imageUrl.isNotEmpty
                ? item.imageUrl
                : kDefaultGallery[idx % 4].imageUrl,
          );
        });
      } else {
        opts = List<ExerciseImageOption>.from(kDefaultGallery);
      }
      _optionsByQ[i] = opts;

      // Xác định đáp án hình đúng (A, B, C, D)
      String corrId = (q.correctOptionId ?? '').trim().toUpperCase();
      if (corrId.isEmpty || !opts.any((o) => o.id == corrId)) {
        final matched = opts.where((o) {
          return q.correctAnswers.any((c) {
            final cleanC = c.trim().toLowerCase();
            return cleanC == o.id.toLowerCase() ||
                (o.label.isNotEmpty && cleanC == o.label.toLowerCase()) ||
                (o.imageUrl.isNotEmpty && c.trim() == o.imageUrl);
          });
        }).toList();
        corrId = matched.isNotEmpty ? matched.first.id : opts.first.id;
      }
      _correctIdByQ[i] = corrId;
      _selectedIdByQ[i] = null;
    }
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
            _initImageChoiceQuestions();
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
          if (saved != null && saved.answer['value'] != null) {
            _selectedIdByQ[i] = saved.answer['value'].toString();
          }
        }
        _stage = 1;
        if (widget.questions.isNotEmpty) {
          _queuePos = snap.currentIndex.clamp(0, widget.questions.length - 1);
        }
      });

      if (action == CandyResumeAction.submitNow) {
        await _finishAndSubmit();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _stopSegmentPlayback();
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

  ExerciseQuestion _getCurrentQuestion() {
    if (_qIdx >= 0 && _qIdx < widget.questions.length) {
      return widget.questions[_qIdx];
    }
    return ExerciseQuestion(
      qid: 'q1',
      prompt:
          'The Dragon Bridge is 666 meters long and looks like a steel dragon.',
      promptVi:
          'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
      questionText: 'Hình ảnh nào khớp với mô tả kiến trúc Cầu Rồng bằng thép dài 666 mét?',
      options: const ['A', 'B', 'C', 'D'],
      imageOptions: kDefaultGallery,
      correctOptionId: 'A',
      correctAnswers: const ['A'],
      explanation:
          'Câu nghe mô tả Cầu Rồng dài 666 mét mang hình dáng rồng thép — tương ứng hình A.',
    );
  }

  TranscriptSentence _getCurrentSegment() {
    if (_qIdx < widget.sentencesEn.length) {
      return widget.sentencesEn[_qIdx];
    }
    if (widget.sentencesEn.isNotEmpty) {
      return widget.sentencesEn.last;
    }
    final totalMs = widget.totalDuration.inMilliseconds > 0
        ? widget.totalDuration.inMilliseconds
        : 28000;
    final count = math.max(1, widget.questions.length);
    final step = (totalMs / count).round();
    final start = _qIdx * step;
    final end = (_qIdx == count - 1) ? totalMs : (start + step);
    return TranscriptSentence(
      index: _qIdx,
      speaker: '',
      text: _getCurrentQuestion().prompt,
      fullLine: _getCurrentQuestion().prompt,
      startMs: start,
      endMs: end,
    );
  }

  String _getVietnameseMeaningForQuestion(int qIndex) {
    final q = qIndex < widget.questions.length ? widget.questions[qIndex] : null;
    if (q != null) {
      if (q.promptVi != null && q.promptVi!.trim().isNotEmpty) {
        return q.promptVi!.trim();
      }
    }
    if (qIndex < widget.sentencesVi.length) {
      return widget.sentencesVi[qIndex].text;
    }
    return 'Nghe kỹ câu chỉ dẫn hoặc mô tả và chọn bức hình khớp nhất.';
  }

  Future<void> _playCurrentSegment() async {
    _simTimer?.cancel();
    final q = _getCurrentQuestion();
    final seg = _getCurrentSegment();
    final segDurMs = math.max(2200, seg.endMs - seg.startMs);
    final rate = _isSlow ? 0.75 : 1.0;

    setState(() {
      _isPlaying = true;
      _segProgress = 0.0;
      _currentListens++;
      _totalListens++;
    });

    final customAudioUrl = q.audioUrl;
    final url = (customAudioUrl != null && customAudioUrl.trim().isNotEmpty)
        ? customAudioUrl.trim()
        : widget.audioUrl;

    if (url != null && url.isNotEmpty) {
      try {
        final hasCustom = customAudioUrl != null && customAudioUrl.trim().isNotEmpty;
        final startPos = hasCustom ? Duration.zero : Duration(milliseconds: seg.startMs);
        await SmoothAudioService.playFrom(
          _player,
          url,
          position: startPos,
          rate: rate,
        );
      } catch (_) {}
    }

    final scaledMs = (segDurMs / rate).round();
    const tickMs = 60;
    int elapsed = 0;
    _simTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      elapsed += tickMs;
      final p = (elapsed / scaledMs).clamp(0.0, 1.0);
      if (p > _segProgress) {
        setState(() => _segProgress = p);
      }
      if (elapsed >= scaledMs) {
        timer.cancel();
        _stopSegmentPlayback(completed: true);
      }
    });
  }

  Future<void> _stopSegmentPlayback({bool completed = false}) async {
    _simTimer?.cancel();
    try {
      await _player.pause();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      if (completed) _segProgress = 1.0;
    });
  }

  void _togglePlaySegment() {
    if (_isPlaying) {
      _stopSegmentPlayback(completed: false);
    } else {
      _playCurrentSegment();
    }
  }

  void _toggleSlowSpeed() {
    setState(() {
      _isSlow = !_isSlow;
      if (_isSlow) _slowUses++;
    });
    if (_isPlaying) {
      _playCurrentSegment();
    }
  }

  void _selectOption(String optionId) {
    if (_hasCheckedCurrent) return;
    setState(() {
      _selectedIdByQ[_qIdx] = optionId;
    });
    final exId = widget.exercise?.id ?? '';
    if (exId.isNotEmpty && _qIdx < widget.questions.length) {
      final q = widget.questions[_qIdx];
      final qid = q.qid.isNotEmpty ? q.qid : 'q${_qIdx + 1}';
      AttemptSessionService.instance.saveAnswer(
        exerciseId: exId,
        attemptId: _sessionAttemptId,
        qid: qid,
        answer: {'value': optionId},
        currentIndex: _queuePos,
      );
    }
  }

  void _checkCurrentAnswer() {
    if (_hasCheckedCurrent) return;
    final selectedId = _selectedIdByQ[_qIdx];
    if (selectedId == null || selectedId.isEmpty) return;

    final correctId = _correctIdByQ[_qIdx] ?? 'A';
    final isOk = selectedId.toUpperCase() == correctId.toUpperCase();

    _stopSegmentPlayback(completed: false);

    setState(() {
      _isCorrectByQ[_qIdx] = isOk;
      _hasCheckedCurrent = true;
      _showFeedbackSheet = true;
      if (isOk) {
        _streak++;
      } else {
        _streak = 0;
      }
    });
  }

  void _nextQuestionOrFinish() {
    if (_queuePos < _activeQueue.length - 1) {
      setState(() {
        _queuePos++;
        _hasCheckedCurrent = false;
        _showFeedbackSheet = false;
        _showSentenceHint = false;
        _currentListens = 0;
        _segProgress = 0.0;
      });
    } else {
      _finishAndSubmit();
    }
  }

  Future<void> _finishAndSubmit() async {
    _stopSegmentPlayback(completed: false);
    setState(() {
      _showFeedbackSheet = false;
      _isSubmitting = true;
    });

    if (widget.exercise != null) {
      try {
        final submissionAnswers = <Map<String, dynamic>>[];
        for (int i = 0; i < widget.questions.length; i++) {
          final q = widget.questions[i];
          final chosenId = _selectedIdByQ[i] ?? '';
          submissionAnswers.add({
            'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
            'value': chosenId,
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
      } catch (err) {
        debugPrint('Lỗi nộp bài nghe chọn hình qua API: $err');
        _syncSaved = false;
        _syncError = err.toString().replaceFirst('ApiException: ', '');
      }
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _stage = 2;
    });
  }

  Future<void> _retrySyncToServer() async {
    if (widget.exercise == null) return;
    setState(() => _syncError = null);
    try {
      final submissionAnswers = <Map<String, dynamic>>[];
      for (int i = 0; i < widget.questions.length; i++) {
        final q = widget.questions[i];
        final chosenId = _selectedIdByQ[i] ?? '';
        submissionAnswers.add({
          'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
          'value': chosenId,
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
    } catch (err) {
      if (mounted) {
        setState(() {
          _syncSaved = false;
          _syncError = err.toString().replaceFirst('ApiException: ', '');
        });
      }
    }
  }

  void _restartAllQuestions() {
    final total = widget.questions.length;
    setState(() {
      for (int i = 0; i < total; i++) {
        _selectedIdByQ[i] = null;
      }
      _isCorrectByQ.clear();
      _activeQueue = List.generate(total, (i) => i);
      _queuePos = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
      _showSentenceHint = false;
      _streak = 0;
      _currentListens = 0;
      _totalListens = 0;
      _slowUses = 0;
      _stage = 1;
    });
  }

  void _retryWrongQuestionsOnly(List<int> wrongIndices) {
    if (wrongIndices.isEmpty) {
      _restartAllQuestions();
      return;
    }
    setState(() {
      for (final idx in wrongIndices) {
        _selectedIdByQ[idx] = null;
        _isCorrectByQ.remove(idx);
      }
      _activeQueue = List<int>.from(wrongIndices);
      _queuePos = 0;
      _hasCheckedCurrent = false;
      _showFeedbackSheet = false;
      _showSentenceHint = false;
      _currentListens = 0;
      _stage = 1;
    });
  }

  void _showImageZoomDialog(ExerciseImageOption opt) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: kGrapeSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '🖼️ Hình ${opt.id}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: kGrapeDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF2EEFC),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: kInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _buildNetworkOrFallbackImage(
                    opt.imageUrl,
                    opt.id,
                  ),
                ),
              ),
              if (opt.labelVi.isNotEmpty || opt.label.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  opt.labelVi.isNotEmpty ? opt.labelVi : opt.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                if (opt.labelVi.isNotEmpty && opt.label.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    opt.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: kMute,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  int get _answeredQuestionsCount {
    return _selectedIdByQ.values
        .where((v) => v != null && v.trim().isNotEmpty)
        .length;
  }

  Future<void> _handleExitRequest() async {
    final answered = _answeredQuestionsCount;
    final total = widget.questions.length;
    if (_stage == 2 || answered == 0) {
      await _stopSegmentPlayback(completed: false);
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
      await _finishAndSubmit();
      return;
    }
    if (action == CandyExitAction.exit) {
      await _stopSegmentPlayback(completed: false);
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
              Color(0xFFECFEFF),
              Color(0xFFF3EEFF),
              Color(0xFFFBF9FF),
            ],
          ),
        ),
        child: _stage == 0
            ? _buildStartScreen(context)
            : _stage == 1
                ? _buildQuizScreen(context)
                : _buildResultScreen(context),
      ),
    );
  }

  // ===========================================================================
  // MÀN HÌNH 1 · MÀN HÌNH BẮT ĐẦU (MASCOT + PREVIEW 4 THẺ HÌNH A B C D)
  // ===========================================================================
  Widget _buildStartScreen(BuildContext context) {
    final totalQuestions = widget.questions.length;
    final rawTitle = widget.exercise?.title ??
        widget.prototypeLesson?.title ??
        'Nghe chỉ đường và chọn hình';
    final cleanTitle = rawTitle
        .replaceFirst(
          RegExp(
            r'^Nghe\s*(chỉ đường|mô tả[^:]*|và)?\s*chọn hình( đúng)?\s*[:\-·]\s*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    final previewOpts = _optionsByQ[0] ?? kDefaultGallery;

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
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('🖼️', style: TextStyle(fontSize: 15)),
                    SizedBox(width: 5),
                    Text(
                      'Nghe chọn hình',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: kGrapeDark,
                      ),
                    ),
                  ],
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
                      colors: [Color(0xFFE4F8FF), Color(0xFFEEE6FF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kGrape.withValues(alpha: 0.16),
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
                        child: Text('🗺️', style: TextStyle(fontSize: 18)),
                      ),
                      const Positioned(
                        top: 24,
                        right: 14,
                        child: Text('🖼️', style: TextStyle(fontSize: 17)),
                      ),
                      const Positioned(
                        bottom: 48,
                        left: 18,
                        child: Text('✨', style: TextStyle(fontSize: 15)),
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
                              width: 108,
                              height: 108,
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
                                    child: Text('🦉', style: TextStyle(fontSize: 52)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFDCEEF8),
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Text(
                              'Nghe chỉ dẫn rồi chạm chọn bức hình đúng nhé! 🎧🖼️',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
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
                              fontSize: 21,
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
                              _buildMiniHeroTag('🎬 $totalQuestions câu nghe'),
                              _buildMiniHeroTag('🖼️ 4 hình A B C D'),
                              _buildMiniHeroTag('⏱ 3 phút'),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Preview Lưới 4 Hình Ảnh Minh Họa A - B - C - D
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '🖼️ Xem trước bộ thẻ hình trong bài:',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kMintSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'Chạm để chọn',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: kMintDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 86,
                        child: Row(
                          children: List.generate(
                            math.min(4, previewOpts.length),
                            (idx) {
                              final opt = previewOpts[idx];
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: idx < 3 ? 8 : 0,
                                  ),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: SizedBox.expand(
                                          child: _buildNetworkOrFallbackImage(
                                            opt.imageUrl,
                                            opt.id,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 6,
                                        left: 6,
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: kGrape,
                                            borderRadius:
                                                BorderRadius.circular(7),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Colors.black26,
                                                offset: Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              opt.id,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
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

                // 3 Feature Tiles
                Row(
                  children: [
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🎧',
                        bg: kGrapeSoft,
                        label: 'Nghe chỉ dẫn',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🐢',
                        bg: kSunSoft,
                        label: 'Chậm 0.75x',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFeatureCard(
                        emoji: '🖼️',
                        bg: kMintSoft,
                        label: 'Chọn đúng hình',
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
            label: 'Bắt đầu nghe & chọn hình 🚀',
            onTap: () {
              setState(() {
                _stage = 1;
                _queuePos = 0;
                _hasCheckedCurrent = false;
                _showFeedbackSheet = false;
                _showSentenceHint = false;
              });
            },
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // MÀN HÌNH 2 · SÂN KHẤU NGHE TỪNG CÂU & CHỌN HÌNH 2x2 (A, B, C, D)
  // ===========================================================================
  Widget _buildQuizScreen(BuildContext context) {
    final totalInQueue = math.max(1, _activeQueue.length);
    final q = _getCurrentQuestion();
    final seg = _getCurrentSegment();
    final opts = _optionsByQ[_qIdx] ?? kDefaultGallery;
    final selectedId = _selectedIdByQ[_qIdx];
    final correctId = _correctIdByQ[_qIdx] ?? 'A';
    final segDurSec = math.max(2, ((seg.endMs - seg.startMs) / 1000).round());
    final curSec = (_segProgress * segDurSec).round();

    return Stack(
      children: [
        Column(
          children: [
            // 1. Top Candy Progress Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
              child: Row(
                children: [
                  _buildCandyIconButton(
                    icon: Icons.close_rounded,
                    onTap: _handleExitRequest,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 15,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECE6FB),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor:
                              ((_queuePos + 1) / totalInQueue).clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF38BDF8),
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
                  const SizedBox(width: 8),
                  if (_streak > 0) ...[
                    Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: BoxDecoration(
                        color: kSunSoft,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: kSun, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          '🔥 $_streak',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF8C5E00),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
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
                    child: Center(
                      child: Text(
                        '${_queuePos + 1}/$totalInQueue',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: kGrapeDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Main Scrollable Quiz Area
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  18,
                  4,
                  18,
                  _showFeedbackSheet ? 270 : 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sân khấu Audio từng câu (Compact Candy Audio Stage)
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE6F7FF), Color(0xFFF1EAFF)],
                        ),
                        border: Border.all(
                          color: const Color(0xFFD7CEFA),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kGrape.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              // Nút Play/Pause 3D tròn
                              GestureDetector(
                                onTap: _togglePlaySegment,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 54,
                                  height: 54,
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
                                        offset: Offset(0, 4),
                                      ),
                                      BoxShadow(
                                        color: kGrape.withValues(alpha: 0.3),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.volume_up_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Sóng âm 18 cột + Thời gian câu
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _isPlaying
                                              ? '🔊 Đang phát câu #${_qIdx + 1}...'
                                              : '🎧 Bấm loa để nghe chỉ dẫn #${_qIdx + 1}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: kGrapeDark,
                                          ),
                                        ),
                                        Text(
                                          '00:${curSec.toString().padLeft(2, '0')} / 00:${segDurSec.toString().padLeft(2, '0')}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: kMute,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 26,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: List.generate(18, (i) {
                                          final activeBar =
                                              (_segProgress * 18).floor();
                                          final isPast = i <= activeBar &&
                                              _segProgress > 0;
                                          final baseH =
                                              8.0 + ((i * 7 + 3) % 16);
                                          return AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 110,
                                            ),
                                            width: 5.5,
                                            height: _isPlaying
                                                ? math.max(
                                                    8.0,
                                                    (baseH + ((i * 5) % 8))
                                                        .toDouble(),
                                                  )
                                                : baseH,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                              color: isPast
                                                  ? kGrape
                                                  : const Color(0xFFD5C9F7),
                                            ),
                                          );
                                        }),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          // Hàng nút điều khiển nhanh: Nghe lại · Chậm 0.75x · Gợi ý câu nghe
                          Row(
                            children: [
                              _buildAudioControlPill(
                                icon: Icons.replay_rounded,
                                label: 'Nghe lại',
                                isActive: false,
                                onTap: _playCurrentSegment,
                              ),
                              const SizedBox(width: 8),
                              _buildAudioControlPill(
                                emoji: '🐢',
                                label: _isSlow ? 'Chậm 0.75x' : '1.0x',
                                isActive: _isSlow,
                                activeBg: kSunSoft,
                                activeBorder: kSun,
                                activeText: const Color(0xFF7A5200),
                                onTap: _toggleSlowSpeed,
                              ),
                              const Spacer(),
                              _buildAudioControlPill(
                                emoji: _showSentenceHint ? '🙈' : '💡',
                                label: _showSentenceHint ? 'Ẩn gợi ý' : 'Gợi ý',
                                isActive: _showSentenceHint,
                                activeBg: kMintSoft,
                                activeBorder: kMint,
                                activeText: kMintDark,
                                onTap: () => setState(
                                  () => _showSentenceHint = !_showSentenceHint,
                                ),
                              ),
                            ],
                          ),

                          // Khung gợi ý nếu sinh viên bật Gợi ý hoặc đã Kiểm tra xong
                          if (_showSentenceHint || _hasCheckedCurrent) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFD8D0F5),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '🇬🇧 "${q.prompt}"',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: kInk,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '🇻🇳 ${_getVietnameseMeaningForQuestion(_qIdx)}',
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
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Câu hỏi định hướng ngắn gọn
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFE8E0FA),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: kSkySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text('🖼️', style: TextStyle(fontSize: 16)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (q.questionText != null &&
                                      q.questionText!.trim().isNotEmpty)
                                  ? q.questionText!.trim()
                                  : 'Chạm chọn bức hình khớp với chỉ dẫn / mô tả bạn vừa nghe:',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // =========================================================
                    // LƯỚI 2x2 THẺ HÌNH ẢNH TƯƠNG TÁC 3D (A, B, C, D)
                    // =========================================================
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: opts.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.88,
                      ),
                      itemBuilder: (ctx, optIdx) {
                        final opt = opts[optIdx];
                        final isSelected = selectedId == opt.id;
                        final isCorrectOption =
                            opt.id.toUpperCase() == correctId.toUpperCase();
                        return _buildImageChoiceCard(
                          opt: opt,
                          isSelected: isSelected,
                          isChecked: _hasCheckedCurrent,
                          isCorrectOption: isCorrectOption,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // 3. Bottom Check Button
            if (!_showFeedbackSheet)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: _buildCandy3DButton(
                  label: 'Kiểm tra hình đã chọn ✨',
                  enabled: selectedId != null && !_hasCheckedCurrent,
                  onTap: _checkCurrentAnswer,
                ),
              ),
          ],
        ),

        // 4. Dim Overlay + Feedback Bottom Sheet
        if (_showFeedbackSheet) ...[
          Positioned.fill(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                color: kInk.withValues(alpha: 0.18),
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

  Widget _buildImageChoiceCard({
    required ExerciseImageOption opt,
    required bool isSelected,
    required bool isChecked,
    required bool isCorrectOption,
  }) {
    Color borderCol = const Color(0xFFE3DCFA);
    Color shadowCol = const Color(0xFFEAE3FA);
    Color bgCol = Colors.white;
    Color badgeBg = const Color(0xFF2E2950).withValues(alpha: 0.78);
    Color badgeTextCol = Colors.white;
    Widget? statusBadge;

    if (isChecked) {
      if (isCorrectOption) {
        borderCol = kMint;
        shadowCol = const Color(0xFF9EE8D8);
        bgCol = kMintSoft;
        badgeBg = kMint;
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: kMint,
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded, size: 13, color: Colors.white),
              SizedBox(width: 2),
              Text(
                'Đúng',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      } else if (isSelected && !isCorrectOption) {
        borderCol = kPeach;
        shadowCol = const Color(0xFFFFC2CE);
        bgCol = kPeachSoft;
        badgeBg = kPeachDark;
        statusBadge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: kPeachDark,
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close_rounded, size: 13, color: Colors.white),
              SizedBox(width: 2),
              Text(
                'Sai',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      }
    } else if (isSelected) {
      borderCol = kGrape;
      shadowCol = const Color(0xFFCBB8FC);
      bgCol = kGrapeSoft;
      badgeBg = kGrape;
    }

    final captionText = isChecked
        ? (opt.label.isNotEmpty ? opt.label : opt.labelVi)
        : (opt.labelVi.isNotEmpty ? opt.labelVi : opt.label);

    return GestureDetector(
      onTap: () => _selectOption(opt.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: bgCol,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: borderCol,
            width: (isSelected || (isChecked && isCorrectOption)) ? 2.8 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowCol,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Phần Hình ảnh
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox.expand(
                        child: _buildNetworkOrFallbackImage(
                          opt.imageUrl,
                          opt.id,
                        ),
                      ),
                    ),

                    // Huy hiệu A / B / C / D góc trái trên
                    Positioned(
                      top: 7,
                      left: 7,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            opt.id,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: badgeTextCol,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Nút phóng to ảnh góc phải trên
                    Positioned(
                      top: 7,
                      right: 7,
                      child: GestureDetector(
                        onTap: () => _showImageZoomDialog(opt),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            size: 16,
                            color: kInk,
                          ),
                        ),
                      ),
                    ),

                    // Nhãn Đúng / Sai sau khi Kiểm tra
                    if (statusBadge != null)
                      Positioned(
                        bottom: 7,
                        right: 7,
                        child: statusBadge,
                      )
                    else if (isSelected)
                      Positioned(
                        bottom: 7,
                        right: 7,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: kGrape,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Nhãn mô tả ngắn dưới chân hình
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 9),
              child: Text(
                captionText.isNotEmpty ? captionText : 'Hình ${opt.id}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isChecked && isCorrectOption
                      ? kMintDark
                      : (isSelected ? kGrapeDark : kInk),
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // MÀN HÌNH 3 · BOTTOM SHEET PHẢN HỒI TỨC THÌ (ĐÚNG / CHƯA ĐÚNG)
  // ===========================================================================
  Widget _buildCandyFeedbackSheet() {
    final isOk = _isCorrectByQ[_qIdx] ?? false;
    final q = _getCurrentQuestion();
    final opts = _optionsByQ[_qIdx] ?? kDefaultGallery;
    final correctId = _correctIdByQ[_qIdx] ?? 'A';
    final correctOpt = opts.firstWhere(
      (o) => o.id.toUpperCase() == correctId.toUpperCase(),
      orElse: () => opts.first,
    );
    final isLastInQueue = _queuePos >= _activeQueue.length - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: isOk ? kMint : kPeach,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isOk ? kMint : kPeach).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isOk ? kMintSoft : kPeachSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    isOk ? '🎉' : '💡',
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOk
                          ? 'Chính xác tuyệt vời!'
                          : 'Đáp án đúng là Hình ${correctOpt.id}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: isOk ? kMintDark : kPeachDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      correctOpt.labelVi.isNotEmpty
                          ? correctOpt.labelVi
                          : correctOpt.label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: kInk,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _playCurrentSegment,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(
                    color: kGrapeSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 16,
                        color: kGrapeDark,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Nghe lại',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: kGrapeDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Thẻ đối chiếu câu nghe & hình ảnh đúng
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isOk
                  ? kMintSoft.withValues(alpha: 0.55)
                  : kPeachSoft.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isOk
                    ? kMint.withValues(alpha: 0.5)
                    : kPeach.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 62,
                    height: 62,
                    child: _buildNetworkOrFallbackImage(
                      correctOpt.imageUrl,
                      correctOpt.id,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🔊 "${q.prompt}"',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: kInk,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        q.explanation.isNotEmpty
                            ? q.explanation
                            : _getVietnameseMeaningForQuestion(_qIdx),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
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

          const SizedBox(height: 14),

          _buildCandy3DButton(
            label: isLastInQueue
                ? (_isSubmitting ? 'Đang lưu kết quả...' : 'Xem kết quả 3 sao 🏆')
                : 'Câu tiếp theo ➜',
            isMint: isOk,
            isPeach: !isOk,
            onTap: _nextQuestionOrFinish,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MÀN HÌNH 4 · TỔNG KẾT 3 SAO & XEM LẠI HÌNH ĐÃ CHỌN (RESULT SCREEN)
  // ===========================================================================
  Widget _buildResultScreen(BuildContext context) {
    final total = math.max(1, widget.questions.length);
    int correctCount = 0;
    final wrongIndices = <int>[];

    for (int i = 0; i < widget.questions.length; i++) {
      if (_isCorrectByQ[i] == true) {
        correctCount++;
      } else {
        wrongIndices.add(i);
      }
    }

    final percent = ((correctCount * 100) / total).round();
    final stars = percent >= 85 ? 3 : (percent >= 55 ? 2 : 1);

    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildCandyIconButton(
                icon: Icons.close_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🏆 Hoàn thành Nghe chọn hình',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: kGrapeDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildCandySyncBanner(
                  syncSaved: _syncSaved,
                  syncError: _syncError,
                  isPathway: widget.autoReturnOnComplete,
                  onRetry: _retrySyncToServer,
                ),
                // 3-Star Celebration Card
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFF4D2), Color(0xFFEEE6FF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kGrape.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 3 Stars
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          final earned = i < stars;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Transform.translate(
                              offset: Offset(0, i == 1 ? -8 : 0),
                              child: Text(
                                earned ? '⭐' : '☆',
                                style: TextStyle(
                                  fontSize: i == 1 ? 44 : 36,
                                  color: earned ? kSunDark : kMute,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        percent >= 85
                            ? 'Tai nghe định hướng & quan sát hình siêu đỉnh! 🎉'
                            : 'Làm tốt lắm! Cùng xem lại các bức hình bên dưới nhé 💪',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: kGrapeDark,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3 Stat Pills
                      Row(
                        children: [
                          Expanded(
                            child: _buildResultStatBox(
                              label: 'Chọn đúng',
                              value: '$correctCount/$total hình',
                              bg: kMintSoft,
                              textCol: kMintDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildResultStatBox(
                              label: 'Lượt nghe',
                              value: '$_totalListens lần',
                              bg: Colors.white,
                              textCol: kGrapeDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildResultStatBox(
                              label: 'Chậm 0.75x',
                              value: '$_slowUses lần',
                              bg: kSunSoft,
                              textCol: const Color(0xFF8C5E00),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  '🖼️ Xem lại từng câu & Hình ảnh đáp án:',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 10),

                // Danh sách từng câu kèm ảnh thu nhỏ
                ...List.generate(widget.questions.length, (idx) {
                  final q = widget.questions[idx];
                  final opts = _optionsByQ[idx] ?? kDefaultGallery;
                  final corrId = _correctIdByQ[idx] ?? 'A';
                  final chosenId = _selectedIdByQ[idx] ?? '-';
                  final isOk = _isCorrectByQ[idx] == true;
                  final corrOpt = opts.firstWhere(
                    (o) => o.id.toUpperCase() == corrId.toUpperCase(),
                    orElse: () => opts.first,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isOk
                              ? kMint.withValues(alpha: 0.65)
                              : kPeach.withValues(alpha: 0.65),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFEFE9FB),
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _showImageZoomDialog(corrOpt),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: SizedBox(
                                    width: 68,
                                    height: 68,
                                    child: _buildNetworkOrFallbackImage(
                                      corrOpt.imageUrl,
                                      corrOpt.id,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kMint,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Hình ${corrOpt.id}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isOk ? kMintSoft : kPeachSoft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isOk
                                            ? '✓ Câu #${idx + 1}: Đúng (Hình $corrId)'
                                            : '✕ Câu #${idx + 1}: Chọn $chosenId → Đúng là $corrId',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: isOk ? kMintDark : kPeachDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  q.prompt,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: kInk,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _getVietnameseMeaningForQuestion(idx),
                                  style: const TextStyle(
                                    fontSize: 11.5,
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
                }),
              ],
            ),
          ),
        ),

        // Bottom Buttons
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          child: Column(
            children: [
              if (wrongIndices.isNotEmpty) ...[
                _buildCandy3DButton(
                  label: 'Làm lại ${wrongIndices.length} câu chưa đúng 🔄',
                  isPeach: true,
                  onTap: () => _retryWrongQuestionsOnly(wrongIndices),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _restartAllQuestions,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFD8CEFA),
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFE7DFFA),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            '🔁 Luyện lại',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _buildCandy3DButton(
                      label: widget.autoReturnOnComplete
                          ? 'Tiếp theo ➔'
                          : 'Hoàn thành ✨',
                      isMint: true,
                      onTap: () {
                        if (widget.autoReturnOnComplete) {
                          final pct = total > 0
                              ? ((correctCount * 100) / total).round()
                              : 100;
                          Navigator.of(context).pop(pct);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // HELPER WIDGETS
  // ===========================================================================
  Widget _buildNetworkOrFallbackImage(String imageUrl, String optionId) {
    final fallbackAssets = [
      'assets/images/cover_intro.jpg',
      'assets/images/cover_studio.jpg',
      'assets/images/cover_building.jpg',
      'assets/images/cover_presentation.jpg',
    ];
    final assetIdx = optionId.codeUnitAt(0) % fallbackAssets.length;

    if (imageUrl.trim().isEmpty) {
      return Image.asset(
        fallbackAssets[assetIdx],
        fit: BoxFit.cover,
      );
    }

    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAssets[assetIdx],
          fit: BoxFit.cover,
        ),
      );
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(
        fallbackAssets[assetIdx],
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildAudioControlPill({
    IconData? icon,
    String? emoji,
    required String label,
    required bool isActive,
    Color activeBg = kGrapeSoft,
    Color activeBorder = kGrape,
    Color activeText = kGrapeDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: isActive ? activeBorder : const Color(0xFFDDD4F7),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null)
              Text(emoji, style: const TextStyle(fontSize: 13))
            else if (icon != null)
              Icon(
                icon,
                size: 15,
                color: isActive ? activeText : kGrapeDark,
              ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isActive ? activeText : kInk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultStatBox({
    required String label,
    required String value,
    required Color bg,
    required Color textCol,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: textCol,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: kMute,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniHeroTag(String text) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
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
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
        ],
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
        child: Icon(icon, color: kInk, size: 22),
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
    final List<Color> gradColors = !enabled
        ? [const Color(0xFFD9D2EC), const Color(0xFFC5BBE0)]
        : isMint
            ? [const Color(0xFF5CE6CA), kMint]
            : isPeach
                ? [const Color(0xFFFFA6B8), kPeach]
                : [const Color(0xFFA084FF), kGrape];

    final Color shadowCol = !enabled
        ? const Color(0xFFACA2C8)
        : isMint
            ? kMintDark
            : isPeach
                ? kPeachDark
                : kGrapeDark;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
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
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}
