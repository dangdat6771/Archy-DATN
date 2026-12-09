import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import 'listening_result_screen.dart';
import 'fill_blank_candy_flow.dart';
import 'word_order_candy_flow.dart';
import 'image_choice_candy_flow.dart';
import 'general_listening_candy_flow.dart';
import 'mcq_listening_candy_flow.dart';

class ListeningExerciseScreen extends StatefulWidget {
  final ExerciseModel? exercise;
  final PrototypeLesson? prototypeLesson;
  final bool autoReturnOnComplete;

  const ListeningExerciseScreen({
    super.key,
    this.exercise,
    this.prototypeLesson,
    this.autoReturnOnComplete = false,
  }) : assert(exercise != null || prototypeLesson != null, 'Phải truyền ít nhất exercise hoặc prototypeLesson');

  @override
  State<ListeningExerciseScreen> createState() => _ListeningExerciseScreenState();
}

class _ListeningExerciseScreenState extends State<ListeningExerciseScreen> with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();

  // Waveform animation
  late AnimationController _waveformController;

  // Audio State
  Duration _duration = const Duration(seconds: 28);
  Duration _position = const Duration(seconds: 0);
  bool _isAudioPlaying = false;
  double _playbackRate = 1.0;

  // Transcript mode: 'dual' (Cả 2 bản EN + VI), 'en' (Chỉ EN), 'vi' (Chỉ VI)
  String _transcriptMode = 'dual';

  // Chế độ màn hình: false = Màn hình nghe audio & đọc transcript; true = Màn hình làm bài từng câu
  bool _isQuizMode = false;

  // Tiến độ & Trạng thái làm bài từng câu
  int _currentQuestionIndex = 0;
  final Map<int, String> _selectedOptions = {};
  final Map<int, TextEditingController> _textControllers = {};
  final Map<int, TextEditingController> _textControllers2 = {};

  // Phản hồi Bottom Sheet cho câu hiện tại
  bool _hasAnsweredCurrent = false;
  bool _isCurrentCorrect = false;
  bool _showBottomSheet = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();

    _waveformController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);

    _initControllers();
    _initAudio();
  }

  @override
  void dispose() {
    _waveformController.dispose();
    _audioPlayer.dispose();
    for (var c in _textControllers.values) {
      c.dispose();
    }
    for (var c in _textControllers2.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _initControllers() {
    final count = _getQuestionCount();
    for (int i = 0; i < count; i++) {
      _textControllers[i] = TextEditingController();
      _textControllers2[i] = TextEditingController();
    }
  }

  void _initAudio() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = state == PlayerState.playing;
        });
      }
    });

    _audioPlayer.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });

    _audioPlayer.onDurationChanged.listen((dur) {
      if (mounted && dur.inSeconds > 0) setState(() => _duration = dur);
    });

    // Khi nghe hết audio: Tự động quay lại từ đầu (00:00) và sẵn sàng nghe lại
    _audioPlayer.onPlayerComplete.listen((_) async {
      if (!mounted) return;
      try {
        await _audioPlayer.seek(Duration.zero);
        await _audioPlayer.pause();
      } catch (_) {}
      setState(() {
        _position = Duration.zero;
        _isAudioPlaying = false;
      });
    });
  }

  void _togglePlayPause() async {
    if (_isAudioPlaying) {
      await _audioPlayer.pause();
    } else {
      // Nếu vị trí đang ở cuối bài (hoặc hoàn tất), tự động tua về 00:00 trước khi phát lại
      if (_duration > Duration.zero && _position >= _duration) {
        try {
          await _audioPlayer.seek(Duration.zero);
        } catch (_) {}
        if (mounted) setState(() => _position = Duration.zero);
      }

      final audioUrl = widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl;
      if (audioUrl != null && audioUrl.isNotEmpty) {
        try {
          await SmoothAudioService.playFrom(
            _audioPlayer,
            audioUrl,
            position: _position,
            rate: _playbackRate,
          );
        } catch (_) {
          setState(() => _isAudioPlaying = !_isAudioPlaying);
        }
      } else {
        setState(() => _isAudioPlaying = !_isAudioPlaying);
      }
    }
  }

  void _seekToSentence(TranscriptSentence sentence) async {
    final target = Duration(milliseconds: sentence.startMs);
    setState(() {
      _position = target;
    });

    try {
      final audioUrl = widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl;
      if (_isAudioPlaying) {
        await _audioPlayer.seek(target);
      } else if (audioUrl != null && audioUrl.isNotEmpty) {
        await SmoothAudioService.playFrom(
          _audioPlayer,
          audioUrl,
          position: target,
          rate: _playbackRate,
        );
      } else {
        setState(() => _isAudioPlaying = true);
      }
    } catch (_) {
      try {
        await _audioPlayer.seek(target);
      } catch (_) {}
    }
  }

  void _changeSpeed(double rate) async {
    setState(() {
      _playbackRate = rate;
    });
    try {
      await SmoothAudioService.setRate(_audioPlayer, rate);
    } catch (_) {}
  }

  void _seekReplay5s() async {
    final newPos = _position - const Duration(seconds: 5);
    final target = newPos < Duration.zero ? Duration.zero : newPos;
    setState(() {
      _position = target;
    });
    try {
      await _audioPlayer.seek(target);
    } catch (_) {}
  }

  String _getType() => widget.exercise?.type ?? widget.prototypeLesson?.type ?? 'listening_general';
  bool _isFillBlank() => _getType().contains('fill_blank');
  bool _isWordOrder() => _getType().contains('word_order');
  bool _isImageChoice() => _getType().contains('image_choice');

  int _getQuestionCount() {
    if (widget.exercise != null && widget.exercise!.questions.isNotEmpty) {
      return widget.exercise!.questions.length;
    }
    if (widget.prototypeLesson != null && widget.prototypeLesson!.questions.isNotEmpty) {
      return widget.prototypeLesson!.questions.length;
    }
    return (_isFillBlank() || _isWordOrder()) ? 7 : 3;
  }

  String _getTranscriptEn() {
    final en = widget.exercise?.transcriptEn ?? widget.exercise?.transcript ?? widget.prototypeLesson?.transcriptEn;
    if (en != null && en.trim().isNotEmpty) return en.trim();
    return 'Welcome to Da Nang, the city of famous bridges in Vietnam.\nThe Dragon Bridge is 666 meters long and looks like a steel dragon.\nIt breathes fire and water on weekend nights.\nThe Han River Bridge is the first swing bridge in Vietnam.\nIt turns 90 degrees at night to help big ships pass.\nThe Thuan Phuoc Bridge is the longest suspension bridge in the country.\nThese bridges are beautiful and famous symbols of Da Nang.';
  }

  String _getTranscriptVi() {
    final vi = widget.exercise?.transcriptVi ?? widget.prototypeLesson?.transcriptVi;
    if (vi != null && vi.trim().isNotEmpty) return vi.trim();
    return 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.\nCầu Rồng dài 666 mét và trông giống như một con rồng thép.\nCầu phun lửa và nước vào các tối cuối tuần.\nCầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam.\nCầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua.\nCầu Thuận Phước là cây cầu treo dài nhất cả nước.\nNhững cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.';
  }

  String _formatTime(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  ExerciseQuestion _getQuestionAt(int index) {
    if (widget.exercise != null && index < widget.exercise!.questions.length) {
      return widget.exercise!.questions[index];
    }
    if (widget.prototypeLesson != null && index < widget.prototypeLesson!.questions.length) {
      final pq = widget.prototypeLesson!.questions[index];
      return ExerciseQuestion(
        qid: pq.qid,
        prompt: pq.prompt,
        options: pq.options,
        correctAnswers: pq.correctAnswers,
        explanation: pq.explanation,
      );
    }

    if (_isFillBlank()) {
      final fbSamples = [
        ExerciseQuestion(
          qid: 'q1',
          prompt: 'Welcome to Da Nang, the city of ___ bridges in ___.',
          options: ['famous', 'modern', 'Vietnam', 'wooden', 'Thailand'],
          correctAnswers: ['famous', 'Vietnam'],
          explanation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
        ),
        ExerciseQuestion(
          qid: 'q2',
          prompt: 'The Dragon Bridge is 666 ___ long and looks like a steel ___.',
          options: ['meters', 'tower', 'dragon', 'kilometers', 'tiger'],
          correctAnswers: ['meters', 'dragon'],
          explanation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        ),
        ExerciseQuestion(
          qid: 'q3',
          prompt: 'It breathes ___ and ___ on weekend nights.',
          options: ['fire', 'smoke', 'water', 'wind', 'light'],
          correctAnswers: ['fire', 'water'],
          explanation: 'Cầu phun lửa và nước vào các tối cuối tuần.',
        ),
        ExerciseQuestion(
          qid: 'q4',
          prompt: 'The Han River Bridge is the first ___ bridge in Vietnam.',
          options: ['swing', 'glass', 'stone', 'floating'],
          correctAnswers: ['swing'],
          explanation: 'Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam.',
        ),
        ExerciseQuestion(
          qid: 'q5',
          prompt: 'It turns 90 ___ at night to help big ___ pass.',
          options: ['degrees', 'meters', 'ships', 'boats', 'trains'],
          correctAnswers: ['degrees', 'ships'],
          explanation: 'Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua.',
        ),
        ExerciseQuestion(
          qid: 'q6',
          prompt: 'The Thuan Phuoc Bridge is the longest ___ bridge in the country.',
          options: ['suspension', 'wooden', 'railway', 'concrete'],
          correctAnswers: ['suspension'],
          explanation: 'Cầu Thuận Phước là cây cầu treo dài nhất cả nước.',
        ),
        ExerciseQuestion(
          qid: 'q7',
          prompt: 'These bridges are beautiful and famous ___ of Da Nang.',
          options: ['symbols', 'buildings', 'gardens', 'streets'],
          correctAnswers: ['symbols'],
          explanation: 'Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.',
        ),
      ];
      return fbSamples[index % fbSamples.length];
    }

    if (_isWordOrder()) {
      final woSamples = [
        ExerciseQuestion(
          qid: 'q1',
          prompt: 'Welcome to Da Nang, the city of famous bridges in Vietnam',
          options: ['famous', 'Welcome', 'Vietnam', 'to', 'Da', 'Nang,', 'bridges', 'the', 'city', 'of', 'in'],
          correctAnswers: ['Welcome', 'to', 'Da', 'Nang,', 'the', 'city', 'of', 'famous', 'bridges', 'in', 'Vietnam'],
          explanation: 'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
        ),
        ExerciseQuestion(
          qid: 'q2',
          prompt: 'The Dragon Bridge is 666 meters long and looks like a steel dragon',
          options: ['dragon', 'The', 'Bridge', 'Dragon', 'is', '666', 'meters', 'long', 'and', 'looks', 'like', 'a', 'steel'],
          correctAnswers: ['The', 'Dragon', 'Bridge', 'is', '666', 'meters', 'long', 'and', 'looks', 'like', 'a', 'steel', 'dragon'],
          explanation: 'Cầu Rồng dài 666 mét và trông giống như một con rồng thép.',
        ),
        ExerciseQuestion(
          qid: 'q3',
          prompt: 'It breathes fire and water on weekend nights',
          options: ['fire', 'It', 'nights', 'breathes', 'water', 'and', 'on', 'weekend'],
          correctAnswers: ['It', 'breathes', 'fire', 'and', 'water', 'on', 'weekend', 'nights'],
          explanation: 'Cầu phun lửa và nước vào các tối cuối tuần.',
        ),
        ExerciseQuestion(
          qid: 'q4',
          prompt: 'The Han River Bridge is the first swing bridge in Vietnam',
          options: ['swing', 'The', 'Han', 'River', 'Bridge', 'is', 'the', 'first', 'bridge', 'in', 'Vietnam'],
          correctAnswers: ['The', 'Han', 'River', 'Bridge', 'is', 'the', 'first', 'swing', 'bridge', 'in', 'Vietnam'],
          explanation: 'Cầu Sông Hàn là cây cầu quay đầu tiên ở Việt Nam.',
        ),
        ExerciseQuestion(
          qid: 'q5',
          prompt: 'It turns 90 degrees at night to help big ships pass',
          options: ['degrees', 'It', 'turns', '90', 'at', 'night', 'to', 'help', 'big', 'ships', 'pass'],
          correctAnswers: ['It', 'turns', '90', 'degrees', 'at', 'night', 'to', 'help', 'big', 'ships', 'pass'],
          explanation: 'Cầu xoay 90 độ vào ban đêm để giúp tàu lớn đi qua.',
        ),
        ExerciseQuestion(
          qid: 'q6',
          prompt: 'The Thuan Phuoc Bridge is the longest suspension bridge in the country',
          options: ['suspension', 'The', 'Thuan', 'Phuoc', 'Bridge', 'is', 'the', 'longest', 'bridge', 'in', 'the', 'country'],
          correctAnswers: ['The', 'Thuan', 'Phuoc', 'Bridge', 'is', 'the', 'longest', 'suspension', 'bridge', 'in', 'the', 'country'],
          explanation: 'Cầu Thuận Phước là cây cầu treo dài nhất cả nước.',
        ),
        ExerciseQuestion(
          qid: 'q7',
          prompt: 'These bridges are beautiful and famous symbols of Da Nang',
          options: ['symbols', 'These', 'bridges', 'are', 'beautiful', 'and', 'famous', 'of', 'Da', 'Nang'],
          correctAnswers: ['These', 'bridges', 'are', 'beautiful', 'and', 'famous', 'symbols', 'of', 'Da', 'Nang'],
          explanation: 'Những cây cầu này là các biểu tượng xinh đẹp và nổi tiếng của Đà Nẵng.',
        ),
      ];
      return woSamples[index % woSamples.length];
    }

    // Bộ câu hỏi mẫu chuẩn Đà Nẵng nếu chưa có dữ liệu trong exercise
    final samples = [
      ExerciseQuestion(
        qid: 'q1',
        prompt: 'What is the main topic of this audio?',
        promptVi: 'Đoạn nghe này chủ yếu nói về chủ đề gì?',
        options: [
          'Famous bridges in Da Nang',
          'Booking a hotel room',
          'Drawing a studio floor plan',
          'Buying building materials',
        ],
        optionsVi: [
          'Những cây cầu nổi tiếng ở Đà Nẵng',
          'Đặt phòng khách sạn',
          'Vẽ mặt bằng xưởng thiết kế',
          'Mua vật liệu xây dựng',
        ],
        correctAnswers: ['Famous bridges in Da Nang', 'A'],
        explanation: 'Bài nghe giới thiệu Cầu Rồng, Cầu Sông Hàn và Cầu Thuận Phước tại Đà Nẵng.',
      ),
      ExerciseQuestion(
        qid: 'q2',
        prompt: 'What does the Dragon Bridge do on weekend nights?',
        promptVi: 'Cầu Rồng làm gì vào các tối cuối tuần?',
        options: [
          'It breathes fire and water',
          'It closes for renovations',
          'It turns 90 degrees for trains',
          'It lowers its steel cables',
        ],
        optionsVi: [
          'Phun lửa và phun nước',
          'Đóng cửa để sửa chữa',
          'Quay 90 độ cho tàu hỏa',
          'Hạ thấp dây cáp thép',
        ],
        correctAnswers: ['It breathes fire and water', 'A'],
        explanation: 'Căn cứ câu thoại: "It breathes fire and water on weekend nights."',
      ),
      ExerciseQuestion(
        qid: 'q3',
        prompt: 'Why does the Han River Bridge turn 90 degrees at night?',
        promptVi: 'Vì sao Cầu Sông Hàn quay 90 độ vào ban đêm?',
        options: [
          'To test the lighting system',
          'To help big ships pass',
          'To clean the concrete pier',
          'To welcome morning buses',
        ],
        optionsVi: [
          'Để thử hệ thống chiếu sáng',
          'Để giúp tàu lớn đi qua',
          'Để vệ sinh trụ bê tông',
          'Để đón xe buýt buổi sáng',
        ],
        correctAnswers: ['To help big ships pass', 'B'],
        explanation: 'Căn cứ câu thoại: "It turns 90 degrees at night to help big ships pass."',
      ),
    ];

    return samples[index % samples.length];
  }

  void _playCurrentSentenceAudio() async {
    final sentences = _computeSentences(_getTranscriptEn(), _duration);
    if (sentences.isNotEmpty && _currentQuestionIndex < sentences.length) {
      _seekToSentence(sentences[_currentQuestionIndex]);
    } else {
      _togglePlayPause();
    }
  }

  void _checkFillBlankAnswer(ExerciseQuestion question) {
    if (_hasAnsweredCurrent) return;

    final blankCount = question.correctAnswers.length > 1
        ? question.correctAnswers.length
        : (question.prompt.split('___').length - 1).clamp(1, 2);

    final ans1 = _textControllers[_currentQuestionIndex]?.text.trim() ?? '';
    final ans2 = _textControllers2[_currentQuestionIndex]?.text.trim() ?? '';

    if (ans1.isEmpty && (blankCount <= 1 || ans2.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập từ còn thiếu vào chỗ trống trước khi kiểm tra.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    String norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '');

    bool isCorrect = false;
    if (blankCount >= 2 && question.correctAnswers.length >= 2) {
      final t1 = norm(question.correctAnswers[0]);
      final t2 = norm(question.correctAnswers[1]);
      isCorrect = norm(ans1) == t1 && norm(ans2) == t2;
    } else if (question.correctAnswers.isNotEmpty) {
      final t1 = norm(question.correctAnswers[0]);
      isCorrect = norm(ans1) == t1;
    }

    setState(() {
      _hasAnsweredCurrent = true;
      _isCurrentCorrect = isCorrect;
      _showBottomSheet = true;
    });
  }

  void _onOptionSelected(int optionIndex, ExerciseQuestion question) {
    if (_hasAnsweredCurrent) return;

    final optText = question.getOptionEn(optionIndex);
    final optLetter = String.fromCharCode(65 + optionIndex);

    // Kiểm tra tính đúng đắn so khớp cả text và letter (A, B, C, D)
    final isCorrect = question.correctAnswers.any((c) {
      final normC = c.trim().toLowerCase();
      return normC == optText.trim().toLowerCase() ||
          normC == optLetter.toLowerCase() ||
          (normC == 'a' && optionIndex == 0) ||
          (normC == 'b' && optionIndex == 1) ||
          (normC == 'c' && optionIndex == 2) ||
          (normC == 'd' && optionIndex == 3);
    });

    setState(() {
      _selectedOptions[_currentQuestionIndex] = optText;
      _hasAnsweredCurrent = true;
      _isCurrentCorrect = isCorrect;
      _showBottomSheet = true;
    });
  }

  void _onNextQuestionOrFinish() {
    final total = _getQuestionCount();

    setState(() {
      _showBottomSheet = false;
    });

    if (_currentQuestionIndex < total - 1) {
      setState(() {
        _currentQuestionIndex++;
        _hasAnsweredCurrent = false;
        _isCurrentCorrect = false;
      });
    } else {
      _submitAttempt();
    }
  }

  void _submitAttempt() async {
    setState(() => _isSubmitting = true);

    AttemptModel? serverAttempt;

    // 1. Nếu là bài tập thật từ backend: nộp bài lên API PostgreSQL
    if (widget.exercise != null) {
      try {
        final submissionAnswers = <Map<String, dynamic>>[];
        final count = _getQuestionCount();
        for (int i = 0; i < count; i++) {
          final q = _getQuestionAt(i);
          if (_isFillBlank()) {
            final ans1 = _textControllers[i]?.text.trim() ?? '';
            final ans2 = _textControllers2[i]?.text.trim() ?? '';
            final blankCount = q.correctAnswers.length > 1
                ? q.correctAnswers.length
                : (q.prompt.split('___').length - 1).clamp(1, 2);
            final val = blankCount >= 2 ? (ans2.isNotEmpty ? '$ans1, $ans2' : ans1) : ans1;
            final vals = blankCount >= 2 ? [ans1, ans2] : [ans1];
            submissionAnswers.add({
              'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
              'value': val,
              'values': vals,
            });
          } else {
            final val = _selectedOptions[i] ?? '';
            submissionAnswers.add({
              'qid': q.qid.isNotEmpty ? q.qid : 'q${i + 1}',
              'value': val,
            });
          }
        }

        final res = await ApiClient().post(
          ApiEndpoints.listeningAttempt,
          body: {
            'exerciseId': widget.exercise!.id,
            'submissionId': 'sub_${DateTime.now().millisecondsSinceEpoch}',
            'answers': submissionAnswers,
          },
        );

        if (res != null && res['data']?['attempt'] != null) {
          serverAttempt = AttemptModel.fromJson(res['data']['attempt']);
          if (mounted) {
            context.read<ProgressProvider>().loadDashboard();
          }
        }
      } catch (err) {
        debugPrint('Lỗi nộp bài nghe qua API: $err');
      }
    }

    // 2. Fallback tính điểm nếu offline / demo
    if (serverAttempt == null) {
      int correctCount = 0;
      final total = _getQuestionCount();
      final items = <AttemptItemResult>[];

      for (int i = 0; i < total; i++) {
        final q = _getQuestionAt(i);
        String studentAns = '';
        bool isCorrect = false;

        if (_isFillBlank()) {
          final ans1 = _textControllers[i]?.text.trim() ?? '';
          final ans2 = _textControllers2[i]?.text.trim() ?? '';
          final blankCount = q.correctAnswers.length > 1
              ? q.correctAnswers.length
              : (q.prompt.split('___').length - 1).clamp(1, 2);
          studentAns = blankCount >= 2 ? '$ans1, $ans2' : ans1;

          String norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '');
          if (blankCount >= 2 && q.correctAnswers.length >= 2) {
            isCorrect = norm(ans1) == norm(q.correctAnswers[0]) && norm(ans2) == norm(q.correctAnswers[1]);
          } else if (q.correctAnswers.isNotEmpty) {
            isCorrect = norm(ans1) == norm(q.correctAnswers[0]);
          }
        } else {
          studentAns = _selectedOptions[i] ?? '';
          isCorrect = studentAns.isNotEmpty &&
              q.correctAnswers.any((c) =>
                  c.trim().toLowerCase() == studentAns.trim().toLowerCase() ||
                  (c.trim().toUpperCase() == 'A' && q.options.isNotEmpty && studentAns == q.options[0]) ||
                  (c.trim().toUpperCase() == 'B' && q.options.length > 1 && studentAns == q.options[1]) ||
                  (c.trim().toUpperCase() == 'C' && q.options.length > 2 && studentAns == q.options[2]) ||
                  (c.trim().toUpperCase() == 'D' && q.options.length > 3 && studentAns == q.options[3]));
        }

        if (isCorrect) correctCount++;

        items.add(
          AttemptItemResult(
            qid: q.qid,
            isCorrect: isCorrect,
            studentAnswer: studentAns.isEmpty ? 'Chưa trả lời' : studentAns,
            correctAnswers: q.correctAnswers,
            explanation: q.explanation,
          ),
        );
      }

      final scorePercent = total > 0 ? ((correctCount / total) * 100).toInt() : 100;

      serverAttempt = AttemptModel(
        id: 'att_${DateTime.now().millisecondsSinceEpoch}',
        exerciseId: widget.exercise?.id ?? widget.prototypeLesson?.id ?? '9538f1f7-cd99-452e-8c46-cfc5629a4b63',
        topicId: widget.exercise?.topicId ?? widget.prototypeLesson?.topicId ?? PrototypeData.dragonBridgeTopicId,
        skill: 'listening',
        type: _getType(),
        submissionId: 'sub_${DateTime.now().millisecondsSinceEpoch}',
        status: 'completed',
        result: AttemptResult(
          correct: correctCount,
          total: total,
          percent: scorePercent,
        ),
        itemResults: items,
        submittedAt: DateTime.now(),
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ListeningResultScreen(
          attempt: serverAttempt!,
          exercise: widget.exercise ??
              ExerciseModel(
                id: widget.prototypeLesson?.id ?? '9538f1f7-cd99-452e-8c46-cfc5629a4b63',
                topicId: widget.prototypeLesson?.topicId ?? PrototypeData.dragonBridgeTopicId,
                title: widget.prototypeLesson?.title ?? 'Nghe hiểu tổng quát',
                type: _getType(),
                instructions: widget.prototypeLesson?.instructions ?? '',
                level: 1,
                order: 1,
                transcriptEn: _getTranscriptEn(),
                transcriptVi: _getTranscriptVi(),
                isDemo: false,
                questions: const [],
              ),
          onRetry: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => ListeningExerciseScreen(
                  exercise: widget.exercise,
                  prototypeLesson: widget.prototypeLesson,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalQuestions = _getQuestionCount();

    if (_isFillBlank()) {
      final enContent = _getTranscriptEn();
      final viContent = _getTranscriptVi();
      final sentencesEn = _computeSentences(enContent, _duration);
      final rawSentencesVi = _computeSentences(viContent, _duration);
      final List<TranscriptSentence> sentencesVi;
      if (rawSentencesVi.length == sentencesEn.length && sentencesEn.isNotEmpty) {
        sentencesVi = List.generate(sentencesEn.length, (i) {
          return TranscriptSentence(
            index: i,
            speaker: rawSentencesVi[i].speaker,
            text: rawSentencesVi[i].text,
            fullLine: rawSentencesVi[i].fullLine,
            startMs: sentencesEn[i].startMs,
            endMs: sentencesEn[i].endMs,
          );
        });
      } else {
        sentencesVi = rawSentencesVi;
      }

      final questions = List.generate(totalQuestions, (i) => _getQuestionAt(i));

      return Scaffold(
        backgroundColor: const Color(0xFFFBF9FF),
        body: SafeArea(
          child: FillBlankCandyFlow(
            exercise: widget.exercise,
            prototypeLesson: widget.prototypeLesson,
            questions: questions,
            sentencesEn: sentencesEn,
            sentencesVi: sentencesVi,
            totalDuration: _duration,
            audioUrl: widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl,
          ),
        ),
      );
    }

    if (_isWordOrder()) {
      final enContent = _getTranscriptEn();
      final viContent = _getTranscriptVi();
      final sentencesEn = _computeSentences(enContent, _duration);
      final rawSentencesVi = _computeSentences(viContent, _duration);
      final List<TranscriptSentence> sentencesVi;
      if (rawSentencesVi.length == sentencesEn.length && sentencesEn.isNotEmpty) {
        sentencesVi = List.generate(sentencesEn.length, (i) {
          return TranscriptSentence(
            index: i,
            speaker: rawSentencesVi[i].speaker,
            text: rawSentencesVi[i].text,
            fullLine: rawSentencesVi[i].fullLine,
            startMs: sentencesEn[i].startMs,
            endMs: sentencesEn[i].endMs,
          );
        });
      } else {
        sentencesVi = rawSentencesVi;
      }

      final questions = List.generate(totalQuestions, (i) => _getQuestionAt(i));

      return Scaffold(
        backgroundColor: const Color(0xFFFBF9FF),
        body: SafeArea(
          child: WordOrderCandyFlow(
            exercise: widget.exercise,
            prototypeLesson: widget.prototypeLesson,
            questions: questions,
            sentencesEn: sentencesEn,
            sentencesVi: sentencesVi,
            totalDuration: _duration,
            audioUrl: widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl,
          ),
        ),
      );
    }

    if (_isImageChoice()) {
      final enContent = _getTranscriptEn();
      final viContent = _getTranscriptVi();
      final sentencesEn = _computeSentences(enContent, _duration);
      final rawSentencesVi = _computeSentences(viContent, _duration);
      final List<TranscriptSentence> sentencesVi;
      if (rawSentencesVi.length == sentencesEn.length && sentencesEn.isNotEmpty) {
        sentencesVi = List.generate(sentencesEn.length, (i) {
          return TranscriptSentence(
            index: i,
            speaker: rawSentencesVi[i].speaker,
            text: rawSentencesVi[i].text,
            fullLine: rawSentencesVi[i].fullLine,
            startMs: sentencesEn[i].startMs,
            endMs: sentencesEn[i].endMs,
          );
        });
      } else {
        sentencesVi = rawSentencesVi;
      }

      final questions = List.generate(totalQuestions, (i) => _getQuestionAt(i));

      return Scaffold(
        backgroundColor: const Color(0xFFFBF9FF),
        body: SafeArea(
          child: ImageChoiceCandyFlow(
            exercise: widget.exercise,
            prototypeLesson: widget.prototypeLesson,
            questions: questions,
            sentencesEn: sentencesEn,
            sentencesVi: sentencesVi,
            totalDuration: _duration,
            audioUrl: widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl,
            autoReturnOnComplete: widget.autoReturnOnComplete,
          ),
        ),
      );
    }

    final enContent = _getTranscriptEn();
    final viContent = _getTranscriptVi();
    final sentencesEn = _computeSentences(enContent, _duration);
    final rawSentencesVi = _computeSentences(viContent, _duration);
    final List<TranscriptSentence> sentencesVi;
    if (rawSentencesVi.length == sentencesEn.length && sentencesEn.isNotEmpty) {
      sentencesVi = List.generate(sentencesEn.length, (i) {
        return TranscriptSentence(
          index: i,
          speaker: rawSentencesVi[i].speaker,
          text: rawSentencesVi[i].text,
          fullLine: rawSentencesVi[i].fullLine,
          startMs: sentencesEn[i].startMs,
          endMs: sentencesEn[i].endMs,
        );
      });
    } else {
      sentencesVi = rawSentencesVi;
    }

    final questions = List.generate(totalQuestions, (i) => _getQuestionAt(i));
    final exType = (widget.exercise?.type ?? widget.prototypeLesson?.type ?? '').toLowerCase();

    if (exType == 'listening_mcq') {
      return Scaffold(
        backgroundColor: const Color(0xFFFBF9FF),
        body: SafeArea(
          child: McqListeningCandyFlow(
            exercise: widget.exercise,
            prototypeLesson: widget.prototypeLesson,
            questions: questions,
            sentencesEn: sentencesEn,
            transcriptEn: enContent,
            totalDuration: _duration,
            audioUrl: widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl,
            autoReturnOnComplete: widget.autoReturnOnComplete,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      body: SafeArea(
        child: GeneralListeningCandyFlow(
          exercise: widget.exercise,
          prototypeLesson: widget.prototypeLesson,
          questions: questions,
          sentencesEn: sentencesEn,
          sentencesVi: sentencesVi,
          totalDuration: _duration,
          audioUrl: widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl,
          autoReturnOnComplete: widget.autoReturnOnComplete,
        ),
      ),
    );
  }

  // ==============================================================================
  // VIEW 1: MÀN HÌNH NGHE AUDIO & BẢN DỊCH SONG NGỮ (M06)
  // ==============================================================================
  Widget _buildListeningAudioView(BuildContext context, int totalQuestions) {
    final lessonTitle = widget.exercise?.title ?? widget.prototypeLesson?.title ?? 'Bài 2 · Meeting Your Tutor';

    final enContent = _getTranscriptEn();
    final viContent = _getTranscriptVi();
    final sentencesEn = _computeSentences(enContent, _duration);
    final rawSentencesVi = _computeSentences(viContent, _duration);

    // Đồng bộ thời gian giữa tiếng Anh và tiếng Việt nếu số lượng dòng tương đồng
    final List<TranscriptSentence> sentencesVi;
    if (rawSentencesVi.length == sentencesEn.length && sentencesEn.isNotEmpty) {
      sentencesVi = List.generate(sentencesEn.length, (i) {
        return TranscriptSentence(
          index: i,
          speaker: rawSentencesVi[i].speaker,
          text: rawSentencesVi[i].text,
          fullLine: rawSentencesVi[i].fullLine,
          startMs: sentencesEn[i].startMs,
          endMs: sentencesEn[i].endMs,
        );
      });
    } else {
      sentencesVi = rawSentencesVi;
    }

    final activeEnIndex = _getActiveSentenceIndex(sentencesEn);
    final activeViIndex = _getActiveSentenceIndex(sentencesVi);

    return Column(
      children: [
        // Appbar
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textMain, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  lessonTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textMain,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.bookmark_border_rounded, color: AppTheme.textMuted),
                onPressed: () {},
              ),
            ],
          ),
        ),

        // Scrollable Audio & Transcripts
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Blueprint Audio Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.volume_up_rounded, color: Colors.white, size: 15),
                                SizedBox(width: 5),
                                Text(
                                  'Audio bài học',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${_formatTime(_position)} / ${_formatTime(_duration)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.92),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          InkWell(
                            onTap: _togglePlayPause,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isAudioPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: AppTheme.primary,
                                size: 30,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: SizedBox(
                              height: 38,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: List.generate(28, (i) {
                                  final progressRatio = _duration.inMilliseconds > 0
                                      ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
                                      : 0.0;
                                  final active = (i / 28) <= progressRatio;
                                  final height = 10.0 + ((i * 7) % 22);
                                  return Container(
                                    width: 3.5,
                                    height: height,
                                    decoration: BoxDecoration(
                                      color: active ? Colors.white : Colors.white.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              _buildSpeedChip(0.75),
                              const SizedBox(width: 6),
                              _buildSpeedChip(1.0),
                              const SizedBox(width: 6),
                              _buildSpeedChip(1.25),
                            ],
                          ),
                          InkWell(
                            onTap: _seekReplay5s,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.replay_5_rounded, color: Colors.white, size: 15),
                                  SizedBox(width: 3),
                                  Text(
                                    '5s',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Thanh chọn chế độ Transcript
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BẢN GHI LỜI THOẠI & BẢN DỊCH',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        children: [
                          _buildTranscriptSmallTab('EN', 'en'),
                          _buildTranscriptSmallTab('VI', 'vi'),
                          _buildTranscriptSmallTab('Song ngữ', 'dual'),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Khung Transcript Tiếng Anh
                if (_transcriptMode == 'dual' || _transcriptMode == 'en')
                  _buildTranscriptCard(
                    flag: '🇬🇧',
                    title: 'Transcript Tiếng Anh',
                    sentences: sentencesEn,
                    activeIndex: activeEnIndex,
                    isEnglish: true,
                    onSentenceTap: _seekToSentence,
                  ),

                if (_transcriptMode == 'dual') const SizedBox(height: 14),

                // Khung Bản dịch Tiếng Việt
                if (_transcriptMode == 'dual' || _transcriptMode == 'vi')
                  _buildTranscriptCard(
                    flag: '🇻🇳',
                    title: 'Bản dịch Tiếng Việt',
                    sentences: sentencesVi,
                    activeIndex: activeViIndex,
                    isEnglish: false,
                    onSentenceTap: _seekToSentence,
                  ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // NÚT CỐ ĐỊNH Ở ĐÁY: BẮT ĐẦU LÀM BÀI TẬP (M06)
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                shadowColor: AppTheme.primary.withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () {
                _audioPlayer.pause();
                setState(() {
                  _isQuizMode = true;
                  _currentQuestionIndex = 0;
                  _hasAnsweredCurrent = false;
                  _showBottomSheet = false;
                });
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_circle_fill_rounded, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Làm bài tập nghe hiểu ($totalQuestions câu)',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==============================================================================
  // VIEW 2: MÀN HÌNH LÀM BÀI TẬP (MỖI CÂU 1 MÀN HÌNH - M06a, M06b, M06c, M06d)
  // ==============================================================================
  Widget _buildQuizQuestionView(BuildContext context, int totalQuestions) {
    final question = _getQuestionAt(_currentQuestionIndex);
    final letters = ['A', 'B', 'C', 'D'];
    final selectedAns = _selectedOptions[_currentQuestionIndex];

    return Stack(
      children: [
        Column(
          children: [
            // Topbar: Nút đóng ✕ + Thanh tiến độ phân đoạn (Segmented bar) + Nhãn tiến độ
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 20, 8),
              child: Row(
                children: [
                  InkWell(
                    onTap: _showExitQuizDialog,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Icon(Icons.close_rounded, size: 18, color: AppTheme.textMuted),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Segmented Progress Bar (Các vạch)
                  Expanded(
                    child: Row(
                      children: List.generate(totalQuestions, (i) {
                        Color barColor = AppTheme.border;
                        if (i < _currentQuestionIndex) {
                          barColor = const Color(0xFF10B981); // Đã hoàn thành (xanh lá)
                        } else if (i == _currentQuestionIndex) {
                          barColor = AppTheme.primary; // Đang làm (tím active)
                        }
                        return Expanded(
                          child: Container(
                            height: 8,
                            margin: EdgeInsets.only(right: i < totalQuestions - 1 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: i == _currentQuestionIndex
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.primary.withOpacity(0.35),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '${_currentQuestionIndex + 1}/$totalQuestions',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Question & Options Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 6, 20, _showBottomSheet ? 220 : 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mini Audio Pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: _playCurrentSentenceAudio,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _isFillBlank() ? const Color(0xFFCCFBF1) : AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: _isFillBlank() ? const Color(0xFF0D9488).withOpacity(0.3) : AppTheme.primary.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isAudioPlaying ? Icons.pause_rounded : Icons.volume_up_rounded,
                                  size: 15,
                                  color: _isFillBlank() ? const Color(0xFF0D9488) : AppTheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isAudioPlaying ? 'Đang phát...' : 'Nghe câu này',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _isFillBlank() ? const Color(0xFF0D9488) : AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          _isFillBlank() ? 'Nghe điền từ' : 'Nghe hiểu tổng quát',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    if (_isFillBlank())
                      _buildFillBlankSection(question)
                    else ...[
                      // Thẻ câu hỏi to (Q-Card)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.border, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.explore_rounded, size: 13, color: AppTheme.primary),
                                      SizedBox(width: 5),
                                      Text(
                                        'Ý CHÍNH & BỐI CẢNH',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  'CÂU ${_currentQuestionIndex + 1}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              question.prompt,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                                height: 1.35,
                              ),
                            ),
                            if (question.promptVi != null && question.promptVi!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                question.promptVi!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMuted,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Danh sách 4 phương án trả lời (A, B, C, D)
                      ...List.generate(question.options.length, (idx) {
                      final optEn = question.getOptionEn(idx);
                      final optVi = question.getOptionVi(idx);
                      final letter = idx < letters.length ? letters[idx] : '${idx + 1}';

                      // Kiểm tra xem phương án này có phải đáp án đúng không
                      final isThisCorrect = question.correctAnswers.any((c) {
                        final normC = c.trim().toLowerCase();
                        return normC == optEn.trim().toLowerCase() ||
                            normC == letter.toLowerCase() ||
                            (normC == 'a' && idx == 0) ||
                            (normC == 'b' && idx == 1) ||
                            (normC == 'c' && idx == 2) ||
                            (normC == 'd' && idx == 3);
                      });

                      final isSelected = selectedAns == optEn;

                      Color borderColor = AppTheme.border;
                      Color bgColor = Colors.white;
                      Color letterBg = AppTheme.surfaceSubtle;
                      Color letterColor = AppTheme.textMuted;
                      Widget? checkWidget;

                      if (_hasAnsweredCurrent) {
                        if (isSelected) {
                          if (_isCurrentCorrect) {
                            // Chọn ĐÚNG
                            borderColor = const Color(0xFF10B981);
                            bgColor = const Color(0xFFECFDF5);
                            letterBg = const Color(0xFF10B981);
                            letterColor = Colors.white;
                            checkWidget = const Icon(Icons.check_rounded, color: Color(0xFF10B981), size: 18);
                          } else {
                            // Chọn SAI
                            borderColor = const Color(0xFFEF4444);
                            bgColor = const Color(0xFFFEF2F2);
                            letterBg = const Color(0xFFEF4444);
                            letterColor = Colors.white;
                            checkWidget = const Icon(Icons.close_rounded, color: Color(0xFFEF4444), size: 18);
                          }
                        } else if (!_isCurrentCorrect && isThisCorrect) {
                          // Làm nổi bật đáp án đúng khi học sinh chọn sai
                          borderColor = const Color(0xFF34D399);
                          bgColor = const Color(0xFFF0FDF4);
                          letterBg = const Color(0xFF34D399);
                          letterColor = Colors.white;
                          checkWidget = const Icon(Icons.check_rounded, color: Color(0xFF10B981), size: 18);
                        }
                      } else if (isSelected) {
                        borderColor = AppTheme.primary;
                        bgColor = const Color(0xFFF5F3FF);
                        letterBg = AppTheme.primary;
                        letterColor = Colors.white;
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => _onOptionSelected(idx, question),
                          borderRadius: BorderRadius.circular(18),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            constraints: const BoxConstraints(minHeight: 58),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: borderColor,
                                width: isSelected ? 2 : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.02),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: letterBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      letter,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: letterColor,
                                      ),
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
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected && _hasAnsweredCurrent
                                              ? (_isCurrentCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B))
                                              : AppTheme.textMain,
                                          height: 1.3,
                                        ),
                                      ),
                                      if (optVi.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          optVi,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMuted.withOpacity(0.9),
                                          ),
                                        ),
                                      ],
                                      if (_hasAnsweredCurrent && !isSelected && isThisCorrect) ...[
                                        const SizedBox(height: 2),
                                        const Text(
                                          '(Đáp án đúng)',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF10B981),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (checkWidget != null) ...[
                                  const SizedBox(width: 8),
                                  checkWidget,
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),

        // ==================== MÀN HÌNH NHỎ THÔNG BÁO Ở DƯỚI (BOTTOM FEEDBACK SHEET - M06b & M06c) ====================
        if (_showBottomSheet)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomFeedbackSheet(context, totalQuestions, question),
          ),
      ],
    );
  }

  // ==================== WIDGET BÀI TẬP ĐIỀN TỪ CÒN THIẾU (FILL IN THE BLANKS) ====================
  Widget _buildFillBlankSection(ExerciseQuestion question) {
    final blankCount = question.correctAnswers.length > 1
        ? question.correctAnswers.length
        : (question.prompt.split('___').length - 1).clamp(1, 2);

    final parts = question.prompt.split('___');
    final c1 = _textControllers[_currentQuestionIndex];
    final c2 = _textControllers2[_currentQuestionIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Thẻ câu văn hiển thị chỗ trống tương tác
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _hasAnsweredCurrent
                  ? (_isCurrentCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                  : const Color(0xFF0D9488).withOpacity(0.3),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_note_rounded, size: 14, color: Color(0xFF0D9488)),
                        SizedBox(width: 5),
                        Text(
                          'NGHE VÀ ĐIỀN TỪ',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0D9488),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$blankCount chỗ trống',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Hiển thị câu văn kết hợp với các ô trống nổi bật
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                    height: 1.7,
                  ),
                  children: List.generate(parts.length * 2 - 1, (i) {
                    if (i % 2 == 0) {
                      return TextSpan(text: parts[i ~/ 2]);
                    } else {
                      final bIdx = i ~/ 2;
                      final studentText = bIdx == 0 ? (c1?.text.trim() ?? '') : (c2?.text.trim() ?? '');
                      final targetText = (bIdx < question.correctAnswers.length) ? question.correctAnswers[bIdx] : '';

                      Color blankBg = const Color(0xFFF0FDFA);
                      Color blankBorder = const Color(0xFF0D9488);
                      Color blankText = const Color(0xFF0F766E);

                      if (_hasAnsweredCurrent) {
                        final normStudent = studentText.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '');
                        final normTarget = targetText.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '');
                        final isPartCorrect = normStudent == normTarget;

                        if (isPartCorrect) {
                          blankBg = const Color(0xFFECFDF5);
                          blankBorder = const Color(0xFF10B981);
                          blankText = const Color(0xFF065F46);
                        } else {
                          blankBg = const Color(0xFFFEF2F2);
                          blankBorder = const Color(0xFFEF4444);
                          blankText = const Color(0xFF991B1B);
                        }
                      }

                      return WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: blankBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: blankBorder, width: 1.5),
                          ),
                          child: Text(
                            studentText.isNotEmpty ? studentText : '[ (${bIdx + 1}) ... ]',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: blankText,
                            ),
                          ),
                        ),
                      );
                    }
                  }),
                ),
              ),

              if (question.promptVi != null && question.promptVi!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  question.promptVi!,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Các ô nhập từ còn thiếu
        if (blankCount >= 2) ...[
          // Chỗ trống 1
          _buildBlankInputField(
            index: 1,
            label: 'Chỗ trống thứ nhất (1):',
            controller: c1,
            hintText: 'Nhập từ bạn nghe được ở vị trí (1)...',
            isAnswered: _hasAnsweredCurrent,
          ),
          const SizedBox(height: 12),
          // Chỗ trống 2
          _buildBlankInputField(
            index: 2,
            label: 'Chỗ trống thứ hai (2):',
            controller: c2,
            hintText: 'Nhập từ bạn nghe được ở vị trí (2)...',
            isAnswered: _hasAnsweredCurrent,
          ),
        ] else ...[
          _buildBlankInputField(
            index: 1,
            label: 'Từ vựng còn thiếu:',
            controller: c1,
            hintText: 'Nhập từ tiếng Anh bạn nghe được...',
            isAnswered: _hasAnsweredCurrent,
          ),
        ],

        const SizedBox(height: 18),

        // 3. Nút kiểm tra đáp án (khi chưa kiểm tra)
        if (!_hasAnsweredCurrent)
          SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: const Color(0xFF0D9488).withOpacity(0.35),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _checkFillBlankAnswer(question),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Kiểm tra câu trả lời',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBlankInputField({
    required int index,
    required String label,
    required TextEditingController? controller,
    required String hintText,
    required bool isAnswered,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFCCFBF1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            enabled: !isAnswered,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textMuted.withOpacity(0.7),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              filled: true,
              fillColor: isAnswered ? const Color(0xFFF8FAFC) : const Color(0xFFF0FDFA).withOpacity(0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCCFBF1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF99F6E4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF0D9488), width: 1.8),
              ),
            ),
            onChanged: (_) {
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  // Widget hiển thị màn hình nhỏ ở dưới (Bottom Feedback Sheet)
  Widget _buildBottomFeedbackSheet(BuildContext context, int totalQuestions, ExerciseQuestion question) {
    final isLast = _currentQuestionIndex >= totalQuestions - 1;
    final isCorrect = _isCurrentCorrect;

    final sheetBg = isCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final borderColor = isCorrect ? const Color(0xFF34D399) : const Color(0xFFF87171);
    final iconBg = isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final titleColor = isCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B);
    final descColor = isCorrect ? const Color(0xFF047857) : const Color(0xFFB91C1C);

    final title = isCorrect ? 'Chính xác! Xuất sắc 🎉' : 'Chưa chính xác rồi!';
    final String explanation;
    if (_isFillBlank()) {
      final blankCount = question.correctAnswers.length > 1
          ? question.correctAnswers.length
          : (question.prompt.split('___').length - 1).clamp(1, 2);
      final answersStr = blankCount >= 2 && question.correctAnswers.length >= 2
          ? '1. [${question.correctAnswers[0]}]   2. [${question.correctAnswers[1]}]'
          : '[${question.correctAnswers.firstOrNull ?? ""}]';
      if (isCorrect) {
        explanation = question.explanation.isNotEmpty
            ? 'Chính xác! ${question.explanation}'
            : 'Bạn đã điền chính xác từ còn thiếu vào câu.';
      } else {
        explanation = 'Đáp án đúng là: $answersStr' + (question.explanation.isNotEmpty ? '\n${question.explanation}' : '');
      }
    } else {
      explanation = question.explanation.isNotEmpty
          ? question.explanation
          : (isCorrect
              ? 'Bạn đã chọn chính xác câu trả lời cho nội dung bài nghe.'
              : 'Đáp án đúng là: ${question.correctAnswers.firstOrNull ?? "A"}.');
    }

    final btnText = isLast
        ? (_isSubmitting ? 'Đang nộp bài...' : 'Xem kết quả bài tập')
        : (isCorrect ? 'Tiếp tục sang Câu ${_currentQuestionIndex + 2}' : 'Đã hiểu, sang câu tiếp theo');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: borderColor, width: 2.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 32,
            offset: const Offset(0, -8),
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
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCorrect ? Icons.check_rounded : Icons.priority_high_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border(left: BorderSide(color: iconBg, width: 3)),
            ),
            child: Text(
              explanation,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: descColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: iconBg,
                foregroundColor: Colors.white,
                elevation: 3,
                shadowColor: iconBg.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSubmitting ? null : _onNextQuestionOrFinish,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    btnText,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isLast ? Icons.emoji_events_rounded : Icons.arrow_forward_rounded,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExitQuizDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Tạm dừng bài làm?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        content: const Text(
          'Bạn có muốn quay lại nghe thêm audio hoặc tiếp tục làm bài tập này?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                _isQuizMode = false;
                _showBottomSheet = false;
              });
            },
            child: const Text('Quay lại nghe audio', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Ở lại làm tiếp', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeedChip(double speed) {
    final isSelected = _playbackRate == speed;
    return InkWell(
      onTap: () => _changeSpeed(speed),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white.withOpacity(0.22),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '${speed}x',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: isSelected ? AppTheme.primary : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildTranscriptSmallTab(String label, String mode) {
    final isSelected = _transcriptMode == mode;
    return InkWell(
      onTap: () => setState(() => _transcriptMode = mode),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppTheme.primary : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildTranscriptCard({
    required String flag,
    required String title,
    required List<TranscriptSentence> sentences,
    required int activeIndex,
    required bool isEnglish,
    required ValueChanged<TranscriptSentence> onSentenceTap,
  }) {
    final activeThemeColor = isEnglish ? const Color(0xFFD97706) : const Color(0xFF0284C7);
    final activeCount = sentences.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Flag + Title + Active Status Pill
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isEnglish ? const Color(0xFFFEF3C7) : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(flag, style: const TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (activeIndex >= 0 && activeIndex < activeCount)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: activeThemeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: activeThemeColor.withOpacity(0.35), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isAudioPlaying ? Icons.volume_up_rounded : Icons.pause_rounded,
                        size: 12,
                        color: activeThemeColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Câu ${activeIndex + 1}/$activeCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: activeThemeColor,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$activeCount câu',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
            ],
          ),

          // Thanh gợi ý chạm vào câu
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.touch_app_rounded, size: 14, color: Color(0xFF64748B)),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Chạm vào câu bất kỳ để nghe lại đoạn phát âm đó',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Danh sách các câu đã phân đoạn & highlight
          if (sentences.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Chưa có nội dung lời thoại.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            )
          else
            ...sentences.map((s) => _buildSentenceItem(
                  sentence: s,
                  isActive: s.index == activeIndex,
                  isEnglish: isEnglish,
                  onTap: () => onSentenceTap(s),
                )),
        ],
      ),
    );
  }

  Widget _buildSentenceItem({
    required TranscriptSentence sentence,
    required bool isActive,
    required bool isEnglish,
    required VoidCallback onTap,
  }) {
    final activeThemeColor = isEnglish ? const Color(0xFFD97706) : const Color(0xFF0284C7);
    final activeBgColor = isEnglish
        ? const Color(0xFFFFFBEB) // Amber-50: sáng dịu, tương phản chữ cực rõ
        : const Color(0xFFF0F9FF); // Sky-50: xanh nhẹ nhàng
    final activeBorderColor = isEnglish ? const Color(0xFFF59E0B) : const Color(0xFF38BDF8);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: activeThemeColor.withOpacity(0.12),
          highlightColor: activeThemeColor.withOpacity(0.06),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: isActive ? activeBgColor : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive ? activeBorderColor : const Color(0xFFE2E8F0),
                width: isActive ? 2.0 : 1.0,
              ),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: activeThemeColor.withOpacity(0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Dải màu dọc chỉ thị câu đang nói
                  if (isActive)
                    Container(
                      width: 4,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: activeThemeColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  // Phần văn bản câu
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Hàng tiêu đề câu: Số thứ tự câu + Thời gian bắt đầu + Trạng thái
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: isActive ? activeThemeColor : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#${sentence.index + 1}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: isActive ? Colors.white : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatTime(Duration(milliseconds: sentence.startMs)),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                                color: isActive ? activeThemeColor : const Color(0xFF64748B),
                              ),
                            ),
                            const Spacer(),
                            if (isActive && _isAudioPlaying) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: activeThemeColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.volume_up_rounded, size: 13, color: activeThemeColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Đang phát',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: activeThemeColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: isActive ? activeThemeColor.withOpacity(0.12) : const Color(0xFFF8FAFC),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isActive ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  size: 15,
                                  color: isActive ? activeThemeColor : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Nội dung chữ câu thoại
                        if (sentence.speaker.isNotEmpty)
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.55,
                                color: isActive ? const Color(0xFF0F172A) : const Color(0xFF334155),
                              ),
                              children: [
                                TextSpan(
                                  text: '${sentence.speaker} ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: activeThemeColor,
                                  ),
                                ),
                                TextSpan(
                                  text: sentence.text,
                                  style: TextStyle(
                                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                    color: isActive ? const Color(0xFF0F172A) : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            sentence.fullLine,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.55,
                              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive ? const Color(0xFF0F172A) : const Color(0xFF334155),
                              letterSpacing: 0.15,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<TranscriptSentence> _computeSentences(String content, Duration totalDur) {
    if (content.trim().isEmpty) return [];

    final rawLines = content
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (rawLines.isEmpty) return [];

    // Hỗ trợ kiểm tra timestamp rõ ràng ví dụ [00:04.50] hoặc [00:04]
    final timestampRegex = RegExp(r'^\[?(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]?\s*');
    final hasTimestamps = rawLines.any((l) => timestampRegex.hasMatch(l));

    final totalMs = totalDur.inMilliseconds > 0 ? totalDur.inMilliseconds : 28000;

    if (hasTimestamps) {
      final List<TranscriptSentence> list = [];
      for (int i = 0; i < rawLines.length; i++) {
        final line = rawLines[i];
        final match = timestampRegex.firstMatch(line);
        int startMs = 0;
        String cleanLine = line;
        if (match != null) {
          final m = int.tryParse(match.group(1) ?? '0') ?? 0;
          final s = int.tryParse(match.group(2) ?? '0') ?? 0;
          final msStr = match.group(3);
          final ms = msStr != null ? (int.tryParse(msStr.padRight(3, '0')) ?? 0) : 0;
          startMs = (m * 60 + s) * 1000 + ms;
          cleanLine = line.substring(match.end).trim();
        }

        String speaker = '';
        String text = cleanLine;
        final colonIdx = cleanLine.indexOf(':');
        if (colonIdx > 0 && colonIdx < 25) {
          speaker = cleanLine.substring(0, colonIdx + 1);
          text = cleanLine.substring(colonIdx + 1).trim();
        }

        list.add(TranscriptSentence(
          index: i,
          speaker: speaker,
          text: text,
          fullLine: cleanLine,
          startMs: startMs,
          endMs: 0,
        ));
      }

      for (int i = 0; i < list.length; i++) {
        final nextStart = (i + 1 < list.length) ? list[i + 1].startMs : totalMs;
        final endMs = nextStart > list[i].startMs ? nextStart : list[i].startMs + 3000;
        list[i] = TranscriptSentence(
          index: list[i].index,
          speaker: list[i].speaker,
          text: list[i].text,
          fullLine: list[i].fullLine,
          startMs: list[i].startMs,
          endMs: endMs,
        );
      }
      return list;
    }

    // Tách thành từng câu độc lập (Sentence Splitting):
    // Phân rã văn bản hoặc từng đoạn theo dấu kết thúc câu [.!?]
    // Giúp các đoạn văn (không có xuống dòng) tự động tách thành từng câu độc lập để highlight
    final List<String> sentenceLines = [];
    final sentenceRegex = RegExp(r'[^.!?]+(?:[.!?]+|\s*$)');

    for (final line in rawLines) {
      final matches = sentenceRegex
          .allMatches(line)
          .map((m) => m.group(0)!.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      if (matches.length > 1 && !line.startsWith(RegExp(r'^[A-ZÀ-Ỹa-z\s]{1,15}:'))) {
        sentenceLines.addAll(matches);
      } else if (rawLines.length == 1 && matches.isNotEmpty) {
        sentenceLines.addAll(matches);
      } else {
        sentenceLines.add(line);
      }
    }

    // Tự động phân bổ thời lượng theo trọng số số lượng từ và dấu câu
    final List<_LineWeight> weights = [];
    double totalWeight = 0;

    for (int i = 0; i < sentenceLines.length; i++) {
      final line = sentenceLines[i];
      String speaker = '';
      String text = line;
      final colonIdx = line.indexOf(':');
      if (colonIdx > 0 && colonIdx < 25) {
        speaker = line.substring(0, colonIdx + 1);
        text = line.substring(colonIdx + 1).trim();
      }

      final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final commaCount = RegExp(r'[,;]').allMatches(text).length;
      final periodCount = RegExp(r'[.!?]').allMatches(text).length;

      // Trọng số: 1 từ = 1.0, dấu phẩy = 0.8, dấu chấm/chấm than/hỏi = 1.5, tối thiểu 3.0
      double w = (words * 1.0) + (commaCount * 0.8) + (periodCount * 1.5);
      if (w < 3.0) w = 3.0;

      weights.add(_LineWeight(
        index: i,
        speaker: speaker,
        text: text,
        fullLine: line,
        weight: w,
      ));
      totalWeight += w;
    }

    if (totalWeight <= 0) totalWeight = 1.0;

    final List<TranscriptSentence> result = [];
    int currentMs = 0;

    for (int i = 0; i < weights.length; i++) {
      final item = weights[i];
      final isLast = i == weights.length - 1;
      final allocatedMs = ((item.weight / totalWeight) * totalMs).round();
      final endMs = isLast ? totalMs : (currentMs + allocatedMs);

      result.add(TranscriptSentence(
        index: i,
        speaker: item.speaker,
        text: item.text,
        fullLine: item.fullLine,
        startMs: currentMs,
        endMs: endMs,
      ));

      currentMs = endMs;
    }

    return result;
  }

  int _getActiveSentenceIndex(List<TranscriptSentence> sentences) {
    if (sentences.isEmpty) return -1;
    // Nếu chưa bấm phát nhạc và vị trí đang ở 00:00, không highlight câu nào
    if (!_isAudioPlaying && _position == Duration.zero) {
      return -1;
    }

    final posMs = _position.inMilliseconds;

    if (posMs < sentences.first.startMs) {
      return 0;
    }

    for (int i = 0; i < sentences.length; i++) {
      if (posMs >= sentences[i].startMs && posMs < sentences[i].endMs) {
        return i;
      }
    }

    return sentences.length - 1;
  }
}

class TranscriptSentence {
  final int index;
  final String speaker;
  final String text;
  final String fullLine;
  final int startMs;
  final int endMs;

  const TranscriptSentence({
    required this.index,
    required this.speaker,
    required this.text,
    required this.fullLine,
    required this.startMs,
    required this.endMs,
  });
}

class _LineWeight {
  final int index;
  final String speaker;
  final String text;
  final String fullLine;
  final double weight;

  _LineWeight({
    required this.index,
    required this.speaker,
    required this.text,
    required this.fullLine,
    required this.weight,
  });
}
