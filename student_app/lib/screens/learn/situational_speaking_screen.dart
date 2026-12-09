import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/services/voice_recorder_service.dart';
import '../../models/exercise_model.dart';
import '../../providers/progress_provider.dart';
import '../../services/smooth_audio_service.dart';

class SituationalSubmissionItem {
  final String id;
  final String status; // 'pending_grade' | 'graded'
  final String audioUrl;
  final int durationSec;
  final String autoTranscript;
  final int? overallScore;
  final bool passed;
  final Map<String, int> rubric;
  final String lecturerFeedback;
  final String graderName;
  final DateTime? gradedAt;
  final DateTime? createdAt;

  const SituationalSubmissionItem({
    required this.id,
    required this.status,
    required this.audioUrl,
    required this.durationSec,
    required this.autoTranscript,
    this.overallScore,
    required this.passed,
    required this.rubric,
    required this.lecturerFeedback,
    required this.graderName,
    this.gradedAt,
    this.createdAt,
  });

  bool get isGraded => status == 'graded';

  factory SituationalSubmissionItem.fromJson(Map<String, dynamic> json) {
    final rawRubric = json['rubric'] is Map<String, dynamic>
        ? json['rubric'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final parsedRubric = <String, int>{};
    rawRubric.forEach((k, v) {
      if (v is num) parsedRubric[k] = v.toInt();
    });
    return SituationalSubmissionItem(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending_grade',
      audioUrl: json['audioUrl']?.toString() ?? '',
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
      autoTranscript: json['autoTranscript']?.toString() ?? '',
      overallScore: (json['overallScore'] as num?)?.toInt(),
      passed: json['passed'] == true,
      rubric: parsedRubric,
      lecturerFeedback: json['lecturerFeedback']?.toString() ?? '',
      graderName: json['graderName']?.toString() ?? '',
      gradedAt: json['gradedAt'] != null
          ? DateTime.tryParse(json['gradedAt'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

/// Màn hình Nói theo tình huống — Sinh viên thu âm & nộp cho Giảng viên Khoa Ngoại ngữ chấm Rubric + góp ý
class SituationalSpeakingScreen extends StatefulWidget {
  final ExerciseModel exercise;

  const SituationalSpeakingScreen({super.key, required this.exercise});

  @override
  State<SituationalSpeakingScreen> createState() =>
      _SituationalSpeakingScreenState();
}

class _SituationalSpeakingScreenState extends State<SituationalSpeakingScreen> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6B4CE0);
  static const Color kGrapeSoft = Color(0xFFEEE8FF);
  static const Color kMint = Color(0xFF2CC8A8);
  static const Color kMintDark = Color(0xFF17947B);
  static const Color kAmber = Color(0xFFF59E0B);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  final ApiClient _api = ApiClient();
  final VoiceRecorderService _recorder = VoiceRecorderService();
  final AudioPlayer _player = AudioPlayer();

  List<SituationalSubmissionItem> _submissions = [];
  bool _loadingHistory = true;
  bool _showVi = false;
  bool _showHints = true;

  bool _isRecording = false;
  bool _isSubmitting = false;
  int _recordSec = 0;
  Timer? _recordTimer;

  // Bản thu tạm chưa nộp để sinh viên nghe lại trước khi gửi giảng viên
  String? _draftLocalPath;
  String? _draftAudioBase64;
  String _draftMimeType = 'audio/wav';
  bool _draftHasVoice = true;
  int _draftDurationSec = 0;

  String? _playingKey;
  String? _errorMsg;

  int get _maxSeconds {
    final s = widget.exercise.speaking?.maxSeconds ?? 60;
    return s.clamp(20, 120);
  }

  @override
  void initState() {
    super.initState();
    SmoothAudioService.configurePlayer(_player);
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingKey = null);
    });
    _fetchMySubmissions();
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.cancelRecording();
    _player.dispose();
    super.dispose();
  }

  Future<void> _fetchMySubmissions() async {
    try {
      setState(() => _loadingHistory = true);
      final res = await _api.get(
        ApiEndpoints.situationalMy(exerciseId: widget.exercise.id),
      );
      if (!mounted) return;
      final raw = res is Map<String, dynamic> && res['data'] is List
          ? res['data'] as List
          : const [];
      setState(() {
        _submissions = raw
            .whereType<Map<String, dynamic>>()
            .map(SituationalSubmissionItem.fromJson)
            .toList();
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _toggleRecord() async {
    if (_isSubmitting) return;
    await _player.stop();
    if (mounted) setState(() => _playingKey = null);

    if (_isRecording) {
      await _stopRecord();
    } else {
      await _startRecord();
    }
  }

  Future<void> _startRecord() async {
    setState(() {
      _errorMsg = null;
      _draftLocalPath = null;
      _draftAudioBase64 = null;
      _draftDurationSec = 0;
    });
    final path = await _recorder.startRecording();
    if (path == null) {
      if (!mounted) return;
      setState(() => _errorMsg = 'Chưa cấp quyền Micro để thu âm.');
      return;
    }
    _recordSec = 0;
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordSec++);
      if (_recordSec >= _maxSeconds) {
        _stopRecord();
      }
    });
    setState(() => _isRecording = true);
  }

  Future<void> _stopRecord() async {
    _recordTimer?.cancel();
    final res = await _recorder.stopRecording();
    final dur = _recordSec > 0 ? _recordSec : (res.durationMs / 1000).round();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _draftLocalPath = res.filePath;
      _draftAudioBase64 = res.audioBase64;
      _draftMimeType = res.mimeType;
      _draftHasVoice = res.hasVoice;
      _draftDurationSec = dur;
    });
  }

  Future<void> _playDraftAudio() async {
    if (_draftLocalPath == null || _draftLocalPath!.isEmpty) return;
    if (_playingKey == 'draft') {
      await _player.stop();
      setState(() => _playingKey = null);
      return;
    }
    try {
      await _player.stop();
      setState(() => _playingKey = 'draft');
      await _player.play(DeviceFileSource(_draftLocalPath!));
    } catch (_) {
      if (mounted) setState(() => _playingKey = null);
    }
  }

  Future<void> _playSubmittedAudio(SituationalSubmissionItem item) async {
    if (item.audioUrl.trim().isEmpty) return;
    if (_playingKey == item.id) {
      await _player.stop();
      setState(() => _playingKey = null);
      return;
    }
    final raw = item.audioUrl.trim();
    final fullUrl = (raw.startsWith('http://') || raw.startsWith('https://'))
        ? raw
        : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${raw.startsWith('/') ? '' : '/'}$raw';
    try {
      setState(() => _playingKey = item.id);
      await SmoothAudioService.playFrom(_player, fullUrl, rate: 1.0);
    } catch (_) {
      if (mounted) setState(() => _playingKey = null);
    }
  }

  Future<void> _submitToLecturer() async {
    if (_isSubmitting) return;
    if (_draftDurationSec < 3) {
      setState(() {
        _errorMsg =
            'Bài thu âm cần tối thiểu 3 giây để giảng viên nghe và đánh giá nhé!';
      });
      return;
    }
    if (!_draftHasVoice) {
      setState(() {
        _errorMsg =
            'Micro chưa thu được giọng nói. Hãy kiểm tra Micro và thu lại nhé!';
      });
      return;
    }
    if (_draftAudioBase64 == null || _draftAudioBase64!.isEmpty) {
      setState(() => _errorMsg = 'Chưa có file ghi âm để nộp.');
      return;
    }

    try {
      setState(() {
        _isSubmitting = true;
        _errorMsg = null;
      });
      await _api.post(
        ApiEndpoints.situationalSubmit,
        body: {
          'exerciseId': widget.exercise.id,
          'audioBase64': _draftAudioBase64,
          'mimeType': _draftMimeType,
          'durationSec': _draftDurationSec,
          'hasVoice': _draftHasVoice,
        },
      );
      if (!mounted) return;
      setState(() {
        _draftLocalPath = null;
        _draftAudioBase64 = null;
        _draftDurationSec = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: kMintDark,
          content: Text(
            '✅ Đã nộp bài thành công! Giảng viên Khoa Ngoại ngữ sẽ chấm và gửi góp ý sớm nhé.',
          ),
        ),
      );
      await _fetchMySubmissions();
      if (mounted) {
        context.read<ProgressProvider>().loadDashboard();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString().replaceFirst('ApiException: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final speaking = widget.exercise.speaking;
    final scenarioEn = ((speaking?.scenario ?? '').isNotEmpty)
        ? speaking!.scenario!
        : (((speaking?.promptQuestion ?? '').isNotEmpty)
            ? speaking!.promptQuestion!
            : (widget.exercise.instructions ?? ''));
    final scenarioVi = speaking?.contextVietnamese ?? '';
    final keywords = speaking?.keywords ?? const <String>[];
    final sentenceFrames = speaking?.sentenceFrames ?? const <String>[];
    final latest = _submissions.isNotEmpty ? _submissions.first : null;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFECE6F8),
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        color: kInk,
                        size: 26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.exercise.titleVi?.isNotEmpty == true
                          ? widget.exercise.titleVi!
                          : widget.exercise.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _fetchMySubmissions,
                    child: Container(
                      width: 38,
                      height: 38,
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
                      child: const Icon(
                        Icons.refresh_rounded,
                        color: kGrapeDark,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Trạng thái bài nộp mới nhất (Chờ chấm / Đã chấm + Rubric + Góp ý Giảng viên)
                    if (_loadingHistory)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(minHeight: 3),
                      )
                    else if (latest != null)
                      _buildLatestStatusCard(latest),

                    // 2. Thẻ Đề bài tình huống
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFF8EB), Colors.white],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFFDE68A),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFFEF3C7),
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '🎬 Đề bài tình huống',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '⏱ Tối đa ${_maxSeconds}s',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            scenarioEn.isNotEmpty
                                ? scenarioEn
                                : 'Describe your architecture idea clearly in 3–5 English sentences.',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: kInk,
                              height: 1.45,
                            ),
                          ),
                          if (scenarioVi.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            if (_showVi)
                              Text(
                                scenarioVi,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: kMute,
                                  height: 1.4,
                                ),
                              ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () => setState(() => _showVi = !_showVi),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kGrapeSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  _showVi ? '🙈 Ẩn dịch' : '👀 Xem dịch',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: kGrapeDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (sentenceFrames.isNotEmpty || keywords.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  '🧩 Gợi ý cấu trúc & từ vựng',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: kGrapeDark,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _showHints = !_showHints),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: kGrapeSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      _showHints
                                          ? '🙈 Ẩn gợi ý'
                                          : '💡 Hiện gợi ý',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: kGrapeDark,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_showHints) ...[
                              if (sentenceFrames.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ...sentenceFrames.map(
                                  (frame) => Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6F2FF),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: kGrape.withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Text(
                                      '• $frame',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: kInk,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (keywords.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: keywords
                                      .map(
                                        (kw) => Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: kGrapeSoft,
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            '🔑 $kw',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: kGrapeDark,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (_errorMsg != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4ED),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFFFB088),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '⚠️ $_errorMsg',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF9A3412),
                          ),
                        ),
                      ),

                    // 3. Khu vực Thu âm & Nghe lại trước khi nộp cho Giảng viên
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFE7DEFF),
                          width: 1.8,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFF0EAFC),
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _isRecording
                                ? '🎙️ Đang thu âm... ${_recordSec}s / ${_maxSeconds}s'
                                : (_draftAudioBase64 != null
                                    ? '🎧 Bản thu sẵn sàng (${_draftDurationSec}s) — Nghe lại rồi nộp nhé!'
                                    : (latest != null
                                        ? '🎙️ Thu bản mới để cải thiện điểm'
                                        : '🎙️ Bấm micro để bắt đầu trình bày')),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: kInk,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Big 3D Record button
                          GestureDetector(
                            onTap: _toggleRecord,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: _isRecording
                                      ? const [
                                          Color(0xFFFF6B8A),
                                          Color(0xFFE11D48)
                                        ]
                                      : const [kGrape, kGrapeDark],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_isRecording
                                            ? const Color(0xFFE11D48)
                                            : kGrapeDark)
                                        .withValues(alpha: 0.35),
                                    offset: const Offset(0, 6),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isRecording
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                          ),

                          if (_draftAudioBase64 != null && !_isRecording) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _playDraftAudio,
                                    icon: Icon(
                                      _playingKey == 'draft'
                                          ? Icons.stop_rounded
                                          : Icons.play_arrow_rounded,
                                    ),
                                    label: Text(
                                      _playingKey == 'draft'
                                          ? 'Dừng nghe'
                                          : 'Nghe lại',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: kGrapeDark,
                                      side: const BorderSide(
                                          color: kGrape, width: 1.6),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _submitToLecturer,
                                    icon: const Icon(Icons.send_rounded,
                                        size: 18),
                                    label: Text(
                                      _isSubmitting
                                          ? 'Đang nộp bài...'
                                          : 'Nộp cho Giảng viên',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: kMint,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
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
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestStatusCard(SituationalSubmissionItem item) {
    if (!item.isGraded) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFCD34D), width: 1.8),
        ),
        child: Row(
          children: [
            const Text('⏳', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đã nộp · Đang chờ Giảng viên chấm',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bản thu ${item.durationSec}s đã gửi lên Khoa Ngoại ngữ.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _playSubmittedAudio(item),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  _playingKey == item.id ? '⏹ Dừng' : '🔊 Nghe',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final score = item.overallScore ?? 0;
    final good = item.passed;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: good ? kMint.withValues(alpha: 0.55) : const Color(0xFFFDBA74),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: good ? const Color(0xFFDCF7EF) : const Color(0xFFFFEDD5),
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(good ? '🏆' : '📝', style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giảng viên đã đánh giá · $score%',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: good ? kMintDark : const Color(0xFFC2410C),
                      ),
                    ),
                    if (item.graderName.isNotEmpty)
                      Text(
                        'Người chấm: ${item.graderName}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: kMute,
                        ),
                      ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _playSubmittedAudio(item),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: kGrapeSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    _playingKey == item.id ? '⏹ Dừng' : '🔊 Bài nộp',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: kGrapeDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (item.rubric.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildRubricRow('🎯 Nội dung', item.rubric['content'] ?? score, kGrape),
            const SizedBox(height: 5),
            _buildRubricRow('📚 Từ vựng', item.rubric['vocab'] ?? score, kMint),
            const SizedBox(height: 5),
            _buildRubricRow('✏️ Ngữ pháp', item.rubric['grammar'] ?? score, kAmber),
            const SizedBox(height: 5),
            _buildRubricRow('🗣️ Phát âm', item.rubric['pronunciation'] ?? score,
                const Color(0xFFEC4899)),
          ],
          if (item.lecturerFeedback.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F2FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '💬 Góp ý từ Giảng viên:',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: kGrapeDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.lecturerFeedback,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                      height: 1.4,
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

  Widget _buildRubricRow(String label, int val, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: kInk,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (val / 100).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: const Color(0xFFF1EEF8),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 34,
          child: Text(
            '$val%',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
