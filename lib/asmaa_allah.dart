import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/asmaa_allah_data.dart';

/// نقطة دخول من الشاشة الرئيسية.
class AsmaaAllahApp extends StatelessWidget {
  const AsmaaAllahApp({super.key});

  @override
  Widget build(BuildContext context) => const AllahScreen();
}

abstract final class _C {
  static Color bg(BuildContext context) => AppScreenColors.background(context);
  static Color bg2(BuildContext context) => AppScreenColors.surfaceAlt(context);
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color muted(BuildContext context) => AppScreenColors.muted(context);
  static Color cream(BuildContext context) => AppScreenColors.surface(context);
  static Color line(BuildContext context) => AppScreenColors.border(context);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
  static const green = Color(0xFF0F7A63);
  static const greenDark = Color(0xFF06483B);
  static const greenDeep = Color(0xFF032F28);
  static const gold = Color(0xFFD7AA3A);
  static const goldLight = Color(0xFFFFE7A3);
}

class AllahScreen extends StatefulWidget {
  const AllahScreen({super.key});

  @override
  State<AllahScreen> createState() => _AllahScreenState();
}

class _AllahScreenState extends State<AllahScreen> {
  final _searchController = TextEditingController();
  List<AllahNameEntry> _filtered = List<AllahNameEntry>.from(allahNames);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _filtered = searchAllahNames(_searchController.text);
    });
  }

  void _openDetail(AllahNameEntry entry) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AllahDetailScreen(entry: entry, allEntries: allahNames),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _C.bg(context),
        body: Stack(
          children: [
            const _ScreenBackdrop(),
            SafeArea(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _TopBar(onBack: () => Navigator.maybePop(context)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                    sliver: SliverToBoxAdapter(
                      child: _SummaryBanner(count: allahNames.length),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                    sliver: SliverToBoxAdapter(
                      child: _SearchField(controller: _searchController),
                    ),
                  ),
                  if (_filtered.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptySearch(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final entry = _filtered[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _NameTile(
                              entry: entry,
                              onTap: () => _openDetail(entry),
                            ),
                          );
                        }, childCount: _filtered.length),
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

class _ScreenBackdrop extends StatelessWidget {
  const _ScreenBackdrop();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_C.bg(context), _C.bg2(context), _C.bg(context)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomPaint(painter: _SubtlePatternPainter()),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 18, 4),
      child: Row(
        children: [
          _GlassIconButton(
            onPressed: onBack,
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'رجوع',
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ' تعرف على ربك',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: _C.ink(context),
                    height: 1.05,
                  ),
                ),
                SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  final int count;
  const _SummaryBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 168,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _C.greenDark.withValues(alpha: 0.26),
            blurRadius: 28,
            spreadRadius: -10,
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
                  colors: [_C.greenDeep, _C.greenDark, _C.green],
                  stops: [0.0, 0.55, 1.0],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: CustomPaint(painter: _IslamicPatternPainter()),
            ),
          ),
          Positioned(
            top: -34,
            left: -26,
            child: _GlowCircle(
              size: 120,
              color: _C.goldLight.withValues(alpha: 0.16),
            ),
          ),
          Positioned(
            bottom: -46,
            right: -28,
            child: _GlowCircle(
              size: 140,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _C.goldLight.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Text(
                          'رحلة معرفة وتدبر',
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            color: _C.goldLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w300,
                            height: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'أسماء الله الحسنى',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          color: Colors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w300,
                          height: 1.06,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$count اسما',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                const _MedallionIcon(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  const _SearchField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _C.greenDark.withValues(alpha: 0.07),
            blurRadius: 24,
            spreadRadius: -12,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: _C.ink(context),
        ),
        decoration: InputDecoration(
          hintText: 'ابحث بالاسم أو المعنى...',
          hintStyle: TextStyle(
            fontFamily: 'NotoSansArabic',
            color: _C.muted(context),
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _C.green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.search_rounded, color: _C.green, size: 22),
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, __) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                onPressed: () => controller.clear(),
                icon: Icon(
                  Icons.close_rounded,
                  color: _C.muted(context),
                  size: 20,
                ),
              );
            },
          ),
          filled: true,
          fillColor: _C.cream(context),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: BorderSide(
              color: _C.line(context).withValues(alpha: 0.55),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: BorderSide(
              color: _C.line(context).withValues(alpha: 0.03),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: _C.gold, width: 1.35),
          ),
        ),
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            color: _C.cream(context),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _C.line(context).withValues(alpha: 0.03)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded, size: 48, color: _C.green),
              SizedBox(height: 12),
              Text(
                'لا توجد نتائج لهذا البحث',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _C.muted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameTile extends StatelessWidget {
  final AllahNameEntry entry;
  final VoidCallback onTap;
  const _NameTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: _C.cream(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _C.line(context).withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: _C.shadow(context),
                blurRadius: 22,
                spreadRadius: -12,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              _NumberSeal(number: entry.id),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 24,
                        fontWeight: FontWeight.w400,
                        color: _C.ink(context),
                        height: 1.12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      entry.meaning,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13.2,
                        fontWeight: FontWeight.w500,
                        color: _C.muted(context),
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _C.cream(context),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _C.line(context).withValues(alpha: 0.1),
                  ),
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: _C.green,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AllahDetailScreen extends StatefulWidget {
  final AllahNameEntry entry;
  final List<AllahNameEntry> allEntries;

  const AllahDetailScreen({
    super.key,
    required this.entry,
    required this.allEntries,
  });

  @override
  State<AllahDetailScreen> createState() => _AllahDetailScreenState();
}

class _AllahDetailScreenState extends State<AllahDetailScreen> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.allEntries.indexWhere((e) => e.id == widget.entry.id);
    if (_index < 0) _index = 0;
  }

  AllahNameEntry get _current => widget.allEntries[_index];

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.allEntries.length) return;
    setState(() => _index = next);
  }

  Future<void> _copyExample(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'تم نسخ المثال',
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _C.greenDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _current;
    final hasPrev = _index > 0;
    final hasNext = _index < widget.allEntries.length - 1;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _C.bg(context),
        body: Stack(
          children: [
            const _ScreenBackdrop(),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 18, 6),
                    child: Row(
                      children: [
                        _GlassIconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icons.arrow_back_ios_new_rounded,
                          tooltip: 'رجوع',
                        ),
                        Expanded(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppScreenColors.isDark(context)
                                    ? _C.bg2(context)
                                    : Colors.white.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _C
                                      .line(context)
                                      .withValues(alpha: 0.11),
                                ),
                              ),
                              child: Text(
                                '${entry.id} / ${widget.allEntries.length}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                  color: _C.ink(context),
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _GlassIconButton(
                          onPressed: hasPrev ? () => _go(-1) : null,
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'السابق',
                        ),
                        const SizedBox(width: 8),
                        _GlassIconButton(
                          onPressed: hasNext ? () => _go(1) : null,
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'التالي',
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DetailHero(entry: entry),
                          const SizedBox(height: 16),
                          _SectionCard(
                            title: 'الشرح',
                            icon: Icons.lightbulb_outline_rounded,
                            child: Text(
                              entry.explanation,
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: _C.ink(context),
                                height: 1.75,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _SectionCard(
                            title: 'أمثلة للذكر والدعاء',
                            icon: Icons.favorite_outline_rounded,
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < entry.examples.length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  _ExampleRow(
                                    text: entry.examples[i],
                                    onCopy: () =>
                                        _copyExample(entry.examples[i]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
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
}

class _DetailHero extends StatelessWidget {
  final AllahNameEntry entry;
  const _DetailHero({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 214),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: _C.greenDark.withValues(alpha: 0.28),
            blurRadius: 30,
            spreadRadius: -12,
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
                  colors: [_C.greenDeep, _C.greenDark, _C.green],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: CustomPaint(painter: _IslamicPatternPainter()),
            ),
          ),
          Positioned(
            top: -58,
            right: -42,
            child: _GlowCircle(
              size: 170,
              color: _C.goldLight.withValues(alpha: 0.13),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -70,
            child: _GlowCircle(
              size: 190,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
            child: Column(
              children: [
                _NumberSeal(number: entry.id, large: true),
                const SizedBox(height: 18),
                Text(
                  entry.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 43,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                    height: 1.16,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  entry.meaning,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.90),
                    height: 1.45,
                  ),
                ),
                if (entry.quranRef != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _C.goldLight.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          color: _C.goldLight,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          entry.quranRef!,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.w300,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.cream(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _C.line(context).withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: _C.shadow(context),
            blurRadius: 24,
            spreadRadius: -12,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _C.green.withValues(alpha: 0.14),
                      _C.gold.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _C.green, size: 21),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: _C.ink(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ExampleRow extends StatelessWidget {
  final String text;
  final VoidCallback onCopy;
  const _ExampleRow({required this.text, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.cream(context), _C.gold.withValues(alpha: 0.10)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.gold.withValues(alpha: 0.26)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 18.5,
                height: 1.58,
                color: _C.ink(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppScreenColors.isDark(context)
                ? _C.green.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                width: 38,
                height: 38,
                child: Icon(Icons.copy_rounded, color: _C.green, size: 19),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String tooltip;

  const _GlassIconButton({
    required this.onPressed,
    required this.icon,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1 : 0.42,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppScreenColors.isDark(context)
                    ? _C.bg2(context)
                    : Colors.white.withValues(alpha: 0.76),
                border: Border.all(
                  color: _C.line(context).withValues(alpha: 0.12),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _C.greenDark.withValues(alpha: 0.07),
                    blurRadius: 16,
                    spreadRadius: -8,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(icon, color: _C.greenDark, size: 21),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberSeal extends StatelessWidget {
  final int number;
  final bool large;
  const _NumberSeal({required this.number, this.large = false});

  @override
  Widget build(BuildContext context) {
    final size = large ? 58.0 : 48.0;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SealPainter(),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: large ? 15 : 13,
              fontWeight: FontWeight.w400,
              color: _C.greenDark,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _MedallionIcon extends StatelessWidget {
  const _MedallionIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [_C.goldLight, _C.gold, Color(0xFFB77F1C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _C.gold.withValues(alpha: 0.35),
            blurRadius: 20,
            spreadRadius: -8,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: Colors.white,
            size: 27,
          ),
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _SealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    final shadow = Paint()
      ..color = _C.greenDark.withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center.translate(0, 3), radius - 5, shadow);

    final star = Path();
    const points = 16;
    for (int i = 0; i < points; i++) {
      final angle = -math.pi / 2 + (math.pi * 2 * i / points);
      final r = i.isEven ? radius - 3 : radius - 10;
      final p = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();

    final gold = Paint()
      ..shader = const LinearGradient(
        colors: [_C.goldLight, _C.gold, Color(0xFFB98222), _C.goldLight],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;
    canvas.drawPath(star, gold);

    final green = Paint()..color = _C.greenDark;
    canvas.drawCircle(center, radius - 13, green);

    final cream = Paint()..color = const Color(0xFFFFFAEC);
    canvas.drawCircle(center, radius - 18, cream);

    final stroke = Paint()
      ..color = _C.gold.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius - 18, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SubtlePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.green.withValues(alpha: 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (double y = 22; y < size.height; y += 72) {
      for (double x = 18; x < size.width; x += 72) {
        canvas.drawCircle(Offset(x, y), 12, paint);
        canvas.drawCircle(Offset(x + 18, y + 18), 8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _IslamicPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (double x = -20; x < size.width + 40; x += 34) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }

    final gold = Paint()
      ..color = _C.goldLight.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.18, size.height * 0.28),
      width: 74,
      height: 74,
    );
    canvas.drawOval(rect, gold);
    canvas.drawOval(rect.deflate(13), gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
