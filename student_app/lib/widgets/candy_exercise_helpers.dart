import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum CandyResumeAction { resume, restart, submitNow }

/// Bảng "Tiếp tục bài đang làm dở" phong cách Candy Pastel 3D đồng bộ toàn app
Future<CandyResumeAction> showCandyResumeDialog(
  BuildContext context, {
  required int answeredCount,
  required int totalItems,
  bool allAnswered = false,
  String? extraNote,
}) async {
  final int dotTotal = totalItems.clamp(1, 10);
  final int dotFilled = totalItems > 0
      ? ((answeredCount / totalItems) * dotTotal).round().clamp(0, dotTotal)
      : 0;

  final Color primaryColor =
      allAnswered ? const Color(0xFF34CDB0) : const Color(0xFF8B6CF6);
  final Color primaryDark =
      allAnswered ? const Color(0xFF1FA98F) : const Color(0xFF6C4FE0);

  final result = await showGeneralDialog<CandyResumeAction>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    barrierLabel: 'ResumeDialog',
    barrierColor: const Color(0xFF1E1938).withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, anim1, anim2) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFDFBFF),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: Colors.white,
                  width: 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2E2950).withValues(alpha: 0.22),
                    blurRadius: 32,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                    // Mascot Archy tròn dễ thương
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: allAnswered
                              ? const Color(0xFF34CDB0)
                              : const Color(0xFFE4DAFB),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.22),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/mascot.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              allAnswered ? '🎉' : '🦉',
                              style: const TextStyle(fontSize: 30),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      allAnswered
                          ? 'Xong hết rồi, nộp thôi! 🎉'
                          : 'Chào mừng quay lại! ✨',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF2E2950),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Thanh chấm tiến độ ●○○ + Đã làm X/Y câu
                    if (totalItems > 0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ...List.generate(dotTotal, (i) {
                            final filled = i < dotFilled;
                            return Container(
                              width: filled ? 11 : 9,
                              height: filled ? 11 : 9,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: filled
                                    ? primaryColor
                                    : const Color(0xFFE4DDF7),
                              ),
                            );
                          }),
                          const SizedBox(width: 8),
                          Text(
                            'Đã làm $answeredCount/$totalItems câu',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF2E2950),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Hộp trạng thái pastel
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: allAnswered
                            ? const Color(0xFFDDF8F1)
                            : const Color(0xFFF3EEFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: allAnswered
                              ? const Color(0xFF34CDB0).withValues(alpha: 0.45)
                              : const Color(0xFFE4DAFB),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        extraNote ??
                            (allAnswered
                                ? '✨ Bạn đã trả lời đủ câu — nộp ngay để ghi nhận điểm nhé!'
                                : '☁️ Các câu bạn làm trước đó đã được giữ nguyên'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: allAnswered
                              ? const Color(0xFF157A66)
                              : const Color(0xFF6C4FE0),
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Nút chính 3D Candy
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(
                        allAnswered
                            ? CandyResumeAction.submitNow
                            : CandyResumeAction.resume,
                      ),
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: allAnswered
                                ? const [Color(0xFF56DFC4), Color(0xFF34CDB0)]
                                : const [Color(0xFFA084FF), Color(0xFF8B6CF6)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primaryDark,
                              offset: const Offset(0, 4),
                            ),
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            allAnswered
                                ? 'Nộp bài luôn 🚀'
                                : 'Tiếp tục làm bài 🚀',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (allAnswered) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () =>
                            Navigator.of(ctx).pop(CandyResumeAction.resume),
                        child: Container(
                          width: double.infinity,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3EEFF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Center(
                            child: Text(
                              'Xem lại bài trước khi nộp',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF6C4FE0),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    // Nút phụ nhẹ ở dưới cùng
                    TextButton(
                      onPressed: () =>
                          Navigator.of(ctx).pop(CandyResumeAction.restart),
                      child: const Text(
                        'Làm lại từ đầu',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFE9607A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    transitionBuilder: (ctx, anim, secAnim, child) {
      final sigma = 6.0 * anim.value;
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return Stack(
        fit: StackFit.expand,
        children: [
          if (sigma > 0.1)
            BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: const SizedBox.expand(),
            ),
          FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        ],
      );
    },
  );
  await Future<void>.delayed(const Duration(milliseconds: 50));
  return result ?? CandyResumeAction.resume;
}

enum CandyExitAction { stay, exit, submitNow }

/// Bảng "Tạm dừng" dạng Bottom Sheet phong cách Candy Pastel 3D khi sinh viên ấn dấu X / Back
/// - Đang làm dở: "Nghỉ một chút nhé! ☕" + chấm tiến độ ●●●○○ + "Đã lưu tự động · còn 24 giờ" + nút chính "Làm tiếp nào 💪"
/// - Đã làm hết câu: "Xong hết rồi! 🎉" + nút chính "Nộp bài luôn 🚀"
/// - Thi vượt: nền cảnh báo vàng nhẹ, báo lượt đã tính & giữ nguyên tập câu
/// - Đang tải bản thu: nhắc đợi lưu bản thu xong để không mất bài nói
Future<CandyExitAction> showCandyPauseExitSheet(
  BuildContext context, {
  required int answeredCount,
  required int totalItems,
  bool isChallenge = false,
  int? challengeUsed,
  int? challengeMax,
  bool isUploadingAudio = false,
  bool isOfflineSaved = false,
}) async {
  final bool allAnswered = totalItems > 0 && answeredCount >= totalItems;
  final int dotTotal = totalItems.clamp(1, 10);
  final int dotFilled = totalItems > 0
      ? ((answeredCount / totalItems) * dotTotal).round().clamp(0, dotTotal)
      : 0;

  final String title = isUploadingAudio
      ? 'Đang lưu bản thu của bạn...'
      : isChallenge
          ? 'Tạm dừng bài Thi vượt?'
          : allAnswered
              ? 'Xong hết rồi! 🎉'
              : 'Nghỉ một chút nhé! ☕';

  final String statusLine = isUploadingAudio
      ? 'Chờ một giây để bản thu được lưu an toàn lên máy chủ nhé.'
      : isChallenge
          ? '⚠️ Lượt ${challengeUsed ?? 1}/${challengeMax ?? 3} đã được tính · Thoát ra vẫn giữ nguyên tập câu hỏi.'
          : isOfflineSaved
              ? '📱 Đã lưu trên máy · sẽ tự đồng bộ khi có mạng'
              : '☁️ Đã lưu tự động · quay lại trong 24 giờ';

  final Color accentPrimary =
      allAnswered && !isChallenge ? const Color(0xFF34CDB0) : const Color(0xFF8B6CF6);
  final Color accentDark =
      allAnswered && !isChallenge ? const Color(0xFF1FA98F) : const Color(0xFF6C4FE0);

  final result = await showGeneralDialog<CandyExitAction>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: !isUploadingAudio,
    barrierLabel: 'PauseExitDialog',
    barrierColor: const Color(0xFF1E1938).withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, anim1, anim2) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFDFBFF),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2E2950).withValues(alpha: 0.22),
                    blurRadius: 32,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
          // Mascot Archy tròn dễ thương
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: isChallenge
                    ? const Color(0xFFFFC84A)
                    : const Color(0xFFE6DEFA),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isChallenge
                          ? const Color(0xFFFFC84A)
                          : const Color(0xFF8B6CF6))
                      .withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/mascot.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    isChallenge ? '⚡' : '🦉',
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2E2950),
            ),
          ),
          const SizedBox(height: 10),

          // Thanh chấm tiến độ ●●●○○ + Đã làm X/Y câu
          if (totalItems > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ...List.generate(dotTotal, (i) {
                  final filled = i < dotFilled;
                  return Container(
                    width: filled ? 11 : 9,
                    height: filled ? 11 : 9,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? (allAnswered
                              ? const Color(0xFF34CDB0)
                              : const Color(0xFF8B6CF6))
                          : const Color(0xFFE4DDF7),
                    ),
                  );
                }),
                const SizedBox(width: 8),
                Text(
                  'Đã làm $answeredCount/$totalItems câu',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2E2950),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Hộp trạng thái lưu tự động / cảnh báo thi vượt
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isChallenge
                  ? const Color(0xFFFFF6DB)
                  : const Color(0xFFF3EEFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isChallenge
                    ? const Color(0xFFFFC84A)
                    : const Color(0xFFE4DAFB),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isUploadingAudio) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF8B6CF6),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    statusLine,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isChallenge
                          ? const Color(0xFF7A5200)
                          : const Color(0xFF6C4FE0),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Nút chính 3D Candy
          GestureDetector(
            onTap: () => Navigator.of(ctx).pop(
              allAnswered && !isChallenge && !isUploadingAudio
                  ? CandyExitAction.submitNow
                  : CandyExitAction.stay,
            ),
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: allAnswered && !isChallenge && !isUploadingAudio
                      ? const [Color(0xFF56DFC4), Color(0xFF34CDB0)]
                      : const [Color(0xFFA084FF), Color(0xFF8B6CF6)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentDark,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: accentPrimary.withValues(alpha: 0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  allAnswered && !isChallenge && !isUploadingAudio
                      ? 'Nộp bài luôn 🚀'
                      : 'Làm tiếp nào 💪',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Nút phụ nhẹ nhàng phía dưới
          TextButton(
            onPressed: isUploadingAudio
                ? null
                : () => Navigator.of(ctx).pop(CandyExitAction.exit),
            child: Text(
              allAnswered && !isChallenge
                  ? 'Thoát, nộp sau'
                  : 'Tạm dừng & thoát',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: isUploadingAudio
                    ? const Color(0xFFC5BFE0)
                    : const Color(0xFF8F8AA8),
              ),
            ),
          ),
        ],
      ),
    ),
            ),
          ),
        ),
      ),
    transitionBuilder: (ctx, anim, secAnim, child) {
      final sigma = 6.0 * anim.value;
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return Stack(
        fit: StackFit.expand,
        children: [
          if (sigma > 0.1)
            BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: const SizedBox.expand(),
            ),
          FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        ],
      );
    },
  );
  if (result == CandyExitAction.exit) {
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }
  return result ?? CandyExitAction.stay;
}

/// Wrapper tương thích ngược (trả về true nếu người dùng chọn Thoát)
Future<bool> showCandyExitConfirmDialog(
  BuildContext context, {
  String title = 'Tạm dừng bài luyện tập?',
  String message =
      'Các câu bạn đã làm đã được lưu tự động. Bạn có thể quay lại làm tiếp trong vòng 24 giờ mà không bị tính lỗi.',
  int answeredCount = 0,
  int totalItems = 0,
  bool isChallenge = false,
  int? challengeUsed,
  int? challengeMax,
}) async {
  final action = await showCandyPauseExitSheet(
    context,
    answeredCount: answeredCount,
    totalItems: totalItems,
    isChallenge: isChallenge,
    challengeUsed: challengeUsed,
    challengeMax: challengeMax,
  );
  return action == CandyExitAction.exit;
}

/// Banner trạng thái đồng bộ kết quả bài làm lên máy chủ (có nút chạm để thử lại khi lỗi mạng)
Widget buildCandySyncBanner({
  required bool syncSaved,
  required String? syncError,
  required VoidCallback onRetry,
  bool isPathway = false,
}) {
  if (syncSaved) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF8F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF34CDB0).withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_done_rounded,
            size: 17,
            color: Color(0xFF1FA98F),
          ),
          const SizedBox(width: 7),
          Text(
            isPathway
                ? 'Đã lưu kết quả Lộ trình ✓'
                : 'Đã lưu vào Tiến độ & Lịch sử ✓',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1FA98F),
            ),
          ),
        ],
      ),
    );
  }

  if (syncError != null) {
    return GestureDetector(
      onTap: onRetry,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE9EE),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF8BA0), width: 1.5),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: Color(0xFFE9607A),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Chưa lưu được tiến độ ($syncError) · Chạm để thử lại',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE9607A),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.refresh_rounded,
              size: 18,
              color: Color(0xFFE9607A),
            ),
          ],
        ),
      ),
    );
  }

  return const SizedBox.shrink();
}
