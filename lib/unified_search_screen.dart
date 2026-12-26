import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'mushaf_passage_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';

import 'hadith_book_screen.dart';
import 'hadith_repository.dart';
import 'safha_moshaf/safha_moshaf.dart';

// ════════════════════════════════════════════════════════════════
//  SEARCH SCOPE
// ════════════════════════════════════════════════════════════════

enum _SearchScope {
  quran('القرآن', Icons.menu_book_rounded),
  hadith('الحديث', Icons.auto_stories_rounded);

  const _SearchScope(this.label, this.icon);
  final String label;
  final IconData icon;
}

extension _SearchScopeTheme on _SearchScope {
  List<Color> get gradient {
    switch (this) {
      case _SearchScope.quran:
        return const [Color(0xFF2F7D68), Color(0xFF164C40)];
      case _SearchScope.hadith:
        return const [Color(0xFF9B7140), Color(0xFF604323)];
    }
  }

  Color get primaryColor {
    switch (this) {
      case _SearchScope.quran:
        return const Color(0xFF164C40);
      case _SearchScope.hadith:
        return const Color(0xFF604323);
    }
  }

  Color softBg(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    switch (this) {
      case _SearchScope.quran:
        return isDark
            ? const Color(0xFF2F7D68).withValues(alpha: 0.30)
            : const Color(0xFFE8F3EF);
      case _SearchScope.hadith:
        return isDark
            ? const Color(0xFF9B7140).withValues(alpha: 0.30)
            : const Color(0xFFF7F0E6);
    }
  }
}

// ════════════════════════════════════════════════════════════════
//  SCREEN
// ════════════════════════════════════════════════════════════════

class UnifiedSearchScreen extends StatefulWidget {
  static void invalidateHadithIndex() {
    _UnifiedSearchScreenState.invalidateHadithIndex();
  }

  const UnifiedSearchScreen({super.key});

  @override
  State<UnifiedSearchScreen> createState() => _UnifiedSearchScreenState();
}

class _UnifiedSearchScreenState extends State<UnifiedSearchScreen>
    with TickerProviderStateMixin {
  // ── cache ──────────────────────────────────────────────────────
  // سقف نتائج القرآن. كل نتيجة بترسم مقطع من المصحف الڤيكتور، وكل مقطع
  // بيفتح صفحة كاملة من المحرّك، فسقف عالي = ذاكرة تنفجر على كلمة شائعة.
  static const int _maxQuranResults = 200;
  static Future<List<_QuranSearchEntry>>? _quranIndexFuture;
  static List<_QuranSearchEntry>? _cachedQuranIndex;
  static Future<List<SearchableHadith>>? _hadithIndexFuture;
  static List<SearchableHadith>? _cachedHadithIndex;
  static final Map<String, _CachedSearchResults> _cachedSearchResults = {};

  static void invalidateHadithIndex() {
    _hadithIndexFuture = null;
    _cachedHadithIndex = null;
    _cachedSearchResults.clear();
    HadithRepository.instance.clearCaches();
  }

  // ── controllers ────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  // ── state ──────────────────────────────────────────────────────
  List<_QuranSearchEntry> _quranResults = [];
  List<SearchableHadith> _hadithResults = [];
  _SearchScope _scope = _SearchScope.quran;
  final Set<int> _selectedSurahs = <int>{};
  final Set<String> _selectedBookPaths = <String>{};
  String _submittedQuery = '';
  bool _isSearching = false;
  int _searchSerial = 0;

  // ── lifecycle ──────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ── index loading ──────────────────────────────────────────────

  Future<List<_QuranSearchEntry>> _ensureQuranIndex() {
    final cached = _cachedQuranIndex;
    if (cached != null) return Future.value(cached);
    return _quranIndexFuture ??= _loadQuranIndex().then((idx) {
      _cachedQuranIndex = idx;
      return idx;
    });
  }

  Future<List<SearchableHadith>> _ensureHadithIndex() {
    final cached = _cachedHadithIndex;
    if (cached != null) return Future.value(cached);
    return _hadithIndexFuture ??= HadithRepository.instance
        .loadSearchIndex(_hadithBooks)
        .then((idx) {
          _cachedHadithIndex = idx;
          return idx;
        });
  }

  Future<List<_QuranSearchEntry>> _loadQuranIndex() async {
    // الـ 114 ملف بيتقروا مع بعض بدل واحد ورا التاني؛
    // Future.wait بيحافظ على نفس الترتيب، فالفهرس الناتج هو هو.
    final files = await Future.wait<String>([
      for (var i = 0; i < 114; i++)
        rootBundle.loadString('assets/data/Quran/s${i + 1}.json'),
    ]);
    return compute(_buildQuranIndexIsolate, files);
  }

  // ── handlers ───────────────────────────────────────────────────

  void _onQueryChanged(String value) {
    ++_searchSerial;
    final query = value.trim();
    setState(() {
      if (query != _submittedQuery) {
        _quranResults = [];
        _hadithResults = [];
        _isSearching = false;
      }
      if (query.isEmpty) _submittedQuery = '';
    });
  }

  void _changeScope(_SearchScope scope) {
    if (_scope == scope) return;
    ++_searchSerial;
    setState(() {
      _scope = scope;
      _submittedQuery = '';
      _quranResults = [];
      _hadithResults = [];
      _isSearching = false;
    });
  }

  Future<void> _showFilters() async {
    if (_scope == _SearchScope.quran) {
      await _ensureQuranIndex();
      if (!mounted) return;
    }

    final selected = _scope == _SearchScope.quran
        ? Set<int>.from(_selectedSurahs)
        : Set<String>.from(_selectedBookPaths);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final isQuran = _scope == _SearchScope.quran;
          final surahs = (_cachedQuranIndex ?? const <_QuranSearchEntry>[])
              .fold<Map<int, String>>({}, (names, entry) {
                names[entry.surahNumber] = entry.surahName;
                return names;
              });
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              height: MediaQuery.sizeOf(context).height * .72,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
              decoration: BoxDecoration(
                color: _IslamicTheme.surface(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .18),
                    blurRadius: 24,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _IslamicTheme.line(context),
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _scope.softBg(context),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isQuran
                              ? Icons.menu_book_rounded
                              : Icons.auto_stories_rounded,
                          color: _scope.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isQuran ? 'تحديد السور' : 'تحديد كتب الحديث',
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontWeight: FontWeight.w600,
                                fontSize: 17,
                                color: _IslamicTheme.ink(context),
                              ),
                            ),
                            Text(
                              selected.isEmpty
                                  ? 'البحث في جميع المصادر'
                                  : '${_ArabicDigits.convert(selected.length)} مصادر محددة',
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontWeight: FontWeight.w500,
                                fontSize: 11,
                                color: _IslamicTheme.muted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => setSheetState(selected.clear),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('الكل'),
                          style: TextButton.styleFrom(
                            foregroundColor: _scope.primaryColor,
                            textStyle: const TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    isQuran
                        ? 'اترك القائمة دون اختيار للبحث في جميع السور.'
                        : 'يمكنك اختيار كتاب واحد أو عدة كتب.',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: _IslamicTheme.muted(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 10),
                      itemCount: isQuran ? surahs.length : _hadithBooks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final number = index + 1;
                        final title = isQuran
                            ? 'سورة ${surahs[number] ?? _ArabicDigits.convert(number)}'
                            : _hadithBooks[index]['title']!;
                        final key = isQuran
                            ? number
                            : _hadithBooks[index]['jsonPath']!;
                        final checked = selected.contains(key);
                        return InkWell(
                          onTap: () => setSheetState(
                            () => checked
                                ? selected.remove(key)
                                : selected.add(key),
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: checked
                                  ? _scope.softBg(context)
                                  : _IslamicTheme.bg(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: checked
                                    ? _scope.primaryColor.withValues(alpha: .55)
                                    : _IslamicTheme.line(context),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: checked
                                        ? _scope.primaryColor
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: checked
                                          ? _scope.primaryColor
                                          : _IslamicTheme.line(context),
                                    ),
                                  ),
                                  child: checked
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 17,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontFamily: 'NotoSansArabic',
                                      fontWeight: FontWeight.w600,
                                      color: _IslamicTheme.ink(context),
                                    ),
                                  ),
                                ),
                                if (isQuran)
                                  Text(
                                    _ArabicDigits.convert(number),
                                    style: TextStyle(
                                      fontFamily: 'NotoSansArabic',
                                      fontWeight: FontWeight.w500,
                                      color: _IslamicTheme.muted(context),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _scope.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          if (isQuran) {
                            _selectedSurahs
                              ..clear()
                              ..addAll(selected.cast<int>());
                          } else {
                            _selectedBookPaths
                              ..clear()
                              ..addAll(selected.cast<String>());
                          }
                        });
                        Navigator.pop(sheetContext);
                        if (_searchController.text.trim().isNotEmpty) {
                          _triggerSearch();
                        }
                      },
                      child: Text(
                        selected.isEmpty
                            ? 'البحث في جميع المصادر'
                            : 'تطبيق الفلتر (${_ArabicDigits.convert(selected.length)})',
                        style: const TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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

  Future<void> _triggerSearch() async {
    FocusScope.of(context).unfocus();

    final query = _searchController.text.trim();
    final serial = ++_searchSerial;

    if (query.isEmpty) {
      setState(() {
        _submittedQuery = '';
        _quranResults = [];
        _hadithResults = [];
        _isSearching = false;
      });
      return;
    }

    if (query.length < 2) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يرجى كتابة حرفين على الأقل للبحث',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w500,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      setState(() {
        _submittedQuery = '';
        _quranResults = [];
        _hadithResults = [];
        _isSearching = false;
      });
      return;
    }

    // ── Local search branch ────────────────────────────────────────
    final surahKey = (_selectedSurahs.toList()..sort()).join(',');
    final bookKey = (_selectedBookPaths.toList()..sort()).join(',');
    final cacheKey =
        '${_scope.name}:$surahKey:$bookKey:${_normalizeArabicForSearch(query)}';
    final cached = _cachedSearchResults[cacheKey];
    if (cached != null) {
      setState(() {
        _submittedQuery = query;
        _quranResults = cached.quranResults;
        _hadithResults = cached.hadithResults;
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _submittedQuery = query;
      _quranResults = [];
      _hadithResults = [];
      _isSearching = true;
    });

    try {
      final shouldSearchQuran = _scope == _SearchScope.quran;
      final shouldSearchHadith = _scope == _SearchScope.hadith;

      final quranIndex = shouldSearchQuran
          ? await _ensureQuranIndex()
          : <_QuranSearchEntry>[];
      final hadithIndex = shouldSearchHadith
          ? await _ensureHadithIndex()
          : <SearchableHadith>[];

      if (!mounted || serial != _searchSerial) return;

      final quranFuture = shouldSearchQuran
          ? compute(
              _searchQuranIsolate,
              _QuranSearchRequest(
                database: quranIndex,
                query: query,
                maxResults: _maxQuranResults,
              ),
            )
          : Future<List<_QuranSearchEntry>>.value(const []);

      final hadithFuture = shouldSearchHadith
          ? HadithRepository.instance.search(hadithIndex, query)
          : Future<List<SearchableHadith>>.value(const []);

      final results = await Future.wait([quranFuture, hadithFuture]);
      if (!mounted || serial != _searchSerial) return;

      final quranResults = (results[0] as List<_QuranSearchEntry>)
          .where(
            (entry) =>
                _selectedSurahs.isEmpty ||
                _selectedSurahs.contains(entry.surahNumber),
          )
          .toList(growable: false);
      final hadithResults = (results[1] as List<SearchableHadith>)
          .where(
            (entry) =>
                _selectedBookPaths.isEmpty ||
                _selectedBookPaths.contains(entry.jsonPath),
          )
          .toList(growable: false);

      _cachedSearchResults[cacheKey] = _CachedSearchResults(
        quranResults: quranResults,
        hadithResults: hadithResults,
      );
      setState(() {
        _quranResults = quranResults;
        _hadithResults = hadithResults;
        _isSearching = false;
      });
    } catch (err) {
      debugPrint('Search error: $err');
      if (!mounted || serial != _searchSerial) return;
      setState(() => _isSearching = false);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    ++_searchSerial;
    setState(() {
      _submittedQuery = '';
      _quranResults = [];
      _hadithResults = [];
      _isSearching = false;
    });
  }

  // ── build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final hasQuery = query.isNotEmpty;
    final hasSubmitted = hasQuery && query == _submittedQuery;
    final total = _quranResults.length + _hadithResults.length;
    final isDark = AppScreenColors.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              _Header(
                controller: _searchController,
                searching: _isSearching,
                onChanged: _onQueryChanged,
                onSubmitted: (_) => _triggerSearch(),
                onClear: _clearSearch,
                onSearch: _triggerSearch,
                scope: _scope,
                onScopeChanged: _changeScope,
                onOpenFilters: _showFilters,
                filterCount: _scope == _SearchScope.quran
                    ? _selectedSurahs.length
                    : _selectedBookPaths.length,
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Keep the page surface above the glass bar, but leave
                      // the navigation-bar area transparent so its backdrop
                      // can reveal the scrolling content underneath.
                      Positioned.fill(
                        bottom: 78,
                        child: ColoredBox(
                          color: isDark
                              ? _IslamicTheme.bg(context)
                              : const Color(0xFFFAF6ED),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.96,
                                end: 1.0,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_scope),
                          child: _buildBody(
                            hasQuery: hasQuery,
                            hasSubmitted: hasSubmitted,
                            total: total,
                            query: query,
                            scope: _scope,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required bool hasQuery,
    required bool hasSubmitted,
    required int total,
    required String query,
    required _SearchScope scope,
  }) {
    if (!hasQuery) return _IdleState(scope: scope);
    if (!hasSubmitted) return _ReadyState(scope: scope);
    if (_isSearching && total == 0) {
      return _LoadingState(scope: scope);
    }

    if (!_isSearching && total == 0) return const _EmptyState();

    return _ResultsList(
      quranResults: _quranResults,
      hadithResults: _hadithResults,
      total: total,
      query: query,
      maxQuranResults: _maxQuranResults,
      onQuranTap: (result) => Navigator.push(
        context,
        _fadeRoute(MushafReaderScreen(initialPage: result.page)),
      ),
      onHadithTap: (result) => Navigator.push(
        context,
        _fadeRoute(
          HadithBookScreen(
            bookName: result.bookName,
            authorName: result.authorName,
            jsonPath: result.jsonPath,
            initialHadithNumber: result.number,
            initialHadithIndex: result.index,
          ),
        ),
      ),
    );
  }

  Route<void> _fadeRoute(Widget page) => PageRouteBuilder(
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) =>
        FadeTransition(opacity: anim, child: child),
    transitionDuration: const Duration(milliseconds: 280),
  );
}

// ════════════════════════════════════════════════════════════════
//  HEADER
// ════════════════════════════════════════════════════════════════

class _Header extends StatelessWidget {
  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onSearch;
  final _SearchScope scope;
  final ValueChanged<_SearchScope> onScopeChanged;
  final VoidCallback onOpenFilters;
  final int filterCount;

  const _Header({
    required this.controller,
    required this.searching,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onSearch,
    required this.scope,
    required this.onScopeChanged,
    required this.onOpenFilters,
    required this.filterCount,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: scope.gradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A102D25),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Geometric pattern overlay
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(36),
              ),
              child: CustomPaint(painter: _GeometricPatternPainter()),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                              'البحث',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'NotoSansArabic',
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'اختر القرآن أو الحديث ثم حدّد نطاق البحث',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'NotoSansArabic',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _FilterButton(
                        scope: scope,
                        count: filterCount,
                        onTap: onOpenFilters,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ScopeTabs(scope: scope, onChanged: onScopeChanged),
                  const SizedBox(height: 12),
                  // Search field
                  _SearchField(
                    controller: controller,
                    searching: searching,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    onClear: onClear,
                    onSearch: onSearch,
                    scope: scope,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeTabs extends StatelessWidget {
  final _SearchScope scope;
  final ValueChanged<_SearchScope> onChanged;
  const _ScopeTabs({required this.scope, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: _SearchScope.values.map((item) {
          final selected = item == scope;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(item),
              borderRadius: BorderRadius.circular(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      size: 18,
                      color: selected ? item.primaryColor : Colors.white,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: selected ? item.primaryColor : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final _SearchScope scope;
  final int count;
  final VoidCallback onTap;
  const _FilterButton({
    required this.scope,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white.withValues(alpha: .48)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .08),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: TextButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.ads_click_rounded, size: 18),
      label: Text(
        count == 0
            ? (scope == _SearchScope.quran ? 'تحديد السور' : 'تحديد كتب الحديث')
            : 'تم تحديد $count',
        style: const TextStyle(
          fontFamily: 'NotoSansArabic',
          fontWeight: FontWeight.w500,
        ),
      ),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onSearch;
  final _SearchScope scope;

  const _SearchField({
    required this.controller,
    required this.searching,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onSearch,
    required this.scope,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _IslamicTheme.surface(context),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: _IslamicTheme.shadow(context),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        cursorColor: scope.primaryColor,
        style: TextStyle(
          color: _IslamicTheme.ink(context),
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          fontFamily: 'NotoSansArabic',
        ),
        decoration: InputDecoration(
          hintText: scope == _SearchScope.quran
              ? 'اكتب كلمة أو جزءًا من آية'
              : 'اكتب كلمة أو جزءًا من حديث',
          hintStyle: TextStyle(
            color: _IslamicTheme.muted(context).withValues(alpha: 0.85),
            fontSize: 13,
            fontWeight: FontWeight.w500,
            fontFamily: 'NotoSansArabic',
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          suffixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.text.isNotEmpty)
                  _IconBtn(
                    icon: Icons.close_rounded,
                    color: _IslamicTheme.muted(context),
                    size: 19,
                    tooltip: 'مسح',
                    onTap: onClear,
                  ),
                const SizedBox(width: 4),
                _SearchButton(
                  searching: searching,
                  onTap: onSearch,
                  scope: scope,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  final bool searching;
  final VoidCallback onTap;
  final _SearchScope scope;

  const _SearchButton({
    required this.searching,
    required this.onTap,
    required this.scope,
  });

  @override
  Widget build(BuildContext context) {
    final activeGradient = LinearGradient(
      colors: scope.gradient,
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );
    final shadowColor = scope.primaryColor.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: searching ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
        width: 48,
        height: 39,
        decoration: BoxDecoration(
          gradient: searching ? null : activeGradient,
          color: searching ? _IslamicTheme.line(context) : null,
          borderRadius: BorderRadius.circular(40),
          boxShadow: searching
              ? null
              : [
                  BoxShadow(
                    color: shadowColor,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        // A single loading indicator is shown in the page body. Keeping the
        // search icon here prevents the input from showing duplicate spinners.
        child: Icon(
          Icons.search_rounded,
          color: searching ? _IslamicTheme.muted(context) : Colors.white,
          size: 20,
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final String tooltip;
  final VoidCallback onTap;

  const _IconBtn({
    required this.icon,
    required this.color,
    required this.size,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: size),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  RESULTS LIST
// ════════════════════════════════════════════════════════════════

class _ResultsList extends StatelessWidget {
  final List<_QuranSearchEntry> quranResults;
  final List<SearchableHadith> hadithResults;
  final int total;
  final String query;
  final int maxQuranResults;
  final void Function(_QuranSearchEntry) onQuranTap;
  final void Function(SearchableHadith) onHadithTap;

  const _ResultsList({
    required this.quranResults,
    required this.hadithResults,
    required this.total,
    required this.query,
    required this.maxQuranResults,
    required this.onQuranTap,
    required this.onHadithTap,
  });

  @override
  Widget build(BuildContext context) {
    final quranStart = quranResults.isEmpty ? -1 : 4;
    final hadithStart = hadithResults.isEmpty
        ? -1
        : 1 + (quranResults.isEmpty ? 0 : quranResults.length + 3) + 3;
    final itemCount =
        1 +
        (quranResults.isEmpty ? 0 : quranResults.length + 3) +
        (hadithResults.isEmpty ? 0 : hadithResults.length + 3) +
        (hadithResults.length >= HadithRepository.maxSearchResults ? 1 : 0);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      physics: const BouncingScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _ResultsSummary(
            total: total,
            quranCount: quranResults.length,
            hadithCount: hadithResults.length,
          );
        }

        if (quranStart != -1) {
          if (index == 1) return const SizedBox(height: 20);
          if (index == 2) {
            return _SectionHeader(
              title: 'القرآن الكريم',
              count: quranResults.length,
              icon: Icons.menu_book_rounded,
              color: _IslamicTheme.primary,
            );
          }
          if (index == 3) return const SizedBox(height: 12);
          if (index >= quranStart && index < quranStart + quranResults.length) {
            final result = quranResults[index - quranStart];
            return _QuranCard(
              result: result,
              query: query,
              onTap: () => onQuranTap(result),
            );
          }
        }

        if (hadithStart != -1) {
          final headerStart = hadithStart - 3;
          if (index == headerStart) return const SizedBox(height: 20);
          if (index == headerStart + 1) {
            return _SectionHeader(
              title: 'كتب الحديث الشريف',
              count: hadithResults.length,
              icon: Icons.auto_stories_rounded,
              color: _IslamicTheme.gold,
            );
          }
          if (index == headerStart + 2) return const SizedBox(height: 12);
          if (index >= hadithStart &&
              index < hadithStart + hadithResults.length) {
            final result = hadithResults[index - hadithStart];
            return _HadithCard(
              result: result,
              query: query,
              onTap: () => onHadithTap(result),
            );
          }
        }

        return const _CapNote();
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  RESULTS SUMMARY
// ════════════════════════════════════════════════════════════════

class _ResultsSummary extends StatelessWidget {
  final int total;
  final int quranCount;
  final int hadithCount;

  const _ResultsSummary({
    required this.total,
    required this.quranCount,
    required this.hadithCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _IslamicTheme.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _IslamicTheme.line(context)),
        boxShadow: [
          BoxShadow(
            color: _IslamicTheme.shadow(context),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _Badge(
            icon: Icons.format_list_numbered_rounded,
            label: 'إجمالي النتائج',
            value: total,
            iconColor: _IslamicTheme.primary,
          ),
          _Divider(),
          _Badge(
            icon: Icons.menu_book_rounded,
            label: 'آية قرآنية',
            value: quranCount,
            iconColor: _IslamicTheme.primary,
          ),
          _Divider(),
          _Badge(
            icon: Icons.auto_stories_rounded,
            label: 'حديث شريف',
            value: hadithCount,
            iconColor: _IslamicTheme.gold,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.8,
      height: 28,
      color: _IslamicTheme.line(context),
      margin: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color iconColor;

  const _Badge({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(height: 3),
          Text(
            _ArabicDigits.convert(value),
            style: TextStyle(
              color: iconColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: _IslamicTheme.muted(context),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  SECTION HEADER
// ════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            color: _IslamicTheme.ink(context),
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _ArabicDigits.convert(count),
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  QURAN CARD
// ════════════════════════════════════════════════════════════════

class _QuranCard extends StatelessWidget {
  final _QuranSearchEntry result;
  final String query;
  final VoidCallback onTap;

  const _QuranCard({
    required this.result,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: onTap,
      accentColor: _IslamicTheme.primary,
      topDecor: _QuranCardDecor(result: result),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MushafPassageCard(
            page: result.page,
            surah: result.surahNumber,
            ayah: result.numberInSurah,
            ink: _IslamicTheme.ink(context),
            highlight: _IslamicTheme.highlight(context),
            query: query,
            scale: 1.0,
            lineSpacing: 1.35,
            fallback: RichText(
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              text: TextSpan(
                style: TextStyle(
                  color: _IslamicTheme.ink(context),
                  fontFamily: 'Uthmani',
                  fontSize: 21,
                  height: 2.2,
                  fontWeight: FontWeight.normal,
                ),
                children: _highlightedSpans(context, result.text, query),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Actions Row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CardActionBtn(
                icon: Icons.copy_rounded,
                label: 'نسخ الآية',
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '«${result.text}» [سورة ${result.surahName}: ${result.numberInSurah}]',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'تم نسخ الآية الكريمة إلى الحافظة.',
                        style: TextStyle(fontFamily: 'NotoSansArabic'),
                      ),
                      backgroundColor: _IslamicTheme.primary,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              _CardActionBtn(
                icon: Icons.chrome_reader_mode_outlined,
                label: 'ذهاب للمصحف',
                color: _IslamicTheme.primary,
                onPressed: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuranCardDecor extends StatelessWidget {
  final _QuranSearchEntry result;

  const _QuranCardDecor({required this.result});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Ayah seal
        _AyahSeal(number: result.numberInSurah),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'سورة ${result.surahName}',
                style: TextStyle(
                  color: _IslamicTheme.ink(context),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _MetaChip(
                    icon: Icons.menu_book_outlined,
                    label: 'صفحة ${_ArabicDigits.convert(result.page)}',
                  ),
                  const SizedBox(width: 8),
                  _MetaChip(
                    icon: Icons.layers_outlined,
                    label: 'الجزء ${_ArabicDigits.convert(result.juz)}',
                  ),
                ],
              ),
            ],
          ),
        ),
        Icon(
          Icons.arrow_forward_ios_rounded,
          color: _IslamicTheme.primary.withValues(alpha: 0.6),
          size: 16,
        ),
      ],
    );
  }
}

class _AyahSeal extends StatelessWidget {
  final int number;

  const _AyahSeal({required this.number});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: const Size(42, 42), painter: _SealPainter()),
          Text(
            _ArabicDigits.convert(number),
            style: TextStyle(
              color: _IslamicTheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _IslamicTheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _IslamicTheme.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: _IslamicTheme.primary.withValues(alpha: 0.7),
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: _IslamicTheme.ink(context),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  HADITH CARD
// ════════════════════════════════════════════════════════════════

class _HadithCard extends StatelessWidget {
  final SearchableHadith result;
  final String query;
  final VoidCallback onTap;

  const _HadithCard({
    required this.result,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: onTap,
      accentColor: _IslamicTheme.gold,
      topDecor: _HadithCardDecor(result: result),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            text: TextSpan(
              style: TextStyle(
                color: _IslamicTheme.ink(context),
                fontFamily: 'normal',
                fontSize: 17.5,
                height: 1.85,
                fontWeight: FontWeight.w500,
              ),
              children: _highlightedSpans(context, result.arab, query),
            ),
          ),
          const SizedBox(height: 16),
          // Actions Row
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CardActionBtn(
                icon: Icons.copy_rounded,
                label: 'نسخ الحديث',
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '«${result.arab}» [رواه ${result.authorName} - ${result.bookName}: ح ${result.number}]',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'تم نسخ الحديث الشريف إلى الحافظة.',
                        style: TextStyle(fontFamily: 'NotoSansArabic'),
                      ),
                      backgroundColor: _IslamicTheme.gold,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              _CardActionBtn(
                icon: Icons.chrome_reader_mode_outlined,
                label: 'عرض التفاصيل',
                color: _IslamicTheme.gold,
                onPressed: onTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HadithCardDecor extends StatelessWidget {
  final SearchableHadith result;

  const _HadithCardDecor({required this.result});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _IslamicTheme.gold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _IslamicTheme.gold.withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.menu_book_rounded,
            color: _IslamicTheme.goldDark,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.bookName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _IslamicTheme.ink(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 3),
              Text(
                result.authorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _IslamicTheme.muted(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _IslamicTheme.gold.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _IslamicTheme.gold.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            'ح ${_ArabicDigits.convert(result.number)}',
            style: TextStyle(
              color: _IslamicTheme.goldDark,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  CARD SHELL & ACTION BUTTON
// ════════════════════════════════════════════════════════════════

class _CardShell extends StatelessWidget {
  final Widget topDecor;
  final Widget child;
  final VoidCallback onTap;
  final Color accentColor;

  const _CardShell({
    required this.topDecor,
    required this.child,
    required this.onTap,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: _IslamicTheme.surface(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _IslamicTheme.line(context)),
            boxShadow: [
              BoxShadow(
                color: _IslamicTheme.shadow(context),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            splashColor: accentColor.withValues(alpha: 0.06),
            highlightColor: accentColor.withValues(alpha: 0.03),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  topDecor,
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    thickness: 0.6,
                    color: _IslamicTheme.line(context),
                  ),
                  const SizedBox(height: 14),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onPressed;

  const _CardActionBtn({
    required this.icon,
    required this.label,
    this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? _IslamicTheme.muted(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: activeColor.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: activeColor.withValues(alpha: 0.15)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: activeColor, size: 14),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: activeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  EMPTY STATES
// ════════════════════════════════════════════════════════════════

class _IdleState extends StatelessWidget {
  final _SearchScope scope;
  const _IdleState({required this.scope});

  @override
  Widget build(BuildContext context) => _StateView(
    icon: Icons.search_rounded,
    title: 'ابدأ البحث الموحَّد',
    subtitle:
        'اكتب كلمة أو جزءاً من آية أو عبارة من حديث شريف للبحث في المصادر',
    iconBgColor: scope.softBg(context),
    iconColor: scope.primaryColor,
    scope: scope,
  );
}

class _ReadyState extends StatelessWidget {
  final _SearchScope scope;
  const _ReadyState({required this.scope});

  @override
  Widget build(BuildContext context) => _StateView(
    icon: Icons.keyboard_return_rounded,
    title: 'جاهز لبدء البحث',
    subtitle: 'اضغط على زر البحث أو مفتاح الإدخال لعرض النتائج مباشرة',
    iconBgColor: scope.softBg(context),
    iconColor: scope.primaryColor,
    scope: scope,
  );
}

class _LoadingState extends StatelessWidget {
  final _SearchScope scope;
  const _LoadingState({required this.scope});

  @override
  Widget build(BuildContext context) => _StateView(
    icon: null,
    title: 'جارٍ البحث والتحليل…',
    subtitle: 'نقوم الآن بالبحث في فهارس الآيات والأحاديث النبوية الشريفة',
    iconBgColor: scope.softBg(context),
    iconColor: scope.primaryColor,
    loading: true,
    scope: scope,
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => const _StateView(
    icon: Icons.search_off_rounded,
    title: 'عذراً، لم نجد أي نتائج',
    subtitle: 'جرّب كتابة كلمات أخرى أو تأكد من خيارات نطاق البحث المحددة',
    iconBgColor: Color(0xFFFBEFD3),
    iconColor: _IslamicTheme.gold,
  );
}

class _StateView extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String subtitle;
  final Color iconBgColor;
  final Color iconColor;
  final bool loading;
  final _SearchScope? scope;

  const _StateView({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconBgColor,
    required this.iconColor,
    this.loading = false,
    this.scope,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child:
            Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 30,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 90,
                        height: 60,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: iconColor.withValues(alpha: 0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: loading
                            ? Padding(
                                padding: const EdgeInsets.all(24),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: iconColor,
                                ),
                              )
                            : Icon(icon, color: iconColor, size: 36),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _IslamicTheme.ink(context),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _IslamicTheme.muted(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'NotoSansArabic',
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 32),
                      _OrnamentsRow(color: scope?.primaryColor),
                    ],
                  ),
                )
                .animate()
                .fade(duration: 400.ms, curve: Curves.easeOutCubic)
                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class _OrnamentsRow extends StatelessWidget {
  final Color? color;
  const _OrnamentsRow({this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _diamond(context),
        const SizedBox(width: 8),
        _diamond(context, large: true),
        const SizedBox(width: 8),
        _diamond(context),
      ],
    );
  }

  Widget _diamond(BuildContext context, {bool large = false}) {
    final size = large ? 10.0 : 6.0;
    final activeColor = color ?? _IslamicTheme.primary;
    return Transform.rotate(
      angle: 0.785,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: activeColor.withValues(alpha: large ? 0.35 : 0.18),
          borderRadius: BorderRadius.circular(1.5),
        ),
      ),
    );
  }
}

class _CapNote extends StatelessWidget {
  const _CapNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: _IslamicTheme.muted(context).withValues(alpha: 0.7),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'تُعرض أولى النتائج فقط — حدّد بحثك للوصول لنتيجة أدق',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _IslamicTheme.muted(context),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansArabic',
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
//  CUSTOM PAINTERS
// ════════════════════════════════════════════════════════════════

class _GeometricPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const step = 32.0;
    final cols = (size.width / step).ceil() + 1;
    final rows = (size.height / step).ceil() + 1;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final cx = col * step + (row.isOdd ? step / 2 : 0);
        final cy = row * step;
        _drawIslamicStar(canvas, paint, Offset(cx, cy), 10.0);
      }
    }
  }

  void _drawIslamicStar(Canvas canvas, Paint paint, Offset center, double r) {
    final path1 = Path();
    final path2 = Path();

    for (var i = 0; i < 4; i++) {
      final angle1 = (i * 90 - 45) * math.pi / 180;
      final x1 = center.dx + r * math.cos(angle1);
      final y1 = center.dy + r * math.sin(angle1);

      final angle2 = (i * 90) * math.pi / 180;
      final x2 = center.dx + r * math.cos(angle2);
      final y2 = center.dy + r * math.sin(angle2);

      if (i == 0) {
        path1.moveTo(x1, y1);
        path2.moveTo(x2, y2);
      } else {
        path1.lineTo(x1, y1);
        path2.lineTo(x2, y2);
      }
    }
    path1.close();
    path2.close();

    canvas.drawPath(path1, paint);
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 - 1;

    final paint = Paint()
      ..color = _IslamicTheme.primary.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = _IslamicTheme.primary.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Outer circle
    canvas.drawCircle(Offset(cx, cy), r, paint);
    canvas.drawCircle(Offset(cx, cy), r - 2, borderPaint);

    // Inner decorative 8-pointed star
    final starPaint = Paint()
      ..color = _IslamicTheme.primary.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final starPath = Path();
    const points = 8;
    final outerR = r - 4;
    final innerR = outerR * 0.75;

    for (var i = 0; i < points * 2; i++) {
      final angle = (i * 180 / points - 90) * math.pi / 180;
      final radius = i.isEven ? outerR : innerR;
      final x = cx + radius * math.cos(angle);
      final y = cy + radius * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();
    canvas.drawPath(starPath, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ════════════════════════════════════════════════════════════════
//  DATA MODELS
// ════════════════════════════════════════════════════════════════

class _QuranSearchEntry {
  final int surahNumber;
  final String surahName;
  final int numberInSurah;
  final int page;
  final int juz;
  final String text;
  final String cleanText;

  const _QuranSearchEntry({
    required this.surahNumber,
    required this.surahName,
    required this.numberInSurah,
    required this.page,
    required this.juz,
    required this.text,
    required this.cleanText,
  });
}

class _QuranSearchRequest {
  final List<_QuranSearchEntry> database;
  final String query;
  final int maxResults;

  const _QuranSearchRequest({
    required this.database,
    required this.query,
    required this.maxResults,
  });
}

class _CachedSearchResults {
  final List<_QuranSearchEntry> quranResults;
  final List<SearchableHadith> hadithResults;

  const _CachedSearchResults({
    required this.quranResults,
    required this.hadithResults,
  });
}

// ════════════════════════════════════════════════════════════════
//  ISOLATE FUNCTIONS
// ════════════════════════════════════════════════════════════════

List<_QuranSearchEntry> _buildQuranIndexIsolate(List<String> files) {
  final entries = <_QuranSearchEntry>[];

  for (var idx = 0; idx < files.length; idx++) {
    final jsonData = json.decode(files[idx]) as Map<String, dynamic>;
    final surahData =
        (jsonData['data'] as List<dynamic>).first as Map<String, dynamic>;
    final surahNumber = _readInt(surahData['number'], fallback: idx + 1);
    final surahName = _cleanSurahName(_asCleanString(surahData['name']));
    final ayahs = surahData['ayahs'] as List<dynamic>? ?? const [];

    for (final item in ayahs) {
      final ayah = item as Map<String, dynamic>;
      final text = _cleanQuranText(_asCleanString(ayah['text']));
      entries.add(
        _QuranSearchEntry(
          surahNumber: surahNumber,
          surahName: surahName,
          numberInSurah: _readInt(ayah['numberInSurah']),
          page: _readInt(ayah['page']),
          juz: _readInt(ayah['juz']),
          text: text,
          cleanText: _normalizeArabicForSearch(text),
        ),
      );
    }
  }

  return entries;
}

List<_QuranSearchEntry> _searchQuranIsolate(_QuranSearchRequest req) {
  final cleanQuery = _normalizeArabicForSearch(req.query);
  if (cleanQuery.isEmpty) return const [];

  final results = <_QuranSearchEntry>[];
  for (final ayah in req.database) {
    if (ayah.cleanText.contains(cleanQuery)) {
      results.add(ayah);
      if (results.length >= req.maxResults) break;
    }
  }
  return results;
}

// ════════════════════════════════════════════════════════════════
//  TEXT HIGHLIGHTING
// ════════════════════════════════════════════════════════════════

List<TextSpan> _highlightedSpans(
  BuildContext context,
  String text,
  String query,
) {
  final cleanQuery = _normalizeArabicForSearch(query);
  if (cleanQuery.isEmpty) return [TextSpan(text: text)];

  // Build a normalized version of the text alongside a source-index mapping
  final normalized = StringBuffer();
  final mapping = <_SourceRange>[];
  var codeUnitIdx = 0;

  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final start = codeUnitIdx;
    codeUnitIdx += char.length;
    final clean = _normalizeArabicForSearch(char);
    for (var i = 0; i < clean.length; i++) {
      normalized.write(clean[i]);
      mapping.add(_SourceRange(start, codeUnitIdx));
    }
  }

  final normText = normalized.toString();
  final ranges = <_SourceRange>[];
  var from = 0;

  while (from < normText.length) {
    final matchIdx = normText.indexOf(cleanQuery, from);
    if (matchIdx == -1) break;
    final end = matchIdx + cleanQuery.length - 1;
    if (end >= mapping.length) break;
    ranges.add(_SourceRange(mapping[matchIdx].start, mapping[end].end));
    from = matchIdx + cleanQuery.length;
  }

  if (ranges.isEmpty) return [TextSpan(text: text)];

  final spans = <TextSpan>[];
  var cur = 0;
  for (final r in ranges) {
    if (r.start > cur) spans.add(TextSpan(text: text.substring(cur, r.start)));
    spans.add(
      TextSpan(
        text: text.substring(r.start, r.end),
        style: TextStyle(
          color: _IslamicTheme.ink(context),
          fontWeight: FontWeight.w600,
          backgroundColor: _IslamicTheme.highlight(context),
        ),
      ),
    );
    cur = r.end;
  }
  if (cur < text.length) spans.add(TextSpan(text: text.substring(cur)));
  return spans;
}

class _SourceRange {
  final int start;
  final int end;
  const _SourceRange(this.start, this.end);
}

// ════════════════════════════════════════════════════════════════
//  ARABIC TEXT UTILITIES
// ════════════════════════════════════════════════════════════════

String _asCleanString(Object? v) =>
    (v?.toString() ?? '').replaceAll('\ufeff', '').trim();

String _cleanQuranText(String t) =>
    t.replaceAll(_reUnsupported, '').replaceAll(RegExp(r'\s+'), ' ').trim();

String _cleanSurahName(String v) {
  final n = v
      .replaceAll(_reMarks, '')
      .replaceAll('ٱ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('آ', 'ا')
      .trim();
  return n.replaceFirst(RegExp(r'^سور[ةه]\s*'), '').trim();
}

String _normalizeArabicForSearch(String t) => t
    .replaceAll('\ufeff', '')
    .replaceAll(_reMarks, '')
    .replaceAll(_reUnsupported, '')
    .replaceAll('ـ', '')
    .replaceAll('ٱ', 'ا')
    .replaceAll('إ', 'ا')
    .replaceAll('أ', 'ا')
    .replaceAll('آ', 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ئ', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

int _readInt(Object? v, {int fallback = 0}) {
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

final _reMarks = RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]');
final _reUnsupported = RegExp(r'[\u06DD-\u06ED]');

// ════════════════════════════════════════════════════════════════
//  THEME
// ════════════════════════════════════════════════════════════════

class _IslamicTheme {
  // Greens
  static const Color primary = Color(0xFF0E4A35);

  // Golds
  static const Color gold = Color(0xFFC49A2A);
  static const Color goldDark = Color(0xFF8A6A14);

  static Color highlight(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return isDark
        ? AppThemeColors.gold.withValues(alpha: 0.22)
        : const Color(0xFFFFF0B3);
  }

  static Color surface(BuildContext context) =>
      AppScreenColors.surface(context);

  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);

  static Color bg(BuildContext context) => AppScreenColors.background(context);

  static Color ink(BuildContext context) => AppScreenColors.text(context);

  static Color muted(BuildContext context) => AppScreenColors.muted(context);

  static Color line(BuildContext context) => AppScreenColors.border(context);
}

// ════════════════════════════════════════════════════════════════
//  ARABIC DIGIT CONVERTER
// ════════════════════════════════════════════════════════════════

class _ArabicDigits {
  static const _d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  static String convert(Object v) => v.toString().replaceAllMapped(
    RegExp(r'\d'),
    (m) => _d[int.parse(m.group(0)!)],
  );
}

// ════════════════════════════════════════════════════════════════
//  HADITH BOOKS CATALOG
// ════════════════════════════════════════════════════════════════

const List<Map<String, String>> _hadithBooks = [
  {
    'title': 'صحيح البخاري',
    'author': 'الإمام محمد بن إسماعيل البخاري',
    'jsonPath': 'assets/data/by_book/the_9_books/bukhari.json',
  },
  {
    'title': 'صحيح مسلم',
    'author': 'الإمام مسلم بن الحجاج',
    'jsonPath': 'assets/data/by_book/the_9_books/muslim.json',
  },
  {
    'title': 'سنن أبي داود',
    'author': 'الإمام أبو داود السجستاني',
    'jsonPath': 'assets/data/by_book/the_9_books/abudawud.json',
  },
  {
    'title': 'سنن الترمذي',
    'author': 'الإمام أبو عيسى الترمذي',
    'jsonPath': 'assets/data/by_book/the_9_books/tirmidhi.json',
  },
  {
    'title': 'سنن النسائي',
    'author': 'الإمام أحمد بن شعيب النسائي',
    'jsonPath': 'assets/data/by_book/the_9_books/nasai.json',
  },
  {
    'title': 'سنن ابن ماجه',
    'author': 'الإمام محمد بن يزيد بن ماجه',
    'jsonPath': 'assets/data/by_book/the_9_books/ibnmajah.json',
  },
  {
    'title': 'مسند أحمد',
    'author': 'الإمام أحمد بن حنبل',
    'jsonPath': 'assets/data/by_book/the_9_books/ahmed.json',
  },
  {
    'title': 'موطأ مالك',
    'author': 'الإمام مالك بن أنس',
    'jsonPath': 'assets/data/by_book/the_9_books/malik.json',
  },
  {
    'title': 'سنن الدارمي',
    'author': 'الإمام عبد الله بن عبد الرحمن الدارمي',
    'jsonPath': 'assets/data/by_book/the_9_books/darimi.json',
  },
];
