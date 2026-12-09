import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/topic_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/pathway_provider.dart';
import 'home/home_screen.dart';
import 'learn/learn_screen.dart';
import 'progress/progress_screen.dart';
import 'profile/profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);

  int? _currentIndexVal;
  int get _currentIndex => _currentIndexVal ?? 0;
  set _currentIndex(int val) => _currentIndexVal = val;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Tự động đồng bộ dữ liệu mới nhất từ Admin Web mỗi khi sinh viên mở lại app
      context.read<TopicProvider>().loadTopics();
      context.read<ProgressProvider>().loadDashboard();
      context.read<PathwayProvider>().loadReviewList();
    }
  }

  void _switchTab(int index) {
    if (_currentIndex != index) {
      // Tự động đồng bộ tiến độ, chủ đề và danh sách ôn khi chuyển tab
      context.read<ProgressProvider>().loadDashboard();
      context.read<PathwayProvider>().loadReviewList();
      if (index == 0 || index == 1 || index == 2) {
        context.read<TopicProvider>().loadTopics();
      }
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(onTabSwitch: _switchTab),
      const LearnScreen(),
      const ProgressScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).padding.bottom + 10,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: Color(0xFFEAE2FA), width: 2),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x148B6CF6),
              blurRadius: 20,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildCandyNavPill(
              index: 0,
              emoji: '🏠',
              label: 'Trang chủ',
            ),
            _buildCandyNavPill(
              index: 1,
              emoji: '📚',
              label: 'Học tập',
            ),
            _buildCandyNavPill(
              index: 2,
              emoji: '🏆',
              label: 'Tiến độ',
            ),
            _buildCandyNavPill(
              index: 3,
              emoji: '🧑‍🎓',
              label: 'Cá nhân',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCandyNavPill({
    required int index,
    required String emoji,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _switchTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 15 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? kGrapeSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: isSelected
              ? Border.all(color: const Color(0xFFD6C6FA), width: 1.8)
              : null,
          boxShadow: isSelected
              ? const [
                  BoxShadow(color: Color(0xFFE3D8FA), offset: Offset(0, 3)),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: kGrapeDark,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
