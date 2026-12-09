import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/constants/api_endpoints.dart';

class FeedbackScreen extends StatefulWidget {
  final String initialScreenContext;

  const FeedbackScreen({
    super.key,
    this.initialScreenContext = '',
  });

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with SingleTickerProviderStateMixin {
  // Candy Pastel 3D Palette (synced with ProfileScreen & PracticeHistoryScreen)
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
  static const Color kSunDark = Color(0xFFD99A10);
  static const Color kSunSoft = Color(0xFFFFF4D2);
  static const Color kSky = Color(0xFF56B4F5);
  static const Color kSkyDark = Color(0xFF1E70B8);
  static const Color kSkySoft = Color(0xFFE4F4FF);
  static const Color kInk = Color(0xFF2E2950);
  static const Color kMute = Color(0xFF8F8AA8);
  static const Color kBg = Color(0xFFFBF9FF);

  late final TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _contextController = TextEditingController();

  int _activeTab = 0;
  String _selectedCategory = 'bug';
  int _rating = 5;
  bool _isSubmitting = false;

  bool _loadingHistory = false;
  String? _historyError;
  List<Map<String, dynamic>> _myFeedbacks = [];

  static const List<Map<String, dynamic>> _categories = [
    {
      'id': 'bug',
      'emoji': '🐞',
      'label': 'Báo lỗi app',
      'soft': kPeachSoft,
      'accent': kPeach,
      'dark': kPeachDark,
    },
    {
      'id': 'ux',
      'emoji': '🎨',
      'label': 'Giao diện/UX',
      'soft': kGrapeSoft,
      'accent': kGrape,
      'dark': kGrapeDark,
    },
    {
      'id': 'content',
      'emoji': '🎧',
      'label': 'Bài học/Audio',
      'soft': kSkySoft,
      'accent': kSky,
      'dark': kSkyDark,
    },
    {
      'id': 'feature',
      'emoji': '💡',
      'label': 'Đề xuất mới',
      'soft': kSunSoft,
      'accent': kSun,
      'dark': kSunDark,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _activeTab != _tabController.index) {
        setState(() => _activeTab = _tabController.index);
      }
    });
    _contextController.text = widget.initialScreenContext;
    _loadMyFeedbacks();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  Future<void> _loadMyFeedbacks() async {
    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });
    try {
      final res = await ApiClient().get(ApiEndpoints.feedbackMy);
      final raw = res['data'];
      if (raw is List) {
        setState(() {
          _myFeedbacks = raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      }
    } catch (e) {
      setState(() {
        _historyError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loadingHistory = false);
      }
    }
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      await ApiClient().post(
        ApiEndpoints.feedbackSubmit,
        body: {
          'category': _selectedCategory,
          'rating': _rating,
          'title': _titleController.text.trim(),
          'content': _contentController.text.trim(),
          'screenContext': _contextController.text.trim(),
        },
      );

      if (!mounted) return;
      _titleController.clear();
      _contentController.clear();
      _contextController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '🎉 Đã gửi góp ý thành công! Cảm ơn bạn đã giúp Archy tốt hơn.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          backgroundColor: kMintDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      );

      await _loadMyFeedbacks();
      _switchTab(1);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          backgroundColor: kPeachDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _switchTab(int index) {
    setState(() => _activeTab = index);
    _tabController.animateTo(index);
  }

  String _ratingCaption(int rating) {
    switch (rating) {
      case 1:
        return '1/5 · Chưa tốt 😟';
      case 2:
        return '2/5 · Cần cải thiện 😕';
      case 3:
        return '3/5 · Bình thường 🙂';
      case 4:
        return '4/5 · Hài lòng 😊';
      default:
        return '5/5 · Rất hài lòng 🤩';
    }
  }

  Map<String, dynamic> _statusMeta(String status) {
    switch (status) {
      case 'in_review':
        return {
          'label': '⏳ Đang xử lý',
          'bg': kSunSoft,
          'fg': const Color(0xFF9A6700),
        };
      case 'resolved':
        return {
          'label': '✅ Đã khắc phục',
          'bg': kMintSoft,
          'fg': kMintDark,
        };
      case 'dismissed':
        return {
          'label': 'Đã đóng',
          'bg': const Color(0xFFF1EEF9),
          'fg': kMute,
        };
      default:
        return {
          'label': '✨ Mới gửi',
          'bg': kGrapeSoft,
          'fg': kGrapeDark,
        };
    }
  }

  Map<String, dynamic> _categoryMeta(String cat) {
    final found = _categories.where((c) => c['id'] == cat);
    if (found.isNotEmpty) return found.first;
    return _categories.first;
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year} · $hh:$mi';
  }

  InputDecoration _candyInputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Color iconColor = kGrape,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: alignLabelWithHint,
      labelStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: kMute,
      ),
      hintStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: kMute.withValues(alpha: 0.72),
      ),
      filled: true,
      fillColor: kBg,
      prefixIcon: alignLabelWithHint
          ? Padding(
              padding: const EdgeInsets.only(bottom: 54),
              child: Icon(icon, size: 20, color: iconColor),
            )
          : Icon(icon, size: 20, color: iconColor),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE4DCFA), width: 1.6),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: kGrape, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: kPeachDark, width: 1.6),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: kPeachDark, width: 2),
      ),
    );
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
              // ==================== 1. TOP BAR CANDY 3D ====================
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
                      '💬 Góp ý & Báo lỗi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    GestureDetector(
                      onTap: _loadingHistory ? null : _loadMyFeedbacks,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: kGrapeSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          color: _loadingHistory ? kMute : kGrapeDark,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ==================== 2. CANDY 3D SEGMENTED TABS ====================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildCandyTabButton(
                          index: 0,
                          label: '✍️ Gửi góp ý',
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildCandyTabButton(
                          index: 1,
                          label: '📋 Của tôi (${_myFeedbacks.length})',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ==================== 3. TAB BODY ====================
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSubmitTab(),
                    _buildHistoryTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCandyTabButton({required int index, required String label}) {
    final isSelected = _activeTab == index;
    return GestureDetector(
      onTap: () => _switchTab(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: isSelected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFA084FF), kGrape],
                )
              : null,
          color: isSelected ? null : Colors.transparent,
          boxShadow: isSelected
              ? const [
                  BoxShadow(color: kGrapeDark, offset: Offset(0, 3)),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: isSelected ? Colors.white : kMute,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Banner Card (synced with ProfileScreen Hero Card)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFEEE6FF), Color(0xFFFFE6F1)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: kGrape.withValues(alpha: 0.14),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFD9CFFA),
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/mascot.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('🦉', style: TextStyle(fontSize: 28)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Archy luôn lắng nghe bạn ✨',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: kInk,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Báo lỗi, góp ý bài học hoặc đề xuất tính năng để hệ thống ngày càng tốt hơn nhé!',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5A527A),
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section 1: Category Card
            _buildCandyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading('1. CHỌN PHÂN LOẠI', '🎯'),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.55,
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat['id'];
                      final Color soft = cat['soft'] as Color;
                      final Color accent = cat['accent'] as Color;
                      final Color dark = cat['dark'] as Color;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedCategory = cat['id'] as String),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? accent : soft,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? dark
                                  : accent.withValues(alpha: 0.35),
                              width: 1.8,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: dark,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                cat['emoji'] as String,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  cat['label'] as String,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: isSelected ? Colors.white : kInk,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Section 2: Satisfaction Rating Card
            _buildCandyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildSectionHeading('2. MỨC ĐỘ HÀI LÒNG', '⭐'),
                      const Spacer(),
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
                          _ratingCaption(_rating),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF8A5A00),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(5, (idx) {
                      final starVal = idx + 1;
                      final active = starVal <= _rating;
                      return GestureDetector(
                        onTap: () => setState(() => _rating = starVal),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: active ? kSunSoft : kBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: active
                                  ? kSun
                                  : const Color(0xFFE8E0FA),
                              width: 1.8,
                            ),
                            boxShadow: active
                                ? const [
                                    BoxShadow(
                                      color: Color(0xFFF3C64F),
                                      offset: Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            active
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: active ? kSun : const Color(0xFFD6CFF0),
                            size: 30,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Section 3: Detailed Form Card
            _buildCandyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading('3. CHI TIẾT GÓP Ý / BÁO LỖI', '📝'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _titleController,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                    ),
                    decoration: _candyInputDecoration(
                      label: 'Tiêu đề ngắn gọn *',
                      hint: 'VD: Audio bài 2 bị hơi nhỏ / Đề xuất thêm chế độ tối...',
                      icon: Icons.title_rounded,
                      iconColor: kGrape,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 3) {
                        return 'Vui lòng nhập tiêu đề tối thiểu 3 ký tự';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _contextController,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                    ),
                    decoration: _candyInputDecoration(
                      label: 'Màn hình / Bài tập gặp vấn đề (tùy chọn)',
                      hint: 'VD: Bài Nghe điền từ — Chủ đề 2',
                      icon: Icons.place_outlined,
                      iconColor: kMintDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _contentController,
                    maxLines: 4,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: kInk,
                      height: 1.4,
                    ),
                    decoration: _candyInputDecoration(
                      label: 'Mô tả chi tiết trải nghiệm hoặc đề xuất *',
                      hint:
                          'Chia sẻ cụ thể vấn đề bạn gặp phải hoặc ý tưởng bạn muốn Archy cải thiện...',
                      icon: Icons.edit_note_rounded,
                      iconColor: kPeachDark,
                      alignLabelWithHint: true,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 8) {
                        return 'Vui lòng mô tả chi tiết hơn (tối thiểu 8 ký tự)';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Submit Candy 3D Button
            GestureDetector(
              onTap: _isSubmitting ? null : _submitFeedback,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFA084FF), kGrape],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF5A3FCB), offset: Offset(0, 5)),
                  ],
                ),
                child: Center(
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.6,
                          ),
                        )
                      : const Text(
                          '🚀 Gửi phản hồi lên Ban quản trị',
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

  Widget _buildHistoryTab() {
    if (_loadingHistory) {
      return const Center(child: CircularProgressIndicator(color: kGrape));
    }

    if (_historyError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildCandyCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('⚠️', style: TextStyle(fontSize: 38)),
                const SizedBox(height: 8),
                Text(
                  _historyError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: kMute,
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _loadMyFeedbacks,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFA084FF), kGrape],
                      ),
                      boxShadow: const [
                        BoxShadow(color: kGrapeDark, offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'Thử lại',
                        style: TextStyle(
                          fontSize: 14.5,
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
    }

    if (_myFeedbacks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildCandyCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: kGrapeSoft,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(
                    child: Text('💌', style: TextStyle(fontSize: 34)),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Bạn chưa gửi góp ý nào',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Hãy chia sẻ trải nghiệm của bạn để Archy ngày càng hoàn thiện hơn nhé!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: kMute,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => _switchTab(0),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFA084FF), kGrape],
                      ),
                      boxShadow: const [
                        BoxShadow(color: kGrapeDark, offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        '✍️ Gửi góp ý đầu tiên',
                        style: TextStyle(
                          fontSize: 14.5,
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
    }

    final resolvedCount =
        _myFeedbacks.where((f) => f['status'] == 'resolved').length;
    final repliedCount = _myFeedbacks
        .where((f) => (f['adminReply'] ?? '').toString().trim().isNotEmpty)
        .length;

    return RefreshIndicator(
      onRefresh: _loadMyFeedbacks,
      color: kGrape,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          // Mini summary strip (synced with ProfileScreen stat pills)
          Row(
            children: [
              Expanded(
                child: _buildStatPill(
                  emoji: '📨',
                  value: '${_myFeedbacks.length}',
                  label: 'Đã gửi',
                  bg: kGrapeSoft,
                  fg: kGrapeDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatPill(
                  emoji: '💬',
                  value: '$repliedCount',
                  label: 'Có phản hồi',
                  bg: kSkySoft,
                  fg: kSkyDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatPill(
                  emoji: '✅',
                  value: '$resolvedCount',
                  label: 'Đã xử lý',
                  bg: kMintSoft,
                  fg: kMintDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          ..._myFeedbacks.map((fb) {
            final st = _statusMeta((fb['status'] ?? 'new').toString());
            final cat = _categoryMeta((fb['category'] ?? 'bug').toString());
            final reply = (fb['adminReply'] ?? '').toString().trim();
            final ctx = (fb['screenContext'] ?? '').toString().trim();
            final rating = fb['rating'];

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildCandyCard(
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
                            color: cat['soft'] as Color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${cat['emoji']} ${cat['label']}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: kInk,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: st['bg'] as Color,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            st['label'] as String,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: st['fg'] as Color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      (fb['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                      ),
                    ),
                    if (ctx.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: kGrape,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              ctx,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: kGrapeDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      (fb['content'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4C466D),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (rating != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: kSunSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: kSun,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '$rating/5',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF8A5A00),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          _formatDate(fb['createdAt']?.toString()),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: kMute,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (reply.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: kMintSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: kMint.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Text('🛡️', style: TextStyle(fontSize: 14)),
                                SizedBox(width: 6),
                                Text(
                                  'Phản hồi từ Ban quản trị',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: kMintDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              reply,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: kInk,
                                height: 1.42,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCandyCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE8E0FA), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 5)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeading(String text, String emoji) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: kMute,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill({
    required String emoji,
    required String value,
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.8),
        boxShadow: const [
          BoxShadow(color: Color(0xFFEDE6FA), offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: kMute,
            ),
          ),
        ],
      ),
    );
  }
}
