import 'package:flutter/material.dart';
import '../core/services/ai_student_service.dart';
import 'global_ai_vocab_overlay.dart';

/// Mở khung tra từ điển AI nhỏ gọn giữa màn hình (nền mờ)
Future<void> showAiVocabLookupSheet(
  BuildContext context, {
  required String term,
  String? contextSentence,
  String? topicTitle,
  String? lessonTitle,
}) async {
  await showAiCompactDictionaryDialog(
    context,
    initialTerm: term,
    contextSentence: contextSentence,
    topicTitle: topicTitle,
    lessonTitle: lessonTitle,
  );
}

/// Mở khung nhập nhanh từ để tra nghĩa với AI
Future<void> showAiQuickVocabSearchSheet(
  BuildContext context, {
  String? topicTitle,
  String? lessonTitle,
  String? contextSentence,
}) async {
  await showAiCompactDictionaryDialog(
    context,
    contextSentence: contextSentence,
    topicTitle: topicTitle,
    lessonTitle: lessonTitle,
  );
}

class _AiVocabSheetBody extends StatefulWidget {
  final String term;
  final String? contextSentence;
  final String? topicTitle;
  final String? lessonTitle;

  const _AiVocabSheetBody({
    required this.term,
    this.contextSentence,
    this.topicTitle,
    this.lessonTitle,
  });

  @override
  State<_AiVocabSheetBody> createState() => _AiVocabSheetBodyState();
}

class _AiVocabSheetBodyState extends State<_AiVocabSheetBody> {
  AiVocabResult? _result;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await AiStudentService.instance.lookupTerm(
      term: widget.term,
      contextSentence: widget.contextSentence,
      topicTitle: widget.topicTitle,
      lessonTitle: widget.lessonTitle,
    );
    if (mounted) {
      setState(() {
        _result = res;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.of(context).padding.bottom + 22,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFDFBFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFDCD3F5),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFF8B6CF6)),
                    SizedBox(height: 12),
                    Text(
                      'Archy đang tra nghĩa theo ngữ cảnh... ✨',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8F8AA8),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_result == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Chưa tra được từ này lúc này, bạn thử lại sau nhé.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8F8AA8),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    _result!.term,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2E2950),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _result!.cached
                        ? const Color(0xFFDDF8F1)
                        : const Color(0xFFF0EAFF),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    _result!.cached ? '⚡ Miễn phí' : '✨ AI',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _result!.cached
                          ? const Color(0xFF1FA98F)
                          : const Color(0xFF6C4FE0),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                if (_result!.ipa.isNotEmpty)
                  Text(
                    _result!.ipa,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6C4FE0),
                    ),
                  ),
                if (_result!.partOfSpeech.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5D6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _result!.partOfSpeech,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF7A5200),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEBE4FA), width: 1.6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _result!.meaningVi,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2E2950),
                    ),
                  ),
                  if (_result!.contextMeaningVi.isNotEmpty &&
                      _result!.contextMeaningVi != _result!.meaningVi) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Trong bài: ${_result!.contextMeaningVi}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6C4FE0),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_result!.exampleEn.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0FD),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '💬 ${_result!.exampleEn}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2E2950),
                      ),
                    ),
                    if (_result!.exampleVi.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        _result!.exampleVi,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF8F8AA8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_result!.memoryTip.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '💡 Mẹo nhớ: ${_result!.memoryTip}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1FA98F),
                ),
              ),
            ],
            if (_result!.quota != null) ...[
              const SizedBox(height: 12),
              Text(
                'Lượt tra AI hôm nay: còn ${_result!.quota!.remaining}/${_result!.quota!.limit} (từ đã lưu luôn miễn phí)',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8F8AA8),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet giải thích câu làm sai theo yêu cầu ("✨ Giải thích với AI")
Future<void> showAiMistakeExplainerSheet(
  BuildContext context, {
  required String questionText,
  required String studentAnswer,
  required String correctAnswer,
  List<String>? options,
  String? transcript,
  String? staticExplanation,
  String? exerciseType,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _AiMistakeSheetBody(
      questionText: questionText,
      studentAnswer: studentAnswer,
      correctAnswer: correctAnswer,
      options: options,
      transcript: transcript,
      staticExplanation: staticExplanation,
      exerciseType: exerciseType,
    ),
  );
}

class _AiMistakeSheetBody extends StatefulWidget {
  final String questionText;
  final String studentAnswer;
  final String correctAnswer;
  final List<String>? options;
  final String? transcript;
  final String? staticExplanation;
  final String? exerciseType;

  const _AiMistakeSheetBody({
    required this.questionText,
    required this.studentAnswer,
    required this.correctAnswer,
    this.options,
    this.transcript,
    this.staticExplanation,
    this.exerciseType,
  });

  @override
  State<_AiMistakeSheetBody> createState() => _AiMistakeSheetBodyState();
}

class _AiMistakeSheetBodyState extends State<_AiMistakeSheetBody> {
  AiMistakeExplanation? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await AiStudentService.instance.explainMistake(
      questionText: widget.questionText,
      studentAnswer: widget.studentAnswer,
      correctAnswer: widget.correctAnswer,
      options: widget.options,
      transcript: widget.transcript,
      staticExplanation: widget.staticExplanation,
      exerciseType: widget.exerciseType,
    );
    if (mounted) {
      setState(() {
        _data = res;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.of(context).padding.bottom + 22,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFDFBFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFDCD3F5),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Text('✨', style: TextStyle(fontSize: 20)),
              SizedBox(width: 6),
              Text(
                'Gia sư AI giải thích',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2E2950),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: Color(0xFF8B6CF6)),
                    SizedBox(height: 12),
                    Text(
                      'Đang phân tích lỗi sai cho bạn... ✨',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8F8AA8),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_data == null)
            const Text(
              'Không thể tải giải thích lúc này, bạn thử lại nhé.',
              style: TextStyle(color: Color(0xFF8F8AA8), fontWeight: FontWeight.w700),
            )
          else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEBE4FA), width: 1.6),
              ),
              child: Text(
                _data!.whyWrongVi,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2E2950),
                  height: 1.45,
                ),
              ),
            ),
            if (_data!.listeningTipVi.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF8F1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '🎧 Mẹo nghe: ${_data!.listeningTipVi}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF157A66),
                  ),
                ),
              ),
            ],
            if (_data!.keyPhraseEn.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EAFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '🔑 ${_data!.keyPhraseEn}${_data!.keyPhraseVi.isNotEmpty ? " · ${_data!.keyPhraseVi}" : ""}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6C4FE0),
                  ),
                ),
              ),
            ],
            if (_data!.quota != null) ...[
              const SizedBox(height: 12),
              Text(
                _data!.quotaExceeded
                    ? 'Bạn đã dùng hết ${_data!.quota!.limit} lượt giải thích AI hôm nay (đang hiện giải thích sẵn).'
                    : 'Còn ${_data!.quota!.remaining}/${_data!.quota!.limit} lượt giải thích AI hôm nay',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8F8AA8),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
