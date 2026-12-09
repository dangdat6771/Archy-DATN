import 'package:flutter/material.dart';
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

  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  @override
  Widget build(BuildContext context) {
    final percent = attempt.result.percent;
    final score = attempt.result.correct;
    final maxScore = attempt.result.total > 0 ? attempt.result.total : 1;
    final ratio = score / maxScore;
    final stars = ratio >= 0.85 ? 3 : (ratio >= 0.55 ? 2 : (ratio > 0 ? 1 : 0));
    final praise = stars == 3
        ? 'Tai thính ghê! 🎧'
        : (stars == 2 ? 'Nghe tốt lắm! 💪' : 'Nghe lại nhé! 🌱');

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
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. 3 Ngôi sao ⭐⭐⭐
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(3, (i) {
                          final earned = i < stars;
                          final size = i == 1 ? 42.0 : 32.0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Opacity(
                              opacity: earned ? 1.0 : 0.25,
                              child:
                                  Text('⭐', style: TextStyle(fontSize: size)),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 10),

                      // 2. Hero Mascot Score Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border:
                                    Border.all(color: Colors.white, width: 4),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/mascot.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Text(
                                      '🦉',
                                      style: TextStyle(fontSize: 44),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$score',
                                    style: const TextStyle(
                                      fontSize: 44,
                                      fontWeight: FontWeight.w900,
                                      color: kInk,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '/$maxScore',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: kMute,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                praise,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: kGrapeDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildStatPill('✅ $score/$maxScore câu'),
                          const SizedBox(width: 8),
                          _buildStatPill('🎯 $percent%'),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 3. Danh sách kết quả từng câu gọn nhẹ
                      if (attempt.itemResults.isNotEmpty)
                        ...List.generate(attempt.itemResults.length, (idx) {
                          final item = attempt.itemResults[idx];
                          final isOk = item.isCorrect;
                          final userAns = item.studentAnswer.isNotEmpty
                              ? item.studentAnswer
                              : '—';
                          final targetAns = item.correctAnswers.isNotEmpty
                              ? item.correctAnswers.first
                              : userAns;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isOk
                                  ? Colors.white
                                  : const Color(0xFFFFF6F8),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: isOk
                                      ? const Color(0xFFEFE9FB)
                                      : const Color(0xFFFFDCE4),
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: isOk ? kMint : kPeach,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${idx + 1}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (isOk)
                                        _buildWordPill(targetAns, isWrong: false)
                                      else ...[
                                        _buildWordPill(userAns, isWrong: true),
                                        _buildWordPill(
                                          targetAns,
                                          isWrong: false,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),

              // 4. Bottom 3D Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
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
                        child: const Center(
                          child: Text(
                            'Học tiếp ✨',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: onRetry,
                      child: const Text(
                        '↺ Làm lại bài này',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: kGrapeDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill(String text) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEFE9FB), offset: Offset(0, 3)),
        ],
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: kInk,
          ),
        ),
      ),
    );
  }

  Widget _buildWordPill(String text, {required bool isWrong}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: isWrong ? kPeachSoft : kMintSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: isWrong ? kPeachDark : kMintDark,
          decoration: isWrong ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}
