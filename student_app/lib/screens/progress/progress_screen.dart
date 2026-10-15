import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/progress_provider.dart';
import '../../models/progress_summary_model.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProgressProvider>().loadDashboard();
    });
  }

  void _confirmDeleteAttempt(BuildContext context, RecentAttemptItem item) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final progressProvider = context.read<ProgressProvider>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xóa lần luyện tập?'),
        content: Text(
          'Bạn có chắc chắn muốn xóa kết quả lần làm bài "${item.exerciseTitle}" không? Tiến độ sẽ tự động được cập nhật lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              final success = await progressProvider.deleteAttempt(item.attemptId);
              if (mounted) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Đã xóa bản ghi luyện tập' : 'Không thể xóa bản ghi',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAll(BuildContext context) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final progressProvider = context.read<ProgressProvider>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.error),
            SizedBox(width: 8),
            Text('Xóa toàn bộ lịch sử?'),
          ],
        ),
        content: const Text(
          'Hành động này sẽ xóa vĩnh viễn toàn bộ lịch sử luyện tập của bạn theo quyền riêng tư (DATABASE.md §6). Toàn bộ thống kê tiến độ sẽ được đặt lại. Bạn có chắc chắn không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              final success = await progressProvider.deleteAllAttempts();
              if (mounted) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Đã xóa toàn bộ lịch sử luyện tập'
                          : 'Xóa lịch sử thất bại',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xác nhận xóa hết'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>();
    final summary = progress.summary;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Tiến độ học tập'),
        actions: [
          if (summary != null && summary.totalCompleted > 0)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: AppTheme.error),
              tooltip: 'Xóa toàn bộ lịch sử',
              onPressed: progress.isDeleting ? null : () => _confirmDeleteAll(context),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => progress.loadDashboard(),
        color: AppTheme.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (progress.isLoading && summary == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primary),
                  ),
                )
              else if (progress.errorMessage != null && summary == null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.error),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, color: AppTheme.error, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        progress.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => progress.loadDashboard(),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Overview Truthful Metrics
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        icon: Icons.task_alt_rounded,
                        iconColor: AppTheme.primary,
                        bgColor: AppTheme.primaryLight,
                        value: '${summary?.totalCompleted ?? 0}',
                        label: 'Bài đã làm',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        icon: Icons.percent_rounded,
                        iconColor: const Color(0xFF047857),
                        bgColor: const Color(0xFFECFDF5),
                        value: '${summary?.overallAveragePercent ?? 0}%',
                        label: 'Điểm trung bình',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Topics Progress Breakdown
                if (summary != null && summary.byTopic.isNotEmpty) ...[
                  const Text(
                    'Tiến độ theo chủ đề',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: summary.byTopic.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final topic = summary.byTopic[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    topic.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${topic.completedExercises}/${topic.totalPublishedExercises} bài',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: topic.completionRatio,
                                minHeight: 6,
                                backgroundColor: AppTheme.background,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                              ),
                            ),
                            if (topic.completedExercises > 0) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Điểm TB: ${topic.averagePercent}%',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: topic.averagePercent >= 85
                                      ? const Color(0xFF047857)
                                      : (topic.averagePercent >= 60
                                          ? AppTheme.primary
                                          : const Color(0xFFB45309)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // Recent Attempts History
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Lịch sử luyện tập',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    if (summary != null && summary.recent.isNotEmpty)
                      Text(
                        '${summary.recent.length} lần gần nhất',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (summary == null || summary.recent.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.history_rounded, size: 44, color: AppTheme.textMuted),
                        SizedBox(height: 12),
                        Text(
                          'Chưa có lần luyện tập nào',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Kết quả các bài nghe và nói của bạn sẽ được hiển thị chi tiết tại đây.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: summary.recent.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = summary.recent[index];
                      return _buildAttemptItemCard(context, item);
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildAttemptItemCard(BuildContext context, RecentAttemptItem item) {
    Color scoreColor;
    Color scoreBg;
    if (item.percent >= 85) {
      scoreColor = const Color(0xFF047857);
      scoreBg = const Color(0xFFECFDF5);
    } else if (item.percent >= 60) {
      scoreColor = const Color(0xFF1D4ED8);
      scoreBg = const Color(0xFFEFF6FF);
    } else {
      scoreColor = const Color(0xFFDC2626);
      scoreBg = const Color(0xFFFEF2F2);
    }

    final dateStr = item.submittedAt != null
        ? '${item.submittedAt!.day.toString().padLeft(2, '0')}/${item.submittedAt!.month.toString().padLeft(2, '0')} ${item.submittedAt!.hour.toString().padLeft(2, '0')}:${item.submittedAt!.minute.toString().padLeft(2, '0')}'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              item.type.startsWith('listening_')
                  ? Icons.headphones_rounded
                  : Icons.mic_rounded,
              color: AppTheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.exerciseTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.topicTitle} • $dateStr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: scoreBg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${item.percent}%',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: scoreColor,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.textMuted),
            tooltip: 'Xóa bài này',
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            onPressed: () => _confirmDeleteAttempt(context, item),
          ),
        ],
      ),
    );
  }
}
