import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:uuid/uuid.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';
import 'listening_result_screen.dart';

class ListeningExerciseScreen extends StatefulWidget {
  final ExerciseModel exercise;

  const ListeningExerciseScreen({
    super.key,
    required this.exercise,
  });

  @override
  State<ListeningExerciseScreen> createState() => _ListeningExerciseScreenState();
}

class _ListeningExerciseScreenState extends State<ListeningExerciseScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final ApiClient _api = ApiClient();

  // Audio State
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isAudioLoading = false;
  String? _audioError;

  // Student Answers State
  // Map of question index or qid -> student's answer string
  final Map<int, String> _selectedAnswers = {};
  final Map<int, TextEditingController> _textControllers = {};

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _initAudio();
    _initAnswerControllers();
  }

  void _initAnswerControllers() {
    if (widget.exercise.type == 'listening_fill_blank') {
      for (int i = 0; i < widget.exercise.questions.length; i++) {
        _textControllers[i] = TextEditingController();
      }
    }
  }

  Future<void> _initAudio() async {
    final audioAssetId = widget.exercise.audioAssetId;
    if (audioAssetId == null || audioAssetId.isEmpty) {
      setState(() {
        _audioError = 'Bài học này chưa có file âm thanh đính kèm.';
      });
      return;
    }

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _playerState = state);
      }
    });

    _audioPlayer.onDurationChanged.listen((newDuration) {
      if (mounted) {
        setState(() => _duration = newDuration);
      }
    });

    _audioPlayer.onPositionChanged.listen((newPosition) {
      if (mounted) {
        setState(() => _position = newPosition);
      }
    });

    try {
      setState(() => _isAudioLoading = true);
      final streamUrl = ApiEndpoints.audioStream(audioAssetId);
      await _audioPlayer.setSourceUrl(streamUrl);
      if (mounted) {
        setState(() {
          _isAudioLoading = false;
          _audioError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAudioLoading = false;
          _audioError = 'Không thể tải file âm thanh. Vui lòng kiểm tra kết nối mạng.';
        });
      }
    }
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _resetAnswers() {
    setState(() {
      _selectedAnswers.clear();
      for (final controller in _textControllers.values) {
        controller.clear();
      }
      _position = Duration.zero;
    });
    _audioPlayer.seek(Duration.zero);
  }

  Future<void> _toggleAudio() async {
    if (_playerState == PlayerState.playing) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.resume();
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _submitAttempt() async {
    // If fill-in-blank, collect text controller values
    if (widget.exercise.type == 'listening_fill_blank') {
      for (final entry in _textControllers.entries) {
        if (entry.value.text.trim().isNotEmpty) {
          _selectedAnswers[entry.key] = entry.value.text.trim();
        }
      }
    }

    final totalQuestions = widget.exercise.questions.length;
    final answeredCount = _selectedAnswers.length;

    if (answeredCount < totalQuestions) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Chưa trả lời hết câu hỏi'),
          content: Text(
            'Bạn mới trả lời $answeredCount / $totalQuestions câu. Bạn có chắc chắn muốn nộp bài bây giờ không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Làm tiếp', style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Nộp bài'),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Build formatted answers list
      final answersPayload = <Map<String, dynamic>>[];
      for (int i = 0; i < widget.exercise.questions.length; i++) {
        final qid = 'q${i + 1}';
        final val = _selectedAnswers[i] ?? '';
        answersPayload.add({
          'qid': qid,
          'value': val,
        });
      }

      final submissionId = const Uuid().v4();

      final res = await _api.post(
        ApiEndpoints.listeningAttempt,
        body: {
          'exerciseId': widget.exercise.id,
          'submissionId': submissionId,
          'answers': answersPayload,
        },
      );

      final attemptJson = res['data']?['attempt'];
      if (attemptJson != null) {
        final attemptModel = AttemptModel.fromJson(attemptJson);
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ListeningResultScreen(
                attempt: attemptModel,
                exercise: widget.exercise,
                onRetry: _resetAnswers,
              ),
            ),
          );
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không thể nộp bài: ${e.toString()}'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.exercise.questions;
    final isMcq = widget.exercise.type == 'listening_mcq';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.exercise.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instructions
            if (widget.exercise.instructions.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.exercise.instructions,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.primaryDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // AUDIO PLAYER CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  if (_audioError != null)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        _audioError!,
                        style: const TextStyle(color: AppTheme.error, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Replay 5 seconds
                        IconButton(
                          icon: const Icon(Icons.replay_5_rounded, size: 28),
                          color: AppTheme.textMuted,
                          onPressed: () {
                            final target = _position - const Duration(seconds: 5);
                            _audioPlayer.seek(target > Duration.zero ? target : Duration.zero);
                          },
                        ),
                        const SizedBox(width: 12),
                        // Play / Pause Button
                        InkWell(
                          onTap: _isAudioLoading ? null : _toggleAudio,
                          borderRadius: BorderRadius.circular(30),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.primary,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: _isAudioLoading
                                ? const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    _playerState == PlayerState.playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 34,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Forward 5 seconds
                        IconButton(
                          icon: const Icon(Icons.forward_5_rounded, size: 28),
                          color: AppTheme.textMuted,
                          onPressed: () {
                            final target = _position + const Duration(seconds: 5);
                            _audioPlayer.seek(target < _duration ? target : _duration);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Audio Slider
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                        activeTrackColor: AppTheme.primary,
                        inactiveTrackColor: AppTheme.border,
                        thumbColor: AppTheme.primary,
                      ),
                      child: Slider(
                        min: 0.0,
                        max: _duration.inMilliseconds.toDouble() > 0
                            ? _duration.inMilliseconds.toDouble()
                            : 1.0,
                        value: _position.inMilliseconds.toDouble().clamp(
                              0.0,
                              _duration.inMilliseconds.toDouble() > 0
                                  ? _duration.inMilliseconds.toDouble()
                                  : 1.0,
                            ),
                        onChanged: (val) {
                          _audioPlayer.seek(Duration(milliseconds: val.toInt()));
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(_position),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                          Text(
                            _formatDuration(_duration),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // QUESTIONS LIST
            const Text(
              'Câu hỏi bài nghe',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
            ),
            const SizedBox(height: 12),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: questions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, qIndex) {
                final q = questions[qIndex];

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Question Prompt
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${qIndex + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              q.prompt,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMain,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // MCQ Options
                      if (isMcq) ...[
                        Column(
                          children: q.options.map((opt) {
                            final isSelected = _selectedAnswers[qIndex] == opt;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? AppTheme.primaryLight : AppTheme.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected ? AppTheme.primary : AppTheme.border,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                title: Text(
                                  opt,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected ? AppTheme.primaryDark : AppTheme.textMain,
                                  ),
                                ),
                                leading: Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: isSelected ? AppTheme.primary : AppTheme.textMuted,
                                  size: 20,
                                ),
                                onTap: () {
                                  setState(() {
                                    _selectedAnswers[qIndex] = opt;
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ] else ...[
                        // Fill in the blank Text Input
                        TextFormField(
                          controller: _textControllers[qIndex],
                          decoration: const InputDecoration(
                            hintText: 'Nhập từ nghe được vào đây...',
                            prefixIcon: Icon(Icons.edit_outlined, size: 20),
                          ),
                          onChanged: (val) {
                            _selectedAnswers[qIndex] = val;
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // Submit Button
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitAttempt,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Nộp bài & Xem kết quả'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
