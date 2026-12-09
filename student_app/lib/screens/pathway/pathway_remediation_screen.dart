import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pathway_models.dart';
import '../../widgets/candy_exercise_helpers.dart';
import '../../providers/pathway_provider.dart';

class PathwayRemediationScreen extends StatefulWidget {
  final String stageId;

  const PathwayRemediationScreen({super.key, required this.stageId});

  @override
  State<PathwayRemediationScreen> createState() => _PathwayRemediationScreenState();
}

class _PathwayRemediationScreenState extends State<PathwayRemediationScreen> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kBg = Color(0xFFFBF9FF);

  RemediationData? _data;
  bool _loading = true;
  bool _submitting = false;
  final Map<String, int> _listeningAnswers = {};
  final Map<String, TextEditingController> _speakingControllers = {};
  Map<String, dynamic>? _submitResult;
  String? _activeSpeakingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _speakingControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await context.read<PathwayProvider>().fetchStageRemediation(widget.stageId);
      for (final s in data.speakingItems) {
        _speakingControllers[s.id] = TextEditingController();
      }
      if (mounted) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _toggleMic(PathwaySpeakingSentence s) {
    setState(() {
      if (_activeSpeakingId == s.id) {
        _activeSpeakingId = null;
        if (_speakingControllers[s.id]?.text.trim().isEmpty ?? true) {
          _speakingControllers[s.id]?.text = s.text;
        }
      } else {
        _activeSpeakingId = s.id;
      }
    });
  }

  Future<void> _submit() async {
    final data = _data;
    if (data == null) return;
    setState(() => _submitting = true);
    try {
      final speakingItems = data.speakingItems
          .map((s) => {'id': s.id, 'spokenText': _speakingControllers[s.id]?.text.trim() ?? ''})
          .toList();
      final res = await context.read<PathwayProvider>().submitStageRemediation(
            widget.stageId,
            listeningAnswers: _listeningAnswers,
            speakingItems: speakingItems,
          );
      if (mounted) {
        setState(() {
          _submitResult = res;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final answered = _listeningAnswers.length +
                            _speakingControllers.values
                                .where((c) => c.text.trim().isNotEmpty)
                                .length;
                        final total = (_data?.listeningItems.length ?? 0) +
                            (_data?.speakingItems.length ?? 0);
                        if (_submitResult != null || answered == 0) {
                          Navigator.pop(context, _submitResult != null);
                          return;
                        }
                        final action = await showCandyPauseExitSheet(
                          context,
                          answeredCount: answered,
                          totalItems: total,
                        );
                        if (!mounted) return;
                        if (action == CandyExitAction.submitNow) {
                          await _submit();
                          return;
                        }
                        if (action == CandyExitAction.exit) {
                          Navigator.pop(context, false);
                        }
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: const Color(0xFFE6DEFA), width: 1.8),
                        ),
                        child: const Icon(Icons.close_rounded, color: kInk, size: 20),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '🩹 Sửa lỗi nhanh',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                    ),
                    if (_data != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: kSunSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '⏱ ${_data!.estimatedMinutes}\'',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: Color(0xFF6B4800),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: kGrape))
                    : _data == null || !_data!.hasErrors
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('✨', style: TextStyle(fontSize: 52)),
                                const SizedBox(height: 10),
                                const Text(
                                  'Không còn lỗi cần sửa!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                    color: kInk,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: kMintDark),
                                  child: const Text('Quay lại'),
                                ),
                              ],
                            ),
                          )
                        : _submitResult != null
                            ? _buildResult()
                            : _buildForm(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final data = _data!;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            physics: const BouncingScrollPhysics(),
            children: [
              ...data.listeningItems.map(_buildWrongListeningCard),
              ...data.speakingItems.map(_buildMissedSpeakingCard),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: GestureDetector(
            onTap: _submitting ? null : _submit,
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
                  BoxShadow(color: kGrapeDark, offset: Offset(0, 5)),
                ],
              ),
              child: Center(
                child: Text(
                  _submitting ? 'Đang kiểm tra...' : 'Hoàn thành sửa lỗi ✨',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWrongListeningCard(PathwayListeningQuestion q) {
    final selected = _listeningAnswers[q.id];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD6DF), width: 2.2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE4EA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: kPeachSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  '🎧 Câu nghe sai',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: kPeachDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            q.prompt,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: kInk),
          ),
          if (q.errorRule.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: kSunSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '💡 ${q.errorRule}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kInk),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ...List.generate(q.options.length, (i) {
            final isSel = selected == i;
            return GestureDetector(
              onTap: () => setState(() => _listeningAnswers[q.id] = i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: isSel ? const Color(0xFFF0EAFF) : const Color(0xFFFAF8FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSel ? kGrape : const Color(0xFFEAE3FB),
                    width: isSel ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        q.options[i],
                        style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
                      ),
                    ),
                    if (isSel) const Icon(Icons.check_circle_rounded, color: kGrape, size: 19),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMissedSpeakingCard(PathwaySpeakingSentence s) {
    final isRec = _activeSpeakingId == s.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD6DF), width: 2.2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFFFE4EA), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: kPeachSoft,
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Text(
              '🎙️ Luyện nói lại',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: kPeachDark),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.text,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk),
          ),
          if (s.previousMissedWords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: s.previousMissedWords
                  .map((w) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: kPeachSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          w,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: kPeachDark,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: () => _toggleMic(s),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRec ? kPeach : kGrape,
                    boxShadow: [
                      BoxShadow(
                        color: isRec ? kPeachDark : kGrapeDark,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    isRec ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _speakingControllers[s.id],
                  style: const TextStyle(fontWeight: FontWeight.w800, color: kInk),
                  decoration: InputDecoration(
                    hintText: 'Nói lại câu...',
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFFAF8FF),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE7DFFA), width: 1.8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: kGrape, width: 1.8),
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

  Widget _buildResult() {
    final res = _submitResult!;
    final allCleared = res['allCleared'] == true;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: allCleared ? kMintSoft : kSunSoft,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Center(
              child: Text(allCleared ? '🥳' : '👍', style: const TextStyle(fontSize: 44)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            allCleared ? 'Đã sửa xong hết lỗi!' : 'Đã sửa một phần lỗi',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kInk),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            onTap: () => Navigator.pop(context, true),
            child: Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: allCleared ? kMint : kGrape,
                boxShadow: [
                  BoxShadow(
                    color: allCleared ? kMintDark : kGrapeDark,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Quay lại bài học ✨',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
