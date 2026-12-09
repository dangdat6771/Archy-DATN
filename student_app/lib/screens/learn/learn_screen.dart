import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/prototype/prototype_data.dart';
import '../../providers/topic_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/pathway_provider.dart';
import '../../models/topic_model.dart';
import 'topic_detail_screen.dart';
import 'speaking_exercise_screen.dart';
import '../pathway/pathway_roadmap_screen.dart';

enum _LearnMode { pathway, freeChoice }

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen>
    with SingleTickerProviderStateMixin {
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
  static const Color kSky = Color(0xFF6BC4FF);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  String _selectedCategory = 'Tất cả';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _LearnMode? _selectedMode; // null: màn hình chọn Học theo lộ trình / Học tự chọn
  _LearnMode _highlightedMode = _LearnMode.pathway;
  bool _ctaPressed = false;
  AnimationController? _floatCtrl;

  AnimationController _ensureFloatCtrl() {
    return _floatCtrl ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  String _categoryLabelForTopic(TopicModel t) {
    final c = t.category.toLowerCase();
    final cn = t.categoryName.toLowerCase();
    if (c.contains('daily') || cn.contains('giao tiếp')) {
      return '💬 Giao tiếp cơ bản';
    }
    if (c.contains('university') || cn.contains('đại học')) {
      return '🎓 Đời sống đại học';
    }
    if (c.contains('arch') || cn.contains('kiến trúc')) {
      return '📐 Kiến trúc';
    }
    return t.categoryName.isNotEmpty ? t.categoryName : '💬 Giao tiếp cơ bản';
  }

  List<String> _buildDynamicCategories(List<TopicModel> topics) {
    final set = <String>{};
    for (final t in topics) {
      set.add(_categoryLabelForTopic(t));
    }
    if (set.length <= 1) return const [];
    return ['Tất cả', ...set];
  }

  @override
  void initState() {
    super.initState();
    _ensureFloatCtrl();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TopicProvider>().loadTopics();
      context.read<ProgressProvider>().loadDashboard();
      context.read<PathwayProvider>().loadReviewList();
    });
  }

  @override
  void dispose() {
    _floatCtrl?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _cleanCategoryName(String cat) {
    if (cat.contains('Giao tiếp')) return 'Giao tiếp cơ bản';
    if (cat.contains('đại học') || cat.contains('Đời sống')) {
      return 'Môi trường đại học';
    }
    if (cat.contains('Kiến trúc')) return 'Kiến trúc nhập môn';
    return cat;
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

  @override
  Widget build(BuildContext context) {
    final topicProvider = context.watch<TopicProvider>();
    final progressProvider = context.watch<ProgressProvider>();
    final backendTopics = topicProvider.topics;
    final isBackendReady = backendTopics.isNotEmpty;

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
              await context.read<TopicProvider>().loadTopics();
              if (context.mounted) {
                await context.read<ProgressProvider>().loadDashboard();
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ==================== 1. HEADER CANDY 3D ====================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (_selectedMode != null) ...[
                              GestureDetector(
                                onTap: () => setState(() => _selectedMode = null),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  margin: const EdgeInsets.only(right: 10),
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
                                    size: 24,
                                    color: kInk,
                                  ),
                                ),
                              ),
                            ],
                            Text(
                              _selectedMode == null
                                  ? '📚 '
                                  : _selectedMode == _LearnMode.pathway
                                      ? '🗺️ '
                                      : '🧩 ',
                              style: const TextStyle(fontSize: 24),
                            ),
                            Expanded(
                              child: Text(
                                _selectedMode == null
                                    ? 'Học tập'
                                    : _selectedMode == _LearnMode.pathway
                                        ? 'Học theo lộ trình'
                                        : 'Chọn chủ đề tự chọn',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: kInk,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          context.read<TopicProvider>().loadTopics();
                          context.read<ProgressProvider>().loadDashboard();
                        },
                        child: Container(
                          width: 38,
                          height: 38,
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
                          child: topicProvider.isLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: kGrape,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  size: 20,
                                  color: kGrape,
                                ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (_selectedMode == null) ...[
                    _buildModeSelectorScreen(),
                  ] else ...[
                  // ==================== 2. CANDY 3D SEARCH BAR ====================
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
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
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val.trim().toLowerCase();
                        });
                      },
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: kInk,
                      ),
                      decoration: InputDecoration(
                        hintText: '🔍 Tìm chủ đề...',
                        hintStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: kMute,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  size: 18,
                                  color: kMute,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),

                  // ==================== 3. CANDY 3D CATEGORY CHIPS (CHỈ HIỆN KHI CÓ ≥ 2 DANH MỤC) ====================
                  Builder(
                    builder: (_) {
                      final dynamicCats = isBackendReady
                          ? _buildDynamicCategories(backendTopics)
                          : const <String>[];
                      if (dynamicCats.isEmpty) {
                        return const SizedBox(height: 14);
                      }
                      final activeCat = dynamicCats.contains(_selectedCategory)
                          ? _selectedCategory
                          : 'Tất cả';
                      return Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 18),
                        child: SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: dynamicCats.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final cat = dynamicCats[idx];
                              final isSelected = cat == activeCat;

                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedCategory = cat),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected ? kGrape : Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isSelected
                                          ? kGrape
                                          : const Color(0xFFE5DDFA),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isSelected
                                            ? kGrapeDark
                                            : const Color(0xFFEFE9FB),
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      cat,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: isSelected ? Colors.white : kInk,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),

                  // ==================== 4. TOPIC CARDS LIST ====================
                  if (topicProvider.isLoading && !isBackendReady)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(color: kGrape),
                      ),
                    )
                  else if (isBackendReady)
                    ..._buildBackendTopicList(backendTopics, progressProvider)
                  else
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFFE6DEFA),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text('📭', style: TextStyle(fontSize: 36)),
                          const SizedBox(height: 10),
                          const Text(
                            'Chưa có chủ đề nào được công bố',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            topicProvider.errorMessage ??
                                'Hãy công bố chủ đề trên trang quản trị Admin rồi kéo xuống để tải lại.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: kMute,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () =>
                                context.read<TopicProvider>().loadTopics(),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Tải lại dữ liệu'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kGrape,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildBackendTopicList(
      List<TopicModel> topics, ProgressProvider progressProvider) {
    var filtered = topics;

    if (_selectedCategory != 'Tất cả') {
      final cleanCat = _cleanCategoryName(_selectedCategory).toLowerCase();
      filtered = filtered.where((t) {
        final topicCat = t.category.toLowerCase();
        final topicCatName = t.categoryName.toLowerCase();
        return topicCat.contains(cleanCat) || topicCatName.contains(cleanCat);
      }).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((t) {
        final titleMatch = t.title.toLowerCase().contains(_searchQuery);
        final viMatch =
            t.titleVi?.toLowerCase().contains(_searchQuery) ?? false;
        final descMatch = t.description.toLowerCase().contains(_searchQuery);
        return titleMatch || viMatch || descMatch;
      }).toList();
    }

    if (filtered.isEmpty) {
      return [_buildEmptyFilterState()];
    }

    return filtered.map((topic) {
      final order = topic.order;
      final imageAsset = _getTopicImage(order);
      final listenCount =
          topic.exercises.where((e) => e.isListening).length;
      final speakCount = topic.exercises.where((e) => e.isSpeaking).length;
      final totalLessons = topic.lessons.isNotEmpty
          ? topic.lessons.length
          : topic.lessonCount;
      final completedLessons = topic.lessons.where((lesson) {
        if (lesson.exercises.isEmpty) return false;
        return lesson.exercises
            .every((ex) => progressProvider.isExerciseCompleted(ex.id));
      }).length;

      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _buildCandyTopicCard(
          id: topic.id,
          title: topic.title,
          titleVi: (topic.titleVi?.isNotEmpty == true)
              ? topic.titleVi!
              : topic.description,
          cefrLevel: topic.cefrLevel,
          categoryDisplay: _categoryLabelForTopic(topic),
          orderNumber: order < 10 ? '0$order' : '$order',
          imageAsset: imageAsset,
          listenCount: listenCount,
          speakCount: speakCount,
          completedLessons: completedLessons,
          totalLessons: totalLessons,
        ),
      );
    }).toList();
  }

  List<Widget> _buildPrototypeTopicList() {
    var filtered = PrototypeData.topics;

    if (_selectedCategory != 'Tất cả') {
      final cleanCat = _cleanCategoryName(_selectedCategory);
      filtered =
          filtered.where((t) => t.category.contains(cleanCat)).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((t) {
        return t.title.toLowerCase().contains(_searchQuery) ||
            t.titleVi.toLowerCase().contains(_searchQuery) ||
            t.description.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    if (filtered.isEmpty) {
      return [_buildEmptyFilterState()];
    }

    return filtered.map((topic) {
      final imageAsset = _getTopicImage(topic.order);
      final categoryBadge = topic.order == 1
          ? '💬 Giao tiếp cơ bản'
          : topic.order == 2
              ? '🎓 Đời sống đại học'
              : '📐 Kiến trúc';

      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _buildCandyTopicCard(
          id: topic.id,
          title: topic.title,
          titleVi: topic.titleVi,
          cefrLevel: topic.cefrLevel,
          categoryDisplay: categoryBadge,
          orderNumber:
              topic.order < 10 ? '0${topic.order}' : '${topic.order}',
          imageAsset: imageAsset,
          listenCount: 4,
          speakCount: 2,
          completedLessons: 0,
          totalLessons: 6,
        ),
      );
    }).toList();
  }

  Widget _buildEmptyFilterState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE6DEFA), width: 2),
      ),
      child: const Column(
        children: [
          Text('🔎', style: TextStyle(fontSize: 38)),
          SizedBox(height: 10),
          Text(
            'Chưa tìm thấy chủ đề phù hợp',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelectorScreen() {
    final topics = context.watch<TopicProvider>().topics;
    final reviewCount = context.watch<PathwayProvider>().reviewList.length;
    final isPathway = _highlightedMode == _LearnMode.pathway;

    void launchSelectedMode() {
      if (isPathway) {
        final targetTopicId = topics.isNotEmpty
            ? topics.first.id
            : 'a84e88ab-7d39-4ddd-9f6f-105e03991302';
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PathwayRoadmapScreen(topicId: targetTopicId),
          ),
        );
      } else {
        setState(() => _selectedMode = _LearnMode.freeChoice);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),

        // ==================== 1. INTERACTIVE MASCOT STAGE ====================
        Column(
          children: [
            AnimatedBuilder(
              animation: _ensureFloatCtrl(),
              builder: (_, child) => Transform.translate(
                offset: Offset(0, -5 * _ensureFloatCtrl().value),
                child: child,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isPathway ? kGrapeSoft : kMintSoft,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: (isPathway ? kGrape : kMint)
                              .withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/mascot.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('🦉', style: TextStyle(fontSize: 40)),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: 0,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Container(
                        key: ValueKey(isPathway),
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: isPathway ? kSun : kSky,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: isPathway
                                  ? kSunDark
                                  : const Color(0xFF3A9EE0),
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            isPathway ? '🗺️' : '🧩',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Live Mascot Speech Bubble (1 short line)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Container(
                key: ValueKey(_highlightedMode),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: isPathway
                        ? const Color(0xFFE3D8FC)
                        : const Color(0xFFBEEFE3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isPathway
                          ? const Color(0xFFEBE4FA)
                          : const Color(0xFFD5F4EC),
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  isPathway
                      ? 'Đi từng bước cùng Archy nhé! ✨'
                      : 'Thích bài nào, học bài đó! 🎨',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // ==================== 2. TWO INTERACTIVE 3D CHOICE CARDS ====================
        Row(
          children: [
            Expanded(
              child: _buildInteractiveModeTile(
                selected: isPathway,
                emoji: '🗺️',
                title: 'Lộ trình',
                subtitle: 'Dễ ➔ Khó',
                badgeText: reviewCount > 0 ? '📌 $reviewCount ôn' : '✨ Gợi ý',
                badgeBg: reviewCount > 0 ? kSunSoft : kGrapeSoft,
                badgeFg: reviewCount > 0 ? const Color(0xFF7A5200) : kGrapeDark,
                accent: kGrape,
                accentDark: kGrapeDark,
                gradientColors: const [Color(0xFFF3ECFF), Color(0xFFFFEEF5)],
                visualWidget: _buildPathwayMiniDots(isPathway),
                onTap: () =>
                    setState(() => _highlightedMode = _LearnMode.pathway),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildInteractiveModeTile(
                selected: !isPathway,
                emoji: '🧩',
                title: 'Tự chọn',
                subtitle: 'Nghe · Nói',
                badgeText: '🔓 Tự do',
                badgeBg: kMintSoft,
                badgeFg: kMintDark,
                accent: kMint,
                accentDark: kMintDark,
                gradientColors: const [Color(0xFFE6FBF5), Color(0xFFEAF5FF)],
                visualWidget: _buildFreeChoiceMiniIcons(!isPathway),
                onTap: () =>
                    setState(() => _highlightedMode = _LearnMode.freeChoice),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // ==================== 3. COMPACT VISUAL PREVIEW STRIP ====================
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: Container(
            key: ValueKey('preview_$isPathway'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isPathway
                    ? const Color(0xFFE7DFFA)
                    : const Color(0xFFC5F0E5),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isPathway
                      ? const Color(0xFFEEE8FA)
                      : const Color(0xFFD9F5EE),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: isPathway
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _miniStepPill('🌱', 'Làm quen', kGrapeSoft, kGrapeDark),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: kMute,
                      ),
                      _miniStepPill('💡', 'Hiểu', kSkySoft, const Color(0xFF1E70B8)),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: kMute,
                      ),
                      _miniStepPill('🚀', 'Vận dụng', kPeachSoft, kPeachDark),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _miniStepPill('🎧', 'Nghe', kSkySoft, const Color(0xFF1E70B8)),
                      _miniStepPill('🖼️', 'Hình', kSunSoft, const Color(0xFF7A5200)),
                      _miniStepPill('🎙️', 'Nói', kPeachSoft, kPeachDark),
                      _miniStepPill('💬', 'Vai', kMintSoft, kMintDark),
                    ],
                  ),
          ),
        ),

        const SizedBox(height: 22),

        // ==================== 4. PRESSABLE 3D CANDY CTA BUTTON ====================
        GestureDetector(
          onTapDown: (_) => setState(() => _ctaPressed = true),
          onTapUp: (_) {
            setState(() => _ctaPressed = false);
            launchSelectedMode();
          },
          onTapCancel: () => setState(() => _ctaPressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            transform: Matrix4.translationValues(0, _ctaPressed ? 4 : 0, 0),
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isPathway
                    ? const [Color(0xFFA084FF), kGrape]
                    : const [Color(0xFF4CE0C3), kMint],
              ),
              boxShadow: _ctaPressed
                  ? []
                  : [
                      BoxShadow(
                        color: isPathway
                            ? const Color(0xFF5A3FCB)
                            : kMintDark,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Center(
              child: Text(
                isPathway ? 'Vào Lộ trình ngay 🚀' : 'Chọn chủ đề ngay ✨',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveModeTile({
    required bool selected,
    required String emoji,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeBg,
    required Color badgeFg,
    required Color accent,
    required Color accentDark,
    required List<Color> gradientColors,
    required Widget visualWidget,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.03 : 0.96,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradientColors,
                  )
                : null,
            color: selected ? null : Colors.white,
            border: Border.all(
              color: selected ? accent : const Color(0xFFEBE4FA),
              width: selected ? 3 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? accentDark.withValues(alpha: 0.32)
                    : const Color(0xFFEFE9FB),
                offset: Offset(0, selected ? 7 : 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? accent : const Color(0xFFF3EEFF),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: selected ? Colors.white : Colors.transparent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: selected ? 0.28 : 0.14),
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 34)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? accentDark : kMute,
                ),
              ),
              const SizedBox(height: 12),
              visualWidget,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPathwayMiniDots(bool active) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dotNode(active ? kMint : const Color(0xFFD7CFF0)),
        Container(
          width: 14,
          height: 3,
          color: active ? kGrape.withValues(alpha: 0.45) : const Color(0xFFE7E1F7),
        ),
        _dotNode(active ? kGrape : const Color(0xFFD7CFF0)),
        Container(
          width: 14,
          height: 3,
          color: const Color(0xFFE7E1F7),
        ),
        _dotNode(const Color(0xFFE0D8F5)),
      ],
    );
  }

  Widget _dotNode(Color color) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }

  Widget _buildFreeChoiceMiniIcons(bool active) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: active ? Colors.white : kSkySoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text('🎧', style: TextStyle(fontSize: 12)),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: active ? Colors.white : kPeachSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text('🎙️', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Widget _miniStepPill(String emoji, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 4),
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
    );
  }

  Widget _buildCandyTopicCard({
    required String id,
    required String title,
    required String titleVi,
    required String cefrLevel,
    required String categoryDisplay,
    required String orderNumber,
    required String imageAsset,
    required int listenCount,
    required int speakCount,
    required int completedLessons,
    required int totalLessons,
  }) {
    final progress = totalLessons > 0
        ? (completedLessons / totalLessons).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () {
        if (_selectedMode == _LearnMode.pathway) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PathwayRoadmapScreen(topicId: id),
            ),
          );
          return;
        }
        if (_selectedMode == _LearnMode.freeChoice) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TopicDetailScreen(
                topicId: id,
                initialTab: 1,
              ),
            ),
          );
          return;
        }
        _showCandyStudyModeSheet(
          context: context,
          topicId: id,
          title: title,
          titleVi: titleVi,
          orderNumber: orderNumber,
          cefrLevel: cefrLevel,
          listenCount: listenCount,
          speakCount: speakCount,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFE8E0FA), width: 2.2),
          boxShadow: const [
            BoxShadow(color: Color(0xFFEBE4FA), offset: Offset(0, 6)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 146,
                  width: double.infinity,
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: kGrapeSoft,
                      child: const Center(
                        child: Text('🌉', style: TextStyle(fontSize: 44)),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Row(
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
                          cefrLevel,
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
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          categoryDisplay,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: -16,
                  right: 16,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kGrapeSoft, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFD9CFFA),
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        orderNumber,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: kGrapeDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    titleVi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: kMute,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kGrapeSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '📚 $totalLessons bài học',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: kGrapeDark,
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
                          color: (totalLessons > 0 &&
                                  completedLessons >= totalLessons)
                              ? kMint
                              : (completedLessons > 0 ? kMintSoft : kGrapeSoft),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          (totalLessons > 0 && completedLessons >= totalLessons)
                              ? '✓ $completedLessons/$totalLessons bài học'
                              : '$completedLessons/$totalLessons bài học',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: (totalLessons > 0 &&
                                    completedLessons >= totalLessons)
                                ? Colors.white
                                : (completedLessons > 0
                                    ? kMintDark
                                    : kGrapeDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      height: 8,
                      color: const Color(0xFFECE6FB),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: (totalLessons > 0 &&
                                      completedLessons >= totalLessons)
                                  ? const [kMint, Color(0xFF56DFC4)]
                                  : const [kGrape, kMint],
                            ),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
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

  // ==================== CANDY 3D STUDY MODE BOTTOM SHEET ====================
  void _showCandyStudyModeSheet({
    required BuildContext context,
    required String topicId,
    required String title,
    required String titleVi,
    required String orderNumber,
    required String cefrLevel,
    required int listenCount,
    required int speakCount,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return Container(
          decoration: const BoxDecoration(
            color: kBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(modalCtx).padding.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2DAF7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: kGrapeSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '🐉 Chủ đề #$orderNumber · $cefrLevel',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: kGrapeDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(modalCtx).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: kMute,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
              const SizedBox(height: 14),

              // Option 1: Học theo lộ trình
              _buildCandyModeOption(
                emoji: '🗺️',
                bg: kGrapeSoft,
                borderCol: kGrape,
                title: 'Học theo lộ trình',
                tag: 'Khuyên dùng ✨',
                sub: 'Học theo thứ tự từ dễ đến khó; hoàn thành từng chặng để mở bài tiếp theo.',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PathwayRoadmapScreen(topicId: topicId),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // Option 2: Học tự chọn
              _buildCandyModeOption(
                emoji: '🧩',
                bg: kMintSoft,
                borderCol: kMint,
                title: 'Học tự chọn',
                tag: '$listenCount nghe · $speakCount nói',
                sub: 'Chọn chủ đề, bài nghe hoặc bài nói theo điều bạn muốn luyện ngay lúc này.',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TopicDetailScreen(
                        topicId: topicId,
                        initialTab: 1,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // Option 3: Luyện nói nhanh Shadowing
              _buildCandyModeOption(
                emoji: '🎙️',
                bg: kPeachSoft,
                borderCol: kPeach,
                title: 'Luyện nói Shadowing ngay',
                tag: 'AI chấm điểm',
                sub: 'Nghe câu mẫu & thu âm giọng nói trực tiếp',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  final topicProvider = context.read<TopicProvider>();
                  final currentTopic = topicProvider.topics
                      .where((t) => t.id == topicId)
                      .firstOrNull;
                  final shadowingEx = currentTopic?.exercises.firstWhere(
                    (e) => e.type == 'speaking_shadowing' || e.isSpeaking,
                    orElse: () => currentTopic.exercises.first,
                  );

                  if (shadowingEx != null && shadowingEx.isSpeaking) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            SpeakingExerciseScreen(exercise: shadowingEx),
                      ),
                    );
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TopicDetailScreen(
                          topicId: topicId,
                          initialTab: 1,
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCandyModeOption({
    required String emoji,
    required Color bg,
    required Color borderCol,
    required String title,
    required String tag,
    required String sub,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderCol.withValues(alpha: 0.45),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: kInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: kInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kMute,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: kGrape,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
