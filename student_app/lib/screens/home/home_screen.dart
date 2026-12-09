import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/prototype/prototype_data.dart';
import '../../models/progress_summary_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/topic_provider.dart';
import '../../providers/progress_provider.dart';
import '../learn/topic_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onTabSwitch;

  const HomeScreen({super.key, this.onTabSwitch});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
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

  late AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TopicProvider>().loadTopics();
      context.read<ProgressProvider>().loadDashboard();
    });
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  List<DayActivityItem> _resolveWeeklyActivity(
      List<DayActivityItem> serverActivity) {
    if (serverActivity.isNotEmpty && serverActivity.length == 7) {
      return serverActivity;
    }
    final now = DateTime.now();
    final dayOfWeek = (now.weekday - 1) % 7;
    final monday = now.subtract(Duration(days: dayOfWeek));
    final labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng ☀️';
    if (hour < 18) return 'Chào buổi chiều 🌤️';
    return 'Chào buổi tối 🌙';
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
    final authProvider = context.watch<AuthProvider>();
    final topicProvider = context.watch<TopicProvider>();
    final progressProvider = context.watch<ProgressProvider>();

    final user = authProvider.user;
    final userName = (user?.displayName.isNotEmpty == true)
        ? user!.displayName
        : 'Minh Anh';
    final userInitials = userName.trim().isNotEmpty
        ? userName
            .trim()
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : 'MA';

    final rec = progressProvider.recommendation;
    final recExercise = rec?.exercise;
    final firstTopic = topicProvider.topics.isNotEmpty
        ? topicProvider.topics.first
        : null;
    final openDraft = progressProvider.openAttempts.isNotEmpty
        ? progressProvider.openAttempts.first
        : null;
    final bool isResumeHero = openDraft != null;

    final String targetTopicId;
    final String heroSub;
    final String heroTitle;
    final String heroType;
    final String heroBadge;
    final String heroRightPill;
    final String heroCtaText;

    if (openDraft != null) {
      targetTopicId = openDraft.topicId.isNotEmpty
          ? openDraft.topicId
          : (firstTopic?.id ?? PrototypeData.dragonBridgeTopicId);
      heroSub = openDraft.topicTitle.isNotEmpty
          ? openDraft.topicTitle
          : (firstTopic?.title ?? 'Tiếp tục bài học');
      heroTitle = openDraft.exerciseTitle;
      heroType = openDraft.hasScoredTake
          ? '🎙️ Bài nói đã có kết quả 🎉'
          : '📝 Đã làm ${openDraft.answeredCount}/${openDraft.totalItems > 0 ? openDraft.totalItems : "?"} câu';
      heroBadge = openDraft.hasScoredTake ? '🎉 Đã chấm xong' : '⏳ Đang làm dở';
      heroRightPill = '⏳ ${openDraft.remainingTimeLabel}';
      heroCtaText = 'Tiếp tục làm bài 🚀';
    } else if (recExercise != null) {
      targetTopicId = recExercise.topicId.isNotEmpty
          ? recExercise.topicId
          : (firstTopic?.id ?? PrototypeData.dragonBridgeTopicId);
      heroSub = recExercise.topicTitle.isNotEmpty
          ? recExercise.topicTitle
          : (firstTopic?.title ?? 'Dragon Bridge');
      heroTitle = recExercise.title;
      heroType = recExercise.type == 'listening_fill_blank'
          ? '🧲 Nghe điền từ'
          : (recExercise.type == 'listening_word_order'
              ? '🧩 Nghe & sắp xếp từ'
              : (recExercise.type == 'listening_image_choice'
                  ? '🖼️ Nghe chọn hình'
                  : (recExercise.type == 'listening_mcq'
                      ? '✨ Nghe trắc nghiệm'
                      : (recExercise.type.contains('roleplay')
                          ? '💬 Đối thoại A–B'
                          : '🎙️ Luyện nói'))));
      heroBadge = '✨ ${rec!.badgeLabel}';
      heroRightPill = '⏱ 3 phút';
      heroCtaText = 'Bắt đầu ngay 🚀';
    } else {
      targetTopicId = firstTopic?.id ?? PrototypeData.dragonBridgeTopicId;
      heroSub =
          '${firstTopic?.title ?? 'Dragon Bridge'} · ${firstTopic?.cefrLevel ?? 'A1'}';
      heroTitle = firstTopic != null && firstTopic.exercises.isNotEmpty
          ? firstTopic.exercises.first.title
          : 'Dragon Bridge & Han River';
      heroType = '🚀 Bắt đầu lộ trình';
      heroBadge = '✨ Gợi ý hôm nay';
      heroRightPill = '⏱ 3 phút';
      heroCtaText = 'Bắt đầu ngay 🚀';
    }

    final weeklyCompleted = progressProvider.summary?.weeklyCompleted ?? 0;
    final weeklyDays =
        _resolveWeeklyActivity(progressProvider.summary?.weeklyActivity ?? []);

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
                  // ==================== 1. TOP HEADER CANDY 3D ====================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: kSun,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: const [
                                BoxShadow(
                                  color: kSunDark,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                userInitials,
                                style: const TextStyle(
                                  color: Color(0xFF5B4100),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: kMute,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: kInk,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Mascot Archy Badge
                      AnimatedBuilder(
                        animation: _floatCtrl,
                        builder: (ctx, child) {
                          return Transform.translate(
                            offset: Offset(0, -3 * _floatCtrl.value),
                            child: child,
                          );
                        },
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFFD9CEFA),
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/mascot.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Text(
                                  '🦉',
                                  style: TextStyle(fontSize: 28),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ==================== 2. HERO MASCOT LESSON CARD CANDY 3D ====================
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isResumeHero
                            ? const [Color(0xFFFFF4D6), Color(0xFFF0E9FF)]
                            : const [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isResumeHero ? kSun : kGrape)
                              .withValues(alpha: 0.2),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              height: 28,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 11),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Center(
                                child: Text(
                                  heroBadge,
                                  style: TextStyle(
                                    color: isResumeHero
                                        ? const Color(0xFF8C6200)
                                        : kGrapeDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              height: 28,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 11),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Center(
                                child: Text(
                                  heroRightPill,
                                  style: const TextStyle(
                                    color: kGrapeDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    heroSub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: kGrapeDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    heroTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: kInk,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFFE5DBFC),
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      heroType,
                                      style: const TextStyle(
                                        color: kGrapeDark,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Container(
                              width: 86,
                              height: 86,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: kGrape.withValues(alpha: 0.22),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.asset(
                                  'assets/images/cover_studio.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: kGrapeSoft,
                                    child: const Center(
                                      child: Text(
                                        '🌉',
                                        style: TextStyle(fontSize: 36),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // 3D Candy Start Button
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    TopicDetailScreen(topicId: targetTopicId),
                              ),
                            );
                          },
                          child: Container(
                            height: 54,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFA084FF), kGrape],
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF5A3FCB),
                                  offset: Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                heroCtaText,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ==================== 3. 3 CANDY 3D SKILL TILES ====================
                  Row(
                    children: [
                      Expanded(
                        child: _buildCandyShortcutTile(
                          emoji: '🎧',
                          bg: kSkySoft,
                          title: 'Luyện nghe',
                          tag:
                              '${(progressProvider.summary?.listeningMethodCount ?? 0) > 0 ? progressProvider.summary!.listeningMethodCount : 5} dạng bài',
                          onTap: () => widget.onTabSwitch?.call(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildCandyShortcutTile(
                          emoji: '🎙️',
                          bg: kPeachSoft,
                          title: 'Luyện nói',
                          tag:
                              '${(progressProvider.summary?.speakingMethodCount ?? 0) > 0 ? progressProvider.summary!.speakingMethodCount : 3} dạng bài',
                          onTap: () => widget.onTabSwitch?.call(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildCandyShortcutTile(
                          emoji: '🧩',
                          bg: kMintSoft,
                          title: 'Chủ đề',
                          tag: '${topicProvider.topics.length} chủ đề',
                          onTap: () => widget.onTabSwitch?.call(1),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ==================== 4. HOẠT ĐỘNG TUẦN NÀY (7 HẠT KẸO NGÀY) ====================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0xFFEAE2FA),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFEFE9FB),
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '📅 Nhịp học tuần này',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: kMintSoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '✅ $weeklyCompleted bài',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: kMintDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: weeklyDays.map((day) {
                            return _buildCandyDayBead(
                              day.isToday ? 'Nay' : day.dayLabel,
                              isDone: day.isDone,
                              isToday: day.isToday,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ==================== 5. CHỦ ĐỀ NỔI BẬT ====================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '🌟 Chủ đề đang mở',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => widget.onTabSwitch?.call(1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: kGrapeSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'Tất cả →',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    height: 192,
                    child: topicProvider.topics.isNotEmpty
                        ? ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: topicProvider.topics.length > 5
                                ? 5
                                : topicProvider.topics.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 12),
                            itemBuilder: (ctx, idx) {
                              final t = topicProvider.topics[idx];
                              final summaryTopic = progressProvider
                                  .summary?.byTopic
                                  .where((bt) => bt.topicId == t.id)
                                  .firstOrNull;
                              final completed =
                                  summaryTopic?.completedExercises ?? 0;
                              final total = t.exerciseCount > 0
                                  ? t.exerciseCount
                                  : (summaryTopic?.totalPublishedExercises ??
                                      1);
                              final progress = total > 0
                                  ? (completed / total).clamp(0.0, 1.0)
                                  : 0.0;
                              return _buildMiniCandyTopicCard(
                                topicId: t.id,
                                title: t.title,
                                badgeText: '$completed/$total bài',
                                progress: progress,
                                imageAsset: _getTopicImage(t.order),
                              );
                            },
                          )
                        : Center(
                            child: Text(
                              'Chưa có chủ đề nào được công bố · Kéo xuống để tải lại',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: kMute,
                              ),
                            ),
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

  Widget _buildCandyDayBead(
    String dayName, {
    required bool isDone,
    required bool isToday,
  }) {
    final bg = isDone
        ? kMint
        : (isToday ? kGrapeSoft : const Color(0xFFF3EFFC));
    final shadow = isDone
        ? kMintDark
        : (isToday ? kGrape : const Color(0xFFE3DCF6));

    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(13),
            border: isToday && !isDone
                ? Border.all(color: kGrape, width: 2)
                : null,
            boxShadow: [
              BoxShadow(
                color: shadow.withValues(alpha: isDone ? 0.9 : 0.4),
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                : Text(
                    isToday ? '✨' : '•',
                    style: TextStyle(
                      fontSize: isToday ? 13 : 16,
                      fontWeight: FontWeight.w900,
                      color: isToday ? kGrapeDark : kMute,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          dayName,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
            color: isToday ? kGrapeDark : kMute,
          ),
        ),
      ],
    );
  }

  Widget _buildCandyShortcutTile({
    required String emoji,
    required Color bg,
    required String title,
    required String tag,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFEAE2FA), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tag,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: kMute,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniCandyTopicCard({
    required String topicId,
    required String title,
    required String badgeText,
    required double progress,
    required String imageAsset,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TopicDetailScreen(topicId: topicId),
          ),
        );
      },
      child: Container(
        width: 196,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFEAE2FA), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 5)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 98,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: kGrapeSoft,
                  child: const Center(
                    child: Text('🏛️', style: TextStyle(fontSize: 34)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: kGrapeSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: kGrapeDark,
                          ),
                        ),
                      ),
                      const Text(
                        '▶',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: kGrape,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: const Color(0xFFECE6FB),
                      valueColor: const AlwaysStoppedAnimation<Color>(kMint),
                      minHeight: 6,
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
}
