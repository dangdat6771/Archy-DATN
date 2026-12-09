import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../services/smooth_audio_service.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../models/attempt_model.dart';
import '../../models/progress_summary_model.dart';
import '../../providers/progress_provider.dart';
import '../learn/topic_detail_screen.dart';

class PracticeHistoryScreen extends StatefulWidget {
  final String initialFilter;

  const PracticeHistoryScreen({
    super.key,
    this.initialFilter = 'Tất cả',
  });

  @override
  State<PracticeHistoryScreen> createState() => _PracticeHistoryScreenState();
}

class _PracticeHistoryScreenState extends State<PracticeHistoryScreen> {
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

  late String _selectedFilter;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingAttemptId;
  bool _showAbandonedSection = false;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAttemptId = null);
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playAttemptAudio(String attemptId, String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return;
    if (_playingAttemptId == attemptId) {
      await _audioPlayer.stop();
      setState(() => _playingAttemptId = null);
      return;
    }

    final trimmed = rawUrl.trim();
    final url = (trimmed.startsWith('http://') ||
            trimmed.startsWith('https://'))
        ? trimmed
        : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed';

    try {
      setState(() => _playingAttemptId = attemptId);
      await SmoothAudioService.playFrom(_audioPlayer, url, rate: 1.0);
    } catch (_) {
      if (mounted) setState(() => _playingAttemptId = null);
    }
  }

  String _formatDateBucket(DateTime? dt) {
    if (dt == null) return 'GẦN ĐÂY';
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(local.year, local.month, local.day);
    final diff = today.difference(itemDay).inDays;

    if (diff == 0) return 'HÔM NAY';
    if (diff == 1) return 'HÔM QUA';
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    return 'NGÀY $d/$m/${local.year}';
  }

  String _formatHhMm(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _confirmDeleteSingle(BuildContext context, RecentAttemptItem item) {
    final progressProvider = context.read<ProgressProvider>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text(
          '🗑️ Xóa lượt làm bài này?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: kInk,
          ),
        ),
        content: Text(
          'Bạn muốn xóa kết quả bài "${item.exerciseTitle}" (${item.percent}%) khỏi lịch sử?',
          style: const TextStyle(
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
                        'Giữ lại',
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
                    final ok =
                        await progressProvider.deleteAttempt(item.attemptId);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Đã xóa lượt luyện tập ✨'
                              : 'Không thể xóa lượt luyện tập',
                        ),
                      ),
                    );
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
                        'Xóa',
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

  void _confirmDeleteAll(BuildContext context) {
    final progressProvider = context.read<ProgressProvider>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Row(
          children: [
            Text('🗑️ ', style: TextStyle(fontSize: 20)),
            Expanded(
              child: Text(
                'Xóa toàn bộ lịch sử?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Toàn bộ lịch sử các lượt làm bài của bạn sẽ được xóa sạch. Bạn chắc chắn chứ?',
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
                        'Giữ lại',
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
                    final success =
                        await progressProvider.deleteAllAttempts();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          success
                              ? 'Đã xóa toàn bộ lịch sử luyện tập ✨'
                              : 'Xóa lịch sử thất bại',
                        ),
                      ),
                    );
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
                        'Xóa hết',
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

  void _openAttemptDetailSheet(BuildContext context, RecentAttemptItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _CandyAttemptDetailSheet(
        item: item,
        onDelete: () {
          Navigator.of(sheetCtx).pop();
          _confirmDeleteSingle(context, item);
        },
        onPracticeTopic: () {
          Navigator.of(sheetCtx).pop();
          if (item.topicId.isNotEmpty) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TopicDetailScreen(topicId: item.topicId),
              ),
            );
          }
        },
      ),
    );
  }

  String _getEmojiForType(String type) {
    if (type.contains('word_order')) return '🧩';
    if (type.contains('fill_blank') || type.contains('blank')) return '🧲';
    if (type.contains('word_order')) return '🧩';
    if (type.contains('image_choice')) return '🖼️';
    if (type.contains('mcq')) return '✨';
    if (type.contains('roleplay')) return '💬';
    if (type.startsWith('speaking')) return '🎙️';
    return '🎧';
  }

  String _getLabelForType(String type) {
    switch (type) {
      case 'listening_general':
      case 'listening_overview':
        return 'Nghe tổng quát';
      case 'listening_mcq':
        return 'Nghe trắc nghiệm';
      case 'listening_fill_blank':
      case 'listening_blank':
        return 'Nghe điền từ';
      case 'listening_word_order':
        return 'Nghe & sắp xếp từ';
      case 'listening_image_choice':
        return 'Nghe chọn hình';
      case 'speaking_shadowing':
        return 'Shadowing 3 bước';
      case 'speaking_roleplay':
        return 'Đối thoại Chat A–B';
      default:
        return type.startsWith('speaking') ? 'Luyện nói' : 'Luyện nghe';
    }
  }

  String _getScoreVerdict(int percent) {
    if (percent >= 90) return 'Xuất sắc';
    if (percent >= 75) return 'Khớp tốt';
    if (percent >= 60) return 'Đạt';
    return 'Ôn lại';
  }

  @override
  Widget build(BuildContext context) {
    final progressProvider = context.watch<ProgressProvider>();
    final recent = progressProvider.summary?.recent ?? [];

    final filtered = recent.where((item) {
      if (_selectedFilter == '🎧 Nghe') {
        return item.skill == 'listening' ||
            item.type.startsWith('listening');
      }
      if (_selectedFilter == '🎙️ Nói') {
        return item.skill == 'speaking' || item.type.startsWith('speaking');
      }
      return true;
    }).toList();

    // Nhóm theo ngày (HÔM NAY, HÔM QUA, NGÀY dd/mm/yyyy)
    final Map<String, List<RecentAttemptItem>> groupedByDate = {};
    for (final item in filtered) {
      final bucket = _formatDateBucket(item.submittedAt);
      groupedByDate.putIfAbsent(bucket, () => []).add(item);
    }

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
              // Top Bar Candy 3D
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFECE6F8),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          color: kInk,
                          size: 24,
                        ),
                      ),
                    ),
                    const Text(
                      '📜 Lịch sử luyện tập',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    if (recent.isNotEmpty)
                      GestureDetector(
                        onTap: () => _confirmDeleteAll(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: kPeachSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: kPeachDark,
                            size: 20,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 40),
                  ],
                ),
              ),

              // Filter Chips
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    _buildFilterChip('Tất cả (${recent.length})'),
                    const SizedBox(width: 8),
                    _buildFilterChip('🎧 Nghe'),
                    const SizedBox(width: 8),
                    _buildFilterChip('🎙️ Nói'),
                  ],
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  color: kGrape,
                  onRefresh: () =>
                      context.read<ProgressProvider>().loadDashboard(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    child: (groupedByDate.isNotEmpty ||
                            progressProvider.openAttempts.isNotEmpty ||
                            progressProvider.abandonedAttempts.isNotEmpty)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 1. KHU VỰC ĐANG LÀM DỞ (tách riêng, không tính điểm)
                              if (progressProvider.openAttempts.isNotEmpty) ...[
                                const Padding(
                                  padding: EdgeInsets.only(top: 6, bottom: 8),
                                  child: Text(
                                    '⏳ ĐANG LÀM DỞ',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF9A6700),
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                                ...progressProvider.openAttempts.map((open) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFBF0),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: kSun,
                                        width: 1.8,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: kSunSoft,
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Center(
                                            child: Text(
                                              _getEmojiForType(open.type),
                                              style: const TextStyle(fontSize: 20),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                open.exerciseTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  color: kInk,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${open.answeredCount}/${open.totalItems > 0 ? open.totalItems : "?"} câu · ${open.remainingTimeLabel}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF8C6200),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () {
                                            if (open.topicId.isEmpty) return;
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => TopicDetailScreen(
                                                  topicId: open.topicId,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: kGrape,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: const Text(
                                              'Tiếp tục',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                const SizedBox(height: 8),
                              ],

                              // 2. KHU VỰC KẾT QUẢ ĐÃ NỘP
                              for (final entry in groupedByDate.entries) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.only(top: 8, bottom: 8),
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: kMute,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                                ...entry.value.map((item) {
                                  final isListen = item.skill == 'listening' ||
                                      item.type.startsWith('listening');
                                  final isGood = item.percent >= 60;
                                  final timeStr = _formatHhMm(item.submittedAt);
                                  final hasAudio = item.audioUrl != null &&
                                      item.audioUrl!.trim().isNotEmpty;
                                  final isPlayingThis =
                                      _playingAttemptId == item.attemptId;

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _buildCandyHistoryCard(
                                      emoji: _getEmojiForType(item.type),
                                      bg: isListen ? kSkySoft : kPeachSoft,
                                      title: item.exerciseTitle,
                                      sub:
                                          '${_getLabelForType(item.type)}${timeStr.isNotEmpty ? " · $timeStr" : ""}',
                                      transcriptPreview:
                                          item.transcript.trim().isNotEmpty
                                              ? item.transcript.trim()
                                              : null,
                                      score: '${item.percent}%',
                                      verdict: _getScoreVerdict(item.percent),
                                      isSuccess: isGood,
                                      hasAudio: hasAudio,
                                      isPlayingAudio: isPlayingThis,
                                      onPlayAudio: hasAudio
                                          ? () => _playAttemptAudio(
                                                item.attemptId,
                                                item.audioUrl,
                                              )
                                          : null,
                                      onTap: () => _openAttemptDetailSheet(
                                        context,
                                        item,
                                      ),
                                      onDelete: item.attemptId.isNotEmpty
                                          ? () => _confirmDeleteSingle(
                                                context,
                                                item,
                                              )
                                          : null,
                                    ),
                                  );
                                }),
                              ],

                              // 3. KHU VỰC ĐÃ BỎ DỞ (thu gọn, không tính điểm)
                              if (progressProvider
                                  .abandonedAttempts.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                GestureDetector(
                                  onTap: () => setState(() =>
                                      _showAbandonedSection =
                                          !_showAbandonedSection),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3F0FA),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          'Đã bỏ dở (${progressProvider.abandonedAttempts.length})',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                            color: kMute,
                                          ),
                                        ),
                                        const Spacer(),
                                        Icon(
                                          _showAbandonedSection
                                              ? Icons.expand_less_rounded
                                              : Icons.expand_more_rounded,
                                          color: kMute,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (_showAbandonedSection) ...[
                                  const SizedBox(height: 8),
                                  ...progressProvider.abandonedAttempts
                                      .map((ab) {
                                    final reason =
                                        ab['abandonReason'] == 'expired'
                                            ? 'Quá hạn 24 giờ'
                                            : 'Đã chọn làm lại từ đầu';
                                    final title =
                                        (ab['exerciseTitle'] ?? 'Bài luyện tập')
                                            .toString();
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: const Color(0xFFEAE3F8),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.history_toggle_off_rounded,
                                            color: kMute,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: kMute,
                                                  ),
                                                ),
                                                Text(
                                                  '$reason · Không tính điểm',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: kMute,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ],
                            ],
                          )
                        : _buildEmptyHistoryCard(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyHistoryCard() {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE6DEFA), width: 2),
      ),
      child: const Column(
        children: [
          Text('📜', style: TextStyle(fontSize: 42)),
          SizedBox(height: 10),
          Text(
            'Chưa có lượt luyện tập nào trong mục này',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Khi bạn hoàn thành một bài Nghe hoặc Nói, kết quả sẽ được lưu tại đây.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: kMute,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final normalizedKey = label.startsWith('Tất cả') ? 'Tất cả' : label;
    final isSelected = _selectedFilter == normalizedKey;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = normalizedKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? kGrape : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? kGrape : const Color(0xFFE5DDFA),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? kGrapeDark : const Color(0xFFEFE9FB),
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: isSelected ? Colors.white : kInk,
          ),
        ),
      ),
    );
  }

  Widget _buildCandyHistoryCard({
    required String emoji,
    required Color bg,
    required String title,
    required String sub,
    String? transcriptPreview,
    required String score,
    required String verdict,
    required bool isSuccess,
    required bool hasAudio,
    required bool isPlayingAudio,
    VoidCallback? onPlayAudio,
    required VoidCallback onTap,
    VoidCallback? onDelete,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: kMute,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasAudio && onPlayAudio != null) ...[
                  GestureDetector(
                    onTap: onPlayAudio,
                    child: Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: isPlayingAudio ? kGrape : kGrapeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPlayingAudio
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                        color: isPlayingAudio ? Colors.white : kGrapeDark,
                        size: 18,
                      ),
                    ),
                  ),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isSuccess ? kMintSoft : kSunSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        score,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color:
                              isSuccess ? kMintDark : const Color(0xFF7A5200),
                        ),
                      ),
                      Text(
                        verdict,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color:
                              isSuccess ? kMintDark : const Color(0xFF7A5200),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (transcriptPreview != null && transcriptPreview.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '🎙️ "$transcriptPreview"',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kGrapeDark,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// BOTTOM SHEET XEM CHI TIẾT LẦN LÀM BÀI (ĐỐI CHIẾU CÂU HỎI / NGHE LẠI GHI ÂM)
// ===========================================================================
class _CandyAttemptDetailSheet extends StatefulWidget {
  final RecentAttemptItem item;
  final VoidCallback onDelete;
  final VoidCallback onPracticeTopic;

  const _CandyAttemptDetailSheet({
    required this.item,
    required this.onDelete,
    required this.onPracticeTopic,
  });

  @override
  State<_CandyAttemptDetailSheet> createState() =>
      _CandyAttemptDetailSheetState();
}

class _CandyAttemptDetailSheetState extends State<_CandyAttemptDetailSheet> {
  static const Color kGrape = Color(0xFF8B6CF6);
  static const Color kGrapeDark = Color(0xFF6C4FE0);
  static const Color kGrapeSoft = Color(0xFFF0EAFF);
  static const Color kMint = Color(0xFF34CDB0);
  static const Color kMintDark = Color(0xFF1FA98F);
  static const Color kMintSoft = Color(0xFFDDF8F1);
  static const Color kPeach = Color(0xFFFF8BA0);
  static const Color kPeachDark = Color(0xFFE9607A);
  static const Color kPeachSoft = Color(0xFFFFE9EE);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);

  AttemptModel? _detail;
  bool _loading = true;
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    final res = await context
        .read<ProgressProvider>()
        .fetchAttemptDetail(widget.item.attemptId);
    if (mounted) {
      setState(() {
        _detail = res;
        _loading = false;
      });
    }
  }

  Future<void> _toggleAudio() async {
    final rawUrl = _detail?.audioUrl ?? widget.item.audioUrl;
    if (rawUrl == null || rawUrl.trim().isEmpty) return;

    if (_isPlaying) {
      await _player.stop();
      setState(() => _isPlaying = false);
      return;
    }

    final trimmed = rawUrl.trim();
    final url = (trimmed.startsWith('http://') ||
            trimmed.startsWith('https://'))
        ? trimmed
        : '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/api/v1/?$'), '')}${trimmed.startsWith('/') ? '' : '/'}$trimmed';

    try {
      setState(() => _isPlaying = true);
      await SmoothAudioService.playFrom(_player, url, rate: 1.0);
    } catch (_) {
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = _detail?.percent ?? widget.item.percent;
    final stars = pct >= 85 ? 3 : (pct >= 60 ? 2 : (pct > 0 ? 1 : 0));
    final audioUrl = _detail?.audioUrl ?? widget.item.audioUrl;
    final hasAudio = audioUrl != null && audioUrl.trim().isNotEmpty;
    final transcript =
        _detail?.speaking?.transcript ?? widget.item.transcript;
    final itemResults = _detail?.itemResults ?? const [];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      decoration: const BoxDecoration(
        color: Color(0xFFFBF9FF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: const Color(0xFFE2DAF7),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: widget.onDelete,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: kPeachSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    '🗑️ Xóa lượt này',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: kPeachDark,
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(3, (i) {
                  return Opacity(
                    opacity: i < stars ? 1.0 : 0.25,
                    child: const Text('⭐', style: TextStyle(fontSize: 22)),
                  );
                }),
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

          const SizedBox(height: 12),

          // Score Hero
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
              ),
            ),
            child: Column(
              children: [
                Text(
                  '$pct%',
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.item.exerciseTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: kGrapeDark,
                  ),
                ),
                if (hasAudio) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _toggleAudio,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFDCCFFA),
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isPlaying
                                ? Icons.stop_rounded
                                : Icons.volume_up_rounded,
                            color: kGrape,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isPlaying
                                ? 'Đang phát giọng thu âm...'
                                : '🔊 Nghe lại giọng thu âm của bạn',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: kGrapeDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: kGrape),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (transcript.trim().isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFE8E0FA),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '🎙️ Câu nói AI nhận diện được:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: kMute,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '"$transcript"',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: kInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (itemResults.isNotEmpty)
                      ...List.generate(itemResults.length, (i) {
                        final r = itemResults[i];
                        final ok = r.isCorrect;
                        final targetAns = r.correctAnswers.isNotEmpty
                            ? r.correctAnswers.join(' ')
                            : r.studentAnswer;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ok
                                  ? kMint.withValues(alpha: 0.5)
                                  : kPeach.withValues(alpha: 0.5),
                              width: 1.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: ok ? kMint : kPeach,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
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
                                  runSpacing: 4,
                                  children: [
                                    if (!ok && r.studentAnswer.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: kPeachSoft,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          r.studentAnswer,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: kPeachDark,
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kMintSoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        targetAns,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: kMintDark,
                                        ),
                                      ),
                                    ),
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

          const SizedBox(height: 14),

          // Luyện lại chủ đề Button
          GestureDetector(
            onTap: widget.onPracticeTopic,
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFFA084FF), kGrape],
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0xFF5A3FCB), offset: Offset(0, 5)),
                ],
              ),
              child: const Center(
                child: Text(
                  '🚀 Vào chủ đề luyện tiếp',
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
    );
  }
}
