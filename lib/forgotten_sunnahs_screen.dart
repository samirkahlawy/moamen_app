import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ══════════════════════════════════════════════════════════════
//  Ultra Professional Islamic Gem Theme
// ══════════════════════════════════════════════════════════════
class IslamicColors {
  static const Color emerald900 = Color(0xFF062E28);
  static const Color emerald800 = Color(0xFF084438);
  static const Color emerald700 = Color(0xFF0F6F5B);
  static const Color emerald500 = Color(0xFF1AA17F);
  static const Color mint = Color(0xFFEAF7F1);
  static const Color pearl = Color(0xFFFFFCF2);
  static const Color pearl2 = Color(0xFFF7F0DF);
  static const Color diamond = Color(0xFFFFFFFF);
  static const Color gold = Color(0xFFD4A93B);
  static const Color goldDeep = Color(0xFFA97318);
  static const Color goldLight = Color(0xFFFFE9A8);
  static const Color ink = Color(0xFF13221E);
  static const Color muted = Color(0xFF6E7A72);
  static const Color line = Color(0xFFE8DAB9);
  static const Color ruby = Color(0xFFB5533D);

  static Color background(BuildContext context) =>
      AppScreenColors.background(context);
  static Color surface(BuildContext context) =>
      AppScreenColors.surface(context);
  static Color text(BuildContext context) => AppScreenColors.text(context);
  static Color textMuted(BuildContext context) =>
      AppScreenColors.muted(context);
  static Color border(BuildContext context) => AppScreenColors.border(context);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
}

// ══════════════════════════════════════════════════════════════
//  نموذج بيانات السنة — بدون تغيير في البيانات أو اللوجيك
// ══════════════════════════════════════════════════════════════
class SunnahItem {
  final String title;
  final String category;
  final String categoryIcon;
  final String description;
  final String hadith;
  final String source;

  const SunnahItem({
    required this.title,
    required this.category,
    required this.categoryIcon,
    required this.description,
    required this.hadith,
    required this.source,
  });
}

class ForgottenSunnahsScreen extends StatefulWidget {
  const ForgottenSunnahsScreen({super.key});

  @override
  State<ForgottenSunnahsScreen> createState() => _ForgottenSunnahsScreenState();
}

class _ForgottenSunnahsScreenState extends State<ForgottenSunnahsScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'الكل';
  final Set<String> _practicedSunnahs = {};

  static const String _practicedPrefsKey = 'forgotten_sunnahs_practiced';

  late final AnimationController _headerAnimController;
  late final Animation<double> _headerFade;
  late final AnimationController _shineController;

  final List<String> _categories = [
    'الكل',
    'النوم واليقظة',
    'الصلاة والعبادة',
    'الطعام والشراب',
    'الآداب الاجتماعية',
    'الطهارة والوضوء',
    'الذكر والدعاء',
    'اللباس والزينة',
  ];

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _headerFade = CurvedAnimation(
      parent: _headerAnimController,
      curve: Curves.easeOutCubic,
    );
    _shineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _headerAnimController.forward();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
    unawaited(_loadPracticedSunnahs());
  }

  Future<void> _loadPracticedSunnahs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_practicedPrefsKey) ?? const <String>[];
      if (!mounted || saved.isEmpty) return;
      setState(() => _practicedSunnahs.addAll(saved));
    } catch (_) {
      // لو القراءة فشلت بنكمل بذاكرة الجلسة زي الأول.
    }
  }

  Future<void> _savePracticedSunnahs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_practicedPrefsKey, _practicedSunnahs.toList());
    } catch (_) {
      // فشل الحفظ مش بيمنع الاستخدام.
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _headerAnimController.dispose();
    _shineController.dispose();
    super.dispose();
  }

  List<SunnahItem> get _filteredSunnahs {
    return _sunnahsData.where((s) {
      final matchCat =
          _selectedCategory == 'الكل' || s.category == _selectedCategory;
      final matchSrch =
          _searchQuery.isEmpty ||
          s.title.contains(_searchQuery) ||
          s.description.contains(_searchQuery) ||
          s.hadith.contains(_searchQuery);
      return matchCat && matchSrch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sunnahs = _filteredSunnahs;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: IslamicColors.background(context),
        body: Stack(
          children: [
            const _GemBackdrop(),
            SafeArea(
              bottom: false,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _headerFade,
                      child: _GemHeroHeader(
                        totalCount: _sunnahsData.length,
                        practicedCount: _practicedSunnahs.length,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SearchGemBar(controller: _searchController),
                  ),
                  SliverToBoxAdapter(
                    child: _CategoryGemStrip(
                      categories: _categories,
                      selectedCategory: _selectedCategory,
                      onSelect: (cat) =>
                          setState(() => _selectedCategory = cat),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _ResultSummary(
                      count: sunnahs.length,
                      selectedCategory: _selectedCategory,
                    ),
                  ),
                  if (sunnahs.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyGemState(),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        MediaQuery.paddingOf(context).bottom + 28,
                      ),
                      sliver: SliverList.separated(
                        itemCount: sunnahs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (ctx, i) => _SunnahCard(
                          sunnah: sunnahs[i],
                          isPracticed: _practicedSunnahs.contains(
                            sunnahs[i].title,
                          ),
                          onPracticeToggle: (title) {
                            setState(() {
                              if (_practicedSunnahs.contains(title)) {
                                _practicedSunnahs.remove(title);
                              } else {
                                _practicedSunnahs.add(title);
                                _showRewardSnackBar();
                              }
                            });
                            unawaited(_savePracticedSunnahs());
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRewardSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          '🌿 كتب الله أجرك، أحيا الله من أحيا سنة نبيه ﷺ',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: IslamicColors.emerald800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _GemBackdrop extends StatelessWidget {
  const _GemBackdrop();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppScreenColors.isDark(context)
                ? [
                    AppThemeColors.darkBackground,
                    AppThemeColors.darkSurface,
                    AppThemeColors.darkBackground,
                  ]
                : const [
                    Color(0xFFFDF7E9),
                    Color(0xFFF3F8F2),
                    Color(0xFFFFFCF2),
                  ],
          ),
        ),
        child: CustomPaint(painter: _PearlPatternPainter()),
      ),
    );
  }
}

class _GemHeroHeader extends StatelessWidget {
  final int totalCount;
  final int practicedCount;
  final VoidCallback onBack;

  const _GemHeroHeader({
    required this.totalCount,
    required this.practicedCount,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Container(
        height: 218,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: IslamicColors.emerald900.withValues(alpha: 0.22),
              blurRadius: 30,
              spreadRadius: -14,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color(0xFF06372F),
                      Color(0xFF075044),
                      Color(0xFF0F755F),
                    ],
                  ),
                ),
                child: CustomPaint(painter: _PremiumHeaderPatternPainter()),
              ),
            ),
            Positioned(
              top: -64,
              left: -44,
              child: _SoftOrb(
                size: 150,
                color: IslamicColors.goldLight.withValues(alpha: 0.10),
              ),
            ),
            Positioned(
              bottom: -76,
              right: -52,
              child: _SoftOrb(
                size: 170,
                color: Colors.white.withValues(alpha: 0.075),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 18, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _GemIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: onBack,
                        tooltip: 'رجوع',
                      ),
                      const Spacer(),
                      _GemCounterPill(
                        icon: Icons.auto_awesome_rounded,
                        text: '$totalCount سنة',
                      ),
                    ],
                  ),
                  const Spacer(),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: IslamicColors.goldLight.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: IslamicColors.goldLight.withValues(
                            alpha: 0.26,
                          ),
                        ),
                      ),
                      child: const Text(
                        'إحياء السنن النبوية',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: IslamicColors.goldLight,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'السنن المهجورة',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                      height: 1.05,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'طبّق، وشارك الخير',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w200,
                      color: Colors.white.withValues(alpha: 0.82),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumHeaderPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (double x = -size.height; x < size.width + size.height; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }

    final gold = Paint()
      ..color = IslamicColors.goldLight.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final center = Offset(size.width * 0.18, size.height * 0.46);
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(center, 38 + (i * 20), gold);
    }

    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.10),
              Colors.white.withValues(alpha: 0.00),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.66, size.height * 0.46),
              radius: 130,
            ),
          );
    canvas.drawCircle(Offset(size.width * 0.66, size.height * 0.46), 130, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SearchGemBar extends StatelessWidget {
  final TextEditingController controller;
  const _SearchGemBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: IslamicColors.emerald900.withValues(alpha: 0.08),
              blurRadius: 25,
              spreadRadius: -12,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: TextField(
          controller: controller,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 14.5,
            color: IslamicColors.text(context),
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: 'ابحث في السنن النبوية...',
            hintStyle: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 13.5,
              color: IslamicColors.textMuted(context),
              fontWeight: FontWeight.w600,
            ),
            filled: true,
            fillColor: IslamicColors.surface(context),
            prefixIcon: Container(
              margin: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    IslamicColors.emerald700.withValues(alpha: 0.12),
                    IslamicColors.gold.withValues(alpha: 0.10),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: IslamicColors.emerald700,
                size: 22,
              ),
            ),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: IslamicColors.muted,
                    size: 20,
                  ),
                  onPressed: () => controller.clear(),
                );
              },
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(
                color: IslamicColors.line.withValues(alpha: 0.60),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(
                color: IslamicColors.line.withValues(alpha: 0.60),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(
                color: IslamicColors.gold,
                width: 1.35,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGemStrip extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelect;

  const _CategoryGemStrip({
    required this.categories,
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = selectedCategory == cat;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                        colors: [
                          IslamicColors.emerald800,
                          IslamicColors.emerald700,
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      )
                    : null,
                color: isSelected ? null : IslamicColors.surface(context),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isSelected
                      ? IslamicColors.gold.withValues(alpha: 0.54)
                      : IslamicColors.border(context),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: IslamicColors.emerald800.withValues(
                            alpha: 0.16,
                          ),
                          blurRadius: 18,
                          spreadRadius: -10,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  cat,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 12.2,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : IslamicColors.textMuted(context),
                    height: 1,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ResultSummary extends StatelessWidget {
  final int count;
  final String selectedCategory;
  const _ResultSummary({required this.count, required this.selectedCategory});

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              selectedCategory == 'الكل'
                  ? 'كل الجواهر النبوية'
                  : selectedCategory,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: IslamicColors.text(context),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: IslamicColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: IslamicColors.gold.withValues(alpha: 0.24),
              ),
            ),
            child: Text(
              '$count نتيجة',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? IslamicColors.goldLight
                    : IslamicColors.goldDeep,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGemState extends StatelessWidget {
  const _EmptyGemState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
          decoration: BoxDecoration(
            color: IslamicColors.surface(context).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: IslamicColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: IslamicColors.emerald900.withValues(alpha: 0.06),
                blurRadius: 24,
                spreadRadius: -12,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SmallGemIcon(icon: '☽', size: 64),
              const SizedBox(height: 16),
              Text(
                'لا توجد سنن مطابقة',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: IslamicColors.text(context),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'جرب كلمة أخرى أو اختر تصنيفاً مختلفاً',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: IslamicColors.textMuted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SunnahCard extends StatefulWidget {
  final SunnahItem sunnah;
  final bool isPracticed;
  final void Function(String) onPracticeToggle;

  const _SunnahCard({
    required this.sunnah,
    required this.isPracticed,
    required this.onPracticeToggle,
  });

  @override
  State<_SunnahCard> createState() => _SunnahCardState();
}

class _SunnahCardState extends State<_SunnahCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _expandController;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 310),
    );
    _expandAnim = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _expandController.forward() : _expandController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: IslamicColors.surface(context),
        border: Border.all(
          color: widget.isPracticed
              ? IslamicColors.gold.withValues(alpha: 0.46)
              : IslamicColors.border(context),
        ),
        boxShadow: [
          BoxShadow(
            color: IslamicColors.shadow(context),
            blurRadius: _expanded ? 30 : 22,
            spreadRadius: -14,
            offset: const Offset(0, 16),
          ),
          if (widget.isPracticed)
            BoxShadow(
              color: IslamicColors.gold.withValues(alpha: 0.20),
              blurRadius: 24,
              spreadRadius: -16,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CardFacetPainter(isPracticed: widget.isPracticed),
              ),
            ),
          ),
          Column(
            children: [
              _buildCardHeader(),
              SizeTransition(
                sizeFactor: _expandAnim,
                child: _buildExpandedContent(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCardHeader() {
    final isDark = AppScreenColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _toggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _CategoryBadge(icon: widget.sunnah.categoryIcon),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.sunnah.title,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 15.4,
                        fontWeight: FontWeight.w600,
                        color: IslamicColors.text(context),
                        height: 1.34,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        _MiniChip(
                          text: widget.sunnah.category,
                          color: isDark
                              ? AppThemeColors.emeraldBright
                              : IslamicColors.emerald700,
                        ),
                        if (widget.isPracticed)
                          _MiniChip(
                            text: '✓ طبّقتها',
                            color: isDark
                                ? IslamicColors.gold
                                : IslamicColors.goldDeep,
                            filled: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _expanded
                      ? (isDark
                                ? AppThemeColors.emeraldBright
                                : IslamicColors.emerald700)
                            .withValues(alpha: 0.10)
                      : (isDark
                            ? AppThemeColors.darkBackground
                            : IslamicColors.pearl),
                  border: Border.all(color: IslamicColors.border(context)),
                ),
                child: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 280),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isDark
                        ? AppThemeColors.emeraldBright
                        : IslamicColors.emerald700,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedContent() {
    final isDark = AppScreenColors.isDark(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: IslamicColors.border(context))),
        color: IslamicColors.surface(context).withValues(alpha: 0.46),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InfoBlock(
              icon: Icons.menu_book_outlined,
              title: 'المعنى والتطبيق',
              child: Text(
                widget.sunnah.description,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13.2,
                  color: isDark
                      ? AppThemeColors.darkText
                      : const Color(0xFF34423D),
                  fontWeight: FontWeight.w600,
                  height: 1.78,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _HadithCard(
              hadith: widget.sunnah.hadith,
              source: widget.sunnah.source,
            ),
            const SizedBox(height: 16),
            const _IslamicDivider(),
            const SizedBox(height: 16),
            _PracticeButton(
              isPracticed: widget.isPracticed,
              onTap: () => widget.onPracticeToggle(widget.sunnah.title),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  const _InfoBlock({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final emeraldColor = isDark
        ? AppThemeColors.emeraldBright
        : IslamicColors.emerald700;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: emeraldColor.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: emeraldColor, size: 18),
            ),
            const SizedBox(width: 9),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: IslamicColors.text(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _HadithCard extends StatelessWidget {
  final String hadith;
  final String source;
  const _HadithCard({required this.hadith, required this.source});

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final goldColor = isDark ? IslamicColors.goldLight : IslamicColors.goldDeep;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  const Color(0xFF162521),
                  const Color(0xFF0F1E1A),
                  const Color(0xFF1D2F2A),
                ]
              : const [Color(0xFFFFF8E4), Color(0xFFFFFCF2), Color(0xFFF8EBC4)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: IslamicColors.gold.withValues(alpha: isDark ? 0.20 : 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: IslamicColors.gold.withValues(alpha: 0.10),
            blurRadius: 18,
            spreadRadius: -12,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote_rounded, color: goldColor, size: 21),
              const SizedBox(width: 7),
              Text(
                'الدليل من السنة الشريفة',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: goldColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hadith,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12.8,
              color: isDark ? AppThemeColors.darkText : const Color(0xFF56411B),
              height: 1.78,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.56),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '— $source',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 10.8,
                  color: goldColor.withValues(alpha: 0.86),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeButton extends StatelessWidget {
  final bool isPracticed;
  final VoidCallback onTap;
  const _PracticeButton({required this.isPracticed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final emeraldColor = isDark
        ? AppThemeColors.emeraldBright
        : IslamicColors.emerald700;
    final emeraldTextColor = isDark
        ? AppThemeColors.emeraldBright
        : IslamicColors.emerald800;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 13),
          decoration: BoxDecoration(
            gradient: isPracticed
                ? const LinearGradient(
                    colors: [
                      IslamicColors.emerald800,
                      IslamicColors.emerald700,
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  )
                : null,
            color: isPracticed
                ? null
                : IslamicColors.surface(context).withValues(alpha: 0.60),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPracticed
                  ? IslamicColors.gold.withValues(alpha: 0.46)
                  : emeraldColor.withValues(alpha: 0.22),
              width: isPracticed ? 1.3 : 1,
            ),
            boxShadow: isPracticed
                ? [
                    BoxShadow(
                      color: IslamicColors.emerald800.withValues(alpha: 0.18),
                      blurRadius: 18,
                      spreadRadius: -10,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPracticed
                    ? Icons.verified_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isPracticed ? IslamicColors.goldLight : emeraldColor,
                size: 19,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  isPracticed
                      ? 'بارك الله فيك، طبّقتها اليوم ✨'
                      : 'طبّقت هذه السنة اليوم',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isPracticed ? Colors.white : emeraldTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String icon;
  const _CategoryBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 54,
      child: CustomPaint(
        painter: _GemBadgePainter(),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 23))),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  const _MiniChip({
    required this.text,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: filled
            ? color.withValues(alpha: 0.14)
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: filled ? 0.26 : 0.12),
        ),
      ),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 10.6,
          color: color,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}

class _IslamicDivider extends StatelessWidget {
  const _IslamicDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  IslamicColors.line.withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            '✦',
            style: TextStyle(fontSize: 12, color: IslamicColors.gold),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  IslamicColors.line.withValues(alpha: 0.95),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GemIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  const _GemIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }
}

class _GemCounterPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _GemCounterPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: IslamicColors.goldLight.withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: IslamicColors.goldLight, size: 15),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              color: IslamicColors.goldLight,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallGemIcon extends StatelessWidget {
  final String icon;
  final double size;
  const _SmallGemIcon({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GemBadgePainter(),
        child: Center(
          child: Text(icon, style: TextStyle(fontSize: size * 0.42)),
        ),
      ),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _SoftOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _GemBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final shadow = Paint()
      ..color = IslamicColors.emerald900.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center.translate(0, 3), radius - 5, shadow);

    final rect = Rect.fromCircle(center: center, radius: radius);
    final outer = Paint()
      ..shader = const LinearGradient(
        colors: [
          IslamicColors.goldLight,
          IslamicColors.gold,
          IslamicColors.goldDeep,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    final path = Path();
    for (int i = 0; i < 16; i++) {
      final a = -math.pi / 2 + (math.pi * 2 * i / 16);
      final r = i.isEven ? radius - 4 : radius - 10;
      final p = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, outer);

    canvas.drawCircle(
      center,
      radius - 13,
      Paint()..color = IslamicColors.emerald800,
    );
    canvas.drawCircle(
      center,
      radius - 18,
      Paint()
        ..color = AppThemeController.isDark.value
            ? AppThemeColors.darkSurfaceAlt
            : IslamicColors.pearl,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PearlPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final isDark = AppThemeController.isDark.value;
    final paint = Paint()
      ..color =
          (isDark ? AppThemeColors.emeraldBright : IslamicColors.emerald700)
              .withValues(alpha: isDark ? 0.015 : 0.030)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (double y = 34; y < size.height; y += 78) {
      for (double x = 24; x < size.width; x += 78) {
        final c = Offset(x, y);
        canvas.drawCircle(c, 13, paint);
        canvas.drawCircle(c.translate(17, 17), 8, paint);
        canvas.drawLine(c.translate(-9, 0), c.translate(9, 0), paint);
        canvas.drawLine(c.translate(0, -9), c.translate(0, 9), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardFacetPainter extends CustomPainter {
  final bool isPracticed;
  const _CardFacetPainter({required this.isPracticed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isPracticed ? IslamicColors.gold : IslamicColors.emerald700)
          .withValues(alpha: isPracticed ? 0.040 : 0.025)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.72, 0)
      ..lineTo(size.width, size.height * 0.42)
      ..close();
    canvas.drawPath(path, paint);

    final line = Paint()
      ..color = IslamicColors.gold.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(Offset(size.width * 0.06, size.height * 0.2), 38, line);
  }

  @override
  bool shouldRepaint(covariant _CardFacetPainter oldDelegate) =>
      oldDelegate.isPracticed != isPracticed;
}

// ══════════════════════════════════════════════════════════════
//  قاعدة بيانات السنن المهجورة
// ══════════════════════════════════════════════════════════════
final List<SunnahItem> _sunnahsData = [
  // ─── النوم واليقظة ───────────────────────────────────────
  const SunnahItem(
    title: 'نفض الفراش قبل النوم',
    category: 'النوم واليقظة',
    categoryIcon: '🌙',
    description:
        'يُسنّ للمسلم عند إرادته النوم أن ينفض فراشه بطرف ثوبه ثلاث مرات ليزيل ما قد علق به من أذى أو هوام وهو لا يعلم، مع التسمية وقراءة آية الكرسي.',
    hadith:
        'إذا أَوَى أَحَدُكُمْ إِلَى فِرَاشِهِ فَلْيَأْخُذْ دَاخِلَةَ إِزَارِهِ فَلْيَنْفُضْ بِهَا فِرَاشَهُ وَلْيُسَمِّ اللَّهَ.',
    source: 'صحيح البخاري',
  ),
  const SunnahItem(
    title: 'النوم على وضوء',
    category: 'النوم واليقظة',
    categoryIcon: '🌙',
    description:
        'من السنة المأثورة النوم على طهارة كاملة كطهارة الصلاة، والاضطجاع على الشق الأيمن ووضع الكف الأيمن تحت الخد الأيمن.',
    hadith:
        'إذا أَتَيْتَ مَضْجَعَكَ فَتَوَضَّأْ وُضُوءَكَ لِلصَّلَاةِ، ثُمَّ اضْطَجِعْ عَلَى شِقِّكَ الْأَيْمَنِ.',
    source: 'صحيح البخاري',
  ),

  // ─── الصلاة والعبادة ─────────────────────────────────────
  const SunnahItem(
    title: 'استخدام السواك',
    category: 'الصلاة والعبادة',
    categoryIcon: '🕌',
    description:
        'استخدام عود الأراك عند كل صلاة وعند الوضوء وعند دخول المنزل وعند القيام من النوم. السواك مطهرة للفم ومرضاة للرب.',
    hadith:
        'لَوْلا أَنْ أَشُقَّ عَلَى أُمَّتِي لأَمَرْتُهُمْ بِالسِّوَاكِ عِنْدَ كُلِّ صَلاةٍ.',
    source: 'متفق عليه',
  ),
  const SunnahItem(
    title: 'صلاة الضحى',
    category: 'الصلاة والعبادة',
    categoryIcon: '🕌',
    description:
        'تُصلى من بعد شروق الشمس بربع ساعة إلى قبيل أذان الظهر، أقلها ركعتان وأكثرها ثماني ركعات. من أعظم النوافل الراتبة.',
    hadith:
        'يُصْبِحُ عَلَى كُلِّ سُلَامَى مِنْ أَحَدِكُمْ صَدَقَةٌ... وَيُجْزِئُ مِنْ ذَلِكَ رَكْعَتَانِ يَرْكَعُهُمَا مِنْ الضُّحَى.',
    source: 'صحيح مسلم',
  ),
  const SunnahItem(
    title: 'الجلوس في المسجد بعد الفجر',
    category: 'الصلاة والعبادة',
    categoryIcon: '🕌',
    description:
        'يجلس المسلم في مصلاه بعد صلاة الفجر يذكر الله ويقرأ القرآن حتى تطلع الشمس، ثم يصلي ركعتين فيكون أجره كأجر حجة وعمرة تامة.',
    hadith:
        'من صلى الغداة في جماعة، ثم قعد يذكر الله حتى تطلع الشمس ثم صلى ركعتين، كانت له كأجر حجة وعمرة تامة تامة تامة.',
    source: 'سنن الترمذي، حديث حسن',
  ),
  const SunnahItem(
    title: 'السجود للشكر',
    category: 'الصلاة والعبادة',
    categoryIcon: '🕌',
    description:
        'يُستحب للمسلم عندما يأتيه خبر سار أو تندفع عنه بلاء أن يسجد لله سجدة واحدة شكراً وحمداً، فهي من أجمل مواقف العبودية.',
    hadith: 'كان النبي ﷺ إذا أتاه أمر يسرّه خرّ ساجداً شكراً لله تبارك وتعالى.',
    source: 'سنن أبي داود، حسّنه الألباني',
  ),
  const SunnahItem(
    title: 'المشي للمسجد بسكينة ووقار',
    category: 'الصلاة والعبادة',
    categoryIcon: '🕌',
    description:
        'يُسنّ لمن خرج للصلاة أن يمشي بسكينة ووقار، ولا يسرع حتى لو أقيمت الصلاة، ليكون قلبه خاشعاً عند الدخول.',
    hadith:
        'إذا أُقِيمَت الصلاة فلا تأتوها تسعون، وأتوها تمشون وعليكم السكينة، فما أدركتم فصلوا وما فاتكم فأتموا.',
    source: 'متفق عليه',
  ),

  // ─── الطعام والشراب ────────────────────────────────────
  const SunnahItem(
    title: 'الشرب على ثلاث جرعات',
    category: 'الطعام والشراب',
    categoryIcon: '🍵',
    description:
        'يُسنّ الشرب جالساً على ثلاث جرعات مع التنفس خارج الإناء، والتسمية أولاً والحمد آخراً. وقد ثبت علمياً ضرر الشرب واقفاً.',
    hadith:
        'لا تشربوا واحداً كشرب البعير، ولكن اشربوا مثنى وثلاث، وسموا إذا شربتم واحمدوا إذا رفعتم.',
    source: 'سنن الترمذي',
  ),
  const SunnahItem(
    title: 'لعق الأصابع الثلاث بعد الأكل',
    category: 'الطعام والشراب',
    categoryIcon: '🍵',
    description:
        'يُسنّ لمن أكل بيده أن يلعق أصابعه الثلاث قبل مسحها، طلباً للبركة التي لا يُدرى في أي جزء من الطعام هي.',
    hadith: 'أمر النبي ﷺ بسلت الصحفة وقال: إنكم لا تدرون في أي طعامكم البركة.',
    source: 'صحيح مسلم',
  ),
  const SunnahItem(
    title: 'تغطية الإناء ليلاً',
    category: 'الطعام والشراب',
    categoryIcon: '🍵',
    description:
        'يُسنّ تغطية أوعية الطعام والشراب ليلاً حمايةً من التلوث، وهو أدب نبوي له حكمة صحية عظيمة.',
    hadith:
        'غطّوا الإناء وأوكوا السقاء وأغلقوا الباب وأطفئوا السراج، فإن الشيطان لا يحل سقاءً ولا يفتح باباً.',
    source: 'متفق عليه',
  ),

  // ─── الآداب الاجتماعية ───────────────────────────────────
  const SunnahItem(
    title: 'السلام على الأطفال',
    category: 'الآداب الاجتماعية',
    categoryIcon: '🤝',
    description:
        'من تواضع النبي ﷺ وكمال خلقه إلقاء السلام على الصغار قبل الكبار، تعليماً وتربيةً لهم على آداب الإسلام.',
    hadith: 'مرّ النبي ﷺ على صبيان فسلّم عليهم.',
    source: 'صحيح مسلم، عن أنس رضي الله عنه',
  ),
  const SunnahItem(
    title: 'المصافحة عند اللقاء',
    category: 'الآداب الاجتماعية',
    categoryIcon: '🤝',
    description:
        'تصفية النفوس وتوثيق عرى الأخوة بمصافحة المسلم لأخيه عند اللقاء، مما يُسقط الذنوب بين المتصافحين.',
    hadith: 'ما مِن مسلمين يلتقيان فيتصافحان إلا غُفر لهما قبل أن يفترقا.',
    source: 'سنن أبي داود، صحيح',
  ),

  // ─── الطهارة والوضوء ───────────────────────────────────
  const SunnahItem(
    title: 'بدء الوضوء بالسواك',
    category: 'الطهارة والوضوء',
    categoryIcon: '💧',
    description:
        'يُسنّ الاستياك عند كل وضوء، وهو فعل محبوب للنبي ﷺ جمع بين النظافة الجسدية وإرضاء الرب.',
    hadith: 'لولا أن أشق على أمتي لأمرتهم بالسواك عند كل وضوء.',
    source: 'سنن النسائي، صحيح',
  ),
  const SunnahItem(
    title: 'مسح الوجه عند الاستيقاظ',
    category: 'الطهارة والوضوء',
    categoryIcon: '💧',
    description:
        'يُسنّ عند الاستيقاظ من النوم مسح الوجه باليد إزالةً لأثر النوم وإيذاناً باستئناف الحياة بذكر الله.',
    hadith: 'استيقظ رسول الله ﷺ فجلس يمسح النوم عن وجهه بيده.',
    source: 'صحيح البخاري',
  ),
  const SunnahItem(
    title: 'الاستغفار عند الخروج من الخلاء',
    category: 'الطهارة والوضوء',
    categoryIcon: '💧',
    description:
        'يُسنّ عند الخروج من دورة المياه قول "غفرانك"، شكراً لله على ما أخرج من أذى وطلباً للمغفرة.',
    hadith: 'كان النبي ﷺ إذا خرج من الغائط قال: غفرانك.',
    source: 'سنن الترمذي، صحيح',
  ),

  // ─── الذكر والدعاء ──────────────────────────────────────
  const SunnahItem(
    title: 'الدعاء عند سماع الديك',
    category: 'الذكر والدعاء',
    categoryIcon: '📿',
    description:
        'إذا سمعت صياح الديك فهو يرى ملكاً، فاسأل الله من فضله في تلك اللحظة المباركة.',
    hadith: 'إذا سمعتم صياح الديكة فاسألوا الله من فضله، فإنها رأت ملكاً.',
    source: 'متفق عليه',
  ),
  const SunnahItem(
    title: 'التعوذ عند نهيق الحمار',
    category: 'الذكر والدعاء',
    categoryIcon: '📿',
    description:
        'إذا سمعت نهيق حمار فاستعذ بالله من الشيطان الرجيم، فهو يرى شيطاناً في تلك اللحظة.',
    hadith:
        'إذا سمعتم نهيق الحمير فتعوذوا بالله من الشيطان، فإنها رأت شيطاناً.',
    source: 'متفق عليه',
  ),
  const SunnahItem(
    title: 'النفث عن اليسار من الرؤيا المكروهة',
    category: 'الذكر والدعاء',
    categoryIcon: '📿',
    description:
        'إذا رأيت في منامك ما تكره فانفث عن يسارك ثلاثاً، واستعذ بالله من الشيطان، ولا تحدث أحداً بها فلن تضرك.',
    hadith:
        'من رأى رؤيا فكره منها شيئاً فلينفث عن يساره وليستعذ بالله من الشيطان، فإنها لن تضره.',
    source: 'متفق عليه',
  ),

  // ─── اللباس والزينة ─────────────────────────────────────
  const SunnahItem(
    title: 'التسمية عند خلع الثياب',
    category: 'اللباس والزينة',
    categoryIcon: '🧥',
    description:
        'يُسنّ قول "بسم الله" عند خلع الثياب ووضعها، ليكون ستراً بينه وبين أعين الجن.',
    hadith:
        'ستر ما بين أعين الجن وعورات بني آدم إذا وضع أحدكم ثوبه أن يقول: بسم الله.',
    source: 'صحيح ابن حبان',
  ),
  const SunnahItem(
    title: 'تقليم الأظافر وقص الشارب',
    category: 'اللباس والزينة',
    categoryIcon: '🧥',
    description:
        'تقليم الأظافر وقص الشارب وحلق العانة ونتف الإبط من سنن الفطرة التي ينبغي أن لا تتجاوز أربعين يوماً.',
    hadith:
        'الفطرة خمس: الختان، والاستحداد، وقص الشارب، وتقليم الأظافر، ونتف الآباط.',
    source: 'متفق عليه',
  ),
];
