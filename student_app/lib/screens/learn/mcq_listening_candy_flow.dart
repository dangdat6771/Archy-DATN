import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import '../../providers/topic_provider.dart';
import '../../providers/pathway_provider.dart';
import '../../widgets/ai_assistant_sheets.dart';
import '../../widgets/candy_exercise_helpers.dart';
import 'listening_exercise_screen.dart' show TranscriptSentence;

/// Luồng màn hình riêng cho bài Nghe & Trả lời Trắc nghiệm (listening_mcq):
/// - Sticky Audio Player Dock trên cùng (Play/Pause, tua -5s, tốc độ 0.75x, thanh trượt)
/// - 1 bản Transcript tiếng Anh chuẩn từ Admin (bật/tắt tại chỗ, chạm câu để tua)
/// - Thanh số câu hỏi (1..N) chuyển câu tự do + 4 thẻ đáp án A/B/C/D
/// - Nộp toàn bài -> Màn hình Kết quả & Giải thích chi tiết từng câu
class McqListeningCandyFlow extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final List<ExerciseQuestion> questions;
  final List<TranscriptSentence> sentencesEn;
  final String transcriptEn;
  final Duration totalDuration;
  final String? audioUrl;
  final bool autoReturnOnComplete;

  const McqListeningCandyFlow({
    super.key,
    this.exercise,
    this.prototypeLesson,
    required this.questions,
    required this.sentencesEn,
    required this.transcriptEn,
    required this.totalDuration,
    this.audioUrl,
    this.autoReturnOnComplete = false,
  });

  @override
  State<McqListeningCandyFlow> createState() => _McqListeningCandyFlowState();
}

class _McqListeningCandyFlowState extends State<McqListeningCandyFlow>
    with WidgetsBindingObserver {
  // Candy Pastel 3D Palette (đồng bộ hoàn toàn với các màn hình luyện tập khác trong app)
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kSky = Color(0xFF8B6CF6);
  static const Color kSkyDark = Color(0xFF6C4FE0);
  static const Color kSkySoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final AudioPlayer _player = AudioPlayer();
  Duration _duration = const Duration(seconds: 28);
  Duration _position = Duration.zero;
  bool _isPlaying = false;
  bool _isSlow = false;

  bool _showTranscript = false; // Mặc định ẩn để luyện nghe thật; khi bí bấm Hiện Transcript EN
  int _currentIndex = 0;
  final Map<int, int> _selectedByQ = {}; // questionIndex -> optionIndex
  bool _isSubmitting = false;
  bool _showResult = false;
  bool _syncSaved = false;
  String? _syncError;
  final Map<int, bool> _isCorrectByQ = {};

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<void>? _completeSub;
  String? _sessionAttemptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _duration = widget.totalDuration > Duration.zero
        ? widget.totalDuration
        : const Duration(seconds: 28);

    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _isPlaying = s == PlayerState.playing);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted && d > Duration.zero) setState(() => _duration = d);
    });
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      }
    });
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
            _selectedByQ.clear();
          });
        }
        return;
      }

      // Khôi phục đáp án đã lưu
      setState(() {
        for (int i = 0; i < widget.questions.length; i++) {
          final q = widget.questions[i];
          final qid = q.qid.isNotEmpty ? q.qid : 'q${i + 1}';
          final saved = snap.answersByQid[qid];
          if (saved != null) {
            final idx = (saved.answer['selectedIndex'] as num?)?.toInt();
            if (idx != null) _selectedByQ[i] = idx;
          }
        }
      });

      if (action == CandyResumeAction.submitNow) {
        await _submitQuiz();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _player.pause();
      if (mounted && _isPlaying) {
        setState(() => _isPlaying = false);
      }
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty && !_showResult) {
        AttemptSessionService.instance.flush(
          exerciseId: exId,
          attemptId: _sessionAttemptId,
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stateSub?.cancel();
    _durSub?.cancel();
    _posSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
      return;
    }
    final url = widget.audioUrl;
    if (url == null || url.trim().isEmpty) return;

    try {
      await SmoothAudioService.playFrom(
        _player,
        url,
        position: _position,
        rate: _isSlow ? 0.75 : 1.0,
      );
    } catch (_) {}
  }

  Future<void> _rewind5s() async {
    final targetMs = (_position.inMilliseconds - 5000).clamp(0, _duration.inMilliseconds);
    final target = Duration(milliseconds: targetMs);
    setState(() => _position = target);
    try {
      await _player.seek(target);
    } catch (_) {}
  }

  Future<void> _toggleSlow() async {
    final next = !_isSlow;
    setState(() => _isSlow = next);
    try {
      await SmoothAudioService.setRate(_player, next ? 0.75 : 1.0);
    } catch (_) {}
  }

  Future<void> _seekToSentence(TranscriptSentence s) async {
    final target = Duration(milliseconds: s.startMs);
    setState(() => _position = target);
    final url = widget.audioUrl;
    if (url == null || url.trim().isEmpty) return;
    try {
      if (_isPlaying) {
        await _player.seek(target);
      } else {
        await SmoothAudioService.playFrom(
          _player,
          url,
          position: target,
          rate: _isSlow ? 0.75 : 1.0,
        );
      }
    } catch (_) {}
  }

  int _getActiveSentenceIdx() {
    final ms = _position.inMilliseconds;
    for (int i = 0; i < widget.sentencesEn.length; i++) {
      final s = widget.sentencesEn[i];
      if (ms >= s.startMs && ms <= s.endMs) return i;
    }
    return -1;
  }

  bool _checkOptionCorrect(ExerciseQuestion q, int optIdx) {
    final letters = ['A', 'B', 'C', 'D'];
    final chosenEn = q.getOptionEn(optIdx).trim().toLowerCase();
    final chosenLetter = optIdx < letters.length ? letters[optIdx].toLowerCase() : '';
    for (final ans in q.correctAnswers) {
      final norm = ans.trim().toLowerCase();
      if (norm == chosenEn || norm == chosenLetter || norm == '$optIdx') {
        return true;
      }
    }
    return false;
  }

  Future<void> _submitQuiz() async {
    if (_isSubmitting) return;
    try {
      await _player.pause();
    } catch (_) {}
    setState(() {
      _isSubmitting = true;
      _syncSaved = false;
      _syncError = null;
    });

    final total = widget.questions.length;
    final submissionAnswers = <Map<String, dynamic>>[];

    for (int i = 0; i < total; i++) {
      final q = widget.questions[i];
      final chosenIdx = _selectedByQ[i];
      final ok = chosenIdx != null && _checkOptionCorrect(q, chosenIdx);
      _isCorrectByQ[i] = ok;
      submissionAnswers.add({
        'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
        'value': chosenIdx != null ? q.getOptionEn(chosenIdx) : '',
      });
    }

    await _syncAttemptToServer(submissionAnswers);

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _showResult = true;
    });
  }

  Future<void> _syncAttemptToServer(
    List<Map<String, dynamic>> submissionAnswers,
  ) async {
    final exerciseId = widget.exercise?.id ?? '';
    if (exerciseId.isEmpty) {
      _syncError = 'Bài mẫu chưa gắn ID backend.';
      return;
    }

    try {
      if (_sessionAttemptId != null && _sessionAttemptId!.isNotEmpty) {
        await AttemptSessionService.instance.submit(
          exerciseId: exerciseId,
          attemptId: _sessionAttemptId!,
        );
      } else {
        await ApiClient().post(
          ApiEndpoints.listeningAttempt,
          body: {
            'exerciseId': exerciseId,
            'submissionId': 'sub_${DateTime.now().millisecondsSinceEpoch}',
            'answers': submissionAnswers,
          },
        );
      }
      _syncSaved = true;
      _syncError = null;

      if (mounted) {
        final progressProvider = context.read<ProgressProvider>();
        final topicProvider = context.read<TopicProvider>();
        final pathwayProvider = context.read<PathwayProvider>();
        await Future.wait([
          progressProvider.loadDashboard(),
          topicProvider.loadTopics(),
          pathwayProvider.loadReviewList(),
        ]);
      }
    } catch (e) {
      debugPrint('Lỗi nộp bài Nghe trắc nghiệm: $e');
      _syncSaved = false;
      _syncError = e.toString().replaceFirst('ApiException: ', '');
    }
  }

  Future<void> _retrySyncToServer() async {
    final total = widget.questions.length;
    final submissionAnswers = <Map<String, dynamic>>[];
    for (int i = 0; i < total; i++) {
      final q = widget.questions[i];
      final chosenIdx = _selectedByQ[i];
      submissionAnswers.add({
        'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
        'value': chosenIdx != null ? q.getOptionEn(chosenIdx) : '',
      });
    }
    setState(() => _syncError = null);
    await _syncAttemptToServer(submissionAnswers);
    if (mounted) setState(() {});
  }

  void _restartQuiz() {
    setState(() {
      _selectedByQ.clear();
      _isCorrectByQ.clear();
      _currentIndex = 0;
      _showResult = false;
    });
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _handleExitRequest() async {
    final answered = _selectedByQ.length;
    final total = widget.questions.length;
    if (_showResult || answered == 0) {
      await _player.pause();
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
      await _submitQuiz();
      return;
    }
    if (action == CandyExitAction.exit) {
      await _player.pause();
      final exId = widget.exercise?.id ?? '';
      if (exId.isNotEmpty) {
        await AttemptSessionService.instance.flush(
          exerciseId: exId,
          attemptId: _sessionAttemptId,
        );
      }
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldConfirmExit = !_showResult && _selectedByQ.isNotEmpty;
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
        child: _showResult ? _buildResultView() : _buildQuizWorkspace(),
      ),
    );
  }

  // ===========================================================================
  // WORKSPACE LÀM BÀI TRẮC NGHIỆM (AUDIO + TRANSCRIPT TIẾNG ANH + CÂU HỎI)
  // ===========================================================================
  Widget _buildQuizWorkspace() {
    final total = widget.questions.length;
    final q = widget.questions[_currentIndex];
    final answeredCount = _selectedByQ.length;
    final title = widget.exercise?.title ??
        widget.prototypeLesson?.title ??
        'Nghe trả lời trắc nghiệm';

    return Column(
      children: [
        // 1. Top Header
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(
            children: [
              GestureDetector(
                onTap: _handleExitRequest,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 3)),
                    ],
                  ),
                  child: const Icon(Icons.chevron_left_rounded, color: kInk, size: 22),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✨ NGHE TRẮC NGHIỆM',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: kSkyDark,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 3)),
                  ],
                ),
                child: Text(
                  '$answeredCount/$total câu',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: kSkyDark,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Sticky Compact Audio Dock
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFE8E0FA), width: 2.2),
              boxShadow: const [
                BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 5)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _togglePlay,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFA084FF), kGrape],
                          ),
                          boxShadow: [
                            BoxShadow(color: kGrapeDark, offset: Offset(0, 3.5)),
                          ],
                        ),
                        child: Icon(
                          _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 5,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                              activeTrackColor: kSky,
                              inactiveTrackColor: kSkySoft,
                              thumbColor: kSkyDark,
                            ),
                            child: Slider(
                              value: _position.inMilliseconds
                                  .clamp(0, _duration.inMilliseconds)
                                  .toDouble(),
                              min: 0,
                              max: _duration.inMilliseconds > 0
                                  ? _duration.inMilliseconds.toDouble()
                                  : 1,
                              onChanged: (v) async {
                                final d = Duration(milliseconds: v.round());
                                setState(() => _position = d);
                                try {
                                  await _player.seek(d);
                                } catch (_) {}
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _fmtDuration(_position),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: kMute,
                                  ),
                                ),
                                Text(
                                  _fmtDuration(_duration),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: kMute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _miniDockButton(
                      label: '↺ -5s',
                      active: false,
                      onTap: _rewind5s,
                    ),
                    const SizedBox(width: 8),
                    _miniDockButton(
                      label: _isSlow ? '🐢 0.75x' : '⚡ 1.0x',
                      active: _isSlow,
                      onTap: _toggleSlow,
                    ),
                    const Spacer(),
                    _miniDockButton(
                      label: _showTranscript ? '📄 Ẩn Transcript EN' : '📄 Hiện Transcript EN',
                      active: _showTranscript,
                      onTap: () => setState(() => _showTranscript = !_showTranscript),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 3. Scrollable Area: Transcript Tiếng Anh + Thanh chọn câu + Câu hỏi A/B/C/D
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
            physics: const BouncingScrollPhysics(),
            children: [
              // 1 bản Transcript tiếng Anh từ Admin
              if (_showTranscript) _buildEnglishTranscriptCard(),

              const SizedBox(height: 12),

              // Thanh chọn số câu hỏi (chuyển câu tự do)
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: total,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final isCurrent = idx == _currentIndex;
                    final hasAnswer = _selectedByQ.containsKey(idx);
                    return GestureDetector(
                      onTap: () => setState(() => _currentIndex = idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? kSky
                              : hasAnswer
                                  ? kMintSoft
                                  : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent
                                ? kSkyDark
                                : hasAnswer
                                    ? kMint
                                    : const Color(0xFFE8E0FA),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isCurrent
                                  ? kSkyDark.withValues(alpha: 0.35)
                                  : const Color(0xFFEDE6FA),
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: isCurrent
                                ? Colors.white
                                : hasAnswer
                                    ? kMintDark
                                    : kInk,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),

              // Thẻ câu hỏi hiện tại
              _buildQuestionCard(q, _currentIndex),
            ],
          ),
        ),

        // 4. Bottom Navigation & Submit Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
          child: Row(
            children: [
              if (_currentIndex > 0) ...[
                GestureDetector(
                  onTap: () => setState(() => _currentIndex--),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE6DEFA), width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Center(
                      child: Icon(Icons.arrow_back_rounded, color: kInk),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () {
                          if (_currentIndex < total - 1) {
                            setState(() => _currentIndex++);
                          } else {
                            _submitQuiz();
                          }
                        },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _currentIndex < total - 1
                            ? const [Color(0xFFA084FF), kGrape]
                            : const [Color(0xFF4BE0C3), kMint],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _currentIndex < total - 1 ? kSkyDark : kMintDark,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _isSubmitting
                            ? 'Đang chấm bài...'
                            : _currentIndex < total - 1
                                ? 'Câu tiếp theo ➔'
                                : 'Nộp bài ($answeredCount/$total) 🚀',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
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

  Widget _buildEnglishTranscriptCard() {
    final activeIdx = _getActiveSentenceIdx();
    final hasSentences = widget.sentencesEn.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: kSkySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  '📄 English Transcript',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: kSkyDark,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                'Chạm câu để nghe',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kMute,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasSentences)
            Wrap(
              runSpacing: 6,
              children: List.generate(widget.sentencesEn.length, (i) {
                final s = widget.sentencesEn[i];
                final isActive = i == activeIdx;
                return GestureDetector(
                  onTap: () => _seekToSentence(s),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive ? kSunSoft : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      s.text,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: isActive ? FontWeight.w900 : FontWeight.w600,
                        color: kInk,
                      ),
                    ),
                  ),
                );
              }),
            )
          else
            Text(
              widget.transcriptEn.trim().isNotEmpty
                  ? widget.transcriptEn.trim()
                  : 'Listen carefully to the audio and answer the questions below.',
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: kInk,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(ExerciseQuestion q, int qIdx) {
    final selected = _selectedByQ[qIdx];
    const letters = ['A', 'B', 'C', 'D'];
    const letterBgs = [
      Color(0xFFF0EAFF),
      Color(0xFFDDF8F1),
      Color(0xFFFFE9EE),
      Color(0xFFFFF4D2),
    ];
    const letterFgs = [
      Color(0xFF6C4FE0),
      Color(0xFF1FA98F),
      Color(0xFFE9607A),
      Color(0xFFB57600),
    ];
    final optCount = q.options.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE8E0FA), width: 2.2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
            decoration: BoxDecoration(
              color: kGrapeSoft,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '✨ Câu ${qIdx + 1}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: kGrapeDark,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            q.prompt,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: kInk,
              height: 1.4,
            ),
          ),
          if (q.promptVi != null && q.promptVi!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              q.promptVi!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: kMute,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ...List.generate(optCount, (i) {
            final isSel = selected == i;
            final optEn = q.getOptionEn(i);
            final optVi = q.getOptionVi(i);
            return GestureDetector(
              onTap: () {
                setState(() => _selectedByQ[qIdx] = i);
                final exId = widget.exercise?.id ?? '';
                if (exId.isNotEmpty) {
                  final qid = q.qid.isNotEmpty ? q.qid : 'q${qIdx + 1}';
                  AttemptSessionService.instance.saveAnswer(
                    exerciseId: exId,
                    attemptId: _sessionAttemptId,
                    qid: qid,
                    answer: {
                      'selectedIndex': i,
                      'value': q.getOptionEn(i),
                    },
                    currentIndex: qIdx,
                  );
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: isSel ? kGrapeSoft : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSel ? kGrape : const Color(0xFFEBE4FA),
                    width: isSel ? 2.4 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSel
                          ? const Color(0xFFD6C9FC)
                          : const Color(0xFFEEE8FA),
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSel ? kGrape : letterBgs[i % letterBgs.length],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        letters[i % letters.length],
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isSel ? Colors.white : letterFgs[i % letterFgs.length],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            optEn,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: kInk,
                            ),
                          ),
                          if (optVi.trim().isNotEmpty)
                            Text(
                              optVi,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: kMute,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (isSel)
                      const Icon(Icons.check_circle_rounded, color: kGrape, size: 22),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _miniDockButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? kSunSoft : kSkySoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? kSun : const Color(0xFFE2D8FA),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: active ? const Color(0xFF6B4800) : kSkyDark,
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // MÀN HÌNH KẾT QUẢ & ĂN MỪNG CANDY 3D DỄ THƯƠNG, TRUYỀN HỨNG THÚ HỌC TIẾP
  // ===========================================================================
  Widget _buildResultView() {
    final total = widget.questions.length;
    int correctCount = 0;
    for (int i = 0; i < total; i++) {
      if (_isCorrectByQ[i] == true) correctCount++;
    }
    final percent = total > 0 ? ((correctCount * 100) / total).round() : 100;
    final passed = percent > 80;
    final stars = percent >= 90 ? 3 : (percent >= 65 ? 2 : (percent > 0 ? 1 : 0));
    final xpEarned = correctCount * 15 + (passed ? 20 : 5);
    final praise = percent == 100
        ? 'Xuất sắc tuyệt đối! Đỉnh quá! 🎉'
        : (passed
            ? 'Nghe chi tiết cực chuẩn! 🚀'
            : 'Sắp đạt rồi! Thử lại chút nhé! 💪');

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            physics: const BouncingScrollPhysics(),
            children: [
              // 1. Hàng 3 Ngôi Sao Vàng Nổi
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(3, (i) {
                  final earned = i < stars;
                  final size = i == 1 ? 46.0 : 34.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Opacity(
                      opacity: earned ? 1.0 : 0.22,
                      child: Transform.translate(
                        offset: Offset(0, i == 1 ? -6 : 0),
                        child: Text('⭐', style: TextStyle(fontSize: size)),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),

              // 2. Hero Celebration Card với Mascot Archy & Pháo Giấy
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        colors: passed
                            ? const [
                                Color(0xFFDDF8F1),
                                Color(0xFFF5EEFF),
                                Color(0xFFFFEEF4),
                              ]
                            : const [
                                Color(0xFFFFF4D2),
                                Color(0xFFFFEBF0),
                                Color(0xFFF3ECFF),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: Colors.white, width: 3.5),
                      boxShadow: [
                        BoxShadow(
                          color: (passed ? kSky : kPeach).withValues(alpha: 0.2),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Mascot Archy + Badge cảm xúc
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(color: Colors.white, width: 4.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: (passed ? kMint : kPeach)
                                        .withValues(alpha: 0.28),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/mascot.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Text(
                                      passed ? '🦉' : '🐥',
                                      style: const TextStyle(fontSize: 44),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -2,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: passed ? kSun : kPeach,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (passed ? kSun : kPeachDark)
                                          .withValues(alpha: 0.45),
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    passed ? '🥳' : '💪',
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Badge lời khen
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFFECE4FA),
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            praise,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: passed ? kMintDark : kPeachDark,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 3 Ô KPI Kẹo 3D (Điểm % · Chính xác · +XP)
                        Row(
                          children: [
                            Expanded(
                              child: _buildResultKpiTile(
                                emoji: '🎯',
                                value: '$percent%',
                                label: 'Điểm số',
                                valueColor: passed ? kMintDark : kPeachDark,
                                shadowColor: const Color(0xFFECE4FA),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildResultKpiTile(
                                emoji: '✅',
                                value: '$correctCount/$total',
                                label: 'Câu đúng',
                                valueColor: kSkyDark,
                                shadowColor: const Color(0xFFECE4FA),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildResultKpiTile(
                                emoji: '⚡',
                                value: '+$xpEarned',
                                label: 'Điểm XP',
                                valueColor: const Color(0xFFD98200),
                                shadowColor: const Color(0xFFF6E3A8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Hạt pháo giấy & sao trang trí dễ thương
                  const Positioned(
                    top: 16,
                    left: 20,
                    child: Text('🎉', style: TextStyle(fontSize: 22)),
                  ),
                  const Positioned(
                    top: 18,
                    right: 22,
                    child: Text('✨', style: TextStyle(fontSize: 22)),
                  ),
                  const Positioned(
                    top: 72,
                    left: 34,
                    child: Text('🎊', style: TextStyle(fontSize: 16)),
                  ),
                  const Positioned(
                    top: 70,
                    right: 34,
                    child: Text('🌟', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Trạng thái lưu kết quả vào Tiến độ & Lịch sử (không bao giờ lỗi âm thầm)
              if (_syncSaved)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: kMintSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kMint.withValues(alpha: 0.5), width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_done_rounded, size: 17, color: kMintDark),
                      const SizedBox(width: 7),
                      Text(
                        widget.autoReturnOnComplete
                            ? 'Đã lưu kết quả Lộ trình ✓'
                            : 'Đã lưu vào Tiến độ & Lịch sử ✓',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: kMintDark,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_syncError != null)
                GestureDetector(
                  onTap: _retrySyncToServer,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9EE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kPeach, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 18, color: kPeachDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Chưa lưu được tiến độ ($_syncError) · Chạm để thử lại',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: kPeachDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              // 3. Tiêu đề phần xem lại đáp án
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '📋 Chi tiết đáp án',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: passed ? kMintSoft : kSunSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$correctCount/$total chuẩn',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: passed ? kMintDark : const Color(0xFF7A5200),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 4. Danh sách từng câu hỏi dạng Thẻ Kẹo 3D
              ...List.generate(total, (i) {
                final q = widget.questions[i];
                final ok = _isCorrectByQ[i] == true;
                final selIdx = _selectedByQ[i];
                final chosenText = selIdx != null ? q.getOptionEn(selIdx) : 'Chưa chọn';
                final rightText =
                    q.correctAnswers.isNotEmpty ? q.correctAnswers.first : '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: ok
                          ? kMint.withValues(alpha: 0.55)
                          : kPeach.withValues(alpha: 0.65),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ok
                            ? const Color(0xFFD1F2E8)
                            : const Color(0xFFFFDCE4),
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ok ? kMint : kPeach,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: (ok ? kMintDark : kPeachDark)
                                      .withValues(alpha: 0.35),
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              q.prompt,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: kInk,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ok ? kMintSoft : const Color(0xFFFFE9EE),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              ok ? '✓ Đúng' : '✕ Sai',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: ok ? kMintDark : kPeachDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (!ok) ...[
                        Text(
                          'Bạn chọn: $chosenText',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: kPeachDark,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: kMintSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '✓ Đáp án: $rightText',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: kMintDark,
                          ),
                        ),
                      ),
                      if (!ok) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () => showAiMistakeExplainerSheet(
                              context,
                              questionText: q.prompt,
                              studentAnswer: chosenText,
                              correctAnswer: rightText,
                              options: q.options,
                              transcript: widget.exercise?.transcript,
                              staticExplanation: q.explanation,
                              exerciseType: 'listening_mcq',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: kGrapeSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: kGrape.withValues(alpha: 0.35),
                                  width: 1.4,
                                ),
                              ),
                              child: const Text(
                                '✨ Giải thích với AI',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: kGrapeDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (q.explanation.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: kSunSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '💡 ${q.explanation}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: kInk,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        // 5. Thanh nút 3D dưới cùng
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _restartQuiz,
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE6DEFA), width: 2.2),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        '🔁 Làm lại',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: kSkyDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    if (widget.autoReturnOnComplete) {
                      Navigator.of(context).pop(percent);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: passed
                            ? const [Color(0xFF4BE0C3), kMint]
                            : const [Color(0xFFA084FF), kGrape],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: passed ? kMintDark : kSkyDark,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        widget.autoReturnOnComplete
                            ? 'Tiếp theo ➔'
                            : 'Học tiếp ngay 🚀',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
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

  Widget _buildResultKpiTile({
    required String emoji,
    required String value,
    required String label,
    required Color valueColor,
    required Color shadowColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: shadowColor, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: kMute,
            ),
          ),
        ],
      ),
    );
  }
}
