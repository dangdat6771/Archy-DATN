import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/exercise_model.dart';
import '../../models/pathway_models.dart';
import '../../widgets/candy_exercise_helpers.dart';
import '../../providers/pathway_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/topic_provider.dart';
import '../learn/listening_exercise_screen.dart';
import '../learn/roleplay_speaking_candy_flow.dart';
import '../learn/speaking_exercise_screen.dart';
import 'pathway_remediation_screen.dart';

/// Màn hình điều phối chuỗi bài tập tự động trong 1 giai đoạn (Nghe hoặc Nói):
/// Hiện màn hình giới thiệu bước hiện tại 5 giây -> tự động vào bài tập ->
/// làm xong tự động giới thiệu bước kế tiếp 5 giây -> vào bài kế tiếp -> Tổng kết.
class PathwayStageFlowScreen extends StatefulWidget {
  final String topicId;
  final PathwayStageDetail stage;
  final String skill; // 'full' | 'listening' | 'speaking'
  final String lessonTitle;
  final bool otherSkillAlreadyPassed;

  const PathwayStageFlowScreen({
    super.key,
    required this.topicId,
    required this.stage,
    required this.skill,
    required this.lessonTitle,
    this.otherSkillAlreadyPassed = false,
  });

  @override
  State<PathwayStageFlowScreen> createState() => _PathwayStageFlowScreenState();
}

class _StageStepSpec {
  final String type;
  final String title;
  final String emoji;
  final String shortIntro;
  final String microTip;
  final String durationLabel;
  final String? assignedId;
  final bool isSpeakingStep;

  const _StageStepSpec({
    required this.type,
    required this.title,
    required this.emoji,
    required this.shortIntro,
    required this.microTip,
    required this.durationLabel,
    this.assignedId,
    this.isSpeakingStep = false,
  });
}

class _PathwayStageFlowScreenState extends State<PathwayStageFlowScreen>
    with SingleTickerProviderStateMixin {
  static const int kIntroSeconds = 5;

  // Candy Pastel 3D Palette
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunDark = Color(0xFFE9A91B);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  late final List<_StageStepSpec> _steps;
  final Map<int, int> _stepScores = {};
  int _activeStepIdx = 0;
  bool _loadingExercises = true;
  bool _isLaunching = false;
  bool _showSummary = false;
  bool _pausedAfterExit = false;
  bool _ctaPressed = false;
  Map<String, dynamic>? _syncResponse;

  Timer? _countdownTimer;
  int _secondsLeft = kIntroSeconds;
  AnimationController? _floatCtrl;

  bool get _isFullStage => widget.skill == 'full';
  bool get _isListening => widget.skill == 'listening';
  bool get _activeStepIsListening =>
      _activeStepIdx < _steps.length ? !_steps[_activeStepIdx].isSpeakingStep : _isListening;

  AnimationController _ensureFloatCtrl() {
    return _floatCtrl ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
  }

  @override
  void initState() {
    super.initState();
    _ensureFloatCtrl();
    _steps = _buildStepSpecs();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareTopicExercises());
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _floatCtrl?.dispose();
    super.dispose();
  }

  List<_StageStepSpec> _buildStepSpecs() {
    String? findListeningId(String type) {
      for (final a in widget.stage.listeningExercises) {
        if (a.type == type) return a.id;
      }
      return null;
    }

    String? findSpeakingId(String type) {
      for (final a in widget.stage.speakingExercises) {
        if (a.type == type) return a.id;
      }
      return null;
    }

    List<_StageStepSpec> buildListeningSteps() {
      switch (widget.stage.stageKey) {
        case 'familiarize':
          return [
            _StageStepSpec(
              type: 'listening_general',
              title: 'Nghe hiểu tổng quát',
              emoji: '🎧',
              shortIntro: 'Nghe toàn đoạn audio để nắm ý chính câu chuyện.',
              microTip: 'Đừng dừng lại ở từ mới — tập trung bắt từ khóa chính!',
              durationLabel: '2\'',
              assignedId: findListeningId('listening_general'),
              isSpeakingStep: false,
            ),
            _StageStepSpec(
              type: 'listening_image_choice',
              title: 'Nghe và chọn hình',
              emoji: '🖼️',
              shortIntro: 'Nghe câu mô tả ngắn rồi chọn bức tranh khớp nhất.',
              microTip: 'Liên kết ngay từ chỉ địa điểm & đặc điểm với hình ảnh.',
              durationLabel: '2\'',
              assignedId: findListeningId('listening_image_choice'),
              isSpeakingStep: false,
            ),
          ];
        case 'understand':
          return [
            _StageStepSpec(
              type: 'listening_mcq',
              title: 'Nghe trả lời trắc nghiệm',
              emoji: '✨',
              shortIntro: 'Nghe chi tiết và chọn đáp án đúng A, B, C hoặc D.',
              microTip: 'Đọc nhanh câu hỏi trước để “săn” đúng thông tin cần tìm.',
              durationLabel: '3\'',
              assignedId: findListeningId('listening_mcq'),
              isSpeakingStep: false,
            ),
            _StageStepSpec(
              type: 'listening_fill_blank',
              title: 'Nghe và điền từ',
              emoji: '🧲',
              shortIntro: 'Bắt chính xác các từ khóa còn thiếu trong câu.',
              microTip: 'Chú ý số đếm, tên riêng và âm đuôi (-s, -ed).',
              durationLabel: '3\'',
              assignedId: findListeningId('listening_fill_blank'),
              isSpeakingStep: false,
            ),
          ];
        default:
          return [
            _StageStepSpec(
              type: 'listening_word_order',
              title: 'Nghe và sắp xếp thứ tự từ',
              emoji: '🧩',
              shortIntro: 'Nghe cả câu rồi ghép lại đúng trật tự ngữ pháp.',
              microTip: 'Bắt cụm Chủ ngữ + Động từ chính trước khi ghép phần sau.',
              durationLabel: '3\'',
              assignedId: findListeningId('listening_word_order'),
              isSpeakingStep: false,
            ),
          ];
      }
    }

    List<_StageStepSpec> buildSpeakingSteps() {
      switch (widget.stage.stageKey) {
        case 'familiarize':
          return [
            _StageStepSpec(
              type: 'speaking_shadowing',
              title: 'Shadowing cơ bản (0.75x)',
              emoji: '🎙️',
              shortIntro: 'Nghe câu mẫu tốc độ chậm rồi nhắc lại theo nhịp.',
              microTip: 'Nói rõ từng từ khóa chính — khớp từ là đạt!',
              durationLabel: '3\'',
              assignedId: findSpeakingId('speaking_shadowing'),
              isSpeakingStep: true,
            ),
          ];
        case 'understand':
          return [
            _StageStepSpec(
              type: 'speaking_shadowing',
              title: 'Shadowing chuẩn (1.0x)',
              emoji: '🗣️',
              shortIntro: 'Nghe tốc độ chuẩn và đọc lại trọn vẹn cả câu.',
              microTip: 'Giữ nhịp đều và đừng bỏ rơi các từ nối nhỏ.',
              durationLabel: '3\'',
              assignedId: findSpeakingId('speaking_shadowing'),
              isSpeakingStep: true,
            ),
          ];
        default:
          return [
            _StageStepSpec(
              type: 'speaking_roleplay',
              title: 'Đối thoại nhập vai (A & B)',
              emoji: '💬',
              shortIntro: 'Phản xạ nói theo lượt hội thoại thực tế với AI.',
              microTip: 'Trả lời tự nhiên như đang hướng dẫn du khách thật.',
              durationLabel: '4\'',
              assignedId: findSpeakingId('speaking_roleplay'),
              isSpeakingStep: true,
            ),
          ];
      }
    }

    if (_isFullStage) {
      return [...buildListeningSteps(), ...buildSpeakingSteps()];
    }
    return _isListening ? buildListeningSteps() : buildSpeakingSteps();
  }

  Future<void> _prepareTopicExercises() async {
    final topicProvider = context.read<TopicProvider>();
    if (topicProvider.selectedTopic?.id != widget.topicId) {
      await topicProvider.loadTopicDetail(widget.topicId);
    }
    if (!mounted) return;
    setState(() => _loadingExercises = false);
    _startAutoCountdown();
  }

  void _startAutoCountdown() {
    _countdownTimer?.cancel();
    if (_showSummary || _isLaunching) return;

    setState(() {
      _pausedAfterExit = false;
      _secondsLeft = kIntroSeconds;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
        _launchStep(_activeStepIdx);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String _stageTitleVi() {
    switch (widget.stage.stageKey) {
      case 'familiarize':
        return 'Làm quen';
      case 'understand':
        return 'Hiểu';
      default:
        return 'Vận dụng';
    }
  }

  String _tierLabelFromPercent(int pct) {
    if (pct >= 85) return 'Rõ';
    if (pct >= 65) return 'Gần đúng';
    return 'Cần luyện';
  }

  String _tierKeyFromPercent(int pct) {
    if (pct >= 85) return 'clear';
    if (pct >= 65) return 'almost';
    return 'practice';
  }

  Future<void> _launchStep(int index) async {
    _countdownTimer?.cancel();
    if (_isLaunching || !mounted) return;
    setState(() => _isLaunching = true);

    try {
      final step = _steps[index];
      final topicProvider = context.read<TopicProvider>();
      final progressProvider = context.read<ProgressProvider>();

      final exercises =
          topicProvider.selectedTopic?.exercises ?? const <ExerciseModel>[];
      final exercise = (step.assignedId != null
              ? exercises.where((e) => e.id == step.assignedId).firstOrNull
              : null) ??
          exercises.where((e) => e.type == step.type).firstOrNull;

      if (!mounted) return;
      if (exercise == null) {
        setState(() => _pausedAfterExit = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chưa có bài tập "${step.title}" trong chủ đề này.')),
        );
        return;
      }

      final beforeAttempts = progressProvider.summary?.recent
              .where((r) => r.exerciseId == exercise.id)
              .toList() ??
          const [];
      final beforeCount = beforeAttempts.length;
      final beforeLatestId =
          beforeAttempts.isNotEmpty ? beforeAttempts.first.attemptId : null;

      dynamic returnedResult;
      if (exercise.type == 'speaking_roleplay') {
        returnedResult = await Navigator.of(context).push<dynamic>(
          MaterialPageRoute(
            builder: (_) => RoleplaySpeakingCandyFlow(exercise: exercise),
          ),
        );
      } else if (exercise.isSpeaking) {
        returnedResult = await Navigator.of(context).push<dynamic>(
          MaterialPageRoute(
            builder: (_) => SpeakingExerciseScreen(exercise: exercise),
          ),
        );
      } else {
        returnedResult = await Navigator.of(context).push<dynamic>(
          MaterialPageRoute(
            builder: (_) => ListeningExerciseScreen(
              exercise: exercise,
              autoReturnOnComplete: true,
            ),
          ),
        );
      }

      if (!mounted) return;
      int? completedPercent;
      if (returnedResult is int) {
        completedPercent = returnedResult;
        progressProvider.loadDashboard();
      } else {
        await progressProvider.loadDashboard();
        final afterAttempts = progressProvider.summary?.recent
                .where((r) => r.exerciseId == exercise.id)
                .toList() ??
            const [];
        final hasNewSubmission = afterAttempts.length > beforeCount ||
            (afterAttempts.isNotEmpty &&
                afterAttempts.first.attemptId != beforeLatestId);
        if (hasNewSubmission) {
          completedPercent = afterAttempts.first.percent;
        }
      }

      if (completedPercent != null) {
        setState(() {
          _stepScores[index] = completedPercent!;
        });

        if (index < _steps.length - 1) {
          setState(() {
            _activeStepIdx = index + 1;
            _isLaunching = false;
          });
          // Tự động hiện màn hình giới thiệu bước tiếp theo 5s rồi tự vào bài!
          _startAutoCountdown();
          return;
        } else {
          await _finalizeStageSkill();
          return;
        }
      } else {
        // Người dùng bấm thoát giữa chừng trước khi nộp -> tạm dừng, không ép mở lại
        setState(() => _pausedAfterExit = true);
      }
    } finally {
      if (mounted && _isLaunching) {
        setState(() => _isLaunching = false);
      }
    }
  }

  Future<void> _finalizeStageSkill() async {
    final pathway = context.read<PathwayProvider>();
    Map<String, dynamic>? syncRes;

    try {
      if (_isFullStage) {
        final listeningVals = <int>[];
        final speakingVals = <int>[];
        for (int i = 0; i < _steps.length; i++) {
          final score = _stepScores[i] ?? 0;
          if (_steps[i].isSpeakingStep) {
            speakingVals.add(score);
          } else {
            listeningVals.add(score);
          }
        }
        final listeningAvg = listeningVals.isEmpty
            ? 0
            : (listeningVals.reduce((a, b) => a + b) / listeningVals.length).round();
        final speakingAvg = speakingVals.isEmpty
            ? 0
            : (speakingVals.reduce((a, b) => a + b) / speakingVals.length).round();

        final listenRes = await pathway.syncStageExercise(
          widget.stage.id,
          skill: 'listening',
          percent: listeningAvg,
        );
        final speakRes = await pathway.syncStageExercise(
          widget.stage.id,
          skill: 'speaking',
          percent: speakingAvg,
          tier: _tierKeyFromPercent(speakingAvg),
        );

        final listenPassed = listenRes['passed'] == true || listeningAvg >= 80;
        final speakPassed = speakRes['passed'] == true || speakingAvg >= 65;
        syncRes = {
          'listeningAvg': listeningAvg,
          'speakingAvg': speakingAvg,
          'listeningPassed': listenPassed,
          'speakingPassed': speakPassed,
          'passed': listenPassed && speakPassed,
          'tierLabel': speakRes['tierLabel'] ?? _tierLabelFromPercent(speakingAvg),
          'failMeta': speakRes['failMeta'] ?? listenRes['failMeta'],
          'lessonSync': speakRes['lessonSync'] ?? listenRes['lessonSync'],
        };
      } else {
        final values = _stepScores.values.toList();
        final avgPercent = values.isEmpty
            ? 0
            : (values.reduce((a, b) => a + b) / values.length).round();
        syncRes = await pathway.syncStageExercise(
          widget.stage.id,
          skill: widget.skill,
          percent: avgPercent,
          tier: _isListening ? null : _tierKeyFromPercent(avgPercent),
        );
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _syncResponse = syncRes;
        _showSummary = true;
        _isLaunching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          child: Column(
            children: [
              _buildTopRail(),
              Expanded(
                child: _loadingExercises
                    ? const Center(child: CircularProgressIndicator(color: kGrape))
                    : _showSummary
                        ? _buildSummaryView()
                        : _buildAutoIntroStage(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopRail() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              if (_stepScores.isEmpty) {
                _countdownTimer?.cancel();
                Navigator.pop(context, false);
                return;
              }
              final action = await showCandyPauseExitSheet(
                context,
                answeredCount: _stepScores.length,
                totalItems: _steps.length,
              );
              if (!mounted) return;
              if (action == CandyExitAction.exit ||
                  action == CandyExitAction.submitNow) {
                _countdownTimer?.cancel();
                Navigator.pop(context, _stepScores.isNotEmpty);
              }
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
              ),
              child: const Icon(Icons.close_rounded, color: kInk, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                for (int i = 0; i < _steps.length; i++) ...[
                  _railNode(
                    emoji: _steps[i].emoji,
                    done: _stepScores.containsKey(i),
                    active: !_showSummary && _activeStepIdx == i,
                  ),
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _stepScores.containsKey(i)
                            ? kMint
                            : const Color(0xFFE6DEFA),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
                _railNode(
                  emoji: '🏆',
                  done: _showSummary,
                  active: _showSummary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _railNode({
    required String emoji,
    required bool done,
    required bool active,
  }) {
    final bg = done
        ? kMint
        : active
            ? (_activeStepIsListening ? kGrape : kPeach)
            : Colors.white;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: done || active ? Colors.white : const Color(0xFFE4DCF8),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (done
                    ? kMintDark
                    : active
                        ? (_activeStepIsListening ? kGrapeDark : kPeachDark)
                        : const Color(0xFFEBE4FA))
                .withValues(alpha: 0.35),
            offset: const Offset(0, 2.5),
          ),
        ],
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 17)
            : Text(emoji, style: const TextStyle(fontSize: 15)),
      ),
    );
  }

  /// Màn hình giới thiệu bước hiện tại 5 giây rồi tự động mở bài tập!
  Widget _buildAutoIntroStage() {
    final step = _steps[_activeStepIdx];
    final stepIsListening = !step.isSpeakingStep;
    final accent = stepIsListening ? kGrape : kPeach;
    final accentDark = stepIsListening ? kGrapeDark : kPeachDark;
    final accentSoft = stepIsListening ? kGrapeSoft : kPeachSoft;
    final progressVal = _pausedAfterExit
        ? 1.0
        : (_secondsLeft / kIntroSeconds).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
      child: Column(
        children: [
          if (_activeStepIdx > 0 && _stepScores.containsKey(_activeStepIdx - 1))
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: kMint, width: 1.8),
              ),
              child: Text(
                '✅ Xong Bước $_activeStepIdx · Chuyển sang Bước ${_activeStepIdx + 1}!',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: kMintDark,
                ),
              ),
            ),

          const Spacer(),

          // Mascot + Icon Bước nổi 3D
          AnimatedBuilder(
            animation: _ensureFloatCtrl(),
            builder: (_, child) => Transform.translate(
              offset: Offset(0, -6 * _ensureFloatCtrl().value),
              child: child,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentSoft,
                    border: Border.all(color: Colors.white, width: 5),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(step.emoji, style: const TextStyle(fontSize: 54)),
                  ),
                ),
                Positioned(
                  right: -6,
                  bottom: -4,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFD9CEFA), offset: Offset(0, 3)),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/mascot.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('🦉', style: TextStyle(fontSize: 22)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.8),
            ),
            child: Text(
              '${_stageTitleVi().toUpperCase()} · BƯỚC ${_activeStepIdx + 1}/${_steps.length}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: accentDark,
                letterSpacing: 0.4,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            step.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: kInk,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            step.shortIntro,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: kMute,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 18),

          // Mẹo tiếng Anh 1 dòng siêu gọn
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: kSunSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kSun.withValues(alpha: 0.65), width: 1.8),
            ),
            child: Row(
              children: [
                const Text('💡', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    step.microTip,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: kInk,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Vòng tròn đếm ngược tự động 5 giây
          if (!_pausedAfterExit) ...[
            SizedBox(
              width: 68,
              height: 68,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 68,
                    height: 68,
                    child: CircularProgressIndicator(
                      value: progressVal,
                      strokeWidth: 6.5,
                      backgroundColor: const Color(0xFFEAE3FA),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                  Text(
                    '${_secondsLeft}s',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: accentDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tự động bắt đầu sau $_secondsLeft giây...',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: kMute,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Nút bắt đầu ngay (bỏ qua đếm ngược hoặc tiếp tục sau khi tạm dừng)
          GestureDetector(
            onTapDown: (_) => setState(() => _ctaPressed = true),
            onTapUp: (_) {
              setState(() => _ctaPressed = false);
              _launchStep(_activeStepIdx);
            },
            onTapCancel: () => setState(() => _ctaPressed = false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 110),
              transform: Matrix4.translationValues(0, _ctaPressed ? 4 : 0, 0),
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: !step.isSpeakingStep
                      ? const [Color(0xFFA084FF), kGrape]
                      : const [Color(0xFFFFA3B5), kPeach],
                ),
                boxShadow: _ctaPressed
                    ? []
                    : [
                        BoxShadow(
                          color: accentDark,
                          offset: const Offset(0, 5),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  _pausedAfterExit
                      ? 'Tiếp tục: ${step.title} 🚀'
                      : 'Bắt đầu ngay 🚀',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _nextStageLabelVi() {
    if (widget.stage.stageKey == 'familiarize') return 'Giai đoạn 2: Hiểu';
    if (widget.stage.stageKey == 'understand') return 'Giai đoạn 3: Vận dụng';
    return 'Bài học tiếp theo';
  }

  Widget _buildSummaryView() {
    final listeningVals = <int>[];
    final speakingVals = <int>[];
    for (int i = 0; i < _steps.length; i++) {
      final sc = _stepScores[i] ?? 0;
      if (_steps[i].isSpeakingStep) {
        speakingVals.add(sc);
      } else {
        listeningVals.add(sc);
      }
    }

    final listeningAvg = listeningVals.isEmpty
        ? 0
        : (listeningVals.reduce((a, b) => a + b) / listeningVals.length).round();
    final speakingAvg = speakingVals.isEmpty
        ? 0
        : (speakingVals.reduce((a, b) => a + b) / speakingVals.length).round();
    final values = _stepScores.values.toList();
    final avgPercent = values.isEmpty
        ? 0
        : (values.reduce((a, b) => a + b) / values.length).round();

    final bool listeningPassed = _syncResponse?['listeningPassed'] == true || listeningAvg >= 80;
    final bool speakingPassed = _syncResponse?['speakingPassed'] == true || speakingAvg >= 65;
    final bool passed = _isFullStage
        ? (_syncResponse?['passed'] == true || (listeningPassed && speakingPassed))
        : (_syncResponse?['passed'] == true ||
            (_isListening ? avgPercent >= 80 : avgPercent >= 65));

    final tierLabel =
        (_syncResponse?['tierLabel'] ?? _tierLabelFromPercent(_isFullStage ? speakingAvg : avgPercent))
            .toString();
    final failMeta = _syncResponse?['failMeta'] as Map<String, dynamic>?;
    final tempUnlockedNext = failMeta?['tempUnlockedNext'] == true;
    final lessonSync = _syncResponse?['lessonSync'] as Map<String, dynamic>?;
    final lessonPassed = lessonSync?['lessonPassed'] == true;
    final isFinalStage = widget.stage.stageKey == 'apply';
    final stageDone = _isFullStage ? passed : (passed && widget.otherSkillAlreadyPassed);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
      child: Column(
        children: [
          // Vòng sáng chúc mừng khi đạt giai đoạn / bài học
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: stageDone
                  ? const LinearGradient(
                      colors: [Color(0xFF52E5C6), kMint],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: stageDone ? null : (passed ? kMintSoft : kSunSoft),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: (stageDone ? kMint : (passed ? kMint : kSun))
                      .withValues(alpha: stageDone ? 0.45 : 0.25),
                  blurRadius: stageDone ? 28 : 18,
                  spreadRadius: stageDone ? 4 : 0,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                lessonPassed || (stageDone && isFinalStage)
                    ? '🏆'
                    : (stageDone || passed ? '✨' : '💪'),
                style: const TextStyle(fontSize: 48),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _isFullStage
                ? (stageDone ? 'ĐẠT GIAI ĐOẠN' : 'CHƯA ĐẠT')
                : (_isListening ? '$avgPercent%' : tierLabel),
            style: TextStyle(
              fontSize: _isFullStage ? 26 : 38,
              fontWeight: FontWeight.w900,
              color: passed ? kMintDark : (_isListening ? kGrapeDark : kPeachDark),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lessonPassed || (stageDone && isFinalStage)
                ? '🎉 Hoàn thành đủ 3 Giai đoạn · Mở khóa Bài học tiếp theo!'
                : stageDone
                    ? '🎉 Hoàn thành Giai đoạn ${_stageTitleVi()} · Đã bật sáng ${_nextStageLabelVi()}!'
                    : _isFullStage
                        ? 'Nghe: $listeningAvg% (cần ≥80%) · Nói: $tierLabel (cần Gần đúng+)'
                        : passed
                            ? 'Đạt chặng ${_isListening ? 'Nghe' : 'Nói'} · ${_stageTitleVi()}!'
                            : _isListening
                                ? 'Cần ≥80% để qua chặng Nghe'
                                : 'Cần mức Gần đúng trở lên để qua chặng Nói',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: kInk,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: stageDone ? kMint : const Color(0xFFE7DFFA),
                width: 2,
              ),
            ),
            child: Column(
              children: List.generate(_steps.length, (i) {
                final s = _steps[i];
                final pct = _stepScores[i] ?? 0;
                final display =
                    !s.isSpeakingStep ? '$pct%' : _tierLabelFromPercent(pct);
                final ok = !s.isSpeakingStep ? pct >= 80 : pct >= 65;
                return Padding(
                  padding: EdgeInsets.only(bottom: i < _steps.length - 1 ? 10 : 0),
                  child: Row(
                    children: [
                      Text(s.emoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: kInk,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: ok ? kMintSoft : kPeachSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          display,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: ok ? kMintDark : kPeachDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          if (tempUnlockedNext) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kSunSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kSun, width: 2),
              ),
              child: const Text(
                '🔓 Mở khóa tạm bài tiếp theo · Đã thêm bài này vào Danh sách ôn!',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: kInk),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (!passed) ...[
            GestureDetector(
              onTap: () {
                setState(() {
                  _stepScores.clear();
                  _activeStepIdx = 0;
                  _showSummary = false;
                  _syncResponse = null;
                });
                _startAutoCountdown();
              },
              child: Container(
                height: 54,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA084FF), kGrape],
                  ),
                  boxShadow: const [
                    BoxShadow(color: kGrapeDark, offset: Offset(0, 5)),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🔄 Làm lại Giai đoạn này',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PathwayRemediationScreen(stageId: widget.stage.id),
                  ),
                ).then((_) {
                  if (mounted) Navigator.pop(context, true);
                });
              },
              child: Container(
                height: 50,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: kSun,
                  boxShadow: const [
                    BoxShadow(color: kSunDark, offset: Offset(0, 4)),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🩹 Làm bài sửa ngắn (3–5 phút)',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: Color(0xFF5B4100),
                    ),
                  ),
                ),
              ),
            ),
          ],
          GestureDetector(
            onTap: () {
              if (lessonPassed || (stageDone && isFinalStage)) {
                Navigator.pop(context, 'lesson_completed');
              } else if (stageDone) {
                Navigator.pop(context, 'next_stage');
              } else if (!_isFullStage && passed && !widget.otherSkillAlreadyPassed) {
                Navigator.pop(context, 'next_skill');
              } else {
                Navigator.pop(context, true);
              }
            },
            child: Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: passed ? kMint : Colors.white,
                border: passed ? null : Border.all(color: const Color(0xFFE4DCF8), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: passed ? kMintDark : const Color(0xFFEDE6FA),
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  lessonPassed || (stageDone && isFinalStage)
                      ? '🏆 Hoàn thành bài học · Về lộ trình ✨'
                      : stageDone
                          ? '✨ Tiếp tục ${_nextStageLabelVi()} ➔'
                          : (!_isFullStage && passed)
                              ? (_isListening
                                  ? '🎙️ Tiếp tục Luyện nói ➔'
                                  : '🎧 Tiếp tục Luyện nghe ➔')
                              : 'Quay lại bài học',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                    color: passed ? Colors.white : kInk,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
