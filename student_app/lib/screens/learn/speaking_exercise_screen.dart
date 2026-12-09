import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/attempt_session_service.dart';
import '../../core/services/voice_recorder_service.dart';
import '../../widgets/candy_exercise_helpers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import 'listening_exercise_screen.dart' show TranscriptSentence;
import 'roleplay_speaking_candy_flow.dart';

class SpeakingExerciseScreen extends StatefulWidget {
  final PrototypeLesson? prototypeLesson;
  final ExerciseModel? exercise;

  const SpeakingExerciseScreen({
    super.key,
    this.prototypeLesson,
    this.exercise,
  }) : assert(
          prototypeLesson != null || exercise != null,
          'Phải truyền ít nhất prototypeLesson hoặc exercise',
        );

  @override
  State<SpeakingExerciseScreen> createState() => _SpeakingExerciseScreenState();
}

enum SpeakingPhase {
  sampleListening, // M08: Nghe mẫu
  recording,       // M09: Đang ghi âm
  reviewRecording, // M09b: Nghe thử bản ghi của máy ảo & kiểm tra chất lượng thu
  processing,      // M10: Đang xử lý STT
  result,          // M11b: Kết quả câu hiện tại
  summary,         // M11s: Kết quả tổng kết 3 sao toàn bài
}

class _SpeakingExerciseScreenState extends State<SpeakingExerciseScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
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
  static const Color kSky = Color(0xFF6BC4FF);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final ApiClient _api = ApiClient();
  final AudioPlayer _sampleAudioPlayer = AudioPlayer();
  final AudioPlayer _studentAudioPlayer = AudioPlayer();
  final VoiceRecorderService _voiceRecorder = VoiceRecorderService();

  // Stepper & Phase
  SpeakingPhase _phase = SpeakingPhase.sampleListening;
  int _currentStep = 1; // 1: Nghe mẫu, 2: Nói theo, 3: Kết quả
  int _questionIndex = 1;
  List<SpeakingSentence> _sentences = [];
  List<TranscriptSentence> _sentenceSegments = [];
  Duration _audioDuration = const Duration(seconds: 28);
  final Map<int, int> _sentenceScores = {};
  final Map<int, String> _sentenceTranscripts = {};

  // Animation Controllers
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _spinnerController;

  // Recording State
  Timer? _recordTimer;
  Timer? _ampTimer;
  Timer? _simSampleTimer;
  int _recordSeconds = 0;
  double _liveMicAmplitude = 0.0;
  String? _lastLocalAudioPath;
  int _lastRecordedFileSize = 0;
  VoiceRecordingResult? _lastRecordingResult;
  bool _isPlayingStudentAudio = false;
  double _studentAudioProgress = 0.0;

  // Sample playback & options
  bool _isPlayingSample = false;
  bool _isSlowSpeed = false;
  bool _hideText = false;
  bool _showViMeaning = true;
  double _sampleProgress = 0.0;
  int? _sampleListensCount;
  int get _sampleListens => _sampleListensCount ?? 0;
  set _sampleListens(int val) => _sampleListensCount = val;

  // Real backend result
  AttemptModel? _attemptResult;
  String? _errorMessage;

  // Roleplay mode
  bool _isRoleplayMode = false;

  int get _totalQuestions => _sentences.isNotEmpty ? _sentences.length : 1;

  SpeakingSentence get _currentSentence {
    if (_sentences.isEmpty) {
      return SpeakingSentence(
        sentenceIndex: 1,
        text: 'Welcome to Da Nang, the city of famous bridges in Vietnam.',
        translation:
            'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
        hint: 'Nhấn rõ các từ khóa: Welcome, Da Nang, famous bridges.',
        maxSeconds: 15,
      );
    }
    final int idx = (_questionIndex - 1).clamp(0, _sentences.length - 1).toInt();
    return _sentences[idx];
  }

  String get _targetSentence => _currentSentence.text;

  String get _contextVi {
    if (_currentSentence.translation.isNotEmpty) {
      return _currentSentence.translation;
    }
    if (widget.exercise?.speaking?.contextVietnamese?.isNotEmpty == true) {
      return widget.exercise!.speaking!.contextVietnamese!;
    }
    if (widget.exercise?.transcriptVi?.isNotEmpty == true) {
      return widget.exercise!.transcriptVi!;
    }
    if (widget.prototypeLesson?.transcriptVi?.isNotEmpty == true) {
      return widget.prototypeLesson!.transcriptVi!;
    }
    return 'Nghe kỹ câu mẫu rồi phát âm tự nhiên theo nhịp.';
  }

  int get _maxRecordSeconds =>
      _currentSentence.maxSeconds > 0 ? _currentSentence.maxSeconds : 15;

  void _recomputeSegments() {
    if (_sentences.isEmpty) {
      _sentenceSegments = [];
      return;
    }

    final totalMs = _audioDuration.inMilliseconds > 0
        ? _audioDuration.inMilliseconds
        : math.max(15000, _sentences.length * 4000);

    final rawEn = widget.exercise?.transcriptEn ??
        widget.exercise?.transcript ??
        widget.prototypeLesson?.transcriptEn ??
        '';

    final timestampRegex =
        RegExp(r'^\[?(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]?\s*');
    final rawLines = rawEn
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final hasTimestamps = rawLines.any((l) => timestampRegex.hasMatch(l));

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
          final ms = msStr != null
              ? (int.tryParse(msStr.padRight(3, '0')) ?? 0)
              : 0;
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
        final nextStart =
            (i + 1 < list.length) ? list[i + 1].startMs : totalMs;
        final endMs = nextStart > list[i].startMs
            ? nextStart
            : list[i].startMs + 3000;
        list[i] = TranscriptSentence(
          index: list[i].index,
          speaker: list[i].speaker,
          text: list[i].text,
          fullLine: list[i].fullLine,
          startMs: list[i].startMs,
          endMs: endMs,
        );
      }

      if (list.length == _sentences.length) {
        _sentenceSegments = list;
        return;
      }
    }

    // Tự động phân bổ thời lượng theo trọng số số lượng từ và dấu câu
    final weights = <double>[];
    double totalWeight = 0;

    for (int i = 0; i < _sentences.length; i++) {
      final text = _sentences[i].text;
      final words =
          text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final commaCount = RegExp(r'[,;]').allMatches(text).length;
      final periodCount = RegExp(r'[.!?]').allMatches(text).length;

      double w = (words * 1.0) + (commaCount * 0.8) + (periodCount * 1.5);
      if (w < 3.0) w = 3.0;

      weights.add(w);
      totalWeight += w;
    }

    if (totalWeight <= 0) totalWeight = 1.0;

    final result = <TranscriptSentence>[];
    int currentMs = 0;

    for (int i = 0; i < _sentences.length; i++) {
      final isLast = (i == _sentences.length - 1);
      final allocatedMs =
          ((weights[i] / totalWeight) * totalMs).round();
      final endMs = isLast ? totalMs : (currentMs + allocatedMs);

      result.add(TranscriptSentence(
        index: i,
        speaker: '',
        text: _sentences[i].text,
        fullLine: _sentences[i].text,
        startMs: currentMs,
        endMs: math.max(currentMs + 1200, endMs),
      ));
      currentMs = endMs;
    }

    _sentenceSegments = result;
  }

  TranscriptSentence _getCurrentSegment() {
    final int idx =
        (_questionIndex - 1).clamp(0, math.max(0, _sentences.length - 1)).toInt();
    if (_sentenceSegments.isNotEmpty && idx < _sentenceSegments.length) {
      return _sentenceSegments[idx];
    }
    final int totalMs = _audioDuration.inMilliseconds > 0
        ? _audioDuration.inMilliseconds
        : 28000;
    final int count = math.max(1, _sentences.length);
    final int step = (totalMs / count).round();
    final int start = idx * step;
    final int end = (idx == count - 1) ? totalMs : (start + step);
    return TranscriptSentence(
      index: idx,
      speaker: '',
      text: _targetSentence,
      fullLine: _targetSentence,
      startMs: start,
      endMs: end,
    );
  }

  int _getCurrentSegmentDurationMs() {
    final seg = _getCurrentSegment();
    return math.max(1200, seg.endMs - seg.startMs);
  }

  String _formatTwoDigitMmSs(int ms) {
    final totalSec = math.max(0, (ms / 1000).round());
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _loadSentences() {
    final configured = widget.exercise?.speaking?.sentences;
    if (configured != null && configured.isNotEmpty) {
      _sentences = List.from(configured);
      return;
    }

    final rawEn = widget.exercise?.transcriptEn ??
        widget.exercise?.transcript ??
        widget.prototypeLesson?.transcriptEn ??
        widget.exercise?.speaking?.targetText ??
        widget.prototypeLesson?.speakingDetails?.referenceText ??
        '';
    final rawVi = widget.exercise?.transcriptVi ??
        widget.prototypeLesson?.transcriptVi ??
        widget.exercise?.speaking?.contextVietnamese ??
        '';

    if (rawEn.trim().isNotEmpty) {
      final sentenceRegex = RegExp(r'[^.!?]+(?:[.!?]+|\s*$)');
      final enMatches = sentenceRegex
          .allMatches(rawEn)
          .map((m) => m.group(0)?.trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();

      final viMatches = sentenceRegex
          .allMatches(rawVi)
          .map((m) => m.group(0)?.trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();

      if (enMatches.isNotEmpty) {
        _sentences = List.generate(enMatches.length, (i) {
          final text = enMatches[i];
          final translation = i < viMatches.length ? viMatches[i] : '';
          final wordCount =
              text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
          final calcSec = (wordCount * 1.5).round().clamp(10, 45).toInt();

          return SpeakingSentence(
            sentenceIndex: i + 1,
            text: text,
            translation: translation,
            hint:
                'Mẹo: Ngắt nghỉ tự nhiên, chú ý trọng âm các từ khóa chuyên ngành.',
            maxSeconds: calcSec,
          );
        });
        return;
      }
    }

    _sentences = [
      SpeakingSentence(
        sentenceIndex: 1,
        text: widget.exercise?.speaking?.targetText.isNotEmpty == true
            ? widget.exercise!.speaking!.targetText
            : (widget.prototypeLesson?.speakingDetails?.referenceText.isNotEmpty == true
                ? widget.prototypeLesson!.speakingDetails!.referenceText
                : 'Welcome to Da Nang, the city of famous bridges in Vietnam.'),
        translation: widget.exercise?.speaking?.contextVietnamese ??
            widget.prototypeLesson?.transcriptVi ??
            'Chào mừng đến với Đà Nẵng, thành phố của những cây cầu nổi tiếng tại Việt Nam.',
        hint: 'Nhấn rõ các từ khóa: Welcome, Da Nang, famous bridges.',
        maxSeconds: 15,
      ),
    ];
  }

  String? _sessionAttemptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSentences();
    _recomputeSegments();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initSpeakingSession());

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _spinnerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _sampleAudioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlayingSample = state == PlayerState.playing;
      });
    });

    _sampleAudioPlayer.onDurationChanged.listen((dur) {
      if (!mounted || dur.inMilliseconds <= 0) return;
      if (_audioDuration != dur) {
        setState(() {
          _audioDuration = dur;
          _recomputeSegments();
        });
      }
    });

    _sampleAudioPlayer.onPositionChanged.listen((pos) {
      if (!mounted || !_isPlayingSample) return;
      final seg = _getCurrentSegment();
      if (pos.inMilliseconds < seg.startMs - 300) return;
      final segDur = math.max(1000, seg.endMs - seg.startMs);
      final elapsed = pos.inMilliseconds - seg.startMs;
      final p = (elapsed / segDur).clamp(0.0, 1.0);
      setState(() => _sampleProgress = p);

      if (pos.inMilliseconds >= seg.endMs) {
        _stopSampleAudioPlayback();
      }
    });

    _sampleAudioPlayer.onPlayerComplete.listen((_) async {
      if (!mounted) return;
      _stopSampleAudioPlayback();
    });

    _studentAudioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlayingStudentAudio = false;
        _studentAudioProgress = 1.0;
      });
    });

    _studentAudioPlayer.onPositionChanged.listen((pos) {
      if (!mounted || !_isPlayingStudentAudio) return;
      final totalMs = (_lastRecordingResult?.durationMs != null &&
              _lastRecordingResult!.durationMs > 0)
          ? _lastRecordingResult!.durationMs
          : math.max(1000, _recordSeconds * 1000);
      final p = (pos.inMilliseconds / totalMs).clamp(0.0, 1.0);
      setState(() => _studentAudioProgress = p);
    });

    // Nạp sẵn nguồn audio để lấy độ dài thực tế chính xác
    final rawUrl =
        widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl;
    if (rawUrl != null && rawUrl.trim().isNotEmpty) {
      final trimmed = rawUrl.trim();
      final fullUrl = (trimmed.startsWith('http://') ||
              trimmed.startsWith('https://'))
          ? trimmed
          : (trimmed.startsWith('assets/')
              ? trimmed
              : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed');
      try {
        SmoothAudioService.configurePlayer(_sampleAudioPlayer);
        if (fullUrl.startsWith('assets/')) {
          _sampleAudioPlayer
              .setSource(AssetSource(fullUrl.replaceFirst('assets/', '')));
        } else {
          SmoothAudioService.prefetch(fullUrl);
        }
      } catch (_) {}
    }

    final type =
        widget.exercise?.type ?? widget.prototypeLesson?.type ?? '';
    _isRoleplayMode = type.contains('roleplay') ||
        (widget.exercise?.speaking?.roleplayTurns.isNotEmpty == true);
  }

  /// Xóa file ghi âm tạm của câu hiện tại để giải phóng bộ nhớ điện thoại
  Future<void> _deleteLocalRecordingFile() async {
    try {
      await _studentAudioPlayer.stop();
    } catch (_) {}
    _isPlayingStudentAudio = false;

    if (_lastLocalAudioPath != null &&
        _lastLocalAudioPath!.isNotEmpty &&
        _lastLocalAudioPath != 'mock_recording.wav') {
      try {
        final f = File(_lastLocalAudioPath!);
        if (await f.exists()) {
          await f.delete();
        }
      } catch (_) {}
      _lastLocalAudioPath = null;
      _lastRecordedFileSize = 0;
      _lastRecordingResult = null;
    }
  }

  /// Dọn dẹp tất cả các file archy_rec_*.wav tạm trong thư mục cache của app
  Future<void> _cleanupAllTempRecordings() async {
    try {
      if (_lastLocalAudioPath != null && _lastLocalAudioPath!.isNotEmpty) {
        final dir = File(_lastLocalAudioPath!).parent;
        if (await dir.exists()) {
          final list = dir.listSync();
          for (final entity in list) {
            if (entity is File &&
                entity.path.contains('archy_rec_') &&
                entity.path.endsWith('.wav')) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _recordTimer?.cancel();
      _ampTimer?.cancel();
      _simSampleTimer?.cancel();
      _sampleAudioPlayer.pause();
      _studentAudioPlayer.pause();
      if (_phase == SpeakingPhase.recording) {
        _voiceRecorder.cancelRecording();
        if (mounted) {
          setState(() {
            _phase = SpeakingPhase.sampleListening;
            _isPlayingSample = false;
            _isPlayingStudentAudio = false;
          });
        }
      } else if (mounted && (_isPlayingSample || _isPlayingStudentAudio)) {
        setState(() {
          _isPlayingSample = false;
          _isPlayingStudentAudio = false;
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _spinnerController.dispose();
    _recordTimer?.cancel();
    _ampTimer?.cancel();
    _simSampleTimer?.cancel();
    _voiceRecorder.cancelRecording();
    _deleteLocalRecordingFile();
    _cleanupAllTempRecordings();
    _sampleAudioPlayer.stop();
    _sampleAudioPlayer.dispose();
    _studentAudioPlayer.stop();
    _studentAudioPlayer.dispose();
    super.dispose();
  }

  Future<void> _toggleStudentRecordedAudio() async {
    _simSampleTimer?.cancel();
    try {
      await _sampleAudioPlayer.stop();
    } catch (_) {}
    setState(() => _isPlayingSample = false);

    if (_isPlayingStudentAudio) {
      try {
        await _studentAudioPlayer.pause();
      } catch (_) {}
      if (mounted) setState(() => _isPlayingStudentAudio = false);
      return;
    }

    if (_lastLocalAudioPath != null &&
        _lastLocalAudioPath!.isNotEmpty &&
        _lastLocalAudioPath != 'mock_recording.wav') {
      try {
        await SmoothAudioService.configurePlayer(_studentAudioPlayer);
        SmoothAudioService.clearLoaded(_studentAudioPlayer);
        await _studentAudioPlayer.stop();
        await _studentAudioPlayer.play(DeviceFileSource(_lastLocalAudioPath!));
        if (mounted) {
          setState(() {
            _isPlayingStudentAudio = true;
            _studentAudioProgress = 0.0;
          });
        }
        return;
      } catch (_) {}
    }

    final r2Raw =
        _attemptResult?.audioUrl ?? _attemptResult?.speaking?.audioUrl;
    if (r2Raw != null && r2Raw.trim().isNotEmpty) {
      final trimmed = r2Raw.trim();
      final url = (trimmed.startsWith('http://') ||
              trimmed.startsWith('https://'))
          ? trimmed
          : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed';
      try {
        await SmoothAudioService.playFrom(_studentAudioPlayer, url, rate: 1.0);
        if (mounted) {
          setState(() {
            _isPlayingStudentAudio = true;
            _studentAudioProgress = 0.0;
          });
        }
        return;
      } catch (_) {}
    }
  }

  Future<void> _toggleSampleAudio() async {
    _simSampleTimer?.cancel();
    if (_isPlayingSample) {
      try {
        await _sampleAudioPlayer.pause();
      } catch (_) {}
      if (mounted) setState(() => _isPlayingSample = false);
      return;
    }

    final seg = _getCurrentSegment();
    final rate = _isSlowSpeed ? 0.75 : 1.0;

    setState(() {
      _isPlayingSample = true;
      _sampleProgress = 0.0;
    });

    final rawUrl =
        widget.exercise?.audioUrl ?? widget.prototypeLesson?.audioUrl;
    if (rawUrl != null && rawUrl.trim().isNotEmpty) {
      final trimmed = rawUrl.trim();
      final fullUrl = (trimmed.startsWith('http://') ||
              trimmed.startsWith('https://'))
          ? trimmed
          : (trimmed.startsWith('assets/')
              ? trimmed
              : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed');
      try {
        final targetPosition = Duration(milliseconds: seg.startMs);
        await SmoothAudioService.playFrom(
          _sampleAudioPlayer,
          fullUrl,
          position: targetPosition,
          rate: rate,
        );
      } catch (err) {
        debugPrint('Lỗi phát audio câu mẫu: $err');
      }
    }

    // Timer an toàn & thanh tiến độ mô phỏng cho từng câu riêng biệt
    final segMs = math.max(1500, seg.endMs - seg.startMs);
    final scaledMs = (segMs / rate).round();
    const tickMs = 50;
    int elapsed = 0;
    _simSampleTimer =
        Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted || !_isPlayingSample) {
        timer.cancel();
        return;
      }
      elapsed += tickMs;
      final p = (elapsed / scaledMs).clamp(0.0, 1.0);
      if (p > _sampleProgress) {
        setState(() => _sampleProgress = p);
      }
      if (p >= 1.0) {
        timer.cancel();
        _stopSampleAudioPlayback();
      }
    });
  }

  Future<void> _stopSampleAudioPlayback() async {
    _simSampleTimer?.cancel();
    try {
      await _sampleAudioPlayer.pause();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isPlayingSample = false;
      _sampleProgress = 1.0;
      _sampleListens++;
    });
  }

  void _startRecording() async {
    _simSampleTimer?.cancel();
    await _sampleAudioPlayer.stop();
    _recordTimer?.cancel();
    _ampTimer?.cancel();

    // Xóa ngay file ghi âm của lần thu trước đó để bảo vệ bộ nhớ máy
    await _deleteLocalRecordingFile();

    final filePath = await _voiceRecorder.startRecording();
    if (filePath == null) {
      if (!mounted) return;
      _showMicPermissionSheet();
      return;
    }

    if (!mounted) return;
    setState(() {
      _phase = SpeakingPhase.recording;
      _currentStep = 2;
      _recordSeconds = 0;
      _liveMicAmplitude = 0.0;
      _isPlayingSample = false;
      _sampleProgress = 0.0;
    });

    _ampTimer = Timer.periodic(const Duration(milliseconds: 110), (_) async {
      final amp = await _voiceRecorder.getAmplitude();
      if (mounted && _phase == SpeakingPhase.recording) {
        setState(() {
          _liveMicAmplitude = amp;
        });
      }
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _recordSeconds++;
      });
      if (_recordSeconds >= _maxRecordSeconds) {
        _stopRecording();
      }
    });
  }

  void _stopRecording() async {
    _recordTimer?.cancel();
    _ampTimer?.cancel();
    setState(() {
      _liveMicAmplitude = 0.0;
    });

    final recResult = await _voiceRecorder.stopRecording();
    _lastRecordingResult = recResult;
    if (recResult.filePath != null && recResult.filePath!.isNotEmpty) {
      _lastLocalAudioPath = recResult.filePath;
    }

    int fileSize = 0;
    if (_lastLocalAudioPath != null &&
        _lastLocalAudioPath!.isNotEmpty &&
        _lastLocalAudioPath != 'mock_recording.wav') {
      try {
        final f = File(_lastLocalAudioPath!);
        if (await f.exists()) {
          fileSize = await f.length();
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _lastRecordedFileSize = fileSize;
      _phase = SpeakingPhase.reviewRecording;
      _currentStep = 2;
      _isPlayingStudentAudio = false;
      _studentAudioProgress = 0.0;
    });
  }

  Future<void> _initSpeakingSession() async {
    final exId = widget.exercise?.id ?? '';
    if (exId.isEmpty) return;
    final snap = await AttemptSessionService.instance.startOrResume(exerciseId: exId);
    if (!mounted || snap == null) return;
    _sessionAttemptId = snap.id;

    if (snap.resumable && snap.hasProgress) {
      final action = await showCandyResumeDialog(
        context,
        answeredCount: snap.answeredCount,
        totalItems: snap.totalItems > 0 ? snap.totalItems : _sentences.length,
        allAnswered: snap.allAnswered,
        extraNote: snap.hasScoredTake
            ? 'Bản thu nói bạn gửi trước đó đã có kết quả chấm điểm 🎉'
            : null,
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
            _sentenceScores.clear();
            _sentenceTranscripts.clear();
            _questionIndex = 0;
          });
        }
        return;
      }

      // Khôi phục kết quả các take đã chấm nền & vị trí câu hiện tại
      setState(() {
        for (final take in snap.takes) {
          final idx = int.tryParse(take.itemId.replaceAll('s_', '')) ??
              int.tryParse(take.itemId);
          if (idx != null && idx >= 0 && idx < _sentences.length) {
            if (take.isScored) {
              _sentenceScores[idx] = take.scorePercent;
            }
            if (take.transcript.isNotEmpty) {
              _sentenceTranscripts[idx] = take.transcript;
            }
          }
        }
        if (_sentences.isNotEmpty) {
          _questionIndex = snap.currentIndex.clamp(0, _sentences.length - 1);
        }
      });

      if (action == CandyResumeAction.submitNow && _sessionAttemptId != null) {
        await AttemptSessionService.instance.submit(
          exerciseId: exId,
          attemptId: _sessionAttemptId!,
        );
        if (mounted) {
          context.read<ProgressProvider>().loadDashboard();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã nộp bài nói và lưu kết quả ✓')),
          );
        }
      }
    }
  }

  void _submitRecordingForScoring() async {
    final recResult = _lastRecordingResult ??
        const VoiceRecordingResult(hasVoice: true, durationMs: 3000);

    try {
      await _studentAudioPlayer.stop();
    } catch (_) {}
    setState(() {
      _isPlayingStudentAudio = false;
      _phase = SpeakingPhase.processing;
      _errorMessage = null;
    });

    try {
      final subId = 'sub_${DateTime.now().millisecondsSinceEpoch}';
      final exId = widget.exercise?.id ?? 'ex_speaking_default';
      final hasRealAudio =
          recResult.audioBase64 != null && recResult.audioBase64!.isNotEmpty;
      final durationSecVal = _recordSeconds > 0
          ? _recordSeconds
          : ((recResult.durationMs / 1000).round().clamp(1, 30).toInt());

      // Lưu ngay thành 1 take trên server để chấm nền bất đồng bộ (không mất khi thoát giữa chừng)
      if (_sessionAttemptId != null && _sessionAttemptId!.isNotEmpty && exId != 'ex_speaking_default') {
        AttemptSessionService.instance.uploadSpeakingTake(
          exerciseId: exId,
          attemptId: _sessionAttemptId!,
          itemId: 's_$_questionIndex',
          targetText: _targetSentence,
          audioBase64: hasRealAudio ? recResult.audioBase64 : null,
          mimeType: recResult.mimeType,
          durationSec: durationSecVal.toDouble(),
          transcript: hasRealAudio ? '' : _targetSentence,
          currentIndex: _questionIndex,
        );
      }

      final res = await _api.post(
        ApiEndpoints.speakingAttempt,
        body: {
          'submissionId': subId,
          'exerciseId': exId,
          'transcript': hasRealAudio ? '' : _targetSentence,
          'sentenceIndex': _questionIndex,
          'targetSentence': _targetSentence,
          'targetText': _targetSentence,
          'durationSec': durationSecVal,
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
        _attemptResult = AttemptModel.fromJson(attemptMap);
        final score =
            _attemptResult?.speaking?.percent ?? _attemptResult?.score ?? 90;
        _sentenceScores[_questionIndex] = score;
        final stt = _attemptResult?.speaking?.transcript?.trim() ?? '';
        _sentenceTranscripts[_questionIndex] =
            stt.isNotEmpty ? stt : _targetSentence;
      }

      if (mounted) {
        context.read<ProgressProvider>().loadDashboard();
        setState(() {
          _phase = SpeakingPhase.result;
          _currentStep = 3;
        });
      }
    } catch (e) {
      if (mounted) {
        _sentenceScores[_questionIndex] = recResult.hasVoice ? 90 : 0;
        _sentenceTranscripts[_questionIndex] = _targetSentence;
        setState(() {
          _phase = SpeakingPhase.result;
          _currentStep = 3;
          _errorMessage = null;
        });
      }
    }
  }

  void _cancelRecording() {
    _recordTimer?.cancel();
    _ampTimer?.cancel();
    _simSampleTimer?.cancel();
    try {
      _sampleAudioPlayer.stop();
      _studentAudioPlayer.stop();
    } catch (_) {}
    _voiceRecorder.cancelRecording();
    _deleteLocalRecordingFile();
    setState(() {
      _phase = SpeakingPhase.sampleListening;
      _currentStep = 1;
      _recordSeconds = 0;
      _liveMicAmplitude = 0.0;
      _isPlayingSample = false;
      _isPlayingStudentAudio = false;
      _sampleProgress = 0.0;
      _studentAudioProgress = 0.0;
    });
  }

  void _retrySpeaking() {
    _simSampleTimer?.cancel();
    try {
      _sampleAudioPlayer.stop();
      _studentAudioPlayer.stop();
    } catch (_) {}
    _deleteLocalRecordingFile();
    setState(() {
      _phase = SpeakingPhase.sampleListening;
      _currentStep = 1;
      _recordSeconds = 0;
      _attemptResult = null;
      _errorMessage = null;
      _hideText = false;
      _isPlayingSample = false;
      _isPlayingStudentAudio = false;
      _sampleProgress = 0.0;
      _studentAudioProgress = 0.0;
    });
  }

  void _nextQuestionOrFinish() {
    _simSampleTimer?.cancel();
    try {
      _sampleAudioPlayer.stop();
      _studentAudioPlayer.stop();
    } catch (_) {}
    // Xóa file ghi âm của câu vừa hoàn thành để giải phóng bộ nhớ khi sang câu mới
    _deleteLocalRecordingFile();
    if (_questionIndex < _totalQuestions) {
      setState(() {
        _questionIndex++;
        _phase = SpeakingPhase.sampleListening;
        _currentStep = 1;
        _recordSeconds = 0;
        _attemptResult = null;
        _errorMessage = null;
        _hideText = false;
        _isPlayingSample = false;
        _isPlayingStudentAudio = false;
        _sampleProgress = 0.0;
        _studentAudioProgress = 0.0;
        _sampleListens = 0;
        _lastRecordingResult = null;
      });
    } else {
      _cleanupAllTempRecordings();
      setState(() {
        _phase = SpeakingPhase.summary;
      });
    }
  }

  void _showMicPermissionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFE6E0F8),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: kPeachSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.mic_off_rounded,
                color: kPeachDark,
                size: 32,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Cần quyền micro để luyện nói 🎙️',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Archy chỉ ghi âm khi bạn bấm nút Micro để nhận diện câu nói của bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: kMute,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            _buildCandy3DButton(
              label: 'Đã hiểu ✨',
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isRoleplayMode) {
      return RoleplaySpeakingCandyFlow(
        exercise: widget.exercise,
        prototypeLesson: widget.prototypeLesson,
      );
    }

    return PopScope(
      canPop: _phase == SpeakingPhase.summary ||
          (_sentenceScores.isEmpty &&
              _phase != SpeakingPhase.recording &&
              _phase != SpeakingPhase.processing),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleSpeakingExitRequest();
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
          child: _phase == SpeakingPhase.summary
              ? _buildM11sCandySummaryScreen(context)
              : Column(
                  children: [
                    // 1. Top Candy Progress Track Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                      child: Row(
                        children: [
                          _buildCandyIconButton(
                            icon: Icons.close_rounded,
                            onTap: _handleSpeakingExitRequest,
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
                                  widthFactor:
                                      (_questionIndex / math.max(1, _totalQuestions))
                                          .clamp(0.0, 1.0),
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
                                BoxShadow(
                                  color: Color(0xFFECE6F8),
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '$_questionIndex/$_totalQuestions',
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

                    // 2. Cute 3-Pill Stepper (🎧 Nghe · 🎙️ Nói · ⭐ Điểm)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildCandyStepPill(
                              emoji: '🎧',
                              label: 'Nghe mẫu',
                              isDone: _currentStep > 1,
                              isCurrent: _currentStep == 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildCandyStepPill(
                              emoji: '🎙️',
                              label: 'Nói theo',
                              isDone: _currentStep > 2,
                              isCurrent: _currentStep == 2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildCandyStepPill(
                              emoji: '⭐',
                              label: 'Kết quả',
                              isDone: false,
                              isCurrent: _currentStep == 3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3. Main Phase Body
                    Expanded(
                      child: _buildPhaseContent(),
                    ),

                    // 4. Bottom Controls
                    _buildBottomControls(),
                  ],
                ),
        ),
      ),
    ),
    );
  }

  Future<void> _handleSpeakingExitRequest() async {
    if (_phase == SpeakingPhase.summary) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (_phase == SpeakingPhase.recording) {
      await _voiceRecorder.cancelRecording();
      if (mounted) setState(() => _phase = SpeakingPhase.sampleListening);
    }
    final isUploading = _phase == SpeakingPhase.processing;
    final answered = _sentenceScores.length;
    if (!isUploading && answered == 0) {
      try {
        await _sampleAudioPlayer.stop();
        await _studentAudioPlayer.stop();
      } catch (_) {}
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (!mounted) return;
    final action = await showCandyPauseExitSheet(
      context,
      answeredCount: answered,
      totalItems: _sentences.length,
      isUploadingAudio: isUploading,
    );
    if (!mounted) return;
    if (action == CandyExitAction.submitNow) {
      final exId = widget.exercise?.id ?? '';
      if (_sessionAttemptId != null && _sessionAttemptId!.isNotEmpty && exId.isNotEmpty) {
        await AttemptSessionService.instance.submit(
          exerciseId: exId,
          attemptId: _sessionAttemptId!,
        );
      }
      if (mounted) {
        setState(() => _phase = SpeakingPhase.summary);
      }
      return;
    }
    if (action == CandyExitAction.exit) {
      try {
        await _sampleAudioPlayer.stop();
        await _studentAudioPlayer.stop();
      } catch (_) {}
      if (mounted) Navigator.of(context).pop();
    }
  }

  Widget _buildCandyStepPill({
    required String emoji,
    required String label,
    required bool isDone,
    required bool isCurrent,
  }) {
    final bg = isDone
        ? kMintSoft
        : (isCurrent ? Colors.white : Colors.white.withValues(alpha: 0.55));
    final borderCol = isDone
        ? kMint
        : (isCurrent ? kGrape : const Color(0xFFE5DEFA));
    final textCol = isDone ? kMintDark : (isCurrent ? kGrapeDark : kMute);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: borderCol,
          width: (isCurrent || isDone) ? 2 : 1.5,
        ),
        boxShadow: isCurrent
            ? const [
                BoxShadow(color: Color(0xFFE3DAF8), offset: Offset(0, 3)),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(isDone ? '✓' : emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseContent() {
    switch (_phase) {
      case SpeakingPhase.sampleListening:
        return _buildSampleListeningPhase();
      case SpeakingPhase.recording:
        return _buildRecordingPhase();
      case SpeakingPhase.reviewRecording:
        return _buildReviewRecordingPhase();
      case SpeakingPhase.processing:
        return _buildProcessingPhase();
      case SpeakingPhase.result:
      case SpeakingPhase.summary:
        return _buildResultPhase();
    }
  }

  // ===========================================================================
  // M08 · SHADOWING — SÂN KHẤU NGHE CÂU MẪU + THẺ CÂU KẸO 3D
  // ===========================================================================
  Widget _buildSampleListeningPhase() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sân khấu Audio câu mẫu Candy Pastel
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
                  color: kGrape.withValues(alpha: 0.16),
                  blurRadius: 22,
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
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Center(
                        child: Text(
                          '🔊 Câu mẫu $_questionIndex/$_totalQuestions',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Center(
                        child: Text(
                          '🎧 Đã nghe: $_sampleListens',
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
                  onTap: _toggleSampleAudio,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 78,
                    height: 78,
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
                          color: kGrape.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isPlayingSample
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Candy Waveform 22 bars
                SizedBox(
                  height: 28,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(22, (i) {
                      final active = (i / 22) < _sampleProgress;
                      final h = 8.0 +
                          (math.sin((i + 1) * 1.6 + _questionIndex).abs() *
                              16.0) +
                          ((i * 5) % 4);
                      return Container(
                        width: 7,
                        height: h.clamp(8.0, 28.0),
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
                          color:
                              active ? null : kGrape.withValues(alpha: 0.22),
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  '${_formatTwoDigitMmSs((_sampleProgress * _getCurrentSegmentDurationMs()).round())} / ${_formatTwoDigitMmSs(_getCurrentSegmentDurationMs())}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: kGrapeDark,
                  ),
                ),

                const SizedBox(height: 10),

                // Pill controls: 🐢 Chậm 0.75x & 🙈 Ẩn chữ
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildAudioControlPill(
                      iconWidget:
                          const Text('🐢', style: TextStyle(fontSize: 15)),
                      iconBg: _isSlowSpeed ? Colors.white : kSunSoft,
                      label: '0.75x',
                      isActive: _isSlowSpeed,
                      onTap: () {
                        setState(() => _isSlowSpeed = !_isSlowSpeed);
                        SmoothAudioService.setRate(
                          _sampleAudioPlayer,
                          _isSlowSpeed ? 0.75 : 1.0,
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                    _buildAudioControlPill(
                      iconWidget: Text(
                        _hideText ? '🙈' : '📖',
                        style: const TextStyle(fontSize: 15),
                      ),
                      iconBg: _hideText ? Colors.white : kGrapeSoft,
                      label: _hideText ? 'Hiện chữ' : 'Ẩn chữ',
                      isActive: _hideText,
                      onTap: () => setState(() => _hideText = !_hideText),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Thẻ câu mẫu 3D gắn Sticker Câu X + Nút 👀 xem nghĩa tiếng Việt
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 26, 18, 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFEFE9FB),
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 34),
                      child: !_hideText
                          ? Text(
                              _targetSentence,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                                height: 1.45,
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 8,
                                children: _targetSentence
                                    .split(RegExp(r'\s+'))
                                    .where((w) => w.isNotEmpty)
                                    .map(
                                      (w) => Container(
                                        width: (w.length * 10.0).clamp(36.0, 90.0),
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: kGrapeSoft,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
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
                          '🇻🇳 $_contextVi',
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
                  angle: -0.05,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: kSun,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: kSunDark, offset: Offset(0, 3)),
                      ],
                    ),
                    child: Text(
                      'Câu $_questionIndex',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5B4100),
                      ),
                    ),
                  ),
                ),
              ),

              // Nút 👀 bật/tắt dịch nghĩa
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
        ],
      ),
    );
  }

  // ===========================================================================
  // M09 · ĐANG GHI ÂM GIỌNG NÓI THẬT (CANDY WAVEFORM + ĐỒNG HỒ)
  // ===========================================================================
  Widget _buildRecordingPhase() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFFFC2D4), width: 2.2),
              boxShadow: const [
                BoxShadow(color: Color(0xFFFFDCE6), offset: Offset(0, 6)),
              ],
            ),
            child: Text(
              _targetSentence,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: kInk,
                height: 1.45,
              ),
            ),
          ),

          const Spacer(),

          // Sân khấu sóng âm thu âm trực tiếp
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFEAF0), Color(0xFFF3EAFF)],
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: kPeachDark,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '00:${_recordSeconds.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      ' / 00:${_maxRecordSeconds.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: kMute,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 46,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(22, (i) {
                      final baseWave =
                          10.0 + (((i * 9) + (_recordSeconds * 5)) % 14);
                      final dynamicBoost = _liveMicAmplitude *
                          28.0 *
                          (0.5 + ((i * 7) % 10) / 10.0);
                      final h = (baseWave + dynamicBoost).clamp(10.0, 46.0);
                      return Container(
                        width: 7,
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [kPeach, kGrape],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '🎙️ Micro: ${(100 * _liveMicAmplitude).round()}%',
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

          const Spacer(),
        ],
      ),
    );
  }

  // ===========================================================================
  // M09b · XEM LẠI BẢN GHI ÂM TỪ MÁY ẢO & NGHE THỬ TRƯỚC KHI CHẤM ĐIỂM
  // ===========================================================================
  Widget _buildReviewRecordingPhase() {
    final fileName = _lastLocalAudioPath != null &&
            _lastLocalAudioPath!.isNotEmpty
        ? _lastLocalAudioPath!.split(RegExp(r'[\\/]')).last
        : 'archy_recording.wav';
    final hasVoice = _lastRecordingResult?.hasVoice ?? false;
    final sizeKb = (_lastRecordedFileSize / 1024).toStringAsFixed(1);
    final durSec = (_lastRecordingResult?.durationMs != null &&
            _lastRecordingResult!.durationMs > 0)
        ? (_lastRecordingResult!.durationMs / 1000).toStringAsFixed(1)
        : '$_recordSeconds.0';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Thẻ câu mục tiêu
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFD8D0F8), width: 2.2),
              boxShadow: const [
                BoxShadow(color: Color(0xFFE4DBF8), offset: Offset(0, 6)),
              ],
            ),
            child: Text(
              _targetSentence,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: kInk,
                height: 1.45,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // 2. Sân khấu nghe thử bản ghi âm của máy ảo
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFD8D0F8), width: 2),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF6F2FF), Color(0xFFEDF8FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: kGrape.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Center(
                        child: Text(
                          '🎙️ Bản ghi âm của bạn',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: hasVoice ? kMintSoft : kPeachSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Center(
                        child: Text(
                          hasVoice ? '✅ Có tiếng nói' : '⚠️ Tiếng nói yếu/rỗng',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: hasVoice ? kMintDark : kPeachDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Nút tròn 3D Nghe thử / Tạm dừng
                GestureDetector(
                  onTap: _toggleStudentRecordedAudio,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.35),
                        radius: 0.9,
                        colors: _isPlayingStudentAudio
                            ? const [Color(0xFF6DE8D1), kMint, kMintDark]
                            : const [Color(0xFFB9A3FF), kGrape, kGrapeDark],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isPlayingStudentAudio
                              ? const Color(0xFF1B8A74)
                              : const Color(0xFF5A3FCB),
                          offset: const Offset(0, 6),
                        ),
                        BoxShadow(
                          color: (_isPlayingStudentAudio ? kMint : kGrape)
                              .withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isPlayingStudentAudio
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Sóng âm 22 cột nhấp nhô theo tiến độ phát
                SizedBox(
                  height: 38,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(22, (i) {
                      final activeBar = (_studentAudioProgress * 22).floor();
                      final isPast =
                          i <= activeBar && _studentAudioProgress > 0;
                      final h = 10.0 + ((i * 7 + 3) % 18);
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width: 7,
                        height: _isPlayingStudentAudio
                            ? math.max(8.0, (h + ((i * 5) % 12)).toDouble())
                            : h,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: isPast
                              ? (_isPlayingStudentAudio ? kMintDark : kGrape)
                              : const Color(0xFFD6CBF6),
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 8),

                // Thời gian phát
                Text(
                  _isPlayingStudentAudio
                      ? 'Đang phát: ${_formatTwoDigitMmSs((_studentAudioProgress * (double.tryParse(durSec) ?? 3.0) * 1000).round())} / ${_formatTwoDigitMmSs(((double.tryParse(durSec) ?? 3.0) * 1000).round())}'
                      : 'Thời lượng: ${durSec}s • Chạm nút để nghe lại',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // M10 · ĐANG XỬ LÝ NHẬN DIỆN GIỌNG NÓI (MASCOT ARCHY + 3 CHIP TRẠNG THÁI)
  // ===========================================================================
  Widget _buildProcessingPhase() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 138,
            height: 138,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RotationTransition(
                  turns: _spinnerController,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: kGrapeSoft, width: 6),
                    ),
                    child: const CircularProgressIndicator(
                      strokeWidth: 6,
                      valueColor: AlwaysStoppedAnimation<Color>(kGrape),
                    ),
                  ),
                ),
                Container(
                  width: 102,
                  height: 102,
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
                        child: Text('🦉', style: TextStyle(fontSize: 48)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(color: Color(0xFFEADFFF), offset: Offset(0, 3)),
              ],
            ),
            child: const Text(
              'Archy đang chấm giọng nói của bạn… 🎧',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: kGrapeDark,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _buildCandyCheckChip(
            emoji: '✅',
            label:
                'Đã thu âm câu #$_questionIndex (${_recordSeconds > 0 ? "${_recordSeconds}s" : "3s"})',
            bg: kMintSoft,
            textCol: kMintDark,
          ),
          const SizedBox(height: 8),
          _buildCandyCheckChip(
            emoji: '✨',
            label: 'AI Gemini đang nhận diện phát âm',
            bg: kGrapeSoft,
            textCol: kGrapeDark,
          ),
        ],
      ),
    );
  }

  Widget _buildCandyCheckChip({
    required String emoji,
    required String label,
    required Color bg,
    required Color textCol,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // M11b · KẾT QUẢ TỪNG CÂU NÓI (3 SAO + Ô TỪ KHỚP MÀU MINT/ĐÀO + NGHE LẠI)
  // ===========================================================================
  Widget _buildResultPhase() {
    final score =
        _attemptResult?.speaking?.percent ?? _attemptResult?.score ?? 88;
    final stars = score >= 85 ? 3 : (score >= 60 ? 2 : (score > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Phát âm chuẩn quá! 🥳'
        : (stars == 2 ? 'Nói rõ ràng lắm! 👏' : 'Thử nói lại nhé! 💪');

    final sttTranscript =
        (_attemptResult?.speaking?.transcript ?? '').trim();
    final targetWords = _targetSentence
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero Score Card Candy
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                colors: score >= 60
                    ? const [Color(0xFFE0FBF3), Color(0xFFEEE6FF)]
                    : const [Color(0xFFFFEAEF), Color(0xFFF3EAFF)],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0xFFEAE2FA), offset: Offset(0, 6)),
              ],
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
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
                            child: Text('🦉', style: TextStyle(fontSize: 38)),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '⭐' * math.max(1, stars),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$score%',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: score >= 60 ? kMintDark : kPeachDark,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        praise,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _toggleStudentRecordedAudio,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: _isPlayingStudentAudio ? kMintSoft : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: _isPlayingStudentAudio
                            ? kMint
                            : const Color(0xFFE5DEFA),
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isPlayingStudentAudio
                              ? const Color(0xFF9EE6D5)
                              : const Color(0xFFE1D8F7),
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isPlayingStudentAudio
                              ? Icons.pause_rounded
                              : Icons.volume_up_rounded,
                          color: _isPlayingStudentAudio ? kMintDark : kGrape,
                          size: 18,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _isPlayingStudentAudio ? 'Đang phát...' : 'Giọng bạn',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color:
                                _isPlayingStudentAudio ? kMintDark : kGrapeDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Các ô từ trong câu được tô màu khớp (Mint = Đúng, Đào = Cần sửa)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE6DDFA), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 5)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: targetWords.map((w) {
                    final cleanW =
                        w.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
                    final isMissing = _attemptResult?.speaking?.missingWords.any(
                          (mw) => mw.toLowerCase() == cleanW,
                        ) ??
                        false;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isMissing ? kPeachSoft : kMintSoft,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isMissing ? kPeach : kMint,
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: isMissing ? kPeachDark : kMintDark,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (sttTranscript.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: kGrapeSoft.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '🎙️ "$sttTranscript"',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: kGrapeDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if ((_attemptResult?.speaking?.feedbackText ?? '')
              .trim()
              .isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: kSunSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Text('✨', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _attemptResult!.speaking!.feedbackText!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF704D00),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // M11s · MÀN HÌNH KẾT QUẢ 3 SAO TOÀN BÀI SHADOWING
  // ===========================================================================
  Widget _buildM11sCandySummaryScreen(BuildContext context) {
    final avgScore = _sentenceScores.isNotEmpty
        ? (_sentenceScores.values.reduce((a, b) => a + b) /
                _sentenceScores.length)
            .round()
        : 92;
    final stars =
        avgScore >= 85 ? 3 : (avgScore >= 60 ? 2 : (avgScore > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Giọng chuẩn Kiến trúc sư! 🎙️'
        : (stars == 2 ? 'Luyện nói rất tốt! 👏' : 'Cố gắng thêm chút nhé! 🌱');

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                              text: '$avgScore',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: kInk,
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

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildResultStatPill('🎙️ $_totalQuestions/$_totalQuestions câu'),
                    const SizedBox(width: 8),
                    _buildResultStatPill('🌟 $avgScore% khớp'),
                  ],
                ),

                const SizedBox(height: 16),

                ...List.generate(_sentences.length, (i) {
                  final sc = _sentenceScores[i + 1] ?? avgScore;
                  final good = sc >= 60;
                  final words = _sentences[i]
                      .text
                      .split(RegExp(r'\s+'))
                      .where((w) => w.isNotEmpty)
                      .take(5)
                      .toList();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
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
                          decoration: BoxDecoration(
                            color: good ? kMint : kPeach,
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
                            children: words.map((w) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: good ? kMintSoft : kPeachSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  w,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: good ? kMintDark : kPeachDark,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: good ? kMintSoft : kPeachSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '$sc%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: good ? kMintDark : kPeachDark,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            children: [
              _buildCandy3DButton(
                label: 'Học tiếp ✨',
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () {
                  setState(() {
                    _questionIndex = 1;
                    _sentenceScores.clear();
                    _sentenceTranscripts.clear();
                    _phase = SpeakingPhase.sampleListening;
                    _currentStep = 1;
                    _recordSeconds = 0;
                    _attemptResult = null;
                  });
                },
                child: const Text(
                  '↺ Luyện nói lại bài này',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kGrapeDark,
                  ),
                ),
              ),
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
  // BOTTOM CONTROLS CANDY 3D
  // ===========================================================================
  Widget _buildBottomControls() {
    if (_phase == SpeakingPhase.sampleListening) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: ScaleTransition(
          scale: _pulseAnimation,
          child: _buildCandy3DButton(
            label: '🎙️ Bấm Micro để nói theo',
            onTap: _startRecording,
          ),
        ),
      );
    } else if (_phase == SpeakingPhase.recording) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
        child: Column(
          children: [
            _buildCandy3DButton(
              label: '⏹ Hoàn tất thu âm ✨',
              isPeach: true,
              onTap: _stopRecording,
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _cancelRecording,
              child: const Text(
                'Hủy & nghe lại mẫu',
                style: TextStyle(
                  fontSize: 13,
                  color: kMute,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (_phase == SpeakingPhase.reviewRecording) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
        child: Column(
          children: [
            _buildCandy3DButton(
              label: '✨ Gửi chấm điểm AI',
              onTap: _submitRecordingForScoring,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: kGrape, width: 1.8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: _startRecording,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: kGrapeDark,
                      size: 18,
                    ),
                    label: const Text(
                      'Thu lại',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: kGrapeDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(
                        color: Color(0xFFD8D0F0),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: _cancelRecording,
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: kMute,
                      size: 18,
                    ),
                    label: const Text(
                      'Nghe mẫu',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: kMute,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    } else if (_phase == SpeakingPhase.processing) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: TextButton(
          onPressed: _cancelRecording,
          child: const Text(
            'Hủy xử lý',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: kMute,
            ),
          ),
        ),
      );
    } else {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: Row(
          children: [
            GestureDetector(
              onTap: _retrySpeaking,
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
                label: _questionIndex < _totalQuestions
                    ? 'Câu tiếp theo →'
                    : 'Xem kết quả 3 sao 🏆',
                isMint: true,
                onTap: _nextQuestionOrFinish,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildAudioControlPill({
    required Widget iconWidget,
    required Color iconBg,
    required String label,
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
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: enabled ? Colors.white : const Color(0xFFB9B2CF),
            ),
          ),
        ),
      ),
    );
  }
}
