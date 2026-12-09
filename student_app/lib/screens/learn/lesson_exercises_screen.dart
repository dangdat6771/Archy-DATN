import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/exercise_model.dart';
import '../../models/lesson_model.dart';
import '../../providers/progress_provider.dart';
import '../../providers/topic_provider.dart';
import 'listening_exercise_screen.dart';
import 'roleplay_speaking_candy_flow.dart';
import 'situational_speaking_screen.dart';
import 'speaking_exercise_screen.dart';

/// Màn hình danh sách Bài luyện tập thuộc một Bài học (Chủ đề -> Bài học -> Bài luyện tập)
class LessonExercisesScreen extends StatefulWidget {
  final String topicId;
  final String topicTitle;
  final LessonModel lesson;

  const LessonExercisesScreen({
    super.key,
    required this.topicId,
    required this.topicTitle,
    required this.lesson,
  });

  @override
  State<LessonExercisesScreen> createState() => _LessonExercisesScreenState();
}

class _LessonExercisesScreenState extends State<LessonExercisesScreen> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  int _skillFilter = 0; // 0: Tất cả, 1: Nghe, 2: Nói
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TopicProvider>().loadTopicDetail(widget.topicId, silent: true);
      context.read<ProgressProvider>().loadDashboard();
    });
    _syncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted) return;
      context.read<TopicProvider>().loadTopicDetail(widget.topicId, silent: true);
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  String _getExerciseEmoji(String type) {
    switch (type) {
      case 'listening_general':
      case 'listening_overview':
        return '🎧';
      case 'listening_mcq':
        return '☑️';
      case 'listening_fill_blank':
      case 'listening_blank':
        return '✏️';
      case 'listening_word_order':
        return '🔀';
      case 'listening_image_choice':
        return '🖼️';
      case 'speaking_shadowing':
        return '🎙️';
      case 'speaking_roleplay':
        return '💬';
      default:
        return '✨';
    }
  }

  String _getExerciseTypeLabel(String type) {
    switch (type) {
      case 'listening_general':
      case 'listening_overview':
        return 'Nghe ý chính';
      case 'listening_mcq':
        return 'Nghe trắc nghiệm';
      case 'listening_fill_blank':
      case 'listening_blank':
        return 'Nghe điền từ';
      case 'listening_word_order':
        return 'Nghe sắp xếp từ';
      case 'listening_image_choice':
        return 'Nghe chọn hình';
      case 'speaking_shadowing':
        return 'Shadowing 3 bước';
      case 'speaking_guided':
        return 'Nói theo câu mẫu';
      case 'speaking_roleplay':
        return 'Đối thoại Chat A–B';
      case 'speaking_situational':
        return 'Nói theo tình huống';
      default:
        return 'Bài luyện tập';
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicProvider = context.watch<TopicProvider>();
    final progressProvider = context.watch<ProgressProvider>();

    // Luôn ưu tiên dữ liệu bài học mới nhất từ backend
    final liveTopic = topicProvider.selectedTopic?.id == widget.topicId
        ? topicProvider.selectedTopic
        : null;
    final liveLesson = liveTopic?.lessons
            .where((l) => l.id == widget.lesson.id)
            .firstOrNull ??
        widget.lesson;

    final exercises = liveLesson.exercises.isNotEmpty
        ? liveLesson.exercises
        : (liveTopic?.exercises
                .where((e) => e.lessonId == liveLesson.id)
                .toList() ??
            const <ExerciseModel>[]);

    final listeningList = exercises.where((e) => e.isListening).toList();
    final speakingList = exercises.where((e) => e.isSpeaking).toList();
    final totalListening = listeningList.length;
    final totalSpeaking = speakingList.length;
    final orderText = liveLesson.order < 10
        ? '0${liveLesson.order}'
        : '${liveLesson.order}';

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
          child: RefreshIndicator(
            color: kGrape,
            onRefresh: () async {
              await context.read<TopicProvider>().loadTopicDetail(widget.topicId);
              if (context.mounted) {
                await context.read<ProgressProvider>().loadDashboard();
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: [
                // 1. TOP BAR
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE6DEFA),
                            width: 1.8,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFEDE6FA),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          color: kInk,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: const Color(0xFFE6DEFA),
                            width: 1.6,
                          ),
                        ),
                        child: Text(
                          '📚 ${widget.topicTitle} · Bài $orderText',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        context.read<TopicProvider>().loadTopicDetail(widget.topicId);
                        context.read<ProgressProvider>().loadDashboard();
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFE6DEFA),
                            width: 1.8,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFEDE6FA),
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

                const SizedBox(height: 16),

                // 2. THẺ GIỚI THIỆU BÀI HỌC
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B6CF6), Color(0xFF6C4FE0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFD5C5FA),
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: kSun,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'Bài $orderText · ${liveLesson.cefrLevel}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF5B4100),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${exercises.length} bài luyện tập',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        liveLesson.title,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.25,
                        ),
                      ),
                      if (liveLesson.titleVi != null &&
                          liveLesson.titleVi!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          liveLesson.titleVi!,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                      if (liveLesson.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          liveLesson.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: Colors.white.withValues(alpha: 0.88),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 3. THANH LỌC KỸ NĂNG
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFFE6DEFA),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFEDE6FA),
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSkillChip(
                          label: '✨ Tất cả (${totalListening + totalSpeaking})',
                          isSelected: _skillFilter == 0,
                          color: kGrape,
                          onTap: () => setState(() => _skillFilter = 0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildSkillChip(
                          label: '🎧 Nghe ($totalListening)',
                          isSelected: _skillFilter == 1,
                          color: AppTheme.listen,
                          onTap: () => setState(() => _skillFilter = 1),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildSkillChip(
                          label: '🎙️ Nói ($totalSpeaking)',
                          isSelected: _skillFilter == 2,
                          color: AppTheme.speak,
                          onTap: () => setState(() => _skillFilter = 2),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 4. DANH SÁCH BÀI LUYỆN NGHE
                if (_skillFilter != 2) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: kSkySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('🎧', style: TextStyle(fontSize: 15)),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Bài tập Luyện nghe',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (listeningList.isNotEmpty)
                    ...listeningList.map((ex) {
                      final isDone = progressProvider.isExerciseCompleted(ex.id);
                      final score = progressProvider.getExercisePercent(ex.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildExerciseCard(
                          emoji: _getExerciseEmoji(ex.type),
                          title: ex.title,
                          typeLabel: _getExerciseTypeLabel(ex.type),
                          isListening: true,
                          isCompleted: isDone,
                          scoreText: () {
                            final open =
                                progressProvider.getOpenAttemptForExercise(ex.id);
                            if (open != null) {
                              return 'Dở ${open.answeredCount}/${open.totalItems > 0 ? open.totalItems : "?"}';
                            }
                            return isDone
                                ? (score != null ? '$score%' : 'Đạt')
                                : null;
                          }(),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ListeningExerciseScreen(exercise: ex),
                              ),
                            );
                            if (context.mounted) {
                              context
                                  .read<TopicProvider>()
                                  .loadTopicDetail(widget.topicId, silent: true);
                              context.read<ProgressProvider>().loadDashboard();
                            }
                          },
                        ),
                      );
                    })
                  else
                    _buildEmptyBox(
                      'Chưa có bài luyện nghe nào trong bài học này.',
                    ),
                ],

                if (_skillFilter == 0) const SizedBox(height: 14),

                // 5. DANH SÁCH BÀI LUYỆN NÓI
                if (_skillFilter != 1) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: kPeachSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('🎙️', style: TextStyle(fontSize: 15)),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Bài tập Luyện nói',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (speakingList.isNotEmpty)
                    ...speakingList.map((ex) {
                      final isDone = progressProvider.isExerciseCompleted(ex.id);
                      final score = progressProvider.getExercisePercent(ex.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildExerciseCard(
                          emoji: _getExerciseEmoji(ex.type),
                          title: ex.title,
                          typeLabel: _getExerciseTypeLabel(ex.type),
                          isListening: false,
                          isCompleted: isDone,
                          scoreText: () {
                            final open =
                                progressProvider.getOpenAttemptForExercise(ex.id);
                            if (open != null) {
                              return 'Dở ${open.answeredCount}/${open.totalItems > 0 ? open.totalItems : "?"}';
                            }
                            return isDone
                                ? (score != null ? '$score%' : 'Đạt')
                                : null;
                          }(),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ex.type.contains('roleplay')
                                    ? RoleplaySpeakingCandyFlow(exercise: ex)
                                    : (ex.type == 'speaking_situational'
                                        ? SituationalSpeakingScreen(exercise: ex)
                                        : SpeakingExerciseScreen(exercise: ex)),
                              ),
                            );
                            if (context.mounted) {
                              context
                                  .read<TopicProvider>()
                                  .loadTopicDetail(widget.topicId, silent: true);
                              context.read<ProgressProvider>().loadDashboard();
                            }
                          },
                        ),
                      );
                    })
                  else
                    _buildEmptyBox(
                      'Chưa có bài luyện nói nào trong bài học này.',
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyBox(String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6DEFA), width: 1.5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: kMute,
        ),
      ),
    );
  }

  Widget _buildSkillChip({
    required String label,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: isSelected ? Colors.white : kMute,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseCard({
    required String emoji,
    required String title,
    required String typeLabel,
    required bool isListening,
    required bool isCompleted,
    String? scoreText,
    required VoidCallback onTap,
  }) {
    final badgeBg = isListening ? kSkySoft : kPeachSoft;
    final badgeFg = isListening ? AppTheme.listen : kPeachDark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isCompleted ? const Color(0xFFF6FFFC) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isCompleted ? kMint : const Color(0xFFEAE2FA),
            width: isCompleted ? 2.2 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isCompleted
                  ? const Color(0xFFC8F3E6)
                  : const Color(0xFFEFE9FB),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isCompleted ? kMintSoft : badgeBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                if (isCompleted)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: kMint,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: badgeFg,
                          ),
                        ),
                      ),
                      if (isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: kMint,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            '✓ Đã làm',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isCompleted)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: kSunSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '⭐ ${scoreText ?? "Đạt"}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFB57600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Làm lại ↻',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: kMintDark,
                    ),
                  ),
                ],
              )
            else
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: badgeFg,
                  size: 22,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
