import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:quran/quran.dart' as quran;

import 'safha_moshaf/safha_moshaf.dart';

class QuranColors {
  static const Color bgLight = Color(0xFFF8F5EE);
  static const Color bgWarm = Color(0xFFFFFCF5);
  static const Color primaryDark = Color(0xFF062B24);
  static const Color primaryLight = Color(0xFF176247);
  static const Color primarySoft = Color(0xFFEAF3EC);
  static const Color accentGold = Color(0xFFD4AF37);
  static const Color accentGoldLight = Color(0xFFF8E7A1);
  static const Color copper = Color(0xFFB77B2B);
  static const Color textDark = Color(0xFF17211D);
  static const Color textGray = Color(0xFF6F766F);
  static const Color cardBorder = Color(0xFFE8DDC3);

  static const Color mushafPaper = Color(0xFFFDF8E7);
  static const Color mushafBorder = Color(0xFFC9A254);
}

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppThemeColors.background(isDark),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      AppThemeColors.darkBackground,
                      AppThemeColors.darkSurface,
                      Color(0xFF06100F),
                    ]
                  : const [
                      Color(0xFFFFFCF4),
                      QuranColors.bgLight,
                      Color(0xFFF2EEE3),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildUltraAppBar(context),
              SliverToBoxAdapter(child: _buildSectionHeader(context)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    return _SurahCard(surahNumber: index + 1);
                  }, childCount: 114),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUltraAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 300,
      toolbarHeight: 70,
      pinned: true,
      stretch: true,
      elevation: 0,
      centerTitle: true,
      backgroundColor: QuranColors.primaryDark,
      foregroundColor: Colors.white,
      iconTheme: const IconThemeData(color: Colors.white),
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'المصحف الشريف',
        style: TextStyle(
          color: Colors.white,
          fontFamily: 'NotoSansArabic',
          fontSize: 20,
          fontWeight: FontWeight.normal,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: _buildHeroBackground(context),
      ),
    );
  }

  Widget _buildHeroBackground(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF031F1A),
                QuranColors.primaryDark,
                QuranColors.primaryLight,
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.92, -0.72),
                radius: 1.15,
                colors: [
                  QuranColors.accentGoldLight.withValues(alpha: 0.25),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: -72,
          top: 34,
          child: Icon(
            Icons.mosque_rounded,
            size: 250,
            color: Colors.white.withValues(alpha: 0.055),
          ),
        ),
        Positioned(
          right: -36,
          bottom: -78,
          child: Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(36),
                border: Border.all(
                  color: QuranColors.accentGold.withValues(alpha: 0.18),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 130,
          left: 20,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'القرآن الكريم',
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Amiri',
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildHeroSearchButton(context),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildHeaderMetric(
                      value: '114',
                      label: 'سورة',
                      icon: Icons.auto_stories_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildHeaderMetric(
                      value: '604',
                      label: 'صفحة',
                      icon: Icons.menu_book_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildHeaderMetric(
                      value: '30',
                      label: 'جزء',
                      icon: Icons.layers_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openSurahSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const _SurahSearchScreen(),
      ),
    );
  }

  Widget _buildHeroSearchButton(BuildContext context) {
    return Tooltip(
      message: 'البحث عن سورة',
      child: Container(
        width: 66,
        height: 66,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.18),
              Colors.white.withValues(alpha: 0.06),
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          border: Border.all(
            color: QuranColors.accentGold.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openSurahSearch(context),
            customBorder: const CircleBorder(),
            splashColor: QuranColors.accentGoldLight.withValues(alpha: 0.25),
            child: const Center(
              child: Icon(
                Icons.search_rounded,
                color: QuranColors.accentGoldLight,
                size: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderMetric({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: QuranColors.accentGoldLight, size: 17),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${_toArabicDigits(value)} $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فهرس السور',
                  style: TextStyle(
                    color: AppThemeColors.text(isDark),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                SizedBox(height: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _toArabicDigits(Object value) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return value.toString().replaceAllMapped(
      RegExp(r'\d'),
      (match) => digits[int.parse(match.group(0)!)],
    );
  }
}

class _SurahCard extends StatelessWidget {
  const _SurahCard({required this.surahNumber, this.replaceOnOpen = false});

  final int surahNumber;
  final bool replaceOnOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String surahName = quran.getSurahNameArabic(surahNumber);
    final String surahEnglish = quran.getSurahName(surahNumber);
    final int ayatCount = quran.getVerseCount(surahNumber);
    final String revelationType =
        quran.getPlaceOfRevelation(surahNumber) == 'Makkah' ? 'مكية' : 'مدنية';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      AppThemeColors.darkSurface,
                      AppThemeColors.darkSurfaceAlt,
                    ]
                  : const [Colors.white, QuranColors.bgWarm],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : QuranColors.cardBorder,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppThemeColors.shadow(isDark),
                blurRadius: isDark ? 18 : 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            splashColor: QuranColors.primaryLight.withValues(alpha: 0.08),
            highlightColor: QuranColors.accentGold.withValues(alpha: 0.04),
            onTap: () {
              final int pageNumber = quran.getPageNumber(surahNumber, 1);
              final route = MaterialPageRoute(
                builder: (context) =>
                    MushafReaderScreen(initialPage: pageNumber),
              );
              if (replaceOnOpen) {
                Navigator.pushReplacement(context, route);
              } else {
                Navigator.push(context, route);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  _buildSurahNumberBadge(surahNumber, isDark),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surahName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'amiri',
                            fontSize: 27,
                            fontWeight: FontWeight.normal,
                            color: isDark
                                ? AppThemeColors.darkText
                                : QuranColors.primaryDark,
                            height: 1.16,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          surahEnglish,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppThemeColors.muted(isDark),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildMetaPill(
                              icon: Icons.place_rounded,
                              text: revelationType,
                              isDark: isDark,
                            ),
                            _buildMetaPill(
                              icon: Icons.format_list_bulleted_rounded,
                              isDark: isDark,
                              text:
                                  '${QuranScreen._toArabicDigits(ayatCount)} آية',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildOpenButton(isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSurahNumberBadge(int surahNumber, bool isDark) {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF1B332F), Color(0xFF102320)]
                    : const [Color(0xFFFFF8E1), Color(0xFFF3E3B1)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              border: Border.all(
                color: isDark
                    ? AppThemeColors.goldSoft
                    : QuranColors.accentGold,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: QuranColors.accentGold.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
          ),
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 33,
              height: 33,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: QuranColors.copper.withValues(alpha: 0.32),
                  width: 1,
                ),
              ),
            ),
          ),
          Text(
            QuranScreen._toArabicDigits(surahNumber),
            style: TextStyle(
              color: isDark ? AppThemeColors.goldSoft : QuranColors.primaryDark,
              fontFamily: 'NotoSansArabic',
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaPill({
    required IconData icon,
    required String text,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? AppThemeColors.emerald.withValues(alpha: 0.16)
            : QuranColors.primarySoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: QuranColors.primaryLight.withValues(
            alpha: isDark ? 0.24 : 0.08,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark
                ? AppThemeColors.emeraldBright
                : QuranColors.primaryLight,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: isDark ? AppThemeColors.darkText : QuranColors.primaryDark,
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenButton(bool isDark) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark ? AppThemeColors.emerald : QuranColors.primaryDark,
        boxShadow: [
          BoxShadow(
            color: QuranColors.primaryDark.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(
        Icons.chevron_right_rounded,
        color: QuranColors.accentGoldLight,
        size: 26,
      ),
    );
  }
}

enum _SurahFilter { all, makkah, madinah }

class _SurahSearchScreen extends StatefulWidget {
  const _SurahSearchScreen();

  @override
  State<_SurahSearchScreen> createState() => _SurahSearchScreenState();
}

class _SurahSearchScreenState extends State<_SurahSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  late final List<int> _allSurahs = List<int>.generate(114, (i) => i + 1);
  late List<int> _filteredSurahs = _allSurahs;
  _SurahFilter _filter = _SurahFilter.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final normalizedQuery = _normalizeSearchText(_controller.text);

    final matches = _allSurahs.where((surahNumber) {
      if (_filter != _SurahFilter.all) {
        final place = quran.getPlaceOfRevelation(surahNumber);
        if (_filter == _SurahFilter.makkah && place != 'Makkah') return false;
        if (_filter == _SurahFilter.madinah && place == 'Makkah') return false;
      }

      if (normalizedQuery.isEmpty) return true;

      final arabicName = _normalizeSearchText(
        quran.getSurahNameArabic(surahNumber),
      );
      final englishName = quran.getSurahName(surahNumber).toLowerCase();
      final numberStr = surahNumber.toString();
      return arabicName.contains(normalizedQuery) ||
          englishName.contains(normalizedQuery) ||
          numberStr == normalizedQuery;
    }).toList();

    setState(() => _filteredSurahs = matches);
  }

  

  static String _normalizeSearchText(String input) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var value = input.trim().toLowerCase();
    for (int i = 0; i < arabicDigits.length; i++) {
      value = value.replaceAll(arabicDigits[i], '$i');
    }
    return value
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppThemeColors.background(isDark),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      AppThemeColors.darkBackground,
                      AppThemeColors.darkSurface,
                      Color(0xFF06100F),
                    ]
                  : const [
                      Color(0xFFFFFCF4),
                      QuranColors.bgLight,
                      Color(0xFFF2EEE3),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              _buildSearchHeader(context),
              Expanded(
                child: _filteredSurahs.isEmpty
                    ? _buildEmptyState(isDark)
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
                        itemCount: _filteredSurahs.length,
                        itemBuilder: (context, index) {
                          return _SurahCard(
                            surahNumber: _filteredSurahs[index],
                            replaceOnOpen: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF031F1A),
            QuranColors.primaryDark,
            QuranColors.primaryLight,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: QuranColors.primaryDark.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.85, -0.75),
                    radius: 1.1,
                    colors: [
                      QuranColors.accentGoldLight.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => Navigator.maybePop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          'البحث في السور',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Colors.white.withValues(alpha: 0.18),
                              Colors.white.withValues(alpha: 0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: QuranColors.accentGold.withValues(alpha: 0.48),
                            width: 1.1,
                          ),
                        ),
                        child: TextField(
                          controller: _controller,
                          autofocus: true,
                          onChanged: (_) => _applyFilters(),
                          textAlignVertical: TextAlignVertical.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 14,
                            height: 1.2,
                          ),
                          cursorColor: QuranColors.accentGoldLight,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'ابحث باسم السورة أو رقمها...',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.70),
                              fontFamily: 'NotoSansArabic',
                              fontSize: 13,
                            ),
                            prefixIcon: const Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: 14,
                                end: 8,
                              ),
                              child: Icon(
                                Icons.search_rounded,
                                color: QuranColors.accentGoldLight,
                                size: 22,
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            suffixIcon: _controller.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _controller.clear();
                                      _applyFilters();
                                    },
                                    icon: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: Colors.white,
                                        size: 15,
                                      ),
                                    ),
                                  ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? AppThemeColors.darkSurface
                    : QuranColors.primarySoft,
                border: Border.all(
                  color: QuranColors.accentGold.withValues(alpha: 0.4),
                ),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 34,
                color: isDark
                    ? QuranColors.accentGoldLight
                    : QuranColors.primaryDark,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'لا توجد سورة مطابقة للبحث',
              style: TextStyle(
                color: AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'جرّب البحث باسم السورة بالعربية أو الإنجليزية أو رقمها',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppThemeColors.muted(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                _controller.clear();
                _filter = _SurahFilter.all;
                _applyFilters();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark
                    ? QuranColors.accentGoldLight
                    : QuranColors.primaryDark,
                side: BorderSide(
                  color: QuranColors.accentGold.withValues(alpha: 0.6),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(
                'عرض كل السور',
                style: TextStyle(fontFamily: 'NotoSansArabic', fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
