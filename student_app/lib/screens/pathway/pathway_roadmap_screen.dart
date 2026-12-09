import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pathway_models.dart';
import '../../models/topic_model.dart';
import '../../providers/pathway_provider.dart';
import '../../providers/topic_provider.dart';
import 'pathway_challenge_screen.dart';
import 'pathway_lesson_screen.dart';

class PathwayRoadmapScreen extends StatefulWidget {
  final String topicId;
  final bool embedded;

  const PathwayRoadmapScreen({
    super.key,
    required this.topicId,
    this.embedded = false,
  });

  @override
  State<PathwayRoadmapScreen> createState() => _PathwayRoadmapScreenState();
}

class _PathwayRoadmapScreenState extends State<PathwayRoadmapScreen>
    with SingleTickerProviderStateMixin {
  // Candy Pastel 3D Palette (đồng bộ HomeScreen & LearnScreen)
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunDark = Color(0xFFE9A91B);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  AnimationController? _floatCtrl;
  bool _ctaPressed = false;

  AnimationController _ensureFloatCtrl() {
    return _floatCtrl ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat(reverse: true);
  }

  @override
  void initState() {
    super.initState();
    _ensureFloatCtrl();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reloadAll();
    });
  }

  @override
  void dispose() {
    _floatCtrl?.dispose();
    super.dispose();
  }

  Future<void> _reloadAll() async {
    final p = context.read<PathwayProvider>();
    final tp = context.read<TopicProvider>();
    await tp.loadTopics();
    final ids = tp.topics.map((t) => t.id).toList();
    if (ids.isEmpty && widget.topicId.isNotEmpty) {
      ids.add(widget.topicId);
    }
    await Future.wait([
      p.loadAllTopicPathways(ids),
      p.loadReviewList(),
    ]);
  }

  Future<void> _openLesson(
    PathwayLessonSummary lesson, {
    bool forceLocked = false,
    String? lockReason,
  }) async {
    if (forceLocked || !lesson.isUnlocked) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: kInk,
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          content: Row(
            children: [
              const Text('🔒 ', style: TextStyle(fontSize: 18)),
              Expanded(
                child: Text(
                  lockReason ?? 'Hoàn thành bài trước hoặc Thi vượt để mở nhé!',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PathwayLessonScreen(lessonId: lesson.id)),
    );
    if (changed == true) await _reloadAll();
  }

  Future<void> _openChallenge(PathwayLessonSummary lesson) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PathwayChallengeScreen(lessonId: lesson.id)),
    );
    if (changed == true) await _reloadAll();
  }

  void _showReviewSheet(List<ReviewLessonItem> items) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        decoration: const BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFDCD3F5),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: kSunSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(child: Text('📌', style: TextStyle(fontSize: 20))),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Danh sách cần ôn',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kSun,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${items.length} bài',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF5B4100),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 26),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFEBE4FA), width: 2),
                ),
                child: const Column(
                  children: [
                    Text('🌟', style: TextStyle(fontSize: 38)),
                    SizedBox(height: 8),
                    Text(
                      'Chưa có bài cần ôn!',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk),
                    ),
                  ],
                ),
              )
            else
              ...items.map((item) => GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PathwayLessonScreen(lessonId: item.lessonId),
                        ),
                      ).then((_) => _reloadAll());
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: kSun, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Color(0xFFF6E3A8), offset: Offset(0, 4)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: kSunSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(child: Text('📖', style: TextStyle(fontSize: 22))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.titleVi,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                    color: kInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    _miniBadge('🎧 ${item.listeningBestPercent}%', kGrapeSoft, kGrapeDark),
                                    const SizedBox(width: 6),
                                    _miniBadge(
                                      '🎙️ ${item.speakingBestTierLabel ?? "Chưa đạt"}',
                                      kPeachSoft,
                                      kPeachDark,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.play_circle_fill_rounded, color: kGrape, size: 30),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PathwayProvider>();
    final topicProvider = context.watch<TopicProvider>();
    final allPathways = provider.allTopicPathways.isNotEmpty
        ? provider.allTopicPathways
        : (provider.topicPathway != null ? [provider.topicPathway!] : <PathwayTopicData>[]);

    if (provider.isLoading && allPathways.isEmpty) {
      return const Scaffold(
        backgroundColor: kBg,
        body: Center(child: CircularProgressIndicator(color: kGrape)),
      );
    }

    if (allPathways.isEmpty) {
      return Scaffold(
        backgroundColor: kBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🗺️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 10),
              Text(
                provider.errorMessage ?? 'Chưa tải được lộ trình',
                style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _reloadAll,
                style: ElevatedButton.styleFrom(backgroundColor: kGrape),
                child: const Text('Tải lại'),
              ),
            ],
          ),
        ),
      );
    }

    // Tổng tiến độ và sao trên toàn bộ các chủ đề lộ trình
    final totalAllLessons =
        allPathways.fold<int>(0, (sum, t) => sum + t.lessons.length);
    final completedAllLessons =
        allPathways.fold<int>(0, (sum, t) => sum + t.completedLessons);
    final totalStars = allPathways.fold<int>(
      0,
      (sum, t) => sum + t.lessons.fold<int>(0, (s, l) => s + l.stars),
    );

    final primaryTopic = allPathways.first;
    final headerSummaryData = PathwayTopicData(
      topicId: primaryTopic.topicId,
      title: primaryTopic.title,
      titleVi: primaryTopic.titleVi,
      description: primaryTopic.description,
      cefrLevel: primaryTopic.cefrLevel,
      totalLessons: totalAllLessons,
      completedLessons: completedAllLessons,
      reviewCount: provider.reviewList.length,
      lessons: primaryTopic.lessons,
    );

    // Xác định trạng thái mở khóa của từng chủ đề (Chủ đề 1 luôn mở; Chủ đề k mở khi xong Chủ đề k-1)
    final topicUnlockedFlags = <bool>[];
    for (int i = 0; i < allPathways.length; i++) {
      if (i == 0) {
        topicUnlockedFlags.add(true);
      } else {
        final prev = allPathways[i - 1];
        final prevDone =
            prev.lessons.isNotEmpty && prev.completedLessons >= prev.lessons.length;
        topicUnlockedFlags.add(topicUnlockedFlags[i - 1] && prevDone);
      }
    }

    // Tìm bài học đang mở tiếp theo trên toàn bộ lộ trình cho nút CTA nổi
    PathwayLessonSummary? currentLesson;
    for (int i = 0; i < allPathways.length; i++) {
      if (!topicUnlockedFlags[i]) break;
      final lessons = allPathways[i].lessons;
      final active = lessons.where((l) => l.isUnlocked && !l.isPassed).firstOrNull;
      if (active != null) {
        currentLesson = active;
        break;
      }
      if (lessons.isNotEmpty) {
        currentLesson = lessons.first;
      }
    }

    final body = Container(
      decoration: const BoxDecoration(
        color: kBg,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFDFBFF),
            Color(0xFFF6F1FF),
            Color(0xFFFFF7FB),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Các vầng sáng pastel dịu nhẹ phía nền tạo chiều sâu dễ chịu cho mắt
          Positioned(
            top: 90,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kGrape.withValues(alpha: 0.09),
                      kGrape.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 380,
            left: -70,
            child: IgnorePointer(
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kMint.withValues(alpha: 0.08),
                      kMint.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 110,
            right: -50,
            child: IgnorePointer(
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kPeach.withValues(alpha: 0.09),
                      kPeach.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            children: [
              _buildCandyTopBar(
                headerSummaryData,
                provider.reviewList,
                totalStars: totalStars,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: kGrape,
                  onRefresh: _reloadAll,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 128),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      for (int tIdx = 0; tIdx < allPathways.length; tIdx++) ...[
                        if (tIdx > 0 &&
                            allPathways[tIdx].cefrLevel !=
                                allPathways[tIdx - 1].cefrLevel) ...[
                          _buildCefrFloorDivider(
                            allPathways[tIdx].cefrLevel,
                            isUnlocked: topicUnlockedFlags[tIdx],
                          ),
                          const SizedBox(height: 16),
                        ],
                        _buildTopicBannerCard(
                          allPathways[tIdx],
                          topicNumber: tIdx + 1,
                          isUnlocked: topicUnlockedFlags[tIdx],
                          topicMeta: topicProvider.topics
                              .where((t) => t.id == allPathways[tIdx].topicId)
                              .firstOrNull,
                        ),
                        const SizedBox(height: 10),
                        if (allPathways[tIdx].lessons.isEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 24),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFE6DEFA),
                                width: 1.8,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Chủ đề này chưa có bài học lộ trình',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: kMute,
                                ),
                              ),
                            ),
                          )
                        else ...[
                          _buildWindingTrail(
                            allPathways[tIdx],
                            topicUnlocked: topicUnlockedFlags[tIdx],
                            topicNumber: tIdx + 1,
                          ),
                          const SizedBox(height: 22),
                        ],
                      ],
                      // Nhãn tầng tiếp theo phía cuối lộ trình (phong cách kiến trúc)
                      _buildCefrFloorDivider(
                        'A2',
                        subtitle: 'KHUNG KẾT CẤU',
                        isUnlocked: false,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (widget.embedded) return body;

    final ctaLessonTitle = currentLesson != null
        ? (currentLesson.titleVi.contains('·')
            ? currentLesson.titleVi.split('·').last.trim()
            : currentLesson.titleVi)
        : '';

    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        children: [
          body,
          // Lớp mờ đáy nhẹ nhàng để nút CTA nổi tách bạch mà không che gắt nội dung
          if (currentLesson != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: MediaQuery.of(context).padding.bottom + 94,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        kBg.withValues(alpha: 0.0),
                        const Color(0xFFFDFBFF).withValues(alpha: 0.92),
                        const Color(0xFFFDFBFF),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Floating 3D Pressable Bottom CTA
          if (currentLesson != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).padding.bottom + 14,
              child: GestureDetector(
                onTapDown: (_) => setState(() => _ctaPressed = true),
                onTapUp: (_) {
                  setState(() => _ctaPressed = false);
                  _openLesson(currentLesson!);
                },
                onTapCancel: () => setState(() => _ctaPressed = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 110),
                  transform: Matrix4.translationValues(0, _ctaPressed ? 4 : 0, 0),
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF9C7EFF), kGrape, Color(0xFF7652EE)],
                    ),
                    boxShadow: _ctaPressed
                        ? []
                        : [
                            const BoxShadow(
                              color: Color(0xFF5A3FCB),
                              offset: Offset(0, 5),
                            ),
                            BoxShadow(
                              color: kGrape.withValues(alpha: 0.28),
                              blurRadius: 18,
                              offset: const Offset(0, 10),
                            ),
                          ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          ctaLessonTitle.isNotEmpty
                              ? 'Học tiếp · Bài ${currentLesson.lessonOrder}: $ctaLessonTitle'
                              : 'Học tiếp · Bài ${currentLesson.lessonOrder}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Thanh phân tầng CEFR (VD: 🔒 TẦNG A2 · KHUNG KẾT CẤU --------)
  Widget _buildCefrFloorDivider(
    String cefr, {
    String? subtitle,
    required bool isUnlocked,
  }) {
    final label = subtitle != null
        ? 'TẦNG $cefr · $subtitle'
        : 'TẦNG $cefr';
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isUnlocked ? kGrapeSoft : const Color(0xFFF1EEF9),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isUnlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                size: 14,
                color: isUnlocked ? kGrapeDark : const Color(0xFF8C86A8),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                  color: isUnlocked ? kGrapeDark : const Color(0xFF8C86A8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (_, c) {
              final dashCount = (c.maxWidth / 8).floor().clamp(4, 40);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  dashCount,
                  (_) => Container(
                    width: 4,
                    height: 1.5,
                    color: const Color(0xFFDDD7EE),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Thẻ Banner Chủ đề (Mở khóa = pastel rực rỡ · Khóa = thẻ lavender nhạt kèm ổ khóa giống thiết kế)
  Widget _buildTopicBannerCard(
    PathwayTopicData data, {
    required int topicNumber,
    required bool isUnlocked,
    TopicModel? topicMeta,
  }) {
    if (!isUnlocked) {
      return GestureDetector(
        onTap: () {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: kInk,
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              content: Row(
                children: [
                  const Text('🔒 ', style: TextStyle(fontSize: 18)),
                  Expanded(
                    child: Text(
                      'Hoàn thành Chủ đề ${topicNumber - 1} để mở khóa Chủ đề $topicNumber nhé!',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F0FA),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5DFF5), width: 1.6),
          ),
          child: Row(
            children: [
              // Ảnh thu nhỏ trắng đen nhẹ bên trái
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Color(0xFFD8D4E6),
                    BlendMode.saturation,
                  ),
                  child: Container(
                    width: 56,
                    height: 56,
                    color: Colors.white,
                    child: Image.asset(
                      topicNumber % 2 == 0
                          ? 'assets/images/cover_studio.jpg'
                          : 'assets/images/cover_intro.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.architecture_rounded,
                        color: kMute,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CHỦ ĐỀ $topicNumber',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: Color(0xFF7B7696),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF4A4665),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Mở khi xong Chủ đề ${topicNumber - 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8C87A6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE6E0F4),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: Color(0xFF8C87A6),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Chủ đề đang mở khóa — Hero Card nổi bật, truyền cảm hứng học tập
    final bool isTopicDone =
        data.lessons.isNotEmpty && data.completedLessons >= data.lessons.length;
    final double topicProgress = data.lessons.isNotEmpty
        ? (data.completedLessons / data.lessons.length).clamp(0.0, 1.0)
        : 0.0;
    final String viSubtitle =
        data.titleVi.isNotEmpty ? data.titleVi : (topicMeta?.titleVi ?? '');

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: isTopicDone
              ? const [Color(0xFF23BC9E), Color(0xFF47D8BC)]
              : const [Color(0xFF7B5BF5), Color(0xFFA085FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: (isTopicDone ? kMintDark : kGrapeDark).withValues(alpha: 0.34),
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: (isTopicDone ? kMint : kGrape).withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Vòng tròn trang trí tinh tế ở nền thẻ
            Positioned(
              right: -24,
              top: -28,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
            Positioned(
              right: 40,
              bottom: -36,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Mascot nổi nhẹ bên trái
                      AnimatedBuilder(
                        animation: _ensureFloatCtrl(),
                        builder: (_, child) => Transform.translate(
                          offset: Offset(0, -3 * _ensureFloatCtrl().value),
                          child: child,
                        ),
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/mascot.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Text('🦉', style: TextStyle(fontSize: 28)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    isTopicDone
                                        ? '✓ CHỦ ĐỀ $topicNumber · HOÀN THÀNH'
                                        : 'CHỦ ĐỀ $topicNumber · ĐANG HỌC',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    data.cefrLevel,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11.5,
                                      color: isTopicDone ? kMintDark : kGrapeDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              data.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.15,
                              ),
                            ),
                            if (viSubtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                viSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Thanh tiến độ gọn ngay bên trong thẻ chủ đề
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            height: 7,
                            color: Colors.white.withValues(alpha: 0.24),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: topicProgress,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isTopicDone ? Colors.white : kSun,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${data.completedLessons}/${data.lessons.length} bài',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCandyTopBar(
    PathwayTopicData data,
    List<ReviewLessonItem> reviewItems, {
    int totalStars = 0,
  }) {
    final ratio = data.totalLessons > 0
        ? (data.completedLessons / data.totalLessons).clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final String motivationText = pct >= 100
        ? 'Xuất sắc! Bạn đã chinh phục trọn bộ lộ trình 🏆'
        : pct > 0
            ? 'Tuyệt vời! Bạn đã đi được $pct% chặng đường 🚀'
            : 'Mỗi ngày 1 bài ngắn để tiến bộ thật nhẹ nhàng ✨';

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        widget.embedded ? 12 : MediaQuery.of(context).padding.top + 10,
        18,
        14,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: kGrape.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!widget.embedded)
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5DCFA),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.chevron_left_rounded,
                      color: kInk,
                      size: 24,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'Lộ trình học',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                            data.cefrLevel,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      motivationText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: kMute,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Huy hiệu sao tích lũy
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: kSunSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: kSun.withValues(alpha: 0.6),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: kSunDark, size: 16),
                    const SizedBox(width: 3),
                    Text(
                      '$totalStars',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF7A5200),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Nút danh sách cần ôn
              GestureDetector(
                onTap: () => _showReviewSheet(reviewItems),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: reviewItems.isNotEmpty ? kPeachSoft : const Color(0xFFF4F0FD),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: reviewItems.isNotEmpty
                          ? kPeach.withValues(alpha: 0.6)
                          : const Color(0xFFE5DCFA),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bookmark_rounded,
                        size: 15,
                        color: reviewItems.isNotEmpty ? kPeachDark : kGrapeDark,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${reviewItems.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          color: reviewItems.isNotEmpty ? kPeachDark : kGrapeDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          // Thanh tiến độ tổng với gradient mượt
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 9,
                    color: const Color(0xFFEEE8FA),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [kMint, kGrape],
                          ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${data.completedLessons}/${data.totalLessons} bài',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: kGrapeDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWindingTrail(
    PathwayTopicData data, {
    required bool topicUnlocked,
    required int topicNumber,
  }) {
    final lessons = data.lessons;
    // Tổng số nút = các bài học + 1 nút Cúp "Kiểm tra chủ đề" ở cuối chủ đề
    final int totalNodes = lessons.length + 1;
    final bool allLessonsPassed =
        topicUnlocked && lessons.isNotEmpty && lessons.every((l) => l.isPassed);
    final bool trophyUnlocked =
        topicUnlocked && lessons.isNotEmpty && lessons.last.isUnlocked;

    // Tính chính xác chiều cao phía trên & dưới tâm của từng nút để khoảng cách
    // giữa mọi bài học luôn đều nhau (uniformGap = 32px) và tuyệt đối không đè lên nhau.
    const double uniformGap = 32.0;
    const double topPad = 14.0;
    const double bottomPad = 18.0;

    final aboveCenters = <double>[];
    final belowCenters = <double>[];

    for (final lesson in lessons) {
      final bool isDone = topicUnlocked && lesson.isPassed;
      final bool isCur = topicUnlocked && lesson.isUnlocked && !lesson.isPassed;
      final bool hasChallenge = topicUnlocked && lesson.canChallenge;

      if (isCur) {
        // Badge "BẮT ĐẦU" (~28) + nửa vòng tròn 102 (51)
        aboveCenters.add(80.0);
        // Nửa vòng tròn (51) + khoảng cách (8) + thẻ tên (~54) + nút Thi vượt (~40 nếu có)
        belowCenters.add(113.0 + (hasChallenge ? 42.0 : 0.0));
      } else if (isDone) {
        // 3 sao (~22) + nửa vòng tròn 66 (33)
        aboveCenters.add(55.0);
        // Nửa vòng tròn (33) + khoảng cách (8) + thẻ tên (~54)
        belowCenters.add(95.0);
      } else {
        // Nút khóa: nửa vòng tròn 66 (33)
        aboveCenters.add(33.0);
        // Nửa vòng tròn (33) + khoảng cách (8) + 1 dòng tên bài (~20)
        belowCenters.add(61.0);
      }
    }
    // Nút Cúp "Kiểm tra chủ đề" ở cuối cùng
    aboveCenters.add(35.0);
    belowCenters.add(64.0);

    final yCenters = <double>[];
    for (int i = 0; i < totalNodes; i++) {
      if (i == 0) {
        yCenters.add(topPad + aboveCenters[0]);
      } else {
        yCenters.add(
          yCenters[i - 1] + belowCenters[i - 1] + uniformGap + aboveCenters[i],
        );
      }
    }

    final double totalHeight = yCenters.last + belowCenters.last + bottomPad;

    return SizedBox(
      height: totalHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          const double nodeWidth = 192.0;
          final double halfNode = nodeWidth / 2;
          // Đường uốn lượn mềm mại, đảm bảo vòng tròn luôn đồng tâm tuyệt đối với đường dẫn
          final pattern = [0.50, 0.66, 0.34, 0.54];
          final offsets = List.generate(totalNodes, (i) {
            final rawX = width * pattern[i % pattern.length];
            final safeX = rawX.clamp(halfNode, width - halfNode);
            return Offset(safeX, yCenters[i]);
          });

          final passedFlags = List<bool>.generate(totalNodes, (i) {
            if (!topicUnlocked) return false;
            if (i < lessons.length) return lessons[i].isPassed;
            return allLessonsPassed;
          });

          // Tìm vị trí bài đang mở để đặt Mascot cổ vũ gọn gàng bên cạnh (không đè lên nút)
          final activeIdx = topicUnlocked
              ? lessons.indexWhere((l) => l.isUnlocked && !l.isPassed)
              : -1;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              CustomPaint(
                size: Size(width, totalHeight),
                painter: _CandyTrailPainter(
                  points: offsets,
                  passedFlags: passedFlags,
                ),
              ),
              if (activeIdx >= 0) ...[
                Positioned(
                  left: offsets[activeIdx].dx > width * 0.52
                      ? 4
                      : (width - 92).clamp(4.0, width - 88),
                  top: offsets[activeIdx].dy - 48,
                  child: _buildMascotCheerleader(),
                ),
              ],
              ...List.generate(lessons.length, (i) {
                final lesson = lessons[i];
                final pt = offsets[i];
                return Positioned(
                  left: pt.dx - halfNode,
                  top: pt.dy - aboveCenters[i],
                  width: nodeWidth,
                  child: _buildStopNode(
                    lesson,
                    forceLocked: !topicUnlocked,
                    lockReason: !topicUnlocked
                        ? 'Hoàn thành Chủ đề ${topicNumber - 1} để mở khóa bài này nhé!'
                        : null,
                  ),
                );
              }),
              // Nút Cúp "Kiểm tra chủ đề" ở cuối mỗi chủ đề
              Positioned(
                left: offsets.last.dx - halfNode,
                top: offsets.last.dy - aboveCenters.last,
                width: nodeWidth,
                child: _buildTrophyNode(
                  data: data,
                  topicNumber: topicNumber,
                  topicUnlocked: topicUnlocked,
                  trophyUnlocked: trophyUnlocked,
                  allPassed: allLessonsPassed,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMascotCheerleader() {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ensureFloatCtrl(),
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -5 * _ensureFloatCtrl().value),
          child: child,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: kGrape.withValues(alpha: 0.25),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: kGrape.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Text(
                'Cố lên nhé! ✨',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: kGrapeDark,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: kGrape.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/mascot.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Text('🦉', style: TextStyle(fontSize: 28)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrophyNode({
    required PathwayTopicData data,
    required int topicNumber,
    required bool topicUnlocked,
    required bool trophyUnlocked,
    required bool allPassed,
  }) {
    final targetLesson = data.lessons.isNotEmpty ? data.lessons.last : null;
    final Color bgColor = allPassed
        ? kSunSoft
        : trophyUnlocked
            ? const Color(0xFFFFF6DB)
            : Colors.white;
    final Color borderColor = allPassed
        ? kSun
        : trophyUnlocked
            ? const Color(0xFFF3CF6B)
            : const Color(0xFFB5A6E0);
    final Color iconColor = allPassed || trophyUnlocked
        ? const Color(0xFFD99300)
        : const Color(0xFF736A96);

    return GestureDetector(
      onTap: () {
        if (!topicUnlocked) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: kInk,
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              content: Row(
                children: [
                  const Text('🔒 ', style: TextStyle(fontSize: 18)),
                  Expanded(
                    child: Text(
                      'Hoàn thành Chủ đề ${topicNumber - 1} để mở khóa kiểm tra Chủ đề $topicNumber nhé!',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          return;
        }
        if (!trophyUnlocked || targetLesson == null) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: kInk,
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              content: const Row(
                children: [
                  Text('🏆 ', style: TextStyle(fontSize: 18)),
                  Expanded(
                    child: Text(
                      'Hoàn thành các bài học trong chủ đề để mở khóa Kiểm tra chủ đề nhé!',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          return;
        }
        _openChallenge(targetLesson);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          trophyUnlocked
              ? Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: allPassed
                          ? const [Color(0xFFFFDE73), kSun]
                          : const [Color(0xFFFFF8DF), Color(0xFFFFECB3)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: kSunDark.withValues(alpha: 0.42),
                        offset: const Offset(0, 5),
                      ),
                      BoxShadow(
                        color: kSun.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    allPassed
                        ? Icons.emoji_events_rounded
                        : Icons.emoji_events_outlined,
                    color: allPassed ? Colors.white : iconColor,
                    size: 32,
                  ),
                )
              : CustomPaint(
                  foregroundPainter: _DashedRRectPainter(
                    color: borderColor,
                    radius: 22,
                    strokeWidth: 2.2,
                  ),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFE1D8F6),
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.emoji_events_outlined,
                      color: iconColor,
                      size: 30,
                    ),
                  ),
                ),
          const SizedBox(height: 8),
          Text(
            'Kiểm tra chủ đề',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: trophyUnlocked ? const Color(0xFF7A5200) : const Color(0xFF6B6580),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopNode(
    PathwayLessonSummary lesson, {
    bool forceLocked = false,
    String? lockReason,
  }) {
    final bool isDone = !forceLocked && lesson.isPassed;
    final bool isCur = !forceLocked && lesson.isUnlocked && !lesson.isPassed;
    final bool isLocked = forceLocked || !lesson.isUnlocked;

    final Color bevelColor = isDone
        ? kMintDark
        : isCur
            ? kGrapeDark
            : const Color(0xFFE0D9F2);

    final shortTitle = lesson.titleVi.contains('·')
        ? lesson.titleVi.split('·').last.trim()
        : lesson.titleVi;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCur)
          AnimatedBuilder(
            animation: _ensureFloatCtrl(),
            builder: (_, child) => Transform.translate(
              offset: Offset(0, -3 * _ensureFloatCtrl().value),
              child: child,
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3.5),
              decoration: BoxDecoration(
                color: lesson.tempUnlocked ? kSun : kPeach,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: lesson.tempUnlocked ? kSunDark : kPeachDark,
                    offset: const Offset(0, 2.5),
                  ),
                ],
              ),
              child: Text(
                lesson.tempUnlocked ? '🔓 MỞ TẠM' : '✨ BẮT ĐẦU',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: lesson.tempUnlocked ? const Color(0xFF5B4100) : Colors.white,
                ),
              ),
            ),
          )
        else if (isDone)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (s) => Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: s < lesson.stars ? kSun : const Color(0xFFE0D9F2),
                ),
              ),
            ),
          ),

        GestureDetector(
          onTap: () => _openLesson(
            lesson,
            forceLocked: forceLocked,
            lockReason: lockReason,
          ),
          child: isCur
              ? SizedBox(
                  width: 98,
                  height: 98,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(98, 98),
                        painter: _StageArcsPainter(
                          stages: lesson.stages,
                          allDone: isDone,
                        ),
                      ),
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFA78BFF), kGrape, kGrapeDark],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(color: bevelColor, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ],
                  ),
                )
              : isLocked
                  ? CustomPaint(
                      foregroundPainter: _DashedCirclePainter(
                        color: const Color(0xFFB5A6E0),
                        strokeWidth: 2.2,
                      ),
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFFE1D8F6),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF736A96),
                          size: 26,
                        ),
                      ),
                    )
                  : Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF56DFC4), kMint],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(color: bevelColor, offset: const Offset(0, 6)),
                          BoxShadow(
                            color: kMint.withValues(alpha: 0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
        ),
        const SizedBox(height: 8),

        // Nhãn tên bài học gọn gàng dưới nút tròn
        GestureDetector(
          onTap: () => _openLesson(
            lesson,
            forceLocked: forceLocked,
            lockReason: lockReason,
          ),
          child: isLocked
              ? Column(
                  children: [
                    Text(
                      shortTitle.isNotEmpty
                          ? 'Bài ${lesson.lessonOrder} · $shortTitle'
                          : 'Bài ${lesson.lessonOrder}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF6B6580),
                      ),
                    ),
                  ],
                )
              : Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: lesson.needsReview
                          ? kSun
                          : isCur
                              ? kGrape.withValues(alpha: 0.45)
                              : const Color(0xFFEBE4FA),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Bài ${lesson.lessonOrder} · $shortTitle',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: isCur ? kGrapeDark : kInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            lesson.difficultyLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: kGrapeDark,
                            ),
                          ),
                          if (lesson.needsReview) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: kSunSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Cần ôn',
                                style: TextStyle(
                                  fontSize: 10,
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
        ),

        // Nút Thi vượt chỉ hiện ở bài đang mở & chưa qua
        if (!forceLocked && lesson.canChallenge)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: GestureDetector(
              onTap: () => _openChallenge(lesson),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: kSunSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: kSun, width: 1.8),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFF2D57E), offset: Offset(0, 2.5)),
                  ],
                ),
                child: const Text(
                  '⚡ Thi vượt · 1 lượt/ngày',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6B4800),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _miniBadge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: fg),
      ),
    );
  }
}

class _CandyTrailPainter extends CustomPainter {
  final List<Offset> points;
  final List<bool> passedFlags;

  _CandyTrailPainter({required this.points, required this.passedFlags});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final trackPaint = Paint()
      ..color = const Color(0xFFF1EDFB)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dashPaint = Paint()
      ..color = const Color(0xFFDAD2EE)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final donePaint = Paint()
      ..color = const Color(0xFF34CDB0)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final midY = (p1.dy + p2.dy) / 2;
      final path = ui.Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(p1.dx, midY, p2.dx, midY, p2.dx, p2.dy);

      final isPassed = i < passedFlags.length && passedFlags[i];
      canvas.drawPath(path, isPassed ? donePaint : trackPaint);

      if (!isPassed) {
        // Vẽ nét đứt mảnh bên trong đường dẫn khóa giống thiết kế
        for (final metric in path.computeMetrics()) {
          double dist = 10;
          while (dist < metric.length - 10) {
            final end = (dist + 6).clamp(0.0, metric.length);
            canvas.drawPath(metric.extractPath(dist, end), dashPaint);
            dist += 14;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CandyTrailPainter oldDelegate) => true;
}

/// 3 vòng cung bao quanh nút bài học đang mở — mỗi giai đoạn hoàn thành sẽ sáng lên
class _StageArcsPainter extends CustomPainter {
  final List<PathwayStageSummary> stages;
  final bool allDone;

  _StageArcsPainter({required this.stages, required this.allDone});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    const double gapDeg = 24;
    const double sweepDeg = (360 - gapDeg * 3) / 3; // 96° mỗi vòng cung rõ nét

    for (int i = 0; i < 3; i++) {
      final startDeg = -90 + (gapDeg / 2) + i * (sweepDeg + gapDeg);
      final startRad = startDeg * math.pi / 180;
      final sweepRad = sweepDeg * math.pi / 180;

      final stage = i < stages.length ? stages[i] : null;
      final bool isCompleted = allDone || (stage?.isCompleted ?? false);
      final bool isPartial = !isCompleted &&
          stage != null &&
          (stage.isListeningPassed || stage.isSpeakingPassed);

      if (isCompleted || isPartial) {
        final activeColor = isCompleted
            ? const Color(0xFF28C7A8)
            : const Color(0xFFFFB82E);
        final activePaint = Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, startRad, sweepRad, false, activePaint);
      } else {
        final idlePaint = Paint()
          ..color = const Color(0xFFC3B2F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, startRad, sweepRad, false, idlePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StageArcsPainter oldDelegate) => true;
}

/// Viền nét đứt tròn mềm mại cho các nút bài học đang khóa
class _DashedCirclePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _DashedCirclePainter({
    required this.color,
    this.strokeWidth = 2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = ui.Path()
      ..addOval(
        Rect.fromLTWH(
          strokeWidth / 2,
          strokeWidth / 2,
          size.width - strokeWidth,
          size.height - strokeWidth,
        ),
      );

    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final end = (dist + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += 11.5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) => false;
}

/// Viền nét đứt bo góc cho nút Kiểm tra chủ đề đang khóa
class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;

  _DashedRRectPainter({
    required this.color,
    this.radius = 22,
    this.strokeWidth = 2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );
    final path = ui.Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final end = (dist + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += 11.5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) => false;
}
