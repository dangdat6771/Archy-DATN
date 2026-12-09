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
import 'pathway_challenge_screen.dart';
import 'pathway_remediation_screen.dart';
import 'pathway_stage_flow_screen.dart';

class PathwayLessonScreen extends StatefulWidget {
  final String lessonId;

  const PathwayLessonScreen({super.key, required this.lessonId});

  @override
  State<PathwayLessonScreen> createState() => _PathwayLessonScreenState();
}

class _PathwayLessonScreenState extends State<PathwayLessonScreen> {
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
  static const Color kSky = Color(0xFF6BC4FF);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  bool _ctaPressed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PathwayProvider>().loadLessonDetail(widget.lessonId);
    });
  }

  Future<void> _reload() async {
    final pathway = context.read<PathwayProvider>();
    await pathway.loadLessonDetail(widget.lessonId);
    final topicId = pathway.lessonDetail?.topicId;
    if (mounted && topicId != null && topicId.isNotEmpty) {
      await context.read<TopicProvider>().loadTopicDetail(topicId);
    }
  }

  Future<void> _openAssignedExercise(
    PathwayStageDetail stage,
    PathwayAssignedExercise assigned,
    String skill,
  ) async {
    final topicProvider = context.read<TopicProvider>();
    final progressProvider = context.read<ProgressProvider>();
    final pathwayProvider = context.read<PathwayProvider>();

    final topicId = pathwayProvider.lessonDetail?.topicId;
    if (topicProvider.selectedTopic?.id != topicId &&
        topicId != null &&
        topicId.isNotEmpty) {
      await topicProvider.loadTopicDetail(topicId);
    }

    final exercises = topicProvider.selectedTopic?.exercises ?? const <ExerciseModel>[];
    final exercise = exercises.where((e) => e.id == assigned.id).firstOrNull ??
        exercises.where((e) => e.type == assigned.type).firstOrNull;

    if (!mounted) return;
    if (exercise == null) {
      // Fallback sang bộ câu hỏi của giai đoạn nếu chưa tìm thấy bài tập thật
      if (skill == 'listening') {
        await _openStageListening(stage);
      } else {
        await _openStageSpeaking(stage);
      }
      return;
    }

    final beforeCount = progressProvider.summary?.recent
            .where((r) => r.exerciseId == exercise.id)
            .length ??
        0;

    if (exercise.type == 'speaking_roleplay') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RoleplaySpeakingCandyFlow(exercise: exercise),
        ),
      );
    } else if (exercise.isSpeaking) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SpeakingExerciseScreen(exercise: exercise),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ListeningExerciseScreen(exercise: exercise),
        ),
      );
    }

    if (!mounted) return;
    await progressProvider.loadDashboard();
    final matching = progressProvider.summary?.recent
            .where((r) => r.exerciseId == exercise.id)
            .toList() ??
        const [];
    if (matching.length > beforeCount) {
      final latestPercent = matching.first.percent;
      try {
        await pathwayProvider.syncStageExercise(
          stage.id,
          skill: skill,
          percent: latestPercent,
        );
      } catch (_) {}
      await _reload();
    }
  }

  Future<void> _handleStageFlowResult(PathwayStageDetail stage, dynamic result) async {
    if (!mounted) return;
    if (result == 'lesson_completed') {
      await _reload();
      if (!mounted) return;
      Navigator.pop(context, true);
      return;
    }
    if (result == 'next_stage' || result == 'stage_completed') {
      await _reload();
      if (!mounted) return;
      final lesson = context.read<PathwayProvider>().lessonDetail;
      if (lesson != null && lesson.isPassed) {
        Navigator.pop(context, true);
        return;
      }
      final nextLabel = stage.stageKey == 'familiarize'
          ? 'Giai đoạn 2: Hiểu'
          : stage.stageKey == 'understand'
              ? 'Giai đoạn 3: Vận dụng'
              : 'Bài học tiếp theo';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✨ Hoàn thành ${_stageShortName(stage)}! Đã mở khóa $nextLabel!',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          backgroundColor: kMintDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      return;
    }
    if (result == true) {
      await _reload();
      if (!mounted) return;
      final lesson = context.read<PathwayProvider>().lessonDetail;
      if (lesson != null && lesson.isPassed) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _openFullStage(PathwayStageDetail stage) async {
    final lesson = context.read<PathwayProvider>().lessonDetail;
    final topicId = lesson?.topicId ?? 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => PathwayStageFlowScreen(
          topicId: topicId,
          stage: stage,
          skill: 'full',
          lessonTitle: lesson?.titleVi ?? '',
          otherSkillAlreadyPassed: false,
        ),
      ),
    );
    await _handleStageFlowResult(stage, result);
  }

  Future<void> _openStageListening(PathwayStageDetail stage) async {
    final lesson = context.read<PathwayProvider>().lessonDetail;
    final topicId = lesson?.topicId ?? 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => PathwayStageFlowScreen(
          topicId: topicId,
          stage: stage,
          skill: 'listening',
          lessonTitle: lesson?.titleVi ?? '',
          otherSkillAlreadyPassed: stage.isSpeakingPassed,
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'next_skill') {
      await _reload();
      if (!mounted) return;
      final updatedStage = context
              .read<PathwayProvider>()
              .lessonDetail
              ?.stages
              .where((s) => s.id == stage.id)
              .firstOrNull ??
          stage;
      await _openStageSpeaking(updatedStage);
      return;
    }
    await _handleStageFlowResult(stage, result);
  }

  Future<void> _openStageSpeaking(PathwayStageDetail stage) async {
    final lesson = context.read<PathwayProvider>().lessonDetail;
    final topicId = lesson?.topicId ?? 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => PathwayStageFlowScreen(
          topicId: topicId,
          stage: stage,
          skill: 'speaking',
          lessonTitle: lesson?.titleVi ?? '',
          otherSkillAlreadyPassed: stage.isListeningPassed,
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'next_skill') {
      await _reload();
      if (!mounted) return;
      final updatedStage = context
              .read<PathwayProvider>()
              .lessonDetail
              ?.stages
              .where((s) => s.id == stage.id)
              .firstOrNull ??
          stage;
      await _openStageListening(updatedStage);
      return;
    }
    await _handleStageFlowResult(stage, result);
  }

  Future<void> _openRemediation(PathwayStageDetail stage) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PathwayRemediationScreen(stageId: stage.id)),
    );
    if (changed == true) await _reload();
  }

  Future<void> _openChallenge(PathwayLessonDetailData lesson) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PathwayChallengeScreen(lessonId: lesson.id)),
    );
    if (changed == true) await _reload();
  }

  String _stageEmoji(int index) {
    if (index == 0) return '🌱';
    if (index == 1) return '💡';
    return '🚀';
  }

  String _stageShortName(PathwayStageDetail s) {
    if (s.stageKey == 'familiarize') return 'Làm quen';
    if (s.stageKey == 'understand') return 'Hiểu';
    return 'Vận dụng';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PathwayProvider>();
    final data = provider.lessonDetail;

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
        child: provider.isLoading && data == null
            ? const Center(child: CircularProgressIndicator(color: kGrape))
            : data == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('📖', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 10),
                        Text(
                          provider.errorMessage ?? 'Không tải được bài học',
                          style: const TextStyle(color: kInk, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _reload, child: const Text('Thử lại')),
                      ],
                    ),
                  )
                : SafeArea(
                    child: Column(
                      children: [
                        _buildTopHeader(data),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                            physics: const BouncingScrollPhysics(),
                            children: [
                              _buildHeroSummaryCard(data),
                              if (data.vocab.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _buildVocabStrip(data),
                              ],
                              const SizedBox(height: 16),
                              if (data.stages.isNotEmpty) ...[
                                _buildStageProgressStepper(data),
                                const SizedBox(height: 14),
                                _buildFocusedStageCard(
                                  data.stages.firstWhere(
                                    (s) =>
                                        !s.isListeningPassed ||
                                        !s.isSpeakingPassed,
                                    orElse: () => data.stages.last,
                                  ),
                                  data.stages.indexWhere(
                                    (s) =>
                                        !s.isListeningPassed ||
                                        !s.isSpeakingPassed,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        _buildBottomActionBar(data),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildTopHeader(PathwayLessonDetailData data) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context, true),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 3)),
                ],
              ),
              child: const Icon(Icons.chevron_left_rounded, color: kInk, size: 24),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
            ),
            child: Text(
              'Bài ${data.lessonOrder} · ${data.difficultyLabel}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: kGrapeDark,
              ),
            ),
          ),
          const Spacer(),
          if (data.canChallenge)
            GestureDetector(
              onTap: () => _openChallenge(data),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: kSun,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: kSunDark, offset: Offset(0, 3)),
                  ],
                ),
                child: const Text(
                  '⚡ Thi vượt (1/ngày)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                    color: Color(0xFF5B4100),
                  ),
                ),
              ),
            )
          else if (data.isPassed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                '✓ Đã qua',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  color: kMintDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroSummaryCard(PathwayLessonDetailData data) {
    final shortTitle = data.titleVi.contains('·')
        ? data.titleVi.split('·').last.trim()
        : data.titleVi;
    final doneCount = data.stages
        .where((s) => s.isListeningPassed && s.isSpeakingPassed)
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFFEEE6FF), Color(0xFFFFE8F2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: kGrape.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/mascot.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Text('🦉', style: TextStyle(fontSize: 24))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shortTitle,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$doneCount/${data.stages.length} giai đoạn · ~${data.estimatedMinutes}\'',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: kGrapeDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _goalPill('🎧 Nghe ≥80%', Colors.white, const Color(0xFF1E70B8)),
              const SizedBox(width: 8),
              _goalPill('🎙️ Nói Gần đúng+', Colors.white, kPeachDark),
              if (data.needsReview) ...[
                const SizedBox(width: 8),
                _goalPill('📌 Cần ôn', kSunSoft, const Color(0xFF7A5200)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _goalPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: fg),
      ),
    );
  }

  Widget _buildVocabStrip(PathwayLessonDetailData data) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: data.vocab.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, idx) {
          final v = data.vocab[idx];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7DFFA), width: 1.8),
              boxShadow: const [
                BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  v.word,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                    color: kGrapeDark,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  v.vi,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: kMute,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _stageListeningSubtitle(PathwayStageDetail s) {
    if (s.isListeningPassed) return '${s.listeningBestPercent}% ✓';
    if (s.listeningStatus == 'needs_remediation') {
      return '${s.listeningBestPercent}% · Sửa';
    }
    if (s.stageKey == 'familiarize') return 'Tổng quát · Hình';
    if (s.stageKey == 'understand') return 'Trắc nghiệm · Điền';
    return 'Sắp xếp từ';
  }

  String _stageSpeakingSubtitle(PathwayStageDetail s) {
    if (s.speakingBestTierLabel != null) {
      return '${s.speakingBestTierLabel}${s.isSpeakingPassed ? ' ✓' : ''}';
    }
    if (s.stageKey == 'familiarize') return 'Shadowing 0.75x';
    if (s.stageKey == 'understand') return 'Shadowing 1.0x';
    return 'Nhập vai A–B';
  }

  String _stageListeningFullDesc(PathwayStageDetail s) {
    if (s.stageKey == 'familiarize') return 'Nghe hiểu tổng quát ➔ Nghe chọn hình';
    if (s.stageKey == 'understand') return 'Nghe trắc nghiệm ➔ Nghe điền từ';
    return 'Nghe & sắp xếp thứ tự từ';
  }

  String _stageSpeakingFullDesc(PathwayStageDetail s) {
    if (s.stageKey == 'familiarize') return 'Shadowing cơ bản (0.75x)';
    if (s.stageKey == 'understand') return 'Shadowing tốc độ chuẩn (1.0x)';
    return 'Đối thoại nhập vai A & B';
  }

  Widget _buildStageProgressStepper(PathwayLessonDetailData data) {
    final activeIdx = data.stages.indexWhere(
      (s) => !s.isListeningPassed || !s.isSpeakingPassed,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7DFFA), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          for (int i = 0; i < data.stages.length; i++) ...[
            Builder(
              builder: (_) {
                final st = data.stages[i];
                final done = st.isListeningPassed && st.isSpeakingPassed;
                final isCurrent = activeIdx == i || (activeIdx == -1 && i == data.stages.length - 1);
                final isLocked = activeIdx != -1 && i > activeIdx && !done;
                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done
                              ? kMint
                              : isCurrent
                                  ? kGrape
                                  : const Color(0xFFF1EEF9),
                          border: Border.all(
                            color: done || isCurrent ? Colors.white : const Color(0xFFE2DAF7),
                            width: 2.5,
                          ),
                          boxShadow: (done || isCurrent)
                              ? [
                                  BoxShadow(
                                    color: (done ? kMint : kGrape).withValues(alpha: 0.42),
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: done
                              ? const Icon(Icons.check_rounded, color: Colors.white, size: 19)
                              : isLocked
                                  ? const Icon(Icons.lock_rounded, color: kMute, size: 16)
                                  : Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _stageShortName(st),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: done
                              ? kMintDark
                              : isCurrent
                                  ? kGrapeDark
                                  : kMute,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (i < data.stages.length - 1)
              Expanded(
                flex: 0,
                child: Container(
                  width: 28,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: (data.stages[i].isListeningPassed &&
                            data.stages[i].isSpeakingPassed)
                        ? kMint
                        : const Color(0xFFE7DFFA),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildFocusedStageCard(PathwayStageDetail stage, int rawIndex) {
    final index = rawIndex < 0 ? 2 : rawIndex;
    final done = stage.isListeningPassed && stage.isSpeakingPassed;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: done ? kMint : const Color(0xFFE7DFFA),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: done ? const Color(0xFFCDEEE5) : const Color(0xFFEDE6FA),
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: done ? kMintSoft : kGrapeSoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    done ? '✅' : _stageEmoji(index),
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
                      'GIAI ĐOẠN ${index + 1}/3',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: kGrapeDark,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _stageShortName(stage),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: kInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (stage.hasRemediation)
                GestureDetector(
                  onTap: () => _openRemediation(stage),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: kSunSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kSun, width: 1.5),
                    ),
                    child: const Text(
                      '🩹 Sửa 3\'',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Color(0xFF6B4800),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Dòng 1: Luyện nghe (rộng full-width, không bị cắt chữ)
          _focusedSkillRow(
            emoji: '🎧',
            title: 'Luyện nghe',
            subtitle: _stageListeningFullDesc(stage),
            statusBadge: stage.isListeningPassed
                ? '${stage.listeningBestPercent}% ✓'
                : stage.listeningStatus == 'needs_remediation'
                    ? '${stage.listeningBestPercent}%'
                    : 'Chưa học',
            passed: stage.isListeningPassed,
            bg: kSkySoft,
            borderCol: kSky,
            textCol: const Color(0xFF1E70B8),
            onTap: () => _openStageListening(stage),
          ),

          const SizedBox(height: 12),

          // Dòng 2: Luyện nói (chấm định tính Rõ / Gần đúng / Cần luyện)
          _focusedSkillRow(
            emoji: '🎙️',
            title: 'Luyện nói',
            subtitle: _stageSpeakingFullDesc(stage),
            statusBadge: stage.speakingBestTierLabel != null
                ? '${stage.speakingBestTierLabel}${stage.isSpeakingPassed ? ' ✓' : ''}'
                : 'Chưa học',
            passed: stage.isSpeakingPassed,
            bg: kPeachSoft,
            borderCol: kPeach,
            textCol: kPeachDark,
            onTap: () => _openStageSpeaking(stage),
          ),
        ],
      ),
    );
  }

  Widget _focusedSkillRow({
    required String emoji,
    required String title,
    required String subtitle,
    required String statusBadge,
    required bool passed,
    required Color bg,
    required Color borderCol,
    required Color textCol,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: passed ? kMintSoft : bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: passed ? kMint : borderCol.withValues(alpha: 0.55),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (passed ? kMint : borderCol).withValues(alpha: 0.2),
              offset: const Offset(0, 3.5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: kInk,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          statusBadge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: passed ? kMintDark : textCol,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: kMute,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              passed ? Icons.check_circle_rounded : Icons.play_circle_fill_rounded,
              color: passed ? kMintDark : textCol,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageCard(PathwayStageDetail stage, int index) {
    final done = stage.isListeningPassed && stage.isSpeakingPassed;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: done ? kMint : const Color(0xFFE7DFFA),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: done ? const Color(0xFFCDEEE5) : const Color(0xFFEDE6FA),
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: done ? kMintSoft : kGrapeSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    done ? '✅' : _stageEmoji(index),
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${index + 1}. ${_stageShortName(stage)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: kInk,
                  ),
                ),
              ),
              if (stage.hasRemediation)
                GestureDetector(
                  onTap: () => _openRemediation(stage),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: kSunSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kSun, width: 1.5),
                    ),
                    child: const Text(
                      '🩹 Sửa 3\'',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5,
                        color: Color(0xFF6B4800),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _skillTile(
                  emoji: '🎧',
                  label: 'Nghe',
                  badge: _stageListeningSubtitle(stage),
                  passed: stage.isListeningPassed,
                  bg: kSkySoft,
                  borderCol: kSky,
                  textCol: const Color(0xFF1E70B8),
                  onTap: () => _openStageListening(stage),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _skillTile(
                  emoji: '🎙️',
                  label: 'Nói',
                  badge: _stageSpeakingSubtitle(stage),
                  passed: stage.isSpeakingPassed,
                  bg: kPeachSoft,
                  borderCol: kPeach,
                  textCol: kPeachDark,
                  onTap: () => _openStageSpeaking(stage),
                ),
              ),
            ],
          ),
          if (stage.listeningExercises.isNotEmpty ||
              stage.speakingExercises.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  ...stage.listeningExercises.map(
                    (ex) => _assignedExerciseChip(
                      emoji: ex.emoji,
                      label: ex.labelVi,
                      bg: kSkySoft,
                      fg: const Color(0xFF1E70B8),
                      onTap: () => _openAssignedExercise(stage, ex, 'listening'),
                    ),
                  ),
                  ...stage.speakingExercises.map(
                    (ex) => _assignedExerciseChip(
                      emoji: ex.emoji,
                      label: ex.labelVi,
                      bg: kPeachSoft,
                      fg: kPeachDark,
                      onTap: () => _openAssignedExercise(stage, ex, 'speaking'),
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

  Widget _assignedExerciseChip({
    required String emoji,
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: bg, width: 2),
          boxShadow: [
            BoxShadow(color: bg, offset: const Offset(0, 2.5)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skillTile({
    required String emoji,
    required String label,
    required String badge,
    required bool passed,
    required Color bg,
    required Color borderCol,
    required Color textCol,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: passed ? kMintSoft : bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: passed ? kMint : borderCol.withValues(alpha: 0.55),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: (passed ? kMint : borderCol).withValues(alpha: 0.22),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      color: kInk,
                    ),
                  ),
                  Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                      color: passed ? kMintDark : textCol,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              passed ? Icons.check_circle_rounded : Icons.play_circle_fill_rounded,
              color: passed ? kMintDark : textCol,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(PathwayLessonDetailData data) {
    final nextStage = data.stages.firstWhere(
      (s) => !s.isListeningPassed || !s.isSpeakingPassed,
      orElse: () => data.stages.first,
    );
    final nextIsListen = !nextStage.isListeningPassed;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _ctaPressed = true),
        onTapUp: (_) {
          setState(() => _ctaPressed = false);
          if (data.isPassed) {
            _openFullStage(data.stages.first);
          } else if (nextIsListen && !nextStage.isSpeakingPassed) {
            // Chạy trọn mạch Nghe -> Nói liền nhau trong 1 Giai đoạn!
            _openFullStage(nextStage);
          } else if (nextIsListen) {
            _openStageListening(nextStage);
          } else {
            _openStageSpeaking(nextStage);
          }
        },
        onTapCancel: () => setState(() => _ctaPressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          transform: Matrix4.translationValues(0, _ctaPressed ? 4 : 0, 0),
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: data.isPassed
                  ? const [Color(0xFF4BE0C3), kMint]
                  : const [Color(0xFFA084FF), kGrape],
            ),
            boxShadow: _ctaPressed
                ? []
                : [
                    BoxShadow(
                      color: data.isPassed ? kMintDark : const Color(0xFF5A3FCB),
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: Center(
            child: Text(
              data.isPassed
                  ? 'Ôn lại bài học ✨'
                  : 'Bắt đầu ${_stageShortName(nextStage)} 🚀',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16.5,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CANDY 3D LISTENING RUNNER (TỪNG CÂU MỘT · 4 THẺ KẸO A/B/C/D)
// ============================================================================
class _CandyStageListeningSheet extends StatefulWidget {
  final PathwayStageDetail stage;
  const _CandyStageListeningSheet({required this.stage});

  @override
  State<_CandyStageListeningSheet> createState() => _CandyStageListeningSheetState();
}

class _CandyStageListeningSheetState extends State<_CandyStageListeningSheet> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  int _qIdx = 0;
  final Map<String, int> _answers = {};
  bool _submitting = false;
  Map<String, dynamic>? _result;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final res = await context
          .read<PathwayProvider>()
          .submitStageListening(widget.stage.id, _answers);
      if (mounted) {
        setState(() {
          _result = res;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = widget.stage.listeningQuestions;
    final total = questions.length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: const BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFDCD3F5),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    if (_result != null || _answers.isEmpty) {
                      Navigator.pop(context, _result != null);
                      return;
                    }
                    final action = await showCandyPauseExitSheet(
                      context,
                      answeredCount: _answers.length,
                      totalItems: total,
                    );
                    if (!mounted) return;
                    if (action == CandyExitAction.submitNow) {
                      await _submit();
                      return;
                    }
                    if (action == CandyExitAction.exit) {
                      Navigator.pop(context, false);
                    }
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE6DEFA), width: 1.5),
                    ),
                    child: const Icon(Icons.close_rounded, color: kInk, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: total > 0 ? (_qIdx + 1) / total : 1,
                      minHeight: 10,
                      backgroundColor: const Color(0xFFEEE8FA),
                      valueColor: const AlwaysStoppedAnimation<Color>(kGrape),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${_qIdx + 1}/$total',
                  style: const TextStyle(fontWeight: FontWeight.w900, color: kGrapeDark),
                ),
              ],
            ),
          ),
          Expanded(
            child: _result != null
                ? _buildResult()
                : _buildQuestionView(questions[_qIdx], total),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionView(PathwayListeningQuestion q, int total) {
    final sel = _answers[q.id];
    const letters = ['A', 'B', 'C', 'D'];
    const badgeColors = [
      Color(0xFF8B6CF6),
      Color(0xFF34CDB0),
      Color(0xFFFF8BA0),
      Color(0xFFFFC84A),
    ];

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0xFFE7DFFA), width: 2.2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 5)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0EAFF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '🎧 Câu ${_qIdx + 1}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        q.prompt,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                          height: 1.35,
                        ),
                      ),
                      if (q.promptVi.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          q.promptVi,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kMute,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(q.options.length, (i) {
                  final isSel = sel == i;
                  final col = badgeColors[i % badgeColors.length];
                  return GestureDetector(
                    onTap: () => setState(() => _answers[q.id] = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: isSel ? const Color(0xFFF3EEFF) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSel ? kGrape : const Color(0xFFEBE4FA),
                          width: isSel ? 2.5 : 2,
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
                              color: isSel ? kGrape : col.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              letters[i % letters.length],
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: isSel ? Colors.white : kInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              q.options[i],
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: kInk,
                              ),
                            ),
                          ),
                          if (isSel)
                            const Icon(Icons.check_circle_rounded, color: kGrape),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: GestureDetector(
              onTap: _submitting || sel == null
                  ? null
                  : () {
                      if (_qIdx < total - 1) {
                        setState(() => _qIdx++);
                      } else {
                        _submit();
                      }
                    },
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: sel == null ? const Color(0xFFDCD5EE) : kGrape,
                  boxShadow: sel == null
                      ? null
                      : const [
                          BoxShadow(color: kGrapeDark, offset: Offset(0, 5)),
                        ],
                ),
                child: Center(
                  child: Text(
                    _submitting
                        ? 'Đang chấm...'
                        : _qIdx < total - 1
                            ? 'Tiếp theo ➔'
                            : 'Kiểm tra kết quả 🚀',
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
        ),
      ],
    );
  }

  Widget _buildResult() {
    final res = _result!;
    final passed = res['passed'] == true;
    final percent = res['percent'] ?? 0;
    final failMeta = res['failMeta'] as Map<String, dynamic>?;
    final tempUnlockedNext = failMeta?['tempUnlockedNext'] == true;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: passed ? kMintSoft : kSunSoft,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Center(
              child: Text(passed ? '🥳' : '💪', style: const TextStyle(fontSize: 42)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '$percent%',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: passed ? kMint : kGrapeDark,
            ),
          ),
          Text(
            passed ? 'Chuẩn luôn! Đạt phần Nghe' : 'Cần >80% · Đã tạo bài sửa 3\'',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
          if (tempUnlockedNext) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kSunSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFC84A), width: 2),
              ),
              child: const Text(
                '🔓 Mở khóa tạm bài kế · Đã thêm vào Danh sách ôn!',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: kInk),
              ),
            ),
          ],
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => Navigator.pop(context, true),
            child: Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: passed ? kMint : kGrape,
                boxShadow: [
                  BoxShadow(
                    color: passed ? const Color(0xFF1FA98F) : kGrapeDark,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Tiếp tục ✨',
                  style: TextStyle(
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
}

// ============================================================================
// CANDY 3D SPEAKING RUNNER (CHẤM ĐỊNH TÍNH RÕ / GẦN ĐÚNG / CẦN LUYỆN)
// ============================================================================
class _CandyStageSpeakingSheet extends StatefulWidget {
  final PathwayStageDetail stage;
  const _CandyStageSpeakingSheet({required this.stage});

  @override
  State<_CandyStageSpeakingSheet> createState() => _CandyStageSpeakingSheetState();
}

class _CandyStageSpeakingSheetState extends State<_CandyStageSpeakingSheet> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  int _sIdx = 0;
  final Map<String, TextEditingController> _controllers = {};
  bool _isRecording = false;
  bool _submitting = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    for (final s in widget.stage.speakingSentences) {
      _controllers[s.id] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleMic(PathwaySpeakingSentence s) {
    setState(() {
      _isRecording = !_isRecording;
      if (!_isRecording && (_controllers[s.id]?.text.trim().isEmpty ?? true)) {
        _controllers[s.id]?.text = s.text;
      }
    });
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final items = widget.stage.speakingSentences
          .map((s) => {'id': s.id, 'spokenText': _controllers[s.id]?.text.trim() ?? ''})
          .toList();
      final res =
          await context.read<PathwayProvider>().submitStageSpeaking(widget.stage.id, items);
      if (mounted) {
        setState(() {
          _result = res;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentences = widget.stage.speakingSentences;
    final total = sentences.length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: const BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFDCD3F5),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    final answered = _controllers.values
                        .where((c) => c.text.trim().isNotEmpty)
                        .length;
                    if (_result != null || answered == 0) {
                      Navigator.pop(context, _result != null);
                      return;
                    }
                    final action = await showCandyPauseExitSheet(
                      context,
                      answeredCount: answered,
                      totalItems: total,
                    );
                    if (!mounted) return;
                    if (action == CandyExitAction.submitNow) {
                      await _submit();
                      return;
                    }
                    if (action == CandyExitAction.exit) {
                      Navigator.pop(context, false);
                    }
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE6DEFA), width: 1.5),
                    ),
                    child: const Icon(Icons.close_rounded, color: kInk, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: total > 0 ? (_sIdx + 1) / total : 1,
                      minHeight: 10,
                      backgroundColor: const Color(0xFFFFE4EA),
                      valueColor: const AlwaysStoppedAnimation<Color>(kPeach),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${_sIdx + 1}/$total',
                  style: const TextStyle(fontWeight: FontWeight.w900, color: kPeachDark),
                ),
              ],
            ),
          ),
          Expanded(
            child: _result != null
                ? _buildResult()
                : _buildSentenceStep(sentences[_sIdx], total),
          ),
        ],
      ),
    );
  }

  Widget _buildSentenceStep(PathwaySpeakingSentence s, int total) {
    final ctrl = _controllers[s.id]!;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFFFD8E0), width: 2.2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFFFE4EA), offset: Offset(0, 5)),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🎙️ Đọc to câu này',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: kPeachDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                          height: 1.35,
                        ),
                      ),
                      if (s.textVi.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          s.textVi,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kMute,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => _toggleMic(s),
                  child: AnimatedScale(
                    scale: _isRecording ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: _isRecording
                              ? const [Color(0xFFFFA3B5), kPeach]
                              : const [Color(0xFFA084FF), kGrape],
                        ),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: _isRecording ? kPeachDark : kGrapeDark,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _isRecording ? 'Đang nghe... chạm để dừng' : 'Chạm micro để nói',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: kMute,
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: ctrl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
                  decoration: InputDecoration(
                    hintText: 'Câu của bạn sẽ hiện ở đây...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFE7DFFA), width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: kGrape, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: GestureDetector(
              onTap: _submitting
                  ? null
                  : () {
                      if (_sIdx < total - 1) {
                        setState(() {
                          _isRecording = false;
                          _sIdx++;
                        });
                      } else {
                        _submit();
                      }
                    },
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: kGrape,
                  boxShadow: const [
                    BoxShadow(color: kGrapeDark, offset: Offset(0, 5)),
                  ],
                ),
                child: Center(
                  child: Text(
                    _submitting
                        ? 'Đang chấm...'
                        : _sIdx < total - 1
                            ? 'Câu tiếp theo ➔'
                            : 'Chấm phần nói ✨',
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
        ),
      ],
    );
  }

  Widget _buildResult() {
    final res = _result!;
    final passed = res['passed'] == true;
    final tierLabel = (res['tierLabel'] ?? 'Cần luyện').toString();
    final sentenceResults = res['sentenceResults'] as List<dynamic>? ?? const [];
    final failMeta = res['failMeta'] as Map<String, dynamic>?;
    final tempUnlockedNext = failMeta?['tempUnlockedNext'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: passed ? kMintSoft : kPeachSoft,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Center(
              child: Text(passed ? '🌟' : '💪', style: const TextStyle(fontSize: 40)),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              color: passed ? kMintSoft : kPeachSoft,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              tierLabel,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: passed ? kMintDark : kPeachDark,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...sentenceResults.map((item) {
            final m = Map<String, dynamic>.from(item as Map);
            final ok = m['passed'] == true;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ok ? kMint : kPeach, width: 2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (m['text'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Khớp ${m['matchedCount']}/${m['totalWords']} từ',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: kMute,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ok ? kMintSoft : kPeachSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (m['tierLabel'] ?? '').toString(),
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
          if (tempUnlockedNext) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kSunSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFC84A), width: 2),
              ),
              child: const Text(
                '🔓 Mở khóa tạm bài kế · Đã thêm vào Danh sách ôn!',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: kInk),
              ),
            ),
          ],
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => Navigator.pop(context, true),
            child: Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: passed ? kMint : kGrape,
                boxShadow: [
                  BoxShadow(color: passed ? kMintDark : kGrapeDark, offset: const Offset(0, 5)),
                ],
              ),
              child: const Center(
                child: Text(
                  'Hoàn tất ✨',
                  style: TextStyle(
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
}
