import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/services/voice_recorder_service.dart';
import '../../models/pathway_models.dart';
import '../../providers/pathway_provider.dart';
import '../../services/smooth_audio_service.dart';
import '../../widgets/candy_exercise_helpers.dart';

class _SpeakingRecordingState {
  final String? filePath;
  final String? audioBase64;
  final String mimeType;
  final int durationMs;
  final bool hasVoice;

  const _SpeakingRecordingState({
    this.filePath,
    this.audioBase64,
    this.mimeType = 'audio/wav',
    this.durationMs = 0,
    this.hasVoice = false,
  });

  bool get hasRecording => audioBase64 != null && audioBase64!.length > 40;
}

class PathwayChallengeScreen extends StatefulWidget {
  final String lessonId;

  const PathwayChallengeScreen({super.key, required this.lessonId});

  @override
  State<PathwayChallengeScreen> createState() => _PathwayChallengeScreenState();
}

class _PathwayChallengeScreenState extends State<PathwayChallengeScreen> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSky = Color(0xFF4CA6FF);
  static const Color kSkySoft = Color(0xFFE6F3FF);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  ChallengeExamData? _exam;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  int _stepIndex = 0;

  // Answers per question type
  final Map<String, int> _mcqAnswers = {};
  final Map<String, List<String?>> _fillBlankAnswers = {};
  final Map<String, TextEditingController> _fillTextControllers = {};
  final Map<String, List<int>> _wordOrderSelectedIndices = {};
  final Map<String, _SpeakingRecordingState> _speakingRecordings = {};

  Map<String, dynamic>? _result;

  // Audio playback & TTS fallback
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _playbackPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _isPlayingAudio = false;
  bool _isPlayingSlow = false;
  bool _isPlayingSelf = false;
  StreamSubscription<PlayerState>? _audioSub;
  StreamSubscription<PlayerState>? _playbackSub;

  // Real voice recording
  final VoiceRecorderService _voiceRecorder = VoiceRecorderService();
  bool _isRecording = false;
  int _recordingSec = 0;
  Timer? _recordTimer;
  String? _micHint;
  bool _ctaPressed = false;

  @override
  void initState() {
    super.initState();
    _initAudio();
    _loadExam();
  }

  Future<void> _initAudio() async {
    await SmoothAudioService.configurePlayer(_audioPlayer);
    await SmoothAudioService.configurePlayer(_playbackPlayer);
    _audioSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      if (_isPlayingAudio != playing) {
        setState(() {
          _isPlayingAudio = playing;
          if (!playing) _isPlayingSlow = false;
        });
      }
    });
    _playbackSub = _playbackPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      if (_isPlayingSelf != playing) {
        setState(() => _isPlayingSelf = playing);
      }
    });
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      _tts.setCompletionHandler(() {
        if (mounted) {
          setState(() {
            _isPlayingAudio = false;
            _isPlayingSlow = false;
          });
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _audioSub?.cancel();
    _playbackSub?.cancel();
    _voiceRecorder.cancelRecording();
    _audioPlayer.dispose();
    _playbackPlayer.dispose();
    _tts.stop();
    for (final c in _fillTextControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    var trimmed = rawUrl.trim();
    final r2Match = RegExp(r'r2\.cloudflarestorage\.com/(.+)$').firstMatch(trimmed);
    if (r2Match != null) {
      trimmed = '/api/v1/uploads/file/${r2Match.group(1)}';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/api/v1')) {
      final host = ApiEndpoints.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
      return '$host$trimmed';
    }
    if (trimmed.startsWith('/')) {
      return '${ApiEndpoints.baseUrl}$trimmed';
    }
    return trimmed;
  }

  Future<void> _loadExam() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final exam = await context.read<PathwayProvider>().fetchChallengeExam(widget.lessonId);

      // Prefetch unique audio URLs in background for instant smooth playback
      final urls = <String>{};
      for (final lq in exam.listeningQuestions) {
        final resolved = _resolveMediaUrl(lq.audioUrl);
        if (resolved != null) urls.add(resolved);

        if (lq.questionType == 'listening_fill_blank') {
          _fillBlankAnswers[lq.id] = List<String?>.filled(lq.blankCount, null);
          if (lq.wordBank.isEmpty) {
            _fillTextControllers[lq.id] = TextEditingController();
          }
        } else if (lq.questionType == 'listening_word_order') {
          _wordOrderSelectedIndices[lq.id] = <int>[];
        }

        // Restore saved answers if resuming
        final saved = exam.savedAnswers[lq.id];
        if (saved is Map) {
          if (lq.questionType == 'listening_mcq' && saved['selectedIndex'] is num) {
            _mcqAnswers[lq.id] = (saved['selectedIndex'] as num).toInt();
          } else if (lq.questionType == 'listening_fill_blank') {
            final vals = saved['values'];
            if (vals is List) {
              _fillBlankAnswers[lq.id] = List<String?>.generate(
                lq.blankCount,
                (i) => i < vals.length ? vals[i]?.toString() : null,
              );
            } else if (saved['text'] is String && _fillTextControllers.containsKey(lq.id)) {
              _fillTextControllers[lq.id]!.text = saved['text'].toString();
            }
          } else if (lq.questionType == 'listening_word_order') {
            final idxs = saved['indices'];
            if (idxs is List) {
              _wordOrderSelectedIndices[lq.id] = idxs
                  .whereType<num>()
                  .map((e) => e.toInt())
                  .where((i) => i >= 0 && i < lq.scrambledWords.length)
                  .toList();
            }
          }
        }
      }

      for (final sq in exam.speakingQuestions) {
        final resolved = _resolveMediaUrl(sq.audioUrl);
        if (resolved != null) urls.add(resolved);
      }

      for (final u in urls) {
        SmoothAudioService.prefetch(u);
      }

      if (mounted) {
        setState(() {
          _exam = exam;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('ApiException: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _stopAllAudio() async {
    try {
      await _audioPlayer.stop();
      await _playbackPlayer.stop();
      await _tts.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isPlayingAudio = false;
        _isPlayingSlow = false;
        _isPlayingSelf = false;
      });
    }
  }

  Future<void> _playPromptAudio({
    required String? audioUrl,
    required String fallbackText,
    required bool slow,
  }) async {
    await _playbackPlayer.stop();
    if (_isPlayingAudio && _isPlayingSlow == slow) {
      await _stopAllAudio();
      return;
    }

    final resolved = _resolveMediaUrl(audioUrl);
    setState(() {
      _isPlayingAudio = true;
      _isPlayingSlow = slow;
    });

    if (resolved != null && resolved.isNotEmpty) {
      try {
        await SmoothAudioService.playFrom(
          _audioPlayer,
          resolved,
          rate: slow ? 0.75 : 1.0,
        );
        return;
      } catch (_) {}
    }

    // Fallback to offline TTS if question has no audio file
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.34 : 0.48);
      await _tts.speak(fallbackText);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isPlayingAudio = false;
          _isPlayingSlow = false;
        });
      }
    }
  }

  Future<void> _toggleMic(PathwaySpeakingSentence q) async {
    if (_isRecording) {
      _recordTimer?.cancel();
      final result = await _voiceRecorder.stopRecording();
      if (!mounted) return;
      final sec = (result.durationMs / 1000).clamp(1, 60).round();
      setState(() {
        _isRecording = false;
        if (result.audioBase64 != null && result.audioBase64!.length > 40) {
          _speakingRecordings[q.id] = _SpeakingRecordingState(
            filePath: result.filePath,
            audioBase64: result.audioBase64,
            mimeType: result.mimeType,
            durationMs: result.durationMs,
            hasVoice: result.hasVoice,
          );
          _micHint = result.hasVoice
              ? 'Đã thu âm xong (${sec}s) — bạn có thể nghe lại hoặc chuyển tiếp!'
              : 'Âm lượng hơi nhỏ (${sec}s). Bạn nên thu lại gần micro hơn nhé.';
        } else {
          _micHint = 'Chưa thu được âm thanh. Hãy bấm giữ micro và đọc rõ câu mẫu nhé!';
        }
      });
      return;
    }

    await _stopAllAudio();
    final filePath = await _voiceRecorder.startRecording();
    if (!mounted) return;
    if (filePath == null) {
      setState(() {
        _isRecording = false;
        _micHint = 'Không thể truy cập Micro. Hãy cấp quyền ghi âm cho ứng dụng.';
      });
      return;
    }
    setState(() {
      _isRecording = true;
      _recordingSec = 0;
      _micHint = 'Đang ghi âm... Đọc rõ câu tiếng Anh rồi bấm lại để dừng.';
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isRecording) return;
      setState(() => _recordingSec++);
      if (_recordingSec >= 18) {
        _toggleMic(q);
      }
    });
  }

  Future<void> _playSelfRecording(PathwaySpeakingSentence q) async {
    final rec = _speakingRecordings[q.id];
    if (rec?.filePath == null || rec!.filePath!.isEmpty) return;
    if (_isPlayingSelf) {
      await _playbackPlayer.stop();
      setState(() => _isPlayingSelf = false);
      return;
    }
    await _audioPlayer.stop();
    await _tts.stop();
    try {
      setState(() => _isPlayingSelf = true);
      await _playbackPlayer.play(DeviceFileSource(rec.filePath!));
    } catch (_) {
      if (mounted) setState(() => _isPlayingSelf = false);
    }
  }

  void _persistListeningAnswer(PathwayListeningQuestion q, Map<String, dynamic> payload) {
    final attemptId = _exam?.attemptId;
    if (attemptId == null || attemptId.isEmpty) return;
    AttemptSessionService.instance.saveAnswer(
      exerciseId: 'challenge_${widget.lessonId}',
      attemptId: attemptId,
      qid: q.id,
      answer: payload,
      currentIndex: _stepIndex,
    );
  }

  bool _isCurrentStepAnswered() {
    final exam = _exam;
    if (exam == null) return false;
    if (_stepIndex < exam.listeningQuestions.length) {
      final q = exam.listeningQuestions[_stepIndex];
      switch (q.questionType) {
        case 'listening_fill_blank':
          if (q.wordBank.isNotEmpty) {
            final vals = _fillBlankAnswers[q.id] ?? const [];
            return vals.isNotEmpty && vals.every((v) => v != null && v.trim().isNotEmpty);
          }
          return (_fillTextControllers[q.id]?.text.trim().isNotEmpty ?? false);
        case 'listening_word_order':
          final picked = _wordOrderSelectedIndices[q.id] ?? const [];
          return picked.length == q.scrambledWords.length && picked.isNotEmpty;
        default:
          return _mcqAnswers.containsKey(q.id);
      }
    } else {
      final sIdx = _stepIndex - exam.listeningQuestions.length;
      if (sIdx < 0 || sIdx >= exam.speakingQuestions.length) return false;
      final sq = exam.speakingQuestions[sIdx];
      return _speakingRecordings[sq.id]?.hasRecording ?? false;
    }
  }

  int _countTotalAnswered() {
    final exam = _exam;
    if (exam == null) return 0;
    int count = 0;
    for (final q in exam.listeningQuestions) {
      if (q.questionType == 'listening_fill_blank') {
        if (q.wordBank.isNotEmpty) {
          final vals = _fillBlankAnswers[q.id] ?? const [];
          if (vals.any((v) => v != null && v.trim().isNotEmpty)) count++;
        } else if ((_fillTextControllers[q.id]?.text.trim().isNotEmpty ?? false)) {
          count++;
        }
      } else if (q.questionType == 'listening_word_order') {
        if ((_wordOrderSelectedIndices[q.id] ?? const []).isNotEmpty) count++;
      } else {
        if (_mcqAnswers.containsKey(q.id)) count++;
      }
    }
    for (final sq in exam.speakingQuestions) {
      if (_speakingRecordings[sq.id]?.hasRecording ?? false) count++;
    }
    return count;
  }

  int _currentSectionStageIndex() {
    final exam = _exam;
    if (exam == null) return 0;
    if (_stepIndex < exam.listeningQuestions.length) {
      final qType = exam.listeningQuestions[_stepIndex].questionType;
      if (qType == 'listening_mcq') return 0;
      if (qType == 'listening_fill_blank') return 1;
      if (qType == 'listening_word_order') return 2;
      return 0;
    }
    return 3;
  }

  Future<void> _goToStep(int nextIndex) async {
    if (_isRecording) {
      await _voiceRecorder.cancelRecording();
      _recordTimer?.cancel();
      _isRecording = false;
    }
    await _stopAllAudio();
    if (!mounted) return;
    setState(() {
      _stepIndex = nextIndex;
      _micHint = null;
    });
  }

  Future<void> _submitExam() async {
    final exam = _exam;
    if (exam == null) return;
    if (_isRecording) {
      await _voiceRecorder.cancelRecording();
      _recordTimer?.cancel();
      _isRecording = false;
    }
    await _stopAllAudio();

    if (!mounted) return;
    final pathwayProvider = context.read<PathwayProvider>();
    setState(() => _submitting = true);
    try {
      final listeningPayload = <String, dynamic>{};
      for (final q in exam.listeningQuestions) {
        if (q.questionType == 'listening_mcq') {
          if (_mcqAnswers.containsKey(q.id)) {
            listeningPayload[q.id] = _mcqAnswers[q.id];
          }
        } else if (q.questionType == 'listening_fill_blank') {
          if (q.wordBank.isNotEmpty) {
            final vals = _fillBlankAnswers[q.id] ?? const [];
            listeningPayload[q.id] =
                vals.length == 1 ? (vals.first ?? '') : vals.map((e) => e ?? '').toList();
          } else {
            listeningPayload[q.id] = _fillTextControllers[q.id]?.text.trim() ?? '';
          }
        } else if (q.questionType == 'listening_word_order') {
          final picked = _wordOrderSelectedIndices[q.id] ?? const [];
          listeningPayload[q.id] =
              picked.map((i) => q.scrambledWords[i]).join(' ').trim();
        }
      }

      final speakingPayload = exam.speakingQuestions.map((q) {
        final rec = _speakingRecordings[q.id];
        return <String, dynamic>{
          'id': q.id,
          'audioBase64': rec?.audioBase64 ?? '',
          'mimeType': rec?.mimeType ?? 'audio/wav',
          'hasVoice': rec?.hasVoice ?? false,
          'durationSec': ((rec?.durationMs ?? 0) / 1000).round(),
        };
      }).toList();

      final res = await pathwayProvider.submitChallengeExam(
            widget.lessonId,
            attemptId: exam.attemptId,
            listeningAnswers: listeningPayload,
            speakingItems: speakingPayload,
          );
      if (mounted) {
        setState(() {
          _result = res;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('ApiException: ', ''))),
        );
      }
    }
  }

  Future<void> _confirmExitExam() async {
    if (_result != null || _exam == null) {
      Navigator.pop(context, _result?['passed'] == true);
      return;
    }
    final total = _exam!.listeningQuestions.length + _exam!.speakingQuestions.length;
    final action = await showCandyPauseExitSheet(
      context,
      answeredCount: _countTotalAnswered(),
      totalItems: total,
      isChallenge: true,
      challengeUsed: _exam!.attemptsUsed24h,
      challengeMax: _exam!.maxAttempts24h,
    );
    if (action == CandyExitAction.exit && mounted) {
      _recordTimer?.cancel();
      await _voiceRecorder.cancelRecording();
      await _stopAllAudio();
      if (mounted) Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shouldConfirmExit = !_loading && _error == null && _result == null && !_submitting;
    return PopScope(
      canPop: !shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _confirmExitExam();
      },
      child: Scaffold(
        backgroundColor: kBg,
        body: Container(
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
          child: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: kGrape))
                : _error != null
                    ? _buildErrorView()
                    : _submitting
                        ? _buildSubmittingOverlay()
                        : _result != null
                            ? _buildResultView()
                            : _buildGauntletBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔒', style: TextStyle(fontSize: 54)),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kInk,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, false),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGrape,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Quay lại', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmittingOverlay() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: kGrape.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(color: kGrape, strokeWidth: 4.5),
              ),
              SizedBox(height: 18),
              Text(
                'Đang chấm điểm 4 phần thi...',
                style: TextStyle(
                  color: kInk,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Hệ thống đang tổng hợp phần Nghe và phân tích giọng nói Shadowing của bạn',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kMute,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGauntletBody() {
    final exam = _exam!;
    final total = exam.listeningQuestions.length + exam.speakingQuestions.length;
    final isListening = _stepIndex < exam.listeningQuestions.length;
    final currentStage = _currentSectionStageIndex();
    final progress = total > 0 ? (_stepIndex + 1) / total : 1.0;

    return Column(
      children: [
        // Top Header + Progress + 4-Part Continuous Stepper
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: _confirmExitExam,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFECE7FA)),
                      ),
                      child: const Icon(Icons.close_rounded, color: kInk, size: 20),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '⚡ Thi vượt liên tục',
                              style: TextStyle(
                                color: kInk,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: kGrapeSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_stepIndex + 1} / $total',
                                style: const TextStyle(
                                  color: kGrapeDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFECE7FA),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              currentStage == 3 ? kPeach : kGrape,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildFourStageStepper(currentStage),
            ],
          ),
        ),

        // Seamless Question Content
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: SingleChildScrollView(
              key: ValueKey<int>(_stepIndex),
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              child: isListening
                  ? _buildListeningCard(exam.listeningQuestions[_stepIndex])
                  : _buildShadowingCard(
                      exam.speakingQuestions[_stepIndex - exam.listeningQuestions.length],
                    ),
            ),
          ),
        ),

        // Bottom Navigation CTA
        _buildBottomNav(total),
      ],
    );
  }

  Widget _buildFourStageStepper(int activeStage) {
    const stages = [
      ('🎧', 'Trắc nghiệm'),
      ('🧲', 'Điền từ'),
      ('🧩', 'Sắp xếp'),
      ('🎙️', 'Shadowing'),
    ];
    return Row(
      children: List.generate(stages.length, (i) {
        final isActive = i == activeStage;
        final isDone = i < activeStage;
        final (emoji, label) = stages[i];
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < stages.length - 1 ? 6 : 0),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? (i == 3 ? kPeachSoft : kGrapeSoft)
                  : isDone
                      ? kMintSoft
                      : Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive
                    ? (i == 3 ? kPeach : kGrape)
                    : isDone
                        ? kMint
                        : const Color(0xFFECE7FA),
                width: isActive ? 1.8 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(isDone ? '✓' : emoji, style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: isDone ? kMintDark : kInk,
                )),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: isActive
                          ? (i == 3 ? kPeachDark : kGrapeDark)
                          : isDone
                              ? kMintDark
                              : kMute,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAudioPill({
    required String? audioUrl,
    required String fallbackText,
    required String label,
    Color accent = kGrape,
    Color accentSoft = kGrapeSoft,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accentSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _playPromptAudio(
              audioUrl: audioUrl,
              fallbackText: fallbackText,
              slow: false,
            ),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                (_isPlayingAudio && !_isPlayingSlow)
                    ? Icons.stop_rounded
                    : Icons.volume_up_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              (_isPlayingAudio && !_isPlayingSlow)
                  ? 'Đang phát âm thanh...'
                  : label,
              style: TextStyle(
                color: kInk,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _playPromptAudio(
              audioUrl: audioUrl,
              fallbackText: fallbackText,
              slow: true,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: (_isPlayingAudio && _isPlayingSlow) ? accent : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Text(
                '🐢 0.75x',
                style: TextStyle(
                  color: (_isPlayingAudio && _isPlayingSlow) ? Colors.white : kInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListeningCard(PathwayListeningQuestion q) {
    if (q.questionType == 'listening_fill_blank') {
      return _buildFillBlankCard(q);
    }
    if (q.questionType == 'listening_word_order') {
      return _buildWordOrderCard(q);
    }
    return _buildMcqCard(q);
  }

  // ==================== PART 1: NGHE TRẮC NGHIỆM ====================
  Widget _buildMcqCard(PathwayListeningQuestion q) {
    final selected = _mcqAnswers[q.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionBadge('🎧 Phần 1 • Nghe trả lời trắc nghiệm', kGrapeSoft, kGrapeDark),
        const SizedBox(height: 12),
        _buildAudioPill(
          audioUrl: q.audioUrl,
          fallbackText: q.prompt,
          label: 'Bấm để nghe câu hỏi',
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: kGrape.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                q.prompt,
                style: const TextStyle(
                  color: kInk,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  height: 1.4,
                ),
              ),
              if (q.promptVi.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  q.promptVi,
                  style: const TextStyle(
                    color: kMute,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...q.options.asMap().entries.map((entry) {
          final idx = entry.key;
          final opt = entry.value;
          final isSelected = selected == idx;
          final letter = String.fromCharCode(65 + idx);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () {
                setState(() => _mcqAnswers[q.id] = idx);
                _persistListeningAnswer(q, {'selectedIndex': idx});
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: isSelected ? kGrapeSoft : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? kGrape : const Color(0xFFECE7FA),
                    width: isSelected ? 2 : 1.3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isSelected ? kGrape : Colors.black).withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected ? kGrape : const Color(0xFFF3F0FA),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          letter,
                          style: TextStyle(
                            color: isSelected ? Colors.white : kInk,
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        opt,
                        style: TextStyle(
                          color: kInk,
                          fontSize: 14.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ==================== PART 2: NGHE ĐIỀN TỪ CÒN THIẾU ====================
  Widget _buildFillBlankCard(PathwayListeningQuestion q) {
    final slots = _fillBlankAnswers[q.id] ?? List<String?>.filled(q.blankCount, null);
    final parts = q.prompt.split(RegExp(r'_{2,}|\[\s*blank\s*\]', caseSensitive: false));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionBadge('🧲 Phần 2 • Nghe điền từ còn thiếu', kSkySoft, const Color(0xFF1E7BD6)),
        const SizedBox(height: 12),
        _buildAudioPill(
          audioUrl: q.audioUrl,
          fallbackText: q.prompt.replaceAll(RegExp(r'_{2,}'), 'blank'),
          label: 'Nghe để tìm từ còn thiếu',
          accent: kSky,
          accentSoft: kSkySoft,
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: kSky.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (q.wordBank.isNotEmpty)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 8,
                  children: _buildFillInlineSpans(q, parts, slots),
                )
              else
                Text(
                  q.prompt,
                  style: const TextStyle(
                    color: kInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
              if (q.promptVi.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  q.promptVi,
                  style: const TextStyle(
                    color: kMute,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (q.wordBank.isNotEmpty) ...[
          const Text(
            'Chạm vào từ để điền vào chỗ trống:',
            style: TextStyle(
              color: kMute,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: q.wordBank.map((word) {
              final usedCount = slots.where((s) => s == word).length;
              final availableCount = q.wordBank.where((w) => w == word).length;
              final isUsed = usedCount >= availableCount;
              return GestureDetector(
                onTap: isUsed
                    ? null
                    : () {
                        final emptyIdx = slots.indexWhere((s) => s == null || s.isEmpty);
                        if (emptyIdx < 0) return;
                        setState(() {
                          final updated = List<String?>.from(slots);
                          updated[emptyIdx] = word;
                          _fillBlankAnswers[q.id] = updated;
                        });
                        _persistListeningAnswer(q, {'values': _fillBlankAnswers[q.id]});
                      },
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: isUsed ? 0.35 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isUsed ? const Color(0xFFE6E2F5) : kSky.withValues(alpha: 0.55),
                        width: 1.6,
                      ),
                      boxShadow: isUsed
                          ? null
                          : [
                              BoxShadow(
                                color: kSky.withValues(alpha: 0.14),
                                blurRadius: 0,
                                offset: const Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Text(
                      word,
                      style: const TextStyle(
                        color: kInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ] else ...[
          TextField(
            controller: _fillTextControllers[q.id],
            onChanged: (val) {
              setState(() {});
              _persistListeningAnswer(q, {'text': val.trim()});
            },
            style: const TextStyle(color: kInk, fontWeight: FontWeight.w800, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Nhập từ bạn nghe được...',
              hintStyle: const TextStyle(color: kMute),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFECE7FA)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFECE7FA)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: kSky, width: 2),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildFillInlineSpans(
    PathwayListeningQuestion q,
    List<String> parts,
    List<String?> slots,
  ) {
    final widgets = <Widget>[];
    for (int i = 0; i < parts.length; i++) {
      final text = parts[i].trim();
      if (text.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              text,
              style: const TextStyle(
                color: kInk,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.5,
              ),
            ),
          ),
        );
      }
      if (i < slots.length) {
        final filled = slots[i];
        widgets.add(
          GestureDetector(
            onTap: filled == null
                ? null
                : () {
                    setState(() {
                      final updated = List<String?>.from(slots);
                      updated[i] = null;
                      _fillBlankAnswers[q.id] = updated;
                    });
                    _persistListeningAnswer(q, {'values': _fillBlankAnswers[q.id]});
                  },
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: filled != null ? kSkySoft : const Color(0xFFF6F4FC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: filled != null ? kSky : const Color(0xFFD5CEF0),
                  width: 1.8,
                ),
              ),
              child: Text(
                filled ?? '_______',
                style: TextStyle(
                  color: filled != null ? const Color(0xFF1B6EC2) : kMute,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  // ==================== PART 3: NGHE SẮP XẾP CÂU ====================
  Widget _buildWordOrderCard(PathwayListeningQuestion q) {
    final picked = _wordOrderSelectedIndices[q.id] ?? <int>[];
    final totalSlots = q.scrambledWords.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionBadge('🧩 Phần 3 • Nghe sắp xếp câu', kMintSoft, kMintDark),
            const Spacer(),
            if (picked.isNotEmpty)
              GestureDetector(
                onTap: () {
                  setState(() => _wordOrderSelectedIndices[q.id] = <int>[]);
                  _persistListeningAnswer(q, {'indices': const <int>[]});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFECE7FA)),
                  ),
                  child: const Text(
                    '↺ Làm lại',
                    style: TextStyle(
                      color: kMute,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _buildAudioPill(
          audioUrl: q.audioUrl,
          fallbackText: q.scrambledWords.join(' '),
          label: 'Nghe câu và ghép đúng thứ tự',
          accent: kMint,
          accentSoft: kMintSoft,
        ),
        if (q.promptVi.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Nghĩa gợi ý: ${q.promptVi}',
            style: const TextStyle(
              color: kMute,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 14),

        // Full-width uniform slot grid (edge-to-edge)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kMint.withValues(alpha: 0.35), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: kMint.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final cols = totalSlots <= 3 ? totalSlots.clamp(1, 3) : 3;
              final slotWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: List.generate(totalSlots, (slotIdx) {
                  final hasWord = slotIdx < picked.length;
                  final word = hasWord ? q.scrambledWords[picked[slotIdx]] : '';
                  return GestureDetector(
                    onTap: hasWord
                        ? () {
                            setState(() {
                              final updated = List<int>.from(picked)..removeAt(slotIdx);
                              _wordOrderSelectedIndices[q.id] = updated;
                            });
                            _persistListeningAnswer(q, {'indices': _wordOrderSelectedIndices[q.id]});
                          }
                        : null,
                    child: Container(
                      width: slotWidth,
                      height: 44,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: hasWord ? kMintSoft : const Color(0xFFF6F4FC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: hasWord ? kMint : const Color(0xFFE0DAF2),
                          width: hasWord ? 1.8 : 1.2,
                        ),
                      ),
                      child: Text(
                        hasWord ? word : '${slotIdx + 1}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasWord ? kInk : const Color(0xFFC2BBD8),
                          fontWeight: hasWord ? FontWeight.w900 : FontWeight.w700,
                          fontSize: hasWord ? 14 : 13,
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Word Pool Chips
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: q.scrambledWords.asMap().entries.map((entry) {
            final idx = entry.key;
            final word = entry.value;
            final isPicked = picked.contains(idx);
            return GestureDetector(
              onTap: isPicked
                  ? null
                  : () {
                      setState(() {
                        final updated = List<int>.from(picked)..add(idx);
                        _wordOrderSelectedIndices[q.id] = updated;
                      });
                      _persistListeningAnswer(q, {'indices': _wordOrderSelectedIndices[q.id]});
                    },
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 140),
                opacity: isPicked ? 0.3 : 1.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isPicked ? const Color(0xFFECE7FA) : kMint.withValues(alpha: 0.6),
                      width: 1.6,
                    ),
                    boxShadow: isPicked
                        ? null
                        : [
                            BoxShadow(
                              color: kMint.withValues(alpha: 0.16),
                              blurRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                          ],
                  ),
                  child: Text(
                    word,
                    style: const TextStyle(
                      color: kInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ==================== PART 4: NÓI SHADOWING ====================
  Widget _buildShadowingCard(PathwaySpeakingSentence q) {
    final rec = _speakingRecordings[q.id];
    final hasRec = rec?.hasRecording ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionBadge('🎙️ Phần 4 • Nói Shadowing (Vận dụng)', kPeachSoft, kPeachDark),
        const SizedBox(height: 12),
        _buildAudioPill(
          audioUrl: q.audioUrl,
          fallbackText: q.text,
          label: 'Nghe câu mẫu trước khi đọc',
          accent: kPeach,
          accentSoft: kPeachSoft,
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: kPeach.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '"${q.text}"',
                style: const TextStyle(
                  color: kInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  height: 1.4,
                ),
              ),
              if (q.textVi.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  q.textVi,
                  style: const TextStyle(
                    color: kMute,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),

        // 3D Candy Mic Recorder
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _toggleMic(q),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _isRecording
                          ? [const Color(0xFFFF5E7E), const Color(0xFFE0385B)]
                          : hasRec
                              ? [kMint, kMintDark]
                              : [kPeach, kPeachDark],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecording ? const Color(0xFFFF5E7E) : hasRec ? kMint : kPeach)
                            .withValues(alpha: 0.38),
                        blurRadius: _isRecording ? 24 : 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRecording
                        ? Icons.stop_rounded
                        : hasRec
                            ? Icons.check_rounded
                            : Icons.mic_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isRecording
                    ? 'Đang thu âm... ${_recordingSec}s (Bấm để dừng)'
                    : hasRec
                        ? 'Đã thu âm xong! Bấm micro nếu muốn thu lại'
                        : 'Bấm micro và đọc lại câu mẫu bằng tiếng Anh',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isRecording ? kPeachDark : kInk,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
              if (_micHint != null) ...[
                const SizedBox(height: 6),
                Text(
                  _micHint!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kMute,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
              if (hasRec && !_isRecording) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => _playSelfRecording(q),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: kMint, width: 1.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isPlayingSelf ? Icons.stop_rounded : Icons.play_arrow_rounded,
                              color: kMintDark,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isPlayingSelf ? 'Dừng phát' : 'Nghe lại giọng bạn',
                              style: const TextStyle(
                                color: kMintDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _toggleMic(q),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: kPeachSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          '🔄 Thu lại',
                          style: TextStyle(
                            color: kPeachDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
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
    );
  }

  Widget _buildSectionBadge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w900,
          fontSize: 12.5,
        ),
      ),
    );
  }

  Widget _buildBottomNav(int total) {
    final isLast = _stepIndex >= total - 1;
    final canProceed = _isCurrentStepAnswered() && !_isRecording;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        border: const Border(top: BorderSide(color: Color(0xFFECE7FA))),
      ),
      child: Row(
        children: [
          if (_stepIndex > 0) ...[
            GestureDetector(
              onTap: () => _goToStep(_stepIndex - 1),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0FA),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_back_rounded, color: kInk, size: 22),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: GestureDetector(
              onTapDown: canProceed ? (_) => setState(() => _ctaPressed = true) : null,
              onTapUp: canProceed
                  ? (_) {
                      setState(() => _ctaPressed = false);
                      if (isLast) {
                        _submitExam();
                      } else {
                        _goToStep(_stepIndex + 1);
                      }
                    }
                  : null,
              onTapCancel: () => setState(() => _ctaPressed = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                height: 52,
                transform: Matrix4.translationValues(0, _ctaPressed ? 3 : 0, 0),
                decoration: BoxDecoration(
                  color: canProceed
                      ? (isLast ? kMint : kGrape)
                      : const Color(0xFFDCD6EE),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: canProceed && !_ctaPressed
                      ? [
                          BoxShadow(
                            color: isLast ? kMintDark : kGrapeDark,
                            blurRadius: 0,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  isLast ? 'Hoàn thành & Xem kết quả 🏁' : 'Tiếp tục →',
                  style: TextStyle(
                    color: canProceed ? Colors.white : kMute,
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== FINAL CONSOLIDATED RESULT SCREEN ====================
  Widget _buildResultView() {
    final res = _result!;
    final passed = res['passed'] == true;
    final listening = Map<String, dynamic>.from(res['listening'] as Map? ?? {});
    final speaking = Map<String, dynamic>.from(res['speaking'] as Map? ?? {});
    final sections = Map<String, dynamic>.from(res['sections'] as Map? ?? {});
    final speakingResults = (speaking['results'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final mcq = Map<String, dynamic>.from(sections['mcq'] as Map? ?? {});
    final fillBlank = Map<String, dynamic>.from(sections['fillBlank'] as Map? ?? {});
    final wordOrder = Map<String, dynamic>.from(sections['wordOrder'] as Map? ?? {});
    final shadowing = Map<String, dynamic>.from(sections['shadowing'] as Map? ?? {});

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        children: [
          // Hero Celebration Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: (passed ? kMint : kPeach).withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(passed ? '🏆' : '💪', style: const TextStyle(fontSize: 58)),
                const SizedBox(height: 10),
                Text(
                  passed ? 'Thi vượt thành công!' : 'Chưa đạt bài thi vượt',
                  style: const TextStyle(
                    color: kInk,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  passed
                      ? 'Bạn đã hoàn thành xuất sắc cả 4 phần và mở khóa bài tiếp theo!'
                      : 'Cần đạt từ 80% phần Nghe và Nói Shadowing từ mức Gần đúng trở lên.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kMute,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _summaryPill(
                      '🎧 Nghe: ${listening['percent'] ?? 0}%',
                      listening['passed'] == true ? kMintSoft : kPeachSoft,
                      listening['passed'] == true ? kMintDark : kPeachDark,
                    ),
                    const SizedBox(width: 10),
                    _summaryPill(
                      '🎙️ Nói: ${speaking['tierLabel'] ?? 'Cần luyện'}',
                      speaking['passed'] == true ? kMintSoft : kPeachSoft,
                      speaking['passed'] == true ? kMintDark : kPeachDark,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 4-Section Breakdown Grid
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Kết quả chi tiết 4 phần',
              style: TextStyle(
                color: kInk,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _sectionResultTile(
                emoji: '🎧',
                title: 'Trắc nghiệm',
                value: '${mcq['correct'] ?? 0}/${mcq['total'] ?? 0}',
                badge: '${mcq['percent'] ?? 0}%',
                ok: (mcq['percent'] as num? ?? 0) >= 80,
              ),
              _sectionResultTile(
                emoji: '🧲',
                title: 'Điền từ',
                value: '${fillBlank['correct'] ?? 0}/${fillBlank['total'] ?? 0}',
                badge: '${fillBlank['percent'] ?? 0}%',
                ok: (fillBlank['percent'] as num? ?? 0) >= 80,
              ),
              _sectionResultTile(
                emoji: '🧩',
                title: 'Sắp xếp câu',
                value: '${wordOrder['correct'] ?? 0}/${wordOrder['total'] ?? 0}',
                badge: '${wordOrder['percent'] ?? 0}%',
                ok: (wordOrder['percent'] as num? ?? 0) >= 80,
              ),
              _sectionResultTile(
                emoji: '🎙️',
                title: 'Shadowing',
                value: '${shadowing['passedCount'] ?? 0}/${shadowing['total'] ?? 0} câu đạt',
                badge: (shadowing['tierLabel'] ?? 'Cần luyện').toString(),
                ok: shadowing['passed'] == true,
              ),
            ],
          ),

          // Shadowing Voice Recognition Details
          if (speakingResults.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Nhận xét phần Nói Shadowing',
                style: TextStyle(
                  color: kInk,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ...speakingResults.map((sr) {
              final ok = sr['passed'] == true;
              final spoken = (sr['spokenText'] ?? '').toString().trim();
              final note = (sr['note'] ?? '').toString().trim();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: ok ? kMint.withValues(alpha: 0.45) : kPeach.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (sr['text'] ?? '').toString(),
                            style: const TextStyle(
                              color: kInk,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _summaryPill(
                          (sr['tierLabel'] ?? 'Cần luyện').toString(),
                          ok ? kMintSoft : kPeachSoft,
                          ok ? kMintDark : kPeachDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      spoken.isNotEmpty
                          ? 'Bạn đọc: "$spoken"'
                          : (note.isNotEmpty ? note : 'Chưa nhận diện được câu tiếng Anh rõ ràng.'),
                      style: TextStyle(
                        color: spoken.isNotEmpty ? kMute : kPeachDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, passed),
              style: ElevatedButton.styleFrom(
                backgroundColor: passed ? kMint : kGrape,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Text(
                passed ? 'Tiếp tục lộ trình 🎉' : 'Quay về lộ trình học',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 12.5),
      ),
    );
  }

  Widget _sectionResultTile({
    required String emoji,
    required String title,
    required String value,
    required String badge,
    required bool ok,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: ok ? kMint.withValues(alpha: 0.45) : const Color(0xFFECE7FA),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: kInk,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ok ? kMintSoft : kSunSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: ok ? kMintDark : const Color(0xFFB37400),
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
