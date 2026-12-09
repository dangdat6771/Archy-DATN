import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/pathway_provider.dart';
import '../auth/login_screen.dart';
import '../progress/practice_history_screen.dart';
import 'feedback_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  void _showChangePasswordDialog(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.only(
                top: 16,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: kBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2DAF7),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '🔑 Đổi mật khẩu',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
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
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: currentPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Mật khẩu hiện tại',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: kGrape,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide:
                                const BorderSide(color: Color(0xFFE4DCFA)),
                          ),
                        ),
                        validator: (val) => val == null || val.isEmpty
                            ? 'Vui lòng nhập mật khẩu hiện tại'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Mật khẩu mới (Tối thiểu 8 ký tự)',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(
                            Icons.key_rounded,
                            size: 20,
                            color: kGrape,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide:
                                const BorderSide(color: Color(0xFFE4DCFA)),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Vui lòng nhập mật khẩu mới';
                          }
                          if (val.length < 8) return 'Tối thiểu 8 ký tự';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Xác nhận mật khẩu mới',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                            color: kMint,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide:
                                const BorderSide(color: Color(0xFFE4DCFA)),
                          ),
                        ),
                        validator: (val) {
                          if (val != newPasswordController.text) {
                            return 'Mật khẩu không khớp';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: isSubmitting
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final messenger =
                                    ScaffoldMessenger.of(context);
                                final navigator =
                                    Navigator.of(bottomSheetContext);
                                setSheetState(() => isSubmitting = true);
                                final auth = context.read<AuthProvider>();
                                final success = await auth.changePassword(
                                  currentPasswordController.text,
                                  newPasswordController.text,
                                );
                                setSheetState(() => isSubmitting = false);
                                navigator.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      success
                                          ? 'Đổi mật khẩu thành công ✨'
                                          : (auth.errorMessage ??
                                              'Đổi mật khẩu thất bại'),
                                    ),
                                  ),
                                );
                              },
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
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
                              isSubmitting ? 'Đang lưu...' : 'Lưu mật khẩu ✨',
                              style: const TextStyle(
                                fontSize: 16,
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
              ),
            );
          },
        );
      },
    );
  }

  void _showMicrophoneInfoSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFE2DAF7),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: kPeachSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Center(
                child: Text('🎙️', style: TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Quyền riêng tư & Micro',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: kInk,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Archy chỉ thu âm khi bạn bấm nút Micro trong bài luyện nói để AI Gemini nhận diện câu nói của bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: kMute,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.of(sheetContext).pop(),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFA084FF), kGrape],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF5A3FCB), offset: Offset(0, 5)),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'Đã hiểu ✨',
                    style: TextStyle(
                      fontSize: 16,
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
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text(
          '👋 Đăng xuất tài khoản?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: kInk,
          ),
        ),
        content: const Text(
          'Hẹn gặp lại bạn ở buổi luyện nghe – nói tiếp theo nhé!',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: kMute,
            height: 1.45,
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(dialogCtx).pop(),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: kGrapeSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text(
                        'Ở lại',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: kGrapeDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    Navigator.of(dialogCtx).pop();
                    await context.read<AuthProvider>().logout();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    }
                  },
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: kPeach,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(color: kPeachDark, offset: Offset(0, 3)),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'Đăng xuất',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final progressProvider = context.watch<ProgressProvider>();
    final pathwayProvider = context.watch<PathwayProvider>();
    final summary = progressProvider.summary;
    final user = authProvider.user;
    final name = (user?.displayName.isNotEmpty == true)
        ? user!.displayName
        : 'Nguyễn Minh Anh';
    final email = user?.email ?? 'minhanh.k22@arch.edu.vn';
    final initials = name.trim().isNotEmpty
        ? name
            .trim()
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : 'MA';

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
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ==================== 1. CANDY 3D HERO PROFILE CARD ====================
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kGrape.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFD9CFFA),
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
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
                              name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: kMute,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                '🎓 Sinh viên Kiến trúc',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: kGrapeDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/mascot.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Text('🦉', style: TextStyle(fontSize: 28)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ==================== 1B. THÀNH TÍCH HỌC TẬP REAL-TIME ====================
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 5)),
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
                              color: kSunSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'Lv.${progressProvider.learnerLevel} · ${progressProvider.learnerRankTitle}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF7A5200),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '⚡ ${progressProvider.totalXp} XP',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildProfileStatPill(
                              emoji: '✅',
                              value: '${summary?.totalAttempts ?? 0}',
                              label: 'Lượt học',
                              bg: kMintSoft,
                              fg: kMintDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildProfileStatPill(
                              emoji: '🎯',
                              value: '${summary?.averagePercent ?? 0}%',
                              label: 'Điểm TB',
                              bg: kSkySoft,
                              fg: const Color(0xFF1E70B8),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildProfileStatPill(
                              emoji: '🔥',
                              value: '${progressProvider.activeDaysThisWeek}d',
                              label: 'Tuần này',
                              bg: kPeachSoft,
                              fg: kPeachDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildProfileStatPill(
                              emoji: '📌',
                              value: '${pathwayProvider.reviewList.length}',
                              label: 'Cần ôn',
                              bg: kSunSoft,
                              fg: const Color(0xFF7A5200),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ==================== 2. TÀI KHOẢN ====================
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    '✨ TÀI KHOẢN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: kMute,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),

                _buildCandyMenuTile(
                  emoji: '🧑‍🎓',
                  bg: kGrapeSoft,
                  title: 'Tên hiển thị',
                  subtitle: name,
                  onTap: () {},
                ),
                const SizedBox(height: 10),
                _buildCandyMenuTile(
                  emoji: '🔑',
                  bg: kSunSoft,
                  title: 'Đổi mật khẩu',
                  subtitle: 'Cập nhật mật khẩu bảo mật',
                  onTap: () => _showChangePasswordDialog(context),
                ),

                const SizedBox(height: 20),

                // ==================== 3. DỮ LIỆU & THIẾT BỊ ====================
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    '🎧 DỮ LIỆU & THIẾT BỊ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: kMute,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),

                _buildCandyMenuTile(
                  emoji: '📜',
                  bg: kMintSoft,
                  title: 'Lịch sử luyện tập của tôi',
                  subtitle: 'Xem điểm số & các bài đã hoàn thành',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PracticeHistoryScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _buildCandyMenuTile(
                  emoji: '🎙️',
                  bg: kPeachSoft,
                  title: 'Micro & Tai nghe Bluetooth',
                  subtitle: 'Hỗ trợ thu âm giọng nói thật & AI STT',
                  onTap: () => _showMicrophoneInfoSheet(context),
                ),
                const SizedBox(height: 10),
                _buildCandyMenuTile(
                  emoji: '💬',
                  bg: kSkySoft,
                  title: 'Gửi góp ý & Báo lỗi ứng dụng',
                  subtitle: 'Đề xuất cải tiến & theo dõi phản hồi từ Admin',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const FeedbackScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // ==================== 4. LOGOUT 3D BUTTON ====================
                GestureDetector(
                  onTap: () => _confirmLogout(context),
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFA3B4), kPeach],
                      ),
                      boxShadow: const [
                        BoxShadow(color: kPeachDark, offset: Offset(0, 5)),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        '👋 Đăng xuất tài khoản',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Archy English · Candy Pastel Edition 🦉',
                    style: TextStyle(
                      fontSize: 12,
                      color: kMute,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCandyMenuTile({
    required String emoji,
    required Color bg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 21)),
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
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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

  Widget _buildProfileStatPill({
    required String emoji,
    required String value,
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: kMute,
            ),
          ),
        ],
      ),
    );
  }
}
