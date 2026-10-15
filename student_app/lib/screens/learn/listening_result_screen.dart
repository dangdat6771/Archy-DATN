import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/attempt_model.dart';
import '../../models/exercise_model.dart';

class ListeningResultScreen extends StatelessWidget {
  final AttemptModel attempt;
  final ExerciseModel exercise;
  final VoidCallback onRetry;

  const ListeningResultScreen({
    super.key,
    required this.attempt,
    required this.exercise,
    required this.onRetry,
  });

  Color _getScoreColor(int percent) {
    if (percent >= 80) return AppTheme.success;
    if (percent >= 60) return AppTheme.warning;
    return AppTheme.error;
  }

  String _getFeedbackMessage(int percent) {
    if (percent == 100) return 'Xuất sắc! Bạn đã trả lời đúng tất cả các câu.';
    if (percent >= 80) return 'Rất tốt! Bạn nắm bắt hội thoại kiến trúc rất chuẩn.';
    if (percent >= 60) return 'Khá tốt! Hãy nghe lại một lần nữa để cải thiện thêm.';
    return 'Cần cố gắng thêm! Hãy nghe kỹ lại file audio và đọc phần giải thích bên dưới.';
  }

  @override
  Widget build(BuildContext context) {
    final result = attempt.result;
    final scoreColor = _getScoreColor(result.percent);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Kết quả luyện nghe'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Score Summary Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Score Circular Indicator
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scoreColor.withValues(alpha: 0.1),
                      border: Border.all(color: scoreColor, width: 3),
                    ),
                    child: Center(
                      child: Text(
                        '${result.percent}%',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: scoreColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Đúng ${result.correct} / ${result.total} câu hỏi',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _getFeedbackMessage(result.percent),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Detailed Item Review Title
            const Text(
              'Chi tiết đáp án & Giải thích',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
            ),
            const SizedBox(height: 12),

            // Item Results List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: attempt.itemResults.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = attempt.itemResults[index];
                // Find matching question prompt if available
                final question = exercise.questions.length > index
                    ? exercise.questions[index]
                    : null;
                final prompt = question?.prompt ?? 'Câu hỏi ${index + 1}';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: item.isCorrect
                          ? AppTheme.success.withValues(alpha: 0.3)
                          : AppTheme.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            item.isCorrect
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: item.isCorrect ? AppTheme.success : AppTheme.error,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Câu ${index + 1}: $prompt',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Câu trả lời của bạn: ',
                                  style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                                ),
                                Expanded(
                                  child: Text(
                                    item.studentAnswer.isNotEmpty
                                        ? item.studentAnswer
                                        : '(Chưa trả lời)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: item.isCorrect ? AppTheme.success : AppTheme.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!item.isCorrect && item.correctAnswers.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Text(
                                    'Đáp án chuẩn: ',
                                    style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.correctAnswers.join(' / '),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (item.explanation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb_outline, size: 16, color: AppTheme.warning),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.explanation,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // Action Buttons
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onRetry();
              },
              icon: const Icon(Icons.replay_rounded, size: 20),
              label: const Text('Luyện lại bài này'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Quay lại danh sách bài tập'),
            ),
          ],
        ),
      ),
    );
  }
}
