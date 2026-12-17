import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/azkar_data.dart';
import 'package:moamen_app/azkar_audio_service.dart';

class AthkarApp extends StatelessWidget {
  const AthkarApp({super.key});

  @override
  Widget build(BuildContext context) => const AthkarScreen();
}

// ─── Theme (متناسق مع QiblaScreen / HomeScreen) ─────────────────────────────

abstract final class _C {
  static Color bg(BuildContext context) => AppScreenColors.background(context);
  static Color card(BuildContext context) => AppScreenColors.surface(context);
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color muted(BuildContext context) => AppScreenColors.muted(context);
  static Color line(BuildContext context) => AppScreenColors.border(context);
  static const green = Color(0xFF1E8B6F);
  static const gold = Color(0xFFCDA036);

  static IconData iconFor(String id) => switch (id) {
    'morning' => Icons.wb_sunny_rounded,
    'evening' => Icons.dark_mode_rounded,
    'daily' => Icons.auto_awesome_rounded,
    'sleep' => Icons.bedtime_rounded,
    'wake' => Icons.wb_twilight_rounded,
    'after_prayer' => Icons.mosque_rounded,
    'wudu' => Icons.water_drop_rounded,
    'home' => Icons.home_rounded,
    'mosque' => Icons.account_balance_rounded,
    'food' => Icons.restaurant_rounded,
    'travel' => Icons.explore_rounded,
    'distress' => Icons.volunteer_activism_rounded,
    'illness' => Icons.healing_rounded,
    'weather' => Icons.thunderstorm_rounded,
    'social' => Icons.handshake_rounded,
    'general' => Icons.favorite_rounded,
    _ => Icons.spa_rounded,
  };
}


class _SoftIcon extends StatelessWidget {
  const _SoftIcon({required this.icon, required this.color, this.size = 48});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

// ─── الشاشة الرئيسية ─────────────────────────────────────────────────────────

class AthkarScreen extends StatelessWidget {
  const AthkarScreen({super.key});

  static const _primaryIds = ['morning', 'evening', 'daily'];

  @override
  Widget build(BuildContext context) {
    final primary = allAzkarCategories
        .where((c) => _primaryIds.contains(c.id))
        .toList();
    final others = allAzkarCategories
        .where((c) => !_primaryIds.contains(c.id))
        .toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _C.bg(context),
        body: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _TopBar(onBack: () => Navigator.maybePop(context)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    
                    const SizedBox(height: 22),
                    const _Label('الأوراد الأساسية'),
                    const SizedBox(height: 10),
                    ...primary.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PrimaryCategoryTile(
                          category: c,
                          onTap: () => _open(context, c),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _Label('أقسام أخرى'),
                    const SizedBox(height: 10),
                    _OtherCategoriesCard(
                      categories: others,
                      onTap: (c) => _open(context, c),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, AzkarCategoryData cat) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AzkarCategoryScreen(category: cat)),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 18, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _C.ink(context),
              size: 20,
            ),
            tooltip: 'رجوع',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 2),
                Text(
                  'الأذكار والأدعية',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    color: _C.ink(context),
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 7),
                
                SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'NotoSansArabic',
        fontSize: 16,
        fontWeight: FontWeight.w100,
        color: _C.ink(context),
      ),
    );
  }
}


class _PrimaryCategoryTile extends StatelessWidget {
  final AzkarCategoryData category;
  final VoidCallback onTap;
  const _PrimaryCategoryTile({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final icon = _C.iconFor(category.id);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _C.card(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _C.line(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.029),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              _SoftIcon(icon: icon, color: category.color, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w200,
                        color: _C.ink(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${category.count} ذكر',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w200,
                        color: _C.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: category.color, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtherCategoriesCard extends StatelessWidget {
  final List<AzkarCategoryData> categories;
  final ValueChanged<AzkarCategoryData> onTap;
  const _OtherCategoriesCard({required this.categories, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: categories.map((cat) {
        return SizedBox(
          width: (MediaQuery.sizeOf(context).width - 46) / 2,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => onTap(cat),
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _C.card(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _C.line(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _SoftIcon(
                          icon: _C.iconFor(cat.id),
                          color: cat.color,
                          size: 40,
                        ),
                        const Spacer(),
                        Text(
                          '${cat.count}',
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontWeight: FontWeight.w100,
                            fontSize: 12,
                            color: cat.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cat.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w200,
                        color: _C.ink(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─── شاشة القسم ──────────────────────────────────────────────────────────────

class AzkarCategoryScreen extends StatefulWidget {
  final AzkarCategoryData category;

  const AzkarCategoryScreen({super.key, required this.category});

  @override
  State<AzkarCategoryScreen> createState() => _AzkarCategoryScreenState();
}

class _AzkarCategoryScreenState extends State<AzkarCategoryScreen> {
  late final List<int> _progress;

  @override
  void initState() {
    super.initState();
    _progress = List.filled(widget.category.items.length, 0);
    _loadProgressForToday();
  }

  String get _todayKey {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  String get _storageKey => 'azkar_progress_${widget.category.id}_$_todayKey';

  Future<void> _loadProgressForToday() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_storageKey);
    if (!mounted || saved == null) return;

    final loaded = List<int>.generate(widget.category.items.length, (index) {
      if (index >= saved.length) return 0;
      final parsed = int.tryParse(saved[index]) ?? 0;
      final maxRepeat = widget.category.items[index].repeat;
      return parsed.clamp(0, maxRepeat).toInt();
    });

    setState(() => _progress.setAll(0, loaded));
  }

  Future<void> _saveProgressForToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      _progress.map((value) => value.toString()).toList(growable: false),
    );
  }

  double get _overall {
    if (widget.category.items.isEmpty) return 0;
    var sum = 0.0;
    for (var i = 0; i < widget.category.items.length; i++) {
      final t = widget.category.items[i].repeat;
      sum += (_progress[i] / t).clamp(0.0, 1.0);
    }
    return sum / widget.category.items.length;
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _C.bg(context),
        body: SafeArea(
          child: Column(
            children: [
              _CategoryTopBar(
                title: cat.title,
                icon: _C.iconFor(cat.id),
                color: cat.color,
                progress: _overall,
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  itemCount: cat.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = cat.items[index];
                    final current = _progress[index];
                    final done = current >= item.repeat;
                    return _DhikrRow(
                      number: index + 1,
                      item: item,
                      current: current,
                      done: done,
                      accent: cat.color,
                      onOpen: () => _openReader(index),
                      onCount: () => _bump(index, item.repeat),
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

  void _bump(int index, int target) {
    if (_progress[index] >= target) return;
    HapticFeedback.selectionClick();
    setState(() => _progress[index]++);
    _saveProgressForToday();
    if (_progress[index] >= target) HapticFeedback.mediumImpact();
  }

  void _openReader(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DhikrReaderScreen(
          category: widget.category,
          initialIndex: index,
          progress: List<int>.from(_progress),
          onProgressChanged: (v) {
            setState(() => _progress.setAll(0, v));
            _saveProgressForToday();
          },
        ),
      ),
    ).then((result) {
      if (result is List<int> && result.length == _progress.length) {
        setState(() => _progress.setAll(0, result));
        _saveProgressForToday();
      }
    });
  }
}

class _CategoryTopBar extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final double progress;
  final VoidCallback onBack;

  const _CategoryTopBar({
    required this.title,
    required this.icon,
    required this.color,
    required this.progress,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      padding: const EdgeInsets.fromLTRB(10, 12, 14, 14),
      decoration: BoxDecoration(
        color: _C.card(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _C.line(context)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: _C.ink(context),
                  size: 20,
                ),
              ),
              _SoftIcon(icon: icon, color: color, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                        color: _C.ink(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'محفوظ حتى نهاية اليوم',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w200,
                        color: _C.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: color.withValues(alpha: 0.09),
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DhikrRow extends StatelessWidget {
  final int number;
  final DhikrItem item;
  final int current;
  final bool done;
  final Color accent;
  final VoidCallback onOpen;
  final VoidCallback onCount;

  const _DhikrRow({
    required this.number,
    required this.item,
    required this.current,
    required this.done,
    required this.accent,
    required this.onOpen,
    required this.onCount,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (current / item.repeat).clamp(0.0, 1.0);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            color: done ? accent.withValues(alpha: 0.055) : _C.card(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: done ? accent.withValues(alpha: 0.35) : _C.line(context),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _NumberChip(number: number, done: done, accent: accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.text,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 19,
                          height: 1.75,
                          color: done ? _C.muted(context) : _C.ink(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _DhikrAudioActionButtons(
                  text: item.text,
                  accent: accent,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (item.repeat > 1)
                      _Chip(text: '×${item.repeat}', color: accent),
                    if (item.source != null) ...[
                      const SizedBox(width: 6),
                      Flexible(child: _Chip(text: item.source!, muted: true)),
                    ],
                    const Spacer(),
                    Text(
                      '$current / ${item.repeat}',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: done ? accent : _C.muted(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CountFab(done: done, accent: accent, onTap: onCount),
                  ],
                ),
                if (item.repeat > 1) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 4,
                      backgroundColor: accent.withValues(alpha: 0.10),
                      color: accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DhikrAudioActionButtons extends StatefulWidget {
  final String text;
  final Color accent;
  final String? categoryTitle;

  const _DhikrAudioActionButtons({
    required this.text,
    required this.accent,
    this.categoryTitle,
  });

  @override
  State<_DhikrAudioActionButtons> createState() =>
      _DhikrAudioActionButtonsState();
}

class _DhikrAudioActionButtonsState extends State<_DhikrAudioActionButtons> {
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AzkarAudioService.instance,
      builder: (context, _) {
        final isPlaying =
            AzkarAudioService.instance.isDhikrPlaying(widget.text);
        final isLoading =
            AzkarAudioService.instance.isDhikrLoading(widget.text);

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Material(
              color: isPlaying
                  ? widget.accent.withValues(alpha: 0.4)
                  : widget.accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(40),
              child: InkWell(
                onTap: () => AzkarAudioService.instance.togglePlay(widget.text),
                borderRadius: BorderRadius.circular(40),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: widget.accent,
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.volume_up_rounded,
                          color: widget.accent,
                          size: 20,
                        ),
                ),
              ),
            ),
            Material(
              color: widget.accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(40),
              child: InkWell(
                onTap: _isDownloading
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _isDownloading = true);
                        final path = await AzkarAudioService.instance.downloadAudio(
                          widget.text,
                          widget.categoryTitle,
                        );
                        if (mounted) {
                          setState(() => _isDownloading = false);
                          messenger.showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(60),
                              ),
                              content: Row(
                                children: [
                                  Icon(
                                    path != null
                                        ? Icons.check_circle_rounded
                                        : Icons.error_outline_rounded,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      path != null
                                          ? 'تم حفظ الملف الصوتي للذكر بنجاح 🎧'
                                          : 'فشل تحميل الملف الصوتي. يرجى التثبت من الاتصال بالإنترنت',
                                      style: const TextStyle(
                                        fontFamily: 'NotoSansArabic',
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                      },
                borderRadius: BorderRadius.circular(40),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _isDownloading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: widget.accent,
                          ),
                        )
                      : Icon(
                          Icons.download_rounded,
                          color: widget.accent,
                          size: 20,
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NumberChip extends StatelessWidget {
  final int number;
  final bool done;
  final Color accent;

  const _NumberChip({
    required this.number,
    required this.done,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? accent : accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
          : Text(
              '$number',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: accent,
              ),
            ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color? color;
  final bool muted;

  const _Chip({required this.text, this.color, this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: muted ? _C.bg(context) : color!.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: muted ? _C.muted(context) : color,
        ),
      ),
    );
  }
}

class _CountFab extends StatelessWidget {
  final bool done;
  final Color accent;
  final VoidCallback onTap;
  const _CountFab({
    required this.done,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: done ? accent.withValues(alpha: 0.12) : accent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: done ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            done ? Icons.check_rounded : Icons.add_rounded,
            color: done ? accent : Colors.white,
            size: 23,
          ),
        ),
      ),
    );
  }
}

// ─── شاشة القراءة ────────────────────────────────────────────────────────────

class DhikrReaderScreen extends StatefulWidget {
  final AzkarCategoryData category;
  final int initialIndex;
  final List<int> progress;
  final ValueChanged<List<int>>? onProgressChanged;

  const DhikrReaderScreen({
    super.key,
    required this.category,
    required this.initialIndex,
    required this.progress,
    this.onProgressChanged,
  });

  @override
  State<DhikrReaderScreen> createState() => _DhikrReaderScreenState();
}

class _DhikrReaderScreenState extends State<DhikrReaderScreen> {
  late final PageController _controller;
  late List<int> _progress;
  late int _page;

  @override
  void initState() {
    super.initState();
    _progress = List<int>.from(widget.progress);
    _page = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    AzkarAudioService.instance.stop();
    _controller.dispose();
    super.dispose();
  }

  void _count(int i) {
    final item = widget.category.items[i];
    if (_progress[i] >= item.repeat) return;
    HapticFeedback.selectionClick();
    setState(() => _progress[i]++);
    widget.onProgressChanged?.call(_progress);
    if (_progress[i] >= item.repeat) HapticFeedback.mediumImpact();
  }

  void _reset(int i) {
    setState(() => _progress[i] = 0);
    widget.onProgressChanged?.call(_progress);
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final item = cat.items[_page];
    final current = _progress[_page];
    final done = current >= item.repeat;
    final frac = item.repeat > 0
        ? (current / item.repeat).clamp(0.0, 1.0)
        : 0.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            AzkarAudioService.instance.stop();
            Navigator.pop(context, _progress);
          }
        },
        child: Scaffold(
          backgroundColor: _C.bg(context),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 18, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          AzkarAudioService.instance.stop();
                          Navigator.pop(context, _progress);
                        },
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _C.ink(context),
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          cat.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: _C.ink(context),
                          ),
                        ),
                      ),
                      Text(
                        '${_page + 1}/${cat.items.length}',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: cat.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: cat.items.length,
                    onPageChanged: (i) {
                      AzkarAudioService.instance.stop();
                      setState(() => _page = i);
                    },
                    itemBuilder: (context, index) {
                      final d = cat.items[index];
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                24,
                                20,
                                24,
                              ),
                              decoration: BoxDecoration(
                                color: _C.card(context),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: _C.line(context)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    d.text,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 26,
                                      height: 2,
                                      color: _C.ink(context),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  _DhikrAudioActionButtons(
                                    text: d.text,
                                    accent: cat.color,
                                    categoryTitle: cat.title,
                                  ),
                                ],
                              ),
                            ),
                            if (d.virtue != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: _C.gold.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _C.gold.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.auto_awesome,
                                          size: 16,
                                          color: _C.gold,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'الفضل',
                                          style: TextStyle(
                                            fontFamily: 'NotoSansArabic',
                                            fontWeight: FontWeight.w800,
                                            color: _C.gold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      d.virtue!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'NotoSansArabic',
                                        fontSize: 14,
                                        height: 1.6,
                                        color: _C.ink(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (d.source != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                d.source!,
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontSize: 12,
                                  color: _C.muted(context),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  decoration: BoxDecoration(
                    color: _C.card(context),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _C.line(context)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 6,
                          backgroundColor: _C.line(context),
                          color: cat.color,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_page > 0)
                            IconButton.outlined(
                              onPressed: () => _controller.previousPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOut,
                              ),
                              icon: const Icon(Icons.chevron_left_rounded),
                              color: _C.ink(context),
                            ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: done ? null : () => _count(_page),
                            child: Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done ? _C.green : cat.color,
                                boxShadow: [
                                  BoxShadow(
                                    color: (done ? _C.green : cat.color)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: done
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 40,
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '$current',
                                            style: const TextStyle(
                                              fontFamily: 'NotoSansArabic',
                                              fontSize: 32,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              height: 1,
                                            ),
                                          ),
                                          Text(
                                            '/ ${item.repeat}',
                                            style: TextStyle(
                                              fontFamily: 'NotoSansArabic',
                                              fontSize: 13,
                                              color: Colors.white.withValues(
                                                alpha: 0.85,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (_page < cat.items.length - 1)
                            IconButton.outlined(
                              onPressed: () => _controller.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOut,
                              ),
                              icon: const Icon(Icons.chevron_right_rounded),
                              color: _C.ink(context),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        done ? 'تم — بارك الله فيك' : 'اضغط للعد',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _C.muted(context),
                        ),
                      ),
                      if (current > 0 && !done)
                        TextButton(
                          onPressed: () => _reset(_page),
                          child: Text(
                            'إعادة العد',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              color: _C.muted(context),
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
      ),
    );
  }
}
