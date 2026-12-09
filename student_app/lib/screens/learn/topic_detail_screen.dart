import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/exercise_model.dart';
import '../../models/lesson_model.dart';
import '../../providers/topic_provider.dart';
import '../../providers/progress_provider.dart';
import 'lesson_exercises_screen.dart';
import 'listening_exercise_screen.dart';
import 'roleplay_speaking_candy_flow.dart';
import 'speaking_exercise_screen.dart';
import '../pathway/pathway_roadmap_screen.dart';

class TopicDetailScreen extends StatefulWidget {
  final String topicId;
  final int initialTab;

  const TopicDetailScreen({
    super.key,
    required this.topicId,
    this.initialTab = 0,
  });

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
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

  int? _selectedTabVal; // 0: Học theo lộ trình, 1: Học tự chọn
  int? _customSkillFilterVal; // 0: Tất cả, 1: Luyện nghe, 2: Luyện nói

  int get _selectedTab => _selectedTabVal ?? 0;
  set _selectedTab(int val) => _selectedTabVal = val;

  int get _customSkillFilter => _customSkillFilterVal ?? 0;
  set _customSkillFilter(int val) => _customSkillFilterVal = val;

  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TopicProvider>().loadTopicDetail(widget.topicId);
      context.read<ProgressProvider>().loadDashboard();
    });
    // Tự động đồng bộ ngầm mỗi 12 giây để nội dung mới từ Admin hiện lên ngay mà không cần thoát ra vào lại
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

  @override
  void didUpdateWidget(covariant TopicDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab;
    }
  }

  String _getTopicImage(int order) {
    switch (order) {
      case 1:
        return 'assets/images/cover_intro.jpg';
      case 2:
        return 'assets/images/cover_studio.jpg';
      case 3:
        return 'assets/images/cover_building.jpg';
      case 4:
      default:
        return 'assets/images/cover_presentation.jpg';
    }
  }

  void _openCandySummarySheet({
    required BuildContext context,
    required String topicTitle,
    required String topicTitleVi,
    required String topicOrder,
    required int completedCount,
    required int totalCount,
    ExerciseModel? blankExercise,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _CandyTopicSummarySheet(
        topicTitle: topicTitle,
        topicTitleVi: topicTitleVi,
        topicOrder: topicOrder,
        completedCount: completedCount,
        totalCount: totalCount,
        onRetryPractice: () {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ListeningExerciseScreen(
                exercise: blankExercise,
                prototypeLesson: PrototypeData.topic01Lessons.length > 2
                    ? PrototypeData.topic01Lessons[2]
                    : PrototypeData.topic01Lessons.first,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topicProvider = context.watch<TopicProvider>();
    final progressProvider = context.watch<ProgressProvider>();
    final rawBackendTopic = topicProvider.selectedTopic;
    final backendTopic =
        rawBackendTopic?.id == widget.topicId ? rawBackendTopic : null;

    final title = backendTopic?.title ?? 'Đang tải chủ đề...';
    final titleVi = backendTopic?.titleVi ?? '';
    final cefr = backendTopic?.cefrLevel ?? 'A1';
    final order = backendTopic?.order ?? 1;
    final orderFormatted = order < 10 ? '0$order' : '$order';
    final category = backendTopic?.categoryName ?? 'Tiếng Anh Kiến trúc';
    final imageAsset = _getTopicImage(order);

    final lessons = backendTopic?.lessons ?? const <LessonModel>[];
    final exercises = backendTopic?.exercises ?? [];
    final hasRealExercises = exercises.isNotEmpty;

    ExerciseModel? exGeneral;
    ExerciseModel? exMcq;
    ExerciseModel? exBlank;
    ExerciseModel? exWordOrder;
    ExerciseModel? exImageChoice;
    ExerciseModel? exShadowing;
    ExerciseModel? exRoleplay;

    if (hasRealExercises) {
      for (final e in exercises) {
        if ((e.type == 'listening_general' ||
                e.type == 'listening_overview') &&
            exGeneral == null) {
          exGeneral = e;
        } else if (e.type == 'listening_mcq' && exMcq == null) {
          exMcq = e;
        } else if ((e.type == 'listening_fill_blank' ||
                e.type == 'listening_blank') &&
            exBlank == null) {
          exBlank = e;
        } else if (e.type == 'listening_word_order' && exWordOrder == null) {
          exWordOrder = e;
        } else if (e.type == 'listening_image_choice' &&
            exImageChoice == null) {
          exImageChoice = e;
        } else if (e.type == 'speaking_roleplay' && exRoleplay == null) {
          exRoleplay = e;
        } else if ((e.type == 'speaking_shadowing' || e.isSpeaking) &&
            exShadowing == null) {
          exShadowing = e;
        }
      }
      exGeneral ??= exercises.firstWhere(
        (e) => e.isListening,
        orElse: () => exercises.first,
      );
      exMcq ??= exercises.firstWhere(
        (e) => e.id != exGeneral?.id && e.isListening,
        orElse: () =>
            exercises.length > 1 ? exercises[1] : exercises.first,
      );
      exBlank ??= exercises.firstWhere(
        (e) =>
            e.id != exGeneral?.id &&
            e.id != exMcq?.id &&
            e.isListening,
        orElse: () =>
            exercises.length > 2 ? exercises[2] : exercises.first,
      );
      exShadowing ??= exercises.firstWhere(
        (e) => e.type == 'speaking_shadowing' || e.isSpeaking,
        orElse: () => exercises.last,
      );
    }

    final fallbackWordOrder = exWordOrder ??
        ExerciseModel(
          id: '7fb05533-a889-4452-bb23-cddf88c2ebde',
          topicId: widget.topicId,
          title: 'Nghe và sắp xếp thứ tự từ - Cầu Rồng & Sông Hàn',
          type: 'listening_word_order',
          instructions:
              'Nghe từng câu phát âm và sắp xếp các ô từ theo đúng thứ tự của câu.',
          level: 1,
          order: 4,
          audioUrl: exBlank?.audioUrl ?? exGeneral?.audioUrl,
          transcriptEn: exBlank?.transcriptEn ?? exGeneral?.transcriptEn,
          transcriptVi: exBlank?.transcriptVi ?? exGeneral?.transcriptVi,
          isDemo: false,
          questions: const [],
        );

    final fallbackImageChoice = exImageChoice ??
        ExerciseModel(
          id: '5fe4f2d7-62d6-43f6-ba81-e065338e7a1c',
          topicId: widget.topicId,
          title: 'Nghe và chọn hình - $title',
          type: 'listening_image_choice',
          instructions:
              'Lắng nghe từng câu mô tả kiến trúc Cầu Rồng và chọn bức hình khớp nhất.',
          level: 1,
          order: 5,
          audioUrl: exBlank?.audioUrl ?? exGeneral?.audioUrl,
          transcriptEn: exBlank?.transcriptEn ?? exGeneral?.transcriptEn,
          transcriptVi: exBlank?.transcriptVi ?? exGeneral?.transcriptVi,
          isDemo: false,
          questions: const [],
        );

    final isNode1Done = exGeneral != null
        ? progressProvider.isExerciseCompleted(exGeneral.id)
        : false;
    final isNode2Done =
        exMcq != null ? progressProvider.isExerciseCompleted(exMcq.id) : false;
    final isNode3Done = exBlank != null
        ? progressProvider.isExerciseCompleted(exBlank.id)
        : false;
    final isNode4Done =
        progressProvider.isExerciseCompleted(fallbackWordOrder.id);
    final isNode5Done =
        progressProvider.isExerciseCompleted(fallbackImageChoice.id);
    final isNode6Done = exShadowing != null
        ? progressProvider.isExerciseCompleted(exShadowing.id)
        : false;
    final isNode7Done = exRoleplay != null
        ? progressProvider.isExerciseCompleted(exRoleplay.id)
        : false;

    int completedCount = 0;
    if (isNode1Done) completedCount++;
    if (isNode2Done) completedCount++;
    if (isNode3Done) completedCount++;
    if (isNode4Done) completedCount++;
    if (isNode5Done) completedCount++;
    if (isNode6Done) completedCount++;
    if (isNode7Done) completedCount++;

    int currentStage = 1;
    if (!isNode1Done) {
      currentStage = 1;
    } else if (!isNode2Done) {
      currentStage = 2;
    } else if (!isNode3Done) {
      currentStage = 3;
    } else if (!isNode4Done) {
      currentStage = 4;
    } else if (!isNode5Done) {
      currentStage = 5;
    } else if (!isNode6Done) {
      currentStage = 6;
    } else if (!isNode7Done) {
      currentStage = 7;
    } else {
      currentStage = 8;
    }

    return Scaffold(
      backgroundColor: kBg,
      body: RefreshIndicator(
        color: kGrape,
        onRefresh: () async {
          await context.read<TopicProvider>().loadTopicDetail(widget.topicId);
          if (context.mounted) {
            await context.read<ProgressProvider>().loadDashboard();
          }
        },
        child: Stack(
          children: [
            SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==================== 1. COMPACT CANDY HERO COVER ====================
                Stack(
                  children: [
                    SizedBox(
                      height: 238,
                      width: double.infinity,
                      child: Image.asset(
                        imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => Container(
                          color: kGrape,
                          child: const Icon(
                            Icons.architecture_rounded,
                            color: Colors.white,
                            size: 64,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 238,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0x551A152C),
                            Colors.transparent,
                            Color(0xD81A152C),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.35, 1.0],
                        ),
                      ),
                    ),

                    // Top Bar
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      left: 18,
                      right: 18,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 13),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(99),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    '🐉 Chủ đề #$orderFormatted',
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
                                  context
                                      .read<TopicProvider>()
                                      .loadTopicDetail(widget.topicId);
                                  context
                                      .read<ProgressProvider>()
                                      .loadDashboard();
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    shape: BoxShape.circle,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black26,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.refresh_rounded,
                                    color: kGrapeDark,
                                    size: 19,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Title & Tags on Cover
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 32,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: kSun,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  cefr,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF5B4100),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '🎓 $category',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            titleVi,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ==================== 2. CANDY BODY ====================
                Transform.translate(
                  offset: const Offset(0, -22),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: kBg,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(30)),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (topicProvider.isLoading &&
                            lessons.isEmpty &&
                            !hasRealExercises)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: CircularProgressIndicator(color: kGrape),
                            ),
                          )
                        else if (lessons.isNotEmpty)
                          _buildLessonsListView(
                            context: context,
                            topicTitle: title,
                            lessons: lessons,
                            allExercises: exercises,
                            progressProvider: progressProvider,
                          )
                        else
                          _buildElectiveStudyView(
                            context: context,
                            realExercises: exercises,
                            hasRealExercises: hasRealExercises,
                            progressProvider: progressProvider,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

        ],
        ),
      ),
    );
  }

  // ===========================================================================
  // DANH SÁCH BÀI HỌC TRONG CHỦ ĐỀ (CHỦ ĐỀ -> CHỌN BÀI HỌC -> BÀI LUYỆN TẬP)
  // ===========================================================================
  Widget _buildLessonsListView({
    required BuildContext context,
    required String topicTitle,
    required List<LessonModel> lessons,
    required List<ExerciseModel> allExercises,
    required ProgressProvider progressProvider,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: kGrapeSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('📚', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Chọn bài học',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: kGrapeSoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                'Đã mở ${lessons.where((l) => l.isUnlocked).length}/${lessons.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: kGrapeDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...lessons.map((lesson) {
          final isLocked = !lesson.isUnlocked;
          final lessonExercises = lesson.exercises.isNotEmpty
              ? lesson.exercises
              : allExercises.where((e) => e.lessonId == lesson.id).toList();
          final listenCount =
              lessonExercises.where((e) => e.isListening).length;
          final speakCount = lessonExercises.where((e) => e.isSpeaking).length;
          final doneCount = lessonExercises
              .where((e) => progressProvider.isExerciseCompleted(e.id))
              .length;
          final totalCount = lessonExercises.length;
          final isAllDone = !isLocked && totalCount > 0 && doneCount == totalCount;
          final orderStr =
              lesson.order < 10 ? '0${lesson.order}' : '${lesson.order}';

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () async {
                if (isLocked) {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (sheetCtx) => Container(
                      padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6DEFA),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text('🔒', style: TextStyle(fontSize: 44)),
                          const SizedBox(height: 10),
                          Text(
                            'Bài $orderStr đang khóa',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            lesson.lockReason ??
                                'Hãy hoàn thành bài trước ở Học theo lộ trình hoặc vượt qua bài Thi vượt để mở khóa ôn tập tự chọn.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: kMute,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(sheetCtx).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PathwayRoadmapScreen(
                                      topicId: widget.topicId,
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kGrape,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text(
                                'Sang Học theo lộ trình →',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                  return;
                }
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LessonExercisesScreen(
                      topicId: widget.topicId,
                      topicTitle: topicTitle,
                      lesson: lesson,
                    ),
                  ),
                );
                if (context.mounted) {
                  context
                      .read<TopicProvider>()
                      .loadTopicDetail(widget.topicId, silent: true);
                  context.read<ProgressProvider>().loadDashboard();
                }
              },
              child: Opacity(
                opacity: isLocked ? 0.68 : 1.0,
                child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: isLocked
                      ? const Color(0xFFF6F4FB)
                      : isAllDone
                          ? const Color(0xFFF6FFFC)
                          : Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isLocked
                        ? const Color(0xFFE2DCF2)
                        : isAllDone
                            ? kMint
                            : const Color(0xFFE6DEFA),
                    width: isAllDone ? 2.2 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isLocked
                          ? const Color(0xFFEBE6F7)
                          : isAllDone
                              ? const Color(0xFFC8F3E6)
                              : const Color(0xFFEDE6FA),
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isLocked
                              ? const [Color(0xFFC7C0DA), Color(0xFFA9A1C2)]
                              : isAllDone
                                  ? const [Color(0xFF4BE0C3), kMint]
                                  : const [Color(0xFFA084FF), kGrape],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: (isLocked
                                    ? const Color(0xFF8F87A8)
                                    : isAllDone
                                        ? kMintDark
                                        : kGrapeDark)
                                .withValues(alpha: 0.35),
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: isLocked
                            ? const Icon(
                                Icons.lock_rounded,
                                color: Colors.white,
                                size: 24,
                              )
                            : isAllDone
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  )
                                : Text(
                                    orderStr,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: kGrapeSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  'Bài $orderStr · ${lesson.cefrLevel}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: kGrapeDark,
                                  ),
                                ),
                              ),
                              if (isLocked)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECE8F7),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    '🔒 Cần mở ở Lộ trình',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: kMute,
                                    ),
                                  ),
                                )
                              else if (isAllDone)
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
                                    '✓ Hoàn thành',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              else if (doneCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kMintSoft,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'Đã làm $doneCount/$totalCount',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: kMintDark,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lesson.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                              height: 1.25,
                            ),
                          ),
                          if (lesson.titleVi != null &&
                              lesson.titleVi!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              lesson.titleVi!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: kGrapeDark,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: kSkySoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '🎧 $listenCount bài nghe',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.listen,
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
                                  color: kPeachSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '🎙️ $speakCount bài nói',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: kPeachDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: Container(
                                    height: 7,
                                    color: const Color(0xFFECE6FB),
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: totalCount > 0
                                          ? (doneCount / totalCount)
                                              .clamp(0.0, 1.0)
                                          : 0.0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: isAllDone
                                                ? const [
                                                    kMint,
                                                    Color(0xFF56DFC4),
                                                  ]
                                                : const [kGrape, kMint],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$doneCount/$totalCount',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: isAllDone
                                      ? kMintDark
                                      : (doneCount > 0 ? kGrapeDark : kMute),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isLocked
                            ? const Color(0xFFECE8F7)
                            : isAllDone
                                ? kMintSoft
                                : kGrapeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isLocked ? Icons.lock_rounded : Icons.arrow_forward_rounded,
                        color: isLocked
                            ? kMute
                            : isAllDone
                                ? kMintDark
                                : kGrapeDark,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ===========================================================================
  // CANDY 3D ROADMAP NODE TILE (GỌN NHẸ, ÍT CHỮ, TƯƠNG TÁC CAO)
  // ===========================================================================
  Widget _buildCandyRoadmapTile({
    required int nodeNumber,
    required String emoji,
    required Color emojiBg,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLast,
    required String title,
    required String tagText,
    String? scoreText,
    required VoidCallback onTap,
  }) {
    final dotBg = isCompleted
        ? kMint
        : (isCurrent ? kGrape : Colors.white);
    final dotBorder = isCompleted
        ? kMintDark
        : (isCurrent ? kGrapeDark : const Color(0xFFDDD5F3));

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 42,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!isLast)
                  Positioned(
                    top: 24,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      color: isCompleted ? kMint : const Color(0xFFE4DDF7),
                    ),
                  ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: dotBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotBorder, width: 2.2),
                    boxShadow: [
                      BoxShadow(
                        color: dotBorder.withValues(alpha: 0.35),
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          )
                        : Text(
                            '$nodeNumber',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: isCurrent ? Colors.white : kMute,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isCurrent
                          ? kGrape
                          : (isCompleted
                              ? kMint.withValues(alpha: 0.5)
                              : const Color(0xFFEAE3FA)),
                      width: isCurrent ? 2.5 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isCurrent
                            ? const Color(0xFFD9CCFA)
                            : const Color(0xFFEFE9FB),
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: emojiBg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            emoji,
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
                              title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCurrent ? kGrapeSoft : kBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    tagText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isCurrent ? kGrapeDark : kMute,
                                    ),
                                  ),
                                ),
                                if (isCurrent) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kSunSoft,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Đang học ✨',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF7A5200),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (scoreText != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: kMintSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            scoreText,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: kMintDark,
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isCurrent ? kGrape : kGrapeSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: isCurrent ? Colors.white : kGrape,
                            size: 20,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // HỌC TỰ CHỌN CANDY 3D (GỌN NHẸ, THẺ 3D TRỰC QUAN)
  // ===========================================================================
  Widget _buildElectiveStudyView({
    required BuildContext context,
    required List<ExerciseModel> realExercises,
    required bool hasRealExercises,
    required ProgressProvider progressProvider,
  }) {
    final listeningReal = realExercises.where((e) => e.isListening).toList();
    final speakingReal = realExercises.where((e) => e.isSpeaking).toList();
    final totalListening = listeningReal.length;
    final totalSpeaking = speakingReal.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filter Bar Candy 3D dàn đều 3 cột (không bị cắt chữ)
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
                child: _buildCustomSkillChip(
                  label: '✨ Tất cả (${totalListening + totalSpeaking})',
                  isSelected: _customSkillFilter == 0,
                  color: kGrape,
                  onTap: () => setState(() => _customSkillFilter = 0),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildCustomSkillChip(
                  label: '🎧 Nghe ($totalListening)',
                  isSelected: _customSkillFilter == 1,
                  color: AppTheme.listen,
                  onTap: () => setState(() => _customSkillFilter = 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildCustomSkillChip(
                  label: '🎙️ Nói ($totalSpeaking)',
                  isSelected: _customSkillFilter == 2,
                  color: AppTheme.speak,
                  onTap: () => setState(() => _customSkillFilter = 2),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_customSkillFilter != 2) ...[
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
          if (listeningReal.isNotEmpty)
            ...listeningReal.map((ex) {
              final isDone = progressProvider.isExerciseCompleted(ex.id);
              final score = progressProvider.getExercisePercent(ex.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildCandyElectiveCard(
                  emoji: _getExerciseEmoji(ex.type),
                  title: ex.title,
                  typeLabel: _getExerciseTypeLabel(ex.type),
                  isListening: true,
                  isCompleted: isDone,
                  scoreText:
                      isDone ? (score != null ? '$score%' : 'Đạt') : null,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ListeningExerciseScreen(exercise: ex),
                      ),
                    );
                    if (context.mounted) {
                      context.read<TopicProvider>().loadTopicDetail(widget.topicId);
                      context.read<ProgressProvider>().loadDashboard();
                    }
                  },
                ),
              );
            })
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE6DEFA), width: 1.5),
              ),
              child: const Text(
                'Chưa có bài luyện nghe nào được công bố trong chủ đề này.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kMute,
                ),
              ),
            ),
        ],

        if (_customSkillFilter == 0) const SizedBox(height: 14),

        if (_customSkillFilter != 1) ...[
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
          if (speakingReal.isNotEmpty)
            ...speakingReal.map((ex) {
              final isDone = progressProvider.isExerciseCompleted(ex.id);
              final score = progressProvider.getExercisePercent(ex.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildCandyElectiveCard(
                  emoji: _getExerciseEmoji(ex.type),
                  title: ex.title,
                  typeLabel: _getExerciseTypeLabel(ex.type),
                  isListening: false,
                  isCompleted: isDone,
                  scoreText:
                      isDone ? (score != null ? '$score%' : 'Đạt') : null,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ex.type.contains('roleplay')
                            ? RoleplaySpeakingCandyFlow(exercise: ex)
                            : SpeakingExerciseScreen(exercise: ex),
                      ),
                    );
                    if (context.mounted) {
                      context.read<TopicProvider>().loadTopicDetail(widget.topicId);
                      context.read<ProgressProvider>().loadDashboard();
                    }
                  },
                ),
              );
            })
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE6DEFA), width: 1.5),
              ),
              child: const Text(
                'Chưa có bài luyện nói nào được công bố trong chủ đề này.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kMute,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildCustomSkillChip({
    required String label,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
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

  String _getExerciseEmoji(String type) {
    switch (type) {
      case 'listening_general':
      case 'listening_overview':
        return '🎧';
      case 'listening_mcq':
        return '✨';
      case 'listening_fill_blank':
      case 'listening_blank':
        return '🧲';
      case 'listening_word_order':
        return '🧩';
      case 'listening_image_choice':
        return '🖼️';
      case 'speaking_roleplay':
        return '💬';
      default:
        return '🎙️';
    }
  }

  String _getExerciseTypeLabel(String type) {
    switch (type) {
      case 'listening_general':
      case 'listening_overview':
        return 'Nghe tổng quát';
      case 'listening_mcq':
        return 'Nghe trắc nghiệm';
      case 'listening_fill_blank':
      case 'listening_blank':
        return 'Nghe điền từ';
      case 'listening_word_order':
        return 'Nghe & sắp xếp từ';
      case 'listening_image_choice':
        return 'Nghe chọn hình';
      case 'speaking_shadowing':
        return 'Shadowing 3 bước';
      case 'speaking_guided':
        return 'Nói câu mẫu';
      case 'speaking_roleplay':
        return 'Đối thoại Chat A–B';
      case 'speaking_situational':
        return 'Nói tình huống';
      default:
        if (type.startsWith('listening')) return 'Luyện nghe';
        if (type.startsWith('speaking')) return 'Luyện nói';
        return 'Thực hành';
    }
  }

  Widget _buildCandyElectiveCard({
    required String emoji,
    required String title,
    required String typeLabel,
    required bool isListening,
    required bool isCompleted,
    String? scoreText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isCompleted ? const Color(0xFFF3FDF9) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isCompleted ? kMint : const Color(0xFFE8E0FA),
            width: isCompleted ? 2.2 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isCompleted
                  ? const Color(0xFFCCF1E5)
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
                    color: isCompleted
                        ? kMintSoft
                        : (isListening ? kSkySoft : kPeachSoft),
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
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: isListening ? kSkySoft : kPeachSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: isListening
                                ? const Color(0xFF1E70B8)
                                : kPeachDark,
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
                            borderRadius: BorderRadius.circular(8),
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
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isCompleted)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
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
                        color: Color(0xFF7A5200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Làm lại ↻',
                    style: TextStyle(
                      fontSize: 10.5,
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
                  color: isListening ? kSkySoft : kPeachSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: isListening ? const Color(0xFF1E70B8) : kPeachDark,
                  size: 22,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// CANDY 3-STAR TOPIC SUMMARY SHEET (GỌN NHẸ, TRỰC QUAN, ÍT CHỮ)
// ===========================================================================
class _CandyTopicSummarySheet extends StatelessWidget {
  final String topicTitle;
  final String topicTitleVi;
  final String topicOrder;
  final int completedCount;
  final int totalCount;
  final VoidCallback onRetryPractice;

  const _CandyTopicSummarySheet({
    required this.topicTitle,
    required this.topicTitleVi,
    required this.topicOrder,
    required this.completedCount,
    required this.totalCount,
    required this.onRetryPractice,
  });

  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: const BoxDecoration(
        color: Color(0xFFFBF9FF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: const Color(0xFFE2DAF7),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('⭐', style: TextStyle(fontSize: 30)),
              SizedBox(width: 6),
              Text('⭐', style: TextStyle(fontSize: 40)),
              SizedBox(width: 6),
              Text('⭐', style: TextStyle(fontSize: 30)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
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
                        child: Text('🦉', style: TextStyle(fontSize: 42)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Chủ đề #$topicOrder · $topicTitle',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Đã hoàn thành $completedCount/$totalCount chặng 🎉',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: kGrapeDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _MiniKeywordPill('Dragon Bridge'),
              _MiniKeywordPill('steel dragon'),
              _MiniKeywordPill('fire & water'),
              _MiniKeywordPill('Han River'),
              _MiniKeywordPill('swing bridge'),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF52DDC2), kMint],
                ),
                boxShadow: const [
                  BoxShadow(color: kMintDark, offset: Offset(0, 5)),
                ],
              ),
              child: const Center(
                child: Text(
                  'Tiếp tục hành trình ✨',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetryPractice,
            child: const Text(
              '↺ Ôn nhanh từ vựng chủ đề',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: kGrapeDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniKeywordPill extends StatelessWidget {
  final String text;
  const _MiniKeywordPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF8F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '🔑 $text',
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1FA98F),
        ),
      ),
    );
  }
}
