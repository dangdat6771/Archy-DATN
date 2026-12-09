import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/services/ai_student_service.dart';
import '../providers/auth_provider.dart';

/// Lưu nhanh 5 từ vừa tra trong phiên để sinh viên chạm xem lại cực nhanh
final List<String> _recentAiTerms = [];

class _AiVocabOpenRequest {
  final String? initialTerm;
  final String? contextSentence;
  final String? topicTitle;
  final String? lessonTitle;

  const _AiVocabOpenRequest({
    this.initialTerm,
    this.contextSentence,
    this.topicTitle,
    this.lessonTitle,
  });
}

/// Bộ điều khiển mở khung Từ điển AI nổi từ bất kỳ màn hình nào
final ValueNotifier<_AiVocabOpenRequest?> _aiVocabOverlayTrigger =
    ValueNotifier<_AiVocabOpenRequest?>(null);

/// Mở khung Từ điển AI nổi linh động (không khóa màn hình phía sau, kéo thả tự do)
Future<void> showAiCompactDictionaryDialog(
  BuildContext context, {
  String? initialTerm,
  String? contextSentence,
  String? topicTitle,
  String? lessonTitle,
}) async {
  _aiVocabOverlayTrigger.value = _AiVocabOpenRequest(
    initialTerm: initialTerm,
    contextSentence: contextSentence,
    topicTitle: topicTitle,
    lessonTitle: lessonTitle,
  );
}

/// Lớp nổi toàn app:
/// - Khi thu gọn: bong bóng tròn Mascot Archy + huy hiệu vàng `Aa` (kéo thả tự do, tự hít mép).
/// - Khi mở: khung Từ điển AI nhỏ gọn vừa đủ nội dung, KHÔNG khóa màn hình phía sau,
///   sinh viên có thể vừa kéo thả khung đi bất kỳ đâu vừa đọc đề / transcript phía sau!
class GlobalAiVocabOverlay extends StatelessWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const GlobalAiVocabOverlay({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => _GlobalAiVocabLayer(navigatorKey: navigatorKey),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlobalAiVocabLayer extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;

  const _GlobalAiVocabLayer({required this.navigatorKey});

  @override
  State<_GlobalAiVocabLayer> createState() => _GlobalAiVocabLayerState();
}

class _GlobalAiVocabLayerState extends State<_GlobalAiVocabLayer> {
  static const double _bubbleSize = 54;
  static const double _cardWidth = 304;
  static const double _edgeMargin = 12;

  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF2ECFF);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kSunSoft = Color(0xFFFFF5D6);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);

  double? _bubbleLeft;
  double? _bubbleTop;
  bool? _isDraggingBubble;

  bool? _isExpanded;
  double? _cardLeft;
  double? _cardTop;

  TextEditingController? _ctrl;
  AiVocabResult? _result;
  bool? _loading;
  String? _errorMsg;
  _AiVocabOpenRequest? _activeContext;

  bool get _safeDraggingBubble => _isDraggingBubble ?? false;
  bool get _safeExpanded => _isExpanded ?? false;
  bool get _safeLoading => _loading ?? false;
  TextEditingController get _safeCtrl => _ctrl ??= TextEditingController();

  @override
  void initState() {
    super.initState();
    _aiVocabOverlayTrigger.addListener(_onExternalTrigger);
  }

  @override
  void dispose() {
    _aiVocabOverlayTrigger.removeListener(_onExternalTrigger);
    _ctrl?.dispose();
    super.dispose();
  }

  void _onExternalTrigger() {
    final req = _aiVocabOverlayTrigger.value;
    if (req == null || !mounted) return;
    _aiVocabOverlayTrigger.value = null;
    setState(() {
      _isExpanded = true;
      _activeContext = req;
      if (req.initialTerm != null && req.initialTerm!.trim().isNotEmpty) {
        _safeCtrl.text = req.initialTerm!.trim();
      }
    });
    if (req.initialTerm != null && req.initialTerm!.trim().isNotEmpty) {
      _lookup(req.initialTerm!.trim());
    }
  }

  Future<void> _lookup(String rawTerm) async {
    final term = rawTerm.trim();
    if (term.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    AiVocabResult? res;
    String? errText;
    try {
      res = await AiStudentService.instance.lookupTerm(
        term: term,
        contextSentence: _activeContext?.contextSentence,
        topicTitle: _activeContext?.topicTitle,
        lessonTitle: _activeContext?.lessonTitle,
      );
      if (res == null) {
        errText = 'Không nhận được phản hồi từ máy chủ AI. Hãy kiểm tra backend đang chạy.';
      }
    } catch (e) {
      errText = e.toString().replaceFirst('ApiException: ', '');
    }

    if (!mounted) return;
    if (res != null) {
      _recentAiTerms.removeWhere((w) => w.toLowerCase() == term.toLowerCase());
      _recentAiTerms.insert(0, term);
      if (_recentAiTerms.length > 5) {
        _recentAiTerms.removeRange(5, _recentAiTerms.length);
      }
    }
    setState(() {
      _loading = false;
      _result = res;
      _errorMsg = errText;
    });
  }

  void _closeCard() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isExpanded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAuthenticated = auth.status == AuthStatus.authenticated;

    if (!isAuthenticated) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;
        final media = MediaQuery.of(context);
        final topSafe = media.padding.top + 10;
        final bottomSafe = media.padding.bottom + 80;
        final keyboardInset = media.viewInsets.bottom;

        // Tọa độ bong bóng
        final curBubbleLeft = (_bubbleLeft ?? (screenW - _bubbleSize - _edgeMargin))
            .clamp(_edgeMargin, screenW - _bubbleSize - _edgeMargin);
        final curBubbleTop = (_bubbleTop ?? (screenH - bottomSafe - _bubbleSize - 16))
            .clamp(topSafe, screenH - bottomSafe - _bubbleSize);

        // Tọa độ khung tra từ nổi (di chuyển linh động trên màn hình)
        final effectiveCardW = _cardWidth.clamp(250.0, screenW - _edgeMargin * 2);
        final defaultCardLeft = (screenW - effectiveCardW) / 2;
        final defaultCardTop = (topSafe + 64).clamp(topSafe, screenH * 0.35);
        final maxCardTop =
            (screenH - keyboardInset - 210).clamp(topSafe, screenH - 180);

        final curCardLeft = (_cardLeft ?? defaultCardLeft)
            .clamp(_edgeMargin, screenW - effectiveCardW - _edgeMargin);
        final curCardTop = (_cardTop ?? defaultCardTop).clamp(topSafe, maxCardTop);

        return Stack(
          children: [
            // 1. Bong bóng Archy Aa (hiện khi khung đang thu gọn)
                        if (!_safeExpanded)
                          AnimatedPositioned(
                            duration: _safeDraggingBubble
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutBack,
                            left: curBubbleLeft,
                            top: curBubbleTop,
                            child: GestureDetector(
                              onTap: () => setState(() => _isExpanded = true),
                              onPanStart: (_) =>
                                  setState(() => _isDraggingBubble = true),
                              onPanUpdate: (details) {
                                setState(() {
                                  _bubbleLeft =
                                      (curBubbleLeft + details.delta.dx).clamp(
                                    _edgeMargin,
                                    screenW - _bubbleSize - _edgeMargin,
                                  );
                                  _bubbleTop =
                                      (curBubbleTop + details.delta.dy).clamp(
                                    topSafe,
                                    screenH - bottomSafe - _bubbleSize,
                                  );
                                });
                              },
                              onPanEnd: (_) {
                                final snapLeft = (curBubbleLeft +
                                            _bubbleSize / 2) <
                                        (screenW / 2)
                                    ? _edgeMargin
                                    : (screenW - _bubbleSize - _edgeMargin);
                                setState(() {
                                  _isDraggingBubble = false;
                                  _bubbleLeft = snapLeft;
                                });
                              },
                              child: _buildFloatingBubble(),
                            ),
                          ),

                        // 2. Khung Từ điển AI nổi nhỏ gọn — kéo thả linh động, không khóa màn hình sau
                        if (_safeExpanded)
                          Positioned(
                            left: curCardLeft,
                            top: curCardTop,
                            width: effectiveCardW,
                            child: Material(
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDFBFF).withValues(alpha: 0.98),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD9CFFA),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2E2950).withValues(alpha: 0.22),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Thanh tiêu đề kéo thả tự do
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (details) {
                            setState(() {
                              _cardLeft = (curCardLeft + details.delta.dx).clamp(
                                _edgeMargin,
                                screenW - effectiveCardW - _edgeMargin,
                              );
                              _cardTop = (curCardTop + details.delta.dy).clamp(
                                topSafe,
                                maxCardTop,
                              );
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFF2ECFF), Color(0xFFFFEEF6)],
                              ),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/mascot.jpg',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Text(
                                          '🦉',
                                          style: TextStyle(fontSize: 15),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Row(
                                    children: [
                                      Text(
                                        'Từ điển AI ✨',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: kInk,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.drag_indicator_rounded,
                                        size: 16,
                                        color: kMute,
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _closeCard,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: kGrapeDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Thân khung nhỏ gọn vừa đủ nội dung
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Ô nhập từ + nút tìm
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _safeCtrl,
                                      textInputAction: TextInputAction.search,
                                      contextMenuBuilder: null,
                                      magnifierConfiguration:
                                          TextMagnifierConfiguration.disabled,
                                      onSubmitted: _lookup,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: kInk,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Nhập từ tiếng Anh...',
                                        hintStyle: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: kMute,
                                        ),
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 9,
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE4DCFA),
                                            width: 1.5,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE4DCFA),
                                            width: 1.5,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          borderSide: const BorderSide(
                                            color: kGrape,
                                            width: 1.8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: _safeLoading
                                        ? null
                                        : () => _lookup(_safeCtrl.text),
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [Color(0xFFA084FF), kGrape],
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: kGrapeDark,
                                            offset: Offset(0, 2.5),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.search_rounded,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Chip từ gần đây (gọn khi chưa tra)
                              if (!_safeLoading &&
                                  _result == null &&
                                  _recentAiTerms.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 5,
                                  runSpacing: 5,
                                  children: _recentAiTerms.map((w) {
                                    return GestureDetector(
                                      onTap: () {
                                        _safeCtrl.text = w;
                                        _lookup(w);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: kGrapeSoft,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          w,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: kGrapeDark,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],

                              // Đang tải
                              if (_safeLoading) ...[
                                const SizedBox(height: 12),
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: kGrape,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Archy đang tra... ✨',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: kMute,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (_errorMsg != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _errorMsg!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFE9607A),
                                  ),
                                ),
                              ] else if (_result != null) ...[
                                const SizedBox(height: 10),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxHeight: 210),
                                  child: SingleChildScrollView(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFFEBE4FA),
                                          width: 1.4,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _result!.term,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w900,
                                                    color: kInk,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _result!.cached
                                                      ? kMintSoft
                                                      : kGrapeSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  _result!.cached
                                                      ? '⚡ Free'
                                                      : '✨ AI',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w900,
                                                    color: _result!.cached
                                                        ? kMintDark
                                                        : kGrapeDark,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (_result!.ipa.isNotEmpty ||
                                              _result!.partOfSpeech
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Wrap(
                                              spacing: 6,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                if (_result!.ipa.isNotEmpty)
                                                  Text(
                                                    _result!.ipa,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: kGrapeDark,
                                                    ),
                                                  ),
                                                if (_result!
                                                    .partOfSpeech.isNotEmpty)
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 1.5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: kSunSoft,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      _result!.partOfSpeech,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            Color(0xFF7A5200),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                          const SizedBox(height: 6),
                                          Text(
                                            _result!.meaningVi,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: kInk,
                                            ),
                                          ),
                                          if (_result!.exampleEn.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              '💬 ${_result!.exampleEn}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: kInk,
                                              ),
                                            ),
                                            if (_result!.exampleVi.isNotEmpty)
                                              Text(
                                                _result!.exampleVi,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: kMute,
                                                ),
                                              ),
                                          ],
                                          if (_result!.memoryTip.isNotEmpty) ...[
                                            const SizedBox(height: 5),
                                            Text(
                                              '💡 ${_result!.memoryTip}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: kMintDark,
                                              ),
                                            ),
                                          ],
                                        ],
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
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFloatingBubble() {
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: _bubbleSize,
        height: _bubbleSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: _bubbleSize,
              height: _bubbleSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFA78BFF), kGrape],
                ),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  const BoxShadow(
                    color: kGrapeDark,
                    offset: Offset(0, 4),
                  ),
                  BoxShadow(
                    color: kGrape.withValues(alpha: 0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/mascot.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Text('🦉', style: TextStyle(fontSize: 26)),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC84A),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: Colors.white, width: 1.8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFE5A415),
                      offset: Offset(0, 1.5),
                    ),
                  ],
                ),
                child: const Text(
                  'Aa',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF5B4100),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
