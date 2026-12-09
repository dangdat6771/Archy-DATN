import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/progress_summary_model.dart';
import '../../providers/pathway_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/topic_provider.dart';
import '../learn/topic_detail_screen.dart';
import '../pathway/pathway_lesson_screen.dart';
import 'practice_history_screen.dart';

class ProgressScreen extends StatefulWidget {
  final VoidCallback? onViewHistory;

  const ProgressScreen({super.key, this.onViewHistory});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  // Candy Pastel 3D Palette (đồng bộ Home, Learn, Roadmap)
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFEEF2);
  static const Color kSun = Color(0xFFFFC84A);
  static const Color kSunDark = Color(0xFFE5A415);
  static const Color kSunSoft = Color(0xFFFFF5D6);
  static const Color kSky = Color(0xFF4FB8FF);
  static const Color kSkySoft = Color(0xFFEAF6FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  static const int kDailyGoal = 3;

  late AnimationController _floatCtrl;
  int? _selectedDayIdx;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<ProgressProvider>().loadDashboard(),
      context.read<TopicProvider>().loadTopics(),
      context.read<PathwayProvider>().loadReviewList(),
    ]);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  List<DayActivityItem> _resolveWeeklyActivity(
    List<DayActivityItem> serverActivity,
  ) {
    if (serverActivity.isNotEmpty && serverActivity.length == 7) {
      return serverActivity;
    }
    final now = DateTime.now();
    final dayOfWeek = (now.weekday - 1) % 7;
    final monday = now.subtract(Duration(days: dayOfWeek));
    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return List.generate(7, (i) {
      final date = monday.add(Duration(days: i));
      final isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      return DayActivityItem(
        dayLabel: labels[i],
        fullDate:
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        isDone: false,
        isToday: isToday,
        completedCount: 0,
      );
    });
  }

  int _computeSkillAvg(List<RecentAttemptItem> items, String skill) {
    final filtered = items
        .where((r) => r.skill == skill || r.type.startsWith(skill))
        .toList();
    if (filtered.isEmpty) return 0;
    final total = filtered.fold<int>(0, (sum, r) => sum + r.percent);
    return (total / filtered.length).round();
  }

  /// Tính độ cải thiện: trung bình 3 lượt gần nhất so với các lượt trước đó
  int? _computeTrendDelta(List<RecentAttemptItem> recent) {
    if (recent.length < 4) return null;
    final latest3 = recent.take(3).toList();
    final older = recent.skip(3).take(5).toList();
    if (older.isEmpty) return null;
    final latestAvg =
        latest3.fold<int>(0, (s, r) => s + r.percent) / latest3.length;
    final olderAvg = older.fold<int>(0, (s, r) => s + r.percent) / older.length;
    return (latestAvg - olderAvg).round();
  }

  /// Lấy các bài tự chọn có điểm tốt nhất < 70% để đưa vào danh sách cần ôn
  List<RecentAttemptItem> _computeLowScoreExercises(
    List<RecentAttemptItem> recent,
  ) {
    final bestByExercise = <String, RecentAttemptItem>{};
    for (final item in recent) {
      if (item.exerciseId.isEmpty) continue;
      final existing = bestByExercise[item.exerciseId];
      if (existing == null || item.percent > existing.percent) {
        bestByExercise[item.exerciseId] = item;
      }
    }
    final low = bestByExercise.values.where((e) => e.percent < 70).toList()
      ..sort((a, b) => a.percent.compareTo(b.percent));
    return low.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final progressProvider = context.watch<ProgressProvider>();
    final pathwayProvider = context.watch<PathwayProvider>();
    final topicProvider = context.watch<TopicProvider>();
    final summary = progressProvider.summary;

    if (progressProvider.isLoading && summary == null) {
      return const Scaffold(
        backgroundColor: kBg,
        body: Center(
          child: CircularProgressIndicator(strokeWidth: 2.5, color: kGrape),
        ),
      );
    }

    final weeklyDays =
        _resolveWeeklyActivity(summary?.weeklyActivity ?? const []);
    final todayIndex = weeklyDays.indexWhere((d) => d.isToday);
    final todayCount =
        todayIndex >= 0 ? weeklyDays[todayIndex].completedCount : 0;
    final activeDaysCount =
        weeklyDays.where((d) => d.completedCount > 0).length;
    final weeklyTotal =
        weeklyDays.fold<int>(0, (s, d) => s + d.completedCount);

    final recent = summary?.recent ?? const <RecentAttemptItem>[];
    final todayAttempts = recent.where((r) {
      final dt = r.submittedAt?.toLocal();
      if (dt == null) return false;
      final now = DateTime.now();
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }).toList();
    final todayAvg = todayAttempts.isNotEmpty
        ? (todayAttempts.fold<int>(0, (s, r) => s + r.percent) /
                todayAttempts.length)
            .round()
        : (summary?.overallAveragePercent ?? 0);

    final listenAvg = (summary != null && summary.listeningAttemptsCount > 0)
        ? summary.listeningAveragePercent
        : _computeSkillAvg(recent, 'listening');
    final speakAvg = (summary != null && summary.speakingAttemptsCount > 0)
        ? summary.speakingAveragePercent
        : _computeSkillAvg(recent, 'speaking');
    final listenCount = summary?.listeningAttemptsCount ??
        recent.where((r) => r.type.startsWith('listening')).length;
    final speakCount = summary?.speakingAttemptsCount ??
        recent.where((r) => r.type.startsWith('speaking')).length;

    final trendDelta = _computeTrendDelta(recent);
    final lowScoreItems = _computeLowScoreExercises(recent);
    final pathwayReviews = pathwayProvider.reviewList;
    final openDrafts = progressProvider.openAttempts;
    final totalCompleted = summary?.totalCompleted ?? 0;
    final firstTopicId =
        topicProvider.topics.isNotEmpty ? topicProvider.topics.first.id : '';

    return Scaffold(
      backgroundColor: kBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFDFBFF),
              Color(0xFFF5F0FF),
              Color(0xFFFFF6FA),
            ],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: kGrape,
            onRefresh: _refreshAll,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
              children: [
                // 1. HEADER GỌN ĐẸP
                _buildTopHeader(context),
                const SizedBox(height: 16),

                // 2. HÔM NAY LÀM ĐƯỢC GÌ (HERO CARD + MASCOT + DAILY GOAL RING)
                _buildTodayHeroCard(
                  context: context,
                  todayCount: todayCount,
                  activeDaysCount: activeDaysCount,
                  displayAvg: todayAvg,
                  trendDelta: trendDelta,
                  firstTopicId: firstTopicId,
                ),
                const SizedBox(height: 18),

                // 3. BIỂU ĐỒ CỘT SỐ BÀI THEO NGÀY (T2 -> CN)
                _buildWeeklyBarChartCard(
                  weeklyDays: weeklyDays,
                  weeklyTotal: weeklyTotal,
                ),
                const SizedBox(height: 18),

                // 4. PHẦN TRĂM LUYỆN NGHE & LUYỆN NÓI (2 VÒNG TRÒN DỄ THƯƠNG)
                _buildSkillRingsRow(
                  listenAvg: listenAvg,
                  listenCount: listenCount,
                  speakAvg: speakAvg,
                  speakCount: speakCount,
                ),
                const SizedBox(height: 18),

                // 5. NHỮNG BÀI CẦN ÔN & ĐANG LÀM DỞ (1 CHẠM VÀO HỌC NGAY)
                _buildReviewSection(
                  context: context,
                  pathwayReviews: pathwayReviews,
                  lowScoreItems: lowScoreItems,
                  openDrafts: openDrafts,
                ),
                const SizedBox(height: 18),

                // 6. CỘT MỐC THÀNH TÍCH DỄ THƯƠNG (GAMIFICATION NHẸ)
                _buildMilestonesStrip(
                  totalCompleted: totalCompleted,
                  activeDaysCount: activeDaysCount,
                  listenAvg: listenAvg,
                  speakAvg: speakAvg,
                ),

                // 7. TIẾN ĐỘ THEO CHỦ ĐỀ (GỌN NHẸ)
                if ((summary?.byTopic ?? const []).isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _buildTopicMasteryCard(
                    context: context,
                    topics: summary!.byTopic,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
    return Row(
      children: [
        const Text('✨', style: TextStyle(fontSize: 22)),
        const SizedBox(width: 6),
        const Expanded(
          child: Text(
            'Tiến độ',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: kInk,
              letterSpacing: -0.4,
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PracticeHistoryScreen()),
            );
          },
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: const Color(0xFFE4DCFA), width: 1.8),
              boxShadow: const [
                BoxShadow(color: Color(0xFFECE6F8), offset: Offset(0, 3)),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('📜', style: TextStyle(fontSize: 14)),
                SizedBox(width: 5),
                Text(
                  'Lịch sử',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: kGrapeDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Khối 1: Hôm nay làm được gì (ít chữ, có vòng tròn mục tiêu + Mascot nổi)
  Widget _buildTodayHeroCard({
    required BuildContext context,
    required int todayCount,
    required int activeDaysCount,
    required int displayAvg,
    required int? trendDelta,
    required String firstTopicId,
  }) {
    final goalRatio = (todayCount / kDailyGoal).clamp(0.0, 1.0);
    final bool goalReached = todayCount >= kDailyGoal;
    final String headline = goalReached
        ? 'Xong mục tiêu hôm nay! 🎉'
        : todayCount > 0
            ? 'Hôm nay làm được $todayCount bài 🌟'
            : 'Chưa học bài nào hôm nay 🌱';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: goalReached
              ? const [Color(0xFF28C3A4), Color(0xFF56DFC4)]
              : const [Color(0xFF7D5EF6), Color(0xFFA287FF)],
        ),
        boxShadow: [
          BoxShadow(
            color: (goalReached ? kMintDark : kGrapeDark).withValues(alpha: 0.35),
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: (goalReached ? kMint : kGrape).withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Vòng tròn mục tiêu hôm nay ôm Mascot dễ thương
              AnimatedBuilder(
                animation: _floatCtrl,
                builder: (_, child) => Transform.translate(
                  offset: Offset(0, -3 * _floatCtrl.value),
                  child: child,
                ),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(72, 72),
                        painter: _RingPainter(
                          progress: goalRatio,
                          trackColor: Colors.white.withValues(alpha: 0.25),
                          fillColor: kSun,
                          strokeWidth: 6.5,
                        ),
                      ),
                      Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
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
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'HÔM NAY',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (trendDelta != null && trendDelta > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kSun,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '📈 +$trendDelta%',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF5B4100),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    if (todayCount == 0 && firstTopicId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  TopicDetailScreen(topicId: firstTopicId),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'Học 1 bài ngay 🚀',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 3 ô chỉ số siêu gọn
          Row(
            children: [
              _todayStatPill('🎯', '$todayCount/$kDailyGoal', 'Mục tiêu'),
              const SizedBox(width: 8),
              _todayStatPill('🔥', '$activeDaysCount ngày', 'Tuần này'),
              const SizedBox(width: 8),
              _todayStatPill('⭐', '$displayAvg%', 'Điểm TB'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _todayStatPill(String emoji, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$emoji $value',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Khối 2: Biểu đồ cột số bài theo ngày (T2 -> CN)
  Widget _buildWeeklyBarChartCard({
    required List<DayActivityItem> weeklyDays,
    required int weeklyTotal,
  }) {
    final maxCount = weeklyDays.fold<int>(
      3,
      (m, d) => d.completedCount > m ? d.completedCount : m,
    );
    final selectedIdx = _selectedDayIdx != null &&
            _selectedDayIdx! >= 0 &&
            _selectedDayIdx! < weeklyDays.length
        ? _selectedDayIdx!
        : weeklyDays.indexWhere((d) => d.isToday);
    final highlighted =
        selectedIdx >= 0 ? weeklyDays[selectedIdx] : weeklyDays.first;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEBE4FA), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 7),
              const Text(
                'Bài tập theo ngày',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kGrapeSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${highlighted.dayLabel} · ${highlighted.completedCount} bài',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: kGrapeDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(weeklyDays.length, (i) {
                final day = weeklyDays[i];
                final isSelected = i == selectedIdx;
                final ratio = day.completedCount > 0
                    ? (day.completedCount / maxCount).clamp(0.18, 1.0)
                    : 0.0;
                final barHeight = day.completedCount > 0
                    ? 18 + (ratio * 74)
                    : 12.0;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedDayIdx = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          day.completedCount > 0 ? '${day.completedCount}' : '',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: day.isToday
                                ? kGrapeDark
                                : (isSelected ? kInk : kMute),
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          width: isSelected ? 26 : 22,
                          height: barHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: day.completedCount > 0
                                ? LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: day.isToday
                                        ? const [Color(0xFFA78BFF), kGrape]
                                        : const [Color(0xFF56DFC4), kMint],
                                  )
                                : null,
                            color: day.completedCount == 0
                                ? const Color(0xFFF0ECFA)
                                : null,
                            border: isSelected
                                ? Border.all(
                                    color: day.isToday ? kGrapeDark : kMintDark,
                                    width: 2,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: day.isToday ? kGrapeSoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            day.dayLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: day.isToday || isSelected
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                              color: day.isToday ? kGrapeDark : kMute,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tuần này: $weeklyTotal bài',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: kMute,
                ),
              ),
              const Row(
                children: [
                  _LegendDot(color: kGrape, label: 'Hôm nay'),
                  SizedBox(width: 10),
                  _LegendDot(color: kMint, label: 'Đã học'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Khối 3: Vòng tròn % Luyện Nghe & Luyện Nói
  Widget _buildSkillRingsRow({
    required int listenAvg,
    required int listenCount,
    required int speakAvg,
    required int speakCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildSkillRingCard(
            emoji: '🎧',
            title: 'Luyện nghe',
            percent: listenAvg,
            attemptsCount: listenCount,
            bgColor: kSkySoft,
            accentColor: kSky,
            borderColor: const Color(0xFFCDE9FF),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSkillRingCard(
            emoji: '🎙️',
            title: 'Luyện nói',
            percent: speakAvg,
            attemptsCount: speakCount,
            bgColor: kPeachSoft,
            accentColor: kPeachDark,
            borderColor: const Color(0xFFFFD5DF),
          ),
        ),
      ],
    );
  }

  Widget _buildSkillRingCard({
    required String emoji,
    required String title,
    required int percent,
    required int attemptsCount,
    required Color bgColor,
    required Color accentColor,
    required Color borderColor,
  }) {
    final String statusBadge = attemptsCount == 0
        ? 'Chưa thử'
        : percent >= 80
            ? 'Rất tốt 🌟'
            : percent >= 60
                ? 'Khá ổn 👍'
                : 'Cần ôn 💪';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: borderColor, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.7),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(82, 82),
                  painter: _RingPainter(
                    progress: (percent / 100).clamp(0.0, 1.0),
                    trackColor: bgColor,
                    fillColor: accentColor,
                    strokeWidth: 8.5,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    Text(
                      '$attemptsCount lượt',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: kMute,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$emoji $title',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              statusBadge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Khối 4: Những bài cần ôn & đang làm dở (1 chạm vào luyện lại ngay)
  Widget _buildReviewSection({
    required BuildContext context,
    required List<dynamic> pathwayReviews,
    required List<RecentAttemptItem> lowScoreItems,
    required List<dynamic> openDrafts,
  }) {
    final totalNeedAttention =
        pathwayReviews.length + lowScoreItems.length + openDrafts.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEBE4FA), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📌', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 7),
              const Text(
                'Bài cần ôn',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                decoration: BoxDecoration(
                  color: totalNeedAttention > 0 ? kSunSoft : kMintSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  totalNeedAttention > 0
                      ? '$totalNeedAttention bài'
                      : 'Ổn hết ✓',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: totalNeedAttention > 0
                        ? const Color(0xFF8C6200)
                        : kMintDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (totalNeedAttention == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: kMintSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('🌟', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text(
                    'Không có bài nào cần ôn!',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: kMintDark,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            // Bài đang làm dở
            ...openDrafts.take(2).map((open) {
              return _buildActionReviewTile(
                emoji: '⏳',
                title: open.exerciseTitle,
                tag: 'Dở ${open.answeredCount}/${open.totalItems > 0 ? open.totalItems : "?"}',
                tagBg: kSunSoft,
                tagFg: const Color(0xFF8C6200),
                ctaLabel: 'Tiếp tục',
                ctaColor: kGrape,
                onTap: () {
                  if (open.topicId.isEmpty) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TopicDetailScreen(topicId: open.topicId),
                    ),
                  );
                },
              );
            }),
            // Bài lộ trình bị đánh dấu cần ôn
            ...pathwayReviews.take(2).map((item) {
              return _buildActionReviewTile(
                emoji: '🗺️',
                title: item.titleVi,
                tag: 'Lộ trình · ${item.listeningBestPercent}%',
                tagBg: kGrapeSoft,
                tagFg: kGrapeDark,
                ctaLabel: 'Ôn ngay',
                ctaColor: kGrape,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          PathwayLessonScreen(lessonId: item.lessonId),
                    ),
                  );
                },
              );
            }),
            // Bài tự chọn điểm < 70%
            ...lowScoreItems.take(3).map((item) {
              return _buildActionReviewTile(
                emoji: item.skill == 'speaking' ? '🎙️' : '🎧',
                title: item.exerciseTitle,
                tag: 'Điểm ${item.percent}%',
                tagBg: kPeachSoft,
                tagFg: kPeachDark,
                ctaLabel: 'Luyện lại',
                ctaColor: kPeachDark,
                onTap: () {
                  if (item.topicId.isEmpty) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TopicDetailScreen(topicId: item.topicId),
                    ),
                  );
                },
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildActionReviewTile({
    required String emoji,
    required String title,
    required String tag,
    required Color tagBg,
    required Color tagFg,
    required String ctaLabel,
    required Color ctaColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECE6FA), width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tagBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: tagFg,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: ctaColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ctaLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Khối 5 (Gợi ý bổ sung): Huy hiệu cột mốc dễ thương tạo động lực sưu tầm
  Widget _buildMilestonesStrip({
    required int totalCompleted,
    required int activeDaysCount,
    required int listenAvg,
    required int speakAvg,
  }) {
    final badges = [
      ('🌱', 'Khởi đầu', totalCompleted >= 1, kMintSoft, kMint),
      ('🔥', '3 ngày/tuần', activeDaysCount >= 3, kSunSoft, kSunDark),
      ('🎧', 'Nghe 80%+', listenAvg >= 80, kSkySoft, kSky),
      ('🎙️', 'Nói 80%+', speakAvg >= 80, kPeachSoft, kPeachDark),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEBE4FA), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('🏅', style: TextStyle(fontSize: 18)),
              SizedBox(width: 7),
              Text(
                'Huy hiệu tiến bộ',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: badges.map((b) {
              final unlocked = b.$3;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: unlocked ? b.$4 : const Color(0xFFF4F1FA),
                        border: Border.all(
                          color: unlocked ? b.$5 : const Color(0xFFE2DCF2),
                          width: 2.2,
                        ),
                      ),
                      child: Center(
                        child: Opacity(
                          opacity: unlocked ? 1.0 : 0.35,
                          child: Text(
                            b.$1,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      b.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: unlocked ? kInk : kMute,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Khối 6: Thanh tiến độ gọn theo từng Chủ đề
  Widget _buildTopicMasteryCard({
    required BuildContext context,
    required List<TopicProgressItem> topics,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEBE4FA), width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEEE8FA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('📚', style: TextStyle(fontSize: 18)),
              SizedBox(width: 7),
              Text(
                'Chủ đề của bạn',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...topics.map((t) {
            final ratio = t.completionRatio.clamp(0.0, 1.0);
            final isDone = ratio >= 1.0 && t.totalPublishedExercises > 0;
            return GestureDetector(
              onTap: () {
                if (t.topicId.isEmpty) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TopicDetailScreen(topicId: t.topicId),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${t.completedExercises}/${t.totalPublishedExercises}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: isDone ? kMintDark : kGrapeDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        height: 8,
                        color: const Color(0xFFF0EBFA),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDone
                                    ? const [kMint, Color(0xFF56DFC4)]
                                    : const [kGrape, Color(0xFFA78BFF)],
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
            );
          }),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF8F8AA8),
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    this.strokeWidth = 8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.trackColor != trackColor;
}
