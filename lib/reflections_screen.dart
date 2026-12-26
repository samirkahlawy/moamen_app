import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/reflections_data.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════════════════════════════════════════════
//  THEME TOKENS  —  Modern Vibrant & Sleek Palette
// ═══════════════════════════════════════════════════════
class _T {
  // Light Mode Colors (Sleek Modern Slate & Crisp White)
  static const lightBg = Color(0xFFF8FAFC);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightCardAlt = Color(0xFFF1F5F9);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightInkPrimary = Color(0xFF0F172A);
  static const lightInkSecondary = Color(0xFF334155);
  static const lightInkFaint = Color(0xFF64748B);

  // Dark Mode Colors (Rich Obsidian Slate)
  static const darkBg = Color(0xFF0F172A);
  static const darkCard = Color(0xFF1E293B);
  static const darkCardAlt = Color(0xFF334155);
  static const darkBorder = Color(0xFF334155);
  static const darkInkPrimary = Color(0xFFF8FAFC);
  static const darkInkSecondary = Color(0xFFCBD5E1);
  static const darkInkFaint = Color(0xFF94A3B8);

  // Primary Accent
  static const primaryTeal = Color(0xFF0D9488);

  static Color bg(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkBg : lightBg;

  static Color cardBg(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkCard : lightCard;

  static Color cardBgAlt(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkCardAlt : lightCardAlt;

  static Color textPrimary(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkInkPrimary : lightInkPrimary;

  static Color textSecondary(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkInkSecondary : lightInkSecondary;

  static Color textFaint(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkInkFaint : lightInkFaint;

  static Color dividerLine(BuildContext c) =>
      AppScreenColors.isDark(c) ? darkBorder : lightBorder;

  static Color accent(BuildContext c) => primaryTeal;

  static const String _fontFamily = 'NotoSansArabic';

  static TextStyle title({
    double size = 16,
    Color? color,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: _fontFamily,
    fontSize: size,
    fontWeight: weight,
    color:
        color ??
        (AppThemeController.isDark.value ? darkInkPrimary : lightInkPrimary),
    height: 1.4,
  );

  static TextStyle body({
    double size = 13.5,
    Color? color,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: _fontFamily,
    fontSize: size,
    fontWeight: weight,
    color:
        color ??
        (AppThemeController.isDark.value
            ? darkInkSecondary
            : lightInkSecondary),
    height: 1.85,
  );

  static TextStyle caption({double size = 11, Color? color}) => TextStyle(
    fontFamily: _fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color:
        color ??
        (AppThemeController.isDark.value ? darkInkFaint : lightInkFaint),
  );
}

// ═══════════════════════════════════════════════════════
//  VIBRANT CATEGORY CONFIG
// ═══════════════════════════════════════════════════════
class _CatConfig {
  final IconData icon;
  final Color color;
  final List<Color> gradient;

  const _CatConfig({
    required this.icon,
    required this.color,
    required this.gradient,
  });
}

const Map<String, _CatConfig> _catConfig = {
  'الكل': _CatConfig(
    icon: Icons.auto_stories_rounded,
    color: Color(0xFF0D9488),
    gradient: [Color(0xFF0D9488), Color(0xFF14B8A6)],
  ),
  'المفضلة': _CatConfig(
    icon: Icons.bookmark_rounded,
    color: Color(0xFFE11D48),
    gradient: [Color(0xFFE11D48), Color(0xFFF43F5E)],
  ),
  'تأملات قرآنية': _CatConfig(
    icon: Icons.menu_book_rounded,
    color: Color(0xFF2563EB),
    gradient: [Color(0xFF2563EB), Color(0xFF3B82F6)],
  ),
  'ثقة ويقين': _CatConfig(
    icon: Icons.brightness_5_rounded,
    color: Color(0xFFD97706),
    gradient: [Color(0xFFD97706), Color(0xFFF59E0B)],
  ),
  'مناجاة ودعاء': _CatConfig(
    icon: Icons.favorite_rounded,
    color: Color(0xFF7C3AED),
    gradient: [Color(0xFF7C3AED), Color(0xFF8B5CF6)],
  ),
  'تطوير إيماني': _CatConfig(
    icon: Icons.eco_rounded,
    color: Color(0xFF059669),
    gradient: [Color(0xFF059669), Color(0xFF10B981)],
  ),
};

// ═══════════════════════════════════════════════════════
//  CUSTOM PAINTERS
// ═══════════════════════════════════════════════════════

/// Subtle background lines on cards
class _ParchmentLinesPainter extends CustomPainter {
  final BuildContext context;
  _ParchmentLinesPainter(this.context);

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = AppScreenColors.isDark(context);
    final p = Paint()
      ..color = _T.dividerLine(context).withValues(alpha: isDark ? 0.12 : 0.35)
      ..strokeWidth = 0.5;
    const spacing = 30.0;
    for (double y = spacing * 2; y < size.height - 10; y += spacing) {
      canvas.drawLine(Offset(20, y), Offset(size.width - 20, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _ParchmentLinesPainter oldDelegate) =>
      oldDelegate.context != context;
}

/// Islamic corner ornament
class _IslamicCornerPainter extends CustomPainter {
  final Color color;
  final double size;
  const _IslamicCornerPainter({required this.color, required this.size});

  void _drawStar(Canvas canvas, Offset center, double r, Paint p) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final a = (i * 60 - 90) * math.pi / 180;
      final outer = Offset(
        center.dx + r * math.cos(a),
        center.dy + r * math.sin(a),
      );
      final aIn = a + 30 * math.pi / 180;
      final inner = Offset(
        center.dx + r * 0.4 * math.cos(aIn),
        center.dy + r * 0.4 * math.sin(aIn),
      );
      if (i == 0) {
        path.moveTo(outer.dx, outer.dy);
      } else {
        path.lineTo(outer.dx, outer.dy);
      }
      path.lineTo(inner.dx, inner.dy);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  void _drawCornerVine(Canvas canvas, Size sz, Paint linePaint) {
    final corners = [
      Offset(sz.width, 0),
      Offset(0, 0),
      Offset(0, sz.height),
      Offset(sz.width, sz.height),
    ];
    final insets = [
      const Offset(-1, 1),
      const Offset(1, 1),
      const Offset(1, -1),
      const Offset(-1, -1),
    ];
    for (int i = 0; i < 4; i++) {
      final c = corners[i];
      final dir = insets[i];
      final starCenter = Offset(c.dx + dir.dx * size, c.dy + dir.dy * size);
      _drawStar(canvas, starCenter, size * 0.55, linePaint);

      final dotPaint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.fill;
      for (int d = 0; d < 4; d++) {
        final da = (d * 90 + 45) * math.pi / 180;
        final dotC = Offset(
          starCenter.dx + size * 0.95 * math.cos(da),
          starCenter.dy + size * 0.95 * math.sin(da),
        );
        canvas.drawCircle(dotC, size * 0.08, dotPaint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    _drawCornerVine(canvas, s, p);

    final borderPaint = Paint()
      ..color = color.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    final inset = size * 1.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, inset, s.width - inset * 2, s.height - inset * 2),
        const Radius.circular(4),
      ),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Premium radial background gradient
class _PremiumBackgroundPainter extends CustomPainter {
  final BuildContext context;
  const _PremiumBackgroundPainter(this.context);

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = AppScreenColors.isDark(context);
    final Rect rect = Offset.zero & size;

    final Color centerColor = isDark
        ? const Color(0xFF1E293B)
        : const Color(0xFFF1F5F9);
    final Color edgeColor = isDark
        ? const Color(0xFF0F172A)
        : const Color(0xFFF8FAFC);

    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment.topCenter,
        radius: 1.5,
        colors: [centerColor, edgeColor],
      ).createShader(rect);

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _PremiumBackgroundPainter oldDelegate) =>
      oldDelegate.context != context;
}

// ═══════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════
class ReflectionsScreen extends StatefulWidget {
  const ReflectionsScreen({super.key});
  @override
  State<ReflectionsScreen> createState() => _ReflectionsScreenState();
}

class _ReflectionsScreenState extends State<ReflectionsScreen> {
  static const _prefsKey = 'favorite_reflections_titles';

  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCat = 'الكل';
  bool _favLoaded = false;
  final Set<String> _favs = {};

  final List<String> _cats = const [
    'الكل',
    'المفضلة',
    'تأملات قرآنية',
    'ثقة ويقين',
    'مناجاة ودعاء',
    'تطوير إيماني',
  ];

  late final ReflectionItem _todayItem;

  @override
  void initState() {
    super.initState();
    _todayItem = reflectionsData[DateTime.now().day % reflectionsData.length];
    _loadFavs();
    _searchCtrl.addListener(
      () => setState(() => _query = _searchCtrl.text.trim()),
    );
  }

  Future<void> _loadFavs() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favs
        ..clear()
        ..addAll(p.getStringList(_prefsKey) ?? []);
      _favLoaded = true;
    });
  }

  Future<void> _saveFavs() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_prefsKey, _favs.toList());
  }

  Future<void> _toggleFav(String id) async {
    setState(() => _favs.contains(id) ? _favs.remove(id) : _favs.add(id));
    await _saveFavs();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ReflectionItem> get _filtered => reflectionsData.where((item) {
    final fav = _favs.contains(item.title);
    final catOk =
        _selectedCat == 'الكل' ||
        (_selectedCat == 'المفضلة' && fav) ||
        item.category == _selectedCat;
    final q = _query;
    final qOk =
        q.isEmpty ||
        item.title.contains(q) ||
        item.content.contains(q) ||
        item.category.contains(q) ||
        (item.author?.contains(q) ?? false);
    return catOk && qOk;
  }).toList();

  bool get _showToday => _query.isEmpty && _selectedCat == 'الكل';

  @override
  Widget build(BuildContext context) {
    if (!_favLoaded) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _T.bg(context),
          body: Center(
            child: CircularProgressIndicator(color: _T.accent(context)),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _T.bg(context),
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _PremiumBackgroundPainter(context)),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context),
                  _buildSearchRow(),
                  _buildCategoryRail(),
                  Expanded(
                    child: _filtered.isEmpty
                        ? _buildEmpty()
                        : CustomScrollView(
                            physics: const BouncingScrollPhysics(),
                            slivers: [
                              if (_showToday)
                                SliverToBoxAdapter(child: _buildTodayCard()),
                              SliverToBoxAdapter(child: _buildSectionHeading()),
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  0,
                                  18,
                                  32,
                                ),
                                sliver: SliverList.separated(
                                  itemCount: _filtered.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 18),
                                  itemBuilder: (ctx, i) => _PageTurnReveal(
                                    index: i,
                                    child: _buildManuscriptCard(_filtered[i]),
                                  ),
                                ),
                              ),
                            ],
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

  // ── Top bar ──────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Row(
        children: [
          _inkCircleButton(
            context: context,
            icon: Icons.arrow_back_ios_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
          const Spacer(),
          Text(
            'خواطر وإيمانيات',
            style: _T.title(size: 18, color: _T.textPrimary(context)),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _inkCircleButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _T.cardBg(context),
          shape: BoxShape.circle,
          border: Border.all(color: _T.dividerLine(context), width: 1),
          boxShadow: [
            BoxShadow(
              color: AppScreenColors.shadow(context),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: _T.textSecondary(context), size: 18),
      ),
    );
  }

  // ── Search ───────────────────────────────────────────
  Widget _buildSearchRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: _T.cardBg(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _T.dividerLine(context), width: 1),
          boxShadow: [
            BoxShadow(
              color: AppScreenColors.shadow(context),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: _T.textFaint(context), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                textAlign: TextAlign.start,
                style: _T.body(size: 13.5, color: _T.textPrimary(context)),
                cursorColor: _T.accent(context),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'ابحث في الخواطر...',
                  hintStyle: _T.caption(size: 13, color: _T.textFaint(context)),
                ),
              ),
            ),
            if (_query.isNotEmpty)
              GestureDetector(
                onTap: _searchCtrl.clear,
                child: Icon(
                  Icons.close_rounded,
                  color: _T.textFaint(context),
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Category rail ────────────────────────────────────
  Widget _buildCategoryRail() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: _cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = _cats[i];
          final sel = cat == _selectedCat;
          final cfg = _catConfig[cat]!;
          return GestureDetector(
            onTap: () => setState(() => _selectedCat = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: sel ? LinearGradient(colors: cfg.gradient) : null,
                color: sel ? null : _T.cardBg(context),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: sel ? Colors.transparent : _T.dividerLine(context),
                  width: 1,
                ),
                boxShadow: sel
                    ? [
                        BoxShadow(
                          color: cfg.color.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    cfg.icon,
                    size: 14,
                    color: sel ? Colors.white : cfg.color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cat,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : _T.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Today card  ──────────────────────────────────────
  Widget _buildTodayCard() {
    final item = _todayItem;
    final isFav = _favs.contains(item.title);
    final catCfg = _catConfig[item.category] ?? _catConfig['الكل']!;

    return _PageTurnReveal(
      index: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
        child: GestureDetector(
          onTap: () => _openDetails(item),
          child: _ManuscriptPageCard(
            accentColor: catCfg.color,
            isHighlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: catCfg.gradient),
                        borderRadius: BorderRadius.circular(100),
                        boxShadow: [
                          BoxShadow(
                            color: catCfg.color.withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wb_sunny_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'خاطرة اليوم',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _FavButton(
                      id: item.title,
                      isFav: isFav,
                      onTap: () => _toggleFav(item.title),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '❝',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 34,
                    color: catCfg.color.withValues(alpha: 0.6),
                    height: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.content,
                  style: _T.body(size: 14, color: _T.textSecondary(context)),
                ),
                const SizedBox(height: 12),
                Text(
                  '❞',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 34,
                    color: catCfg.color.withValues(alpha: 0.6),
                    height: 0.5,
                  ),
                ),
                const SizedBox(height: 14),
                _CardFooter(
                  item: item,
                  onCopy: _copy,
                  onShare: _share,
                  onOpen: () => _openDetails(item),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Section heading ──────────────────────────────────
  Widget _buildSectionHeading() {
    final label = _selectedCat == 'الكل'
        ? 'كل الخواطر'
        : _selectedCat == 'المفضلة'
        ? 'خواطرك المفضلة'
        : _selectedCat;
    final catCfg = _catConfig[_selectedCat] ?? _catConfig['الكل']!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: _T.dividerLine(context))),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _T.cardBg(context),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: _T.dividerLine(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: _T
                      .caption(size: 12, color: _T.textSecondary(context))
                      .copyWith(
                        fontStyle: FontStyle.normal,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: catCfg.gradient),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${_filtered.length}',
                      style: const TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 1, color: _T.dividerLine(context))),
        ],
      ),
    );
  }

  // ── Manuscript card ──────────────────────────────────
  Widget _buildManuscriptCard(ReflectionItem item) {
    final isFav = _favs.contains(item.title);
    final catCfg = _catConfig[item.category] ?? _catConfig['الكل']!;

    return GestureDetector(
      onTap: () => _openDetails(item),
      child: _ManuscriptPageCard(
        accentColor: catCfg.color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _CategoryBadge(label: item.category, config: catCfg),
                const Spacer(),
                _FavButton(
                  id: item.title,
                  isFav: isFav,
                  onTap: () => _toggleFav(item.title),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: _T.title(size: 16, color: _T.textPrimary(context)),
            ),
            const SizedBox(height: 10),
            Text(
              item.content,
              style: _T.body(size: 13, color: _T.textSecondary(context)),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 14),
            _CardFooter(
              item: item,
              onCopy: _copy,
              onShare: _share,
              onOpen: () => _openDetails(item),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty state ──────────────────────────────────────
  Widget _buildEmpty() {
    final isF = _selectedCat == 'المفضلة';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _T.cardBg(context),
              shape: BoxShape.circle,
              border: Border.all(color: _T.dividerLine(context)),
            ),
            child: Icon(
              isF ? Icons.bookmark_border_rounded : Icons.search_off_rounded,
              size: 38,
              color: _T.textFaint(context),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            isF ? 'لا توجد خواطر مفضلة بعد' : 'لا توجد نتائج',
            style: _T.title(size: 16, color: _T.textPrimary(context)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              isF
                  ? 'اضغط على الإشارة بجانب أي خاطرة لإضافتها هنا.'
                  : 'جرّب البحث بكلمة أخرى أو غيّر التصنيف.',
              textAlign: TextAlign.center,
              style: _T.body(size: 12.5, color: _T.textFaint(context)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Actions ──────────────────────────────────────────
  void _openDetails(ReflectionItem item) async {
    final list = _filtered;
    var idx = list.indexOf(item);
    if (idx == -1) {
      idx = reflectionsData.indexOf(item);
    }
    final targetList = (idx != -1 && list.contains(item))
        ? list
        : reflectionsData;
    final targetIndex = targetList.indexOf(item);

    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, a, __) => FadeTransition(
          opacity: a,
          child: ReflectionDetailsScreen(
            items: targetList,
            initialIndex: targetIndex < 0 ? 0 : targetIndex,
            favs: _favs,
            onToggleFav: _toggleFav,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 340),
      ),
    );
    if (mounted) setState(() {});
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'تم نسخ الخاطرة',
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: _T.primaryTeal,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _share(ReflectionItem item) {
    Share.share(
      '${item.title}\n\n${item.content}\n\nـ ${item.author ?? "تأمل إيماني"}',
    );
  }
}

// ═══════════════════════════════════════════════════════
//  MANUSCRIPT PAGE CARD  — core visual component
// ═══════════════════════════════════════════════════════
class _ManuscriptPageCard extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  final bool isHighlight;

  const _ManuscriptPageCard({
    required this.child,
    required this.accentColor,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isHighlight
            ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF))
            : _T.cardBg(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isHighlight
              ? accentColor.withValues(alpha: 0.45)
              : _T.dividerLine(context),
          width: isHighlight ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : accentColor.withValues(alpha: isHighlight ? 0.12 : 0.06),
            blurRadius: isHighlight ? 18 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _ParchmentLinesPainter(context)),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(22),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 22, 16),
              child: child,
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _IslamicCornerPainter(
                    color: accentColor,
                    size: isHighlight ? 13 : 10,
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

// ═══════════════════════════════════════════════════════
//  SUB-WIDGETS
// ═══════════════════════════════════════════════════════

class _CategoryBadge extends StatelessWidget {
  final String label;
  final _CatConfig config;
  const _CategoryBadge({required this.label, required this.config});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: config.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: config.color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.icon, size: 12, color: config.color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: config.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FavButton extends StatelessWidget {
  final String id;
  final bool isFav;
  final VoidCallback onTap;
  const _FavButton({
    required this.id,
    required this.isFav,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isFav
              ? const Color(0xFFE11D48).withValues(alpha: 0.12)
              : _T.cardBgAlt(context),
          shape: BoxShape.circle,
          border: Border.all(
            color: isFav
                ? const Color(0xFFE11D48).withValues(alpha: 0.40)
                : _T.dividerLine(context),
          ),
        ),
        child: Icon(
          isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: 18,
          color: isFav ? const Color(0xFFE11D48) : _T.textFaint(context),
        ),
      ),
    );
  }
}

class _CardFooter extends StatelessWidget {
  final ReflectionItem item;
  final void Function(String) onCopy;
  final void Function(ReflectionItem) onShare;
  final VoidCallback onOpen;
  const _CardFooter({
    required this.item,
    required this.onCopy,
    required this.onShare,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final catCfg = _catConfig[item.category] ?? _catConfig['الكل']!;
    return Row(
      children: [
        Expanded(
          child: Text(
            '— ${item.author ?? "تأمل إيماني"}',
            style: _T.caption(size: 11, color: _T.textFaint(context)),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _InkActionBtn(
          icon: Icons.copy_all_rounded,
          color: catCfg.color,
          onTap: () => onCopy('${item.title}\n\n${item.content}'),
        ),
        const SizedBox(width: 6),
        _InkActionBtn(
          icon: Icons.share_rounded,
          color: catCfg.color,
          onTap: () => onShare(item),
        ),
        const SizedBox(width: 6),
        _InkActionBtn(
          icon: Icons.open_in_full_rounded,
          color: catCfg.color,
          onTap: onOpen,
        ),
      ],
    );
  }
}

class _InkActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _InkActionBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  PAGE-TURN REVEAL ANIMATION
// ═══════════════════════════════════════════════════════
class _PageTurnReveal extends StatefulWidget {
  final Widget child;
  final int index;
  const _PageTurnReveal({required this.child, required this.index});
  @override
  State<_PageTurnReveal> createState() => _PageTurnRevealState();
}

class _PageTurnRevealState extends State<_PageTurnReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _slide;
  late final Animation<double> _tilt;

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: (widget.index * 80).clamp(0, 480));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<double>(
      begin: 28,
      end: 0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _tilt = Tween<double>(
      begin: 0.018,
      end: 0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform(
          transform: Matrix4.identity()
            ..translate(0.0, _slide.value)
            ..rotateZ(_tilt.value),
          alignment: Alignment.topCenter,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

// ═══════════════════════════════════════════════════════
//  DETAILS SCREEN (SWIPE NAVIGATION BETWEEN THOUGHTS)
// ═══════════════════════════════════════════════════════
class ReflectionDetailsScreen extends StatefulWidget {
  final List<ReflectionItem> items;
  final int initialIndex;
  final Set<String> favs;
  final Future<void> Function(String title) onToggleFav;

  const ReflectionDetailsScreen({
    super.key,
    required this.items,
    required this.initialIndex,
    required this.favs,
    required this.onToggleFav,
  });

  @override
  State<ReflectionDetailsScreen> createState() =>
      _ReflectionDetailsScreenState();
}

class _ReflectionDetailsScreenState extends State<ReflectionDetailsScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final currentItem = widget.items[_currentIndex];
    final isFav = widget.favs.contains(currentItem.title);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _T.bg(context),
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _PremiumBackgroundPainter(context)),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _T.cardBg(context),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _T.dividerLine(context),
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_rounded,
                              color: _T.textSecondary(context),
                              size: 18,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'تفاصيل الخاطرة',
                              style: _T.title(
                                size: 17,
                                color: _T.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'خاطرة ${_currentIndex + 1} من ${widget.items.length}',
                              style: _T.caption(
                                size: 11,
                                color: _T.textFaint(context),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () async {
                            await widget.onToggleFav(currentItem.title);
                            setState(() {});
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _T.cardBg(context),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isFav
                                    ? const Color(
                                        0xFFE11D48,
                                      ).withValues(alpha: 0.4)
                                    : _T.dividerLine(context),
                              ),
                            ),
                            child: Icon(
                              isFav
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              color: isFav
                                  ? const Color(0xFFE11D48)
                                  : _T.textFaint(context),
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // PageView for swiping right and left between thoughts
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      itemCount: widget.items.length,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        final item = widget.items[index];
                        final itemCfg =
                            _catConfig[item.category] ?? _catConfig['الكل']!;

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Hero header card
                              _ManuscriptPageCard(
                                accentColor: itemCfg.color,
                                isHighlight: true,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _CategoryBadge(
                                      label: item.category,
                                      config: itemCfg,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      item.title,
                                      style: _T.title(
                                        size: 21,
                                        color: _T.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '— ${item.author ?? "تأمل إيماني"}',
                                      style: _T.caption(
                                        color: _T.textFaint(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Content card
                              _ManuscriptPageCard(
                                accentColor: itemCfg.color,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '❝',
                                      style: TextStyle(
                                        fontFamily: 'Georgia',
                                        fontSize: 36,
                                        color: itemCfg.color.withValues(
                                          alpha: 0.5,
                                        ),
                                        height: 0.8,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      item.content,
                                      style: _T.body(
                                        size: 15.5,
                                        color: _T.textSecondary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '❞',
                                        style: TextStyle(
                                          fontFamily: 'Georgia',
                                          fontSize: 36,
                                          color: itemCfg.color.withValues(
                                            alpha: 0.5,
                                          ),
                                          height: 0.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Action row (Copy & Share)
                              Row(
                                children: [
                                  Expanded(
                                    child: _DetailActionBtn(
                                      label: 'نسخ الخاطرة',
                                      icon: Icons.copy_all_rounded,
                                      color: itemCfg.color,
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(
                                            text:
                                                '${item.title}\n\n${item.content}',
                                          ),
                                        );
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              'تم نسخ الخاطرة',
                                              style: TextStyle(
                                                fontFamily: 'NotoSansArabic',
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            backgroundColor: itemCfg.color,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            duration: const Duration(
                                              seconds: 1,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _DetailActionBtn(
                                      label: 'مشاركة',
                                      icon: Icons.share_rounded,
                                      color: itemCfg.color,
                                      onTap: () => Share.share(
                                        '${item.title}\n\n${item.content}\n\nـ ${item.author ?? "تأمل إيماني"}',
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Navigation buttons for previous/next thought
                            ],
                          ),
                        );
                      },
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

class _DetailActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _DetailActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
