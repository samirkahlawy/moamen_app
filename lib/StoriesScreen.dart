// =============================================================================
// StoriesScreen.dart - البداية والنهاية لابن كثير - Offline Modern Reader
// =============================================================================

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';

import 'stories_ai_chat_screen.dart';
import 'book_content_service.dart';
import 'book_downloads_screen.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  late Future<_BidayaBook> _bookFuture;
  final TextEditingController _searchController = TextEditingController();
  final String _query = '';

  @override
  void initState() {
    super.initState();
    _bookFuture = _BidayaBook.load();
  }

  Future<void> _openBookDownloads(BuildContext context) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const BookDownloadsScreen()),
    );
    if (!mounted) return;
    _BidayaBook.invalidateCache();
    setState(() => _bookFuture = _BidayaBook.load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _BidayaColors.background(context),
        body: FutureBuilder<_BidayaBook>(
          future: _bookFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const _LoadingView();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return _ErrorView(
                error: snapshot.error,
                onDownload: () => _openBookDownloads(context),
              );
            }

            final book = snapshot.data!;
            final results = _query.trim().isEmpty
                ? const <_BidayaPage>[]
                : book.search(_query.trim());

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(context),
                SliverToBoxAdapter(child: _HeroPanel(book: book)),
                
                if (_query.trim().isEmpty) ...[
                  _buildSectionTitle('تصنيف الكتاب المختصر'),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                    sliver: SliverList.separated(
                      itemCount: book.volumes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 18),
                      itemBuilder: (context, index) {
                        final volume = book.volumes[index];
                        return _SectionCard(
                              volume: volume,
                              index: index,
                              onTap: () => _openVolume(context, book, index),
                            )
                            .animate()
                            .fade(delay: (index * 25).ms)
                            .slideY(begin: 0.08);
                      },
                    ),
                  ),
                ] else ...[
                  _buildSectionTitle(
                    'نتائج البحث (${_ArabicDigits.convert(results.length)})',
                  ),
                  if (results.isEmpty)
                    const SliverToBoxAdapter(child: _EmptySearch())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                      sliver: SliverList.separated(
                        itemCount: results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final page = results[index];
                          return _PageResultTile(
                            page: page,
                            query: _query,
                            onTap: () => _openReader(
                              context,
                              book,
                              page.volumeIndex,
                              page.indexInVolume,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 106,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: _BidayaColors.appBar(context),
      leadingWidth: 60,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: 12),
        child: IconButton(
          tooltip: 'رجوع',
          style: IconButton.styleFrom(
            //backgroundColor: Colors.white.withValues(alpha: 0.05),
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        titlePadding: const EdgeInsets.only(bottom: 16),
        background: _AppBarBackdrop(),
        title: const Text(
          'البداية والنهاية',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'NotoSansArabic',
            fontSize: 19,
            fontWeight: FontWeight.w100,
          ),
        ),
      ),
    );
  }

  SliverToBoxAdapter _buildSectionTitle(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 24,
              decoration: BoxDecoration(
                color: _BidayaColors.gold,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                color: _BidayaColors.ink(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 18,
                fontWeight: FontWeight.w100,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openVolume(BuildContext context, _BidayaBook book, int volumeIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _BidayaVolumeScreen(book: book, volumeIndex: volumeIndex),
      ),
    );
  }

  void _openReader(
    BuildContext context,
    _BidayaBook book,
    int volumeIndex,
    int pageIndex,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _BidayaReaderScreen(
          book: book,
          volumeIndex: volumeIndex,
          initialPageIndex: pageIndex,
        ),
      ),
    );
  }
}

class _BidayaVolumeScreen extends StatefulWidget {
  final _BidayaBook book;
  final int volumeIndex;

  const _BidayaVolumeScreen({required this.book, required this.volumeIndex});

  @override
  State<_BidayaVolumeScreen> createState() => _BidayaVolumeScreenState();
}

class _BidayaVolumeScreenState extends State<_BidayaVolumeScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  _BidayaVolume get volume => widget.book.volumes[widget.volumeIndex];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _query.trim().isEmpty
        ? const <_BidayaPage>[]
        : volume.pages
              .where(
                (p) => p.searchText.contains(
                  _BidayaChapter._plainArabic(_query.trim()),
                ),
              )
              .toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _BidayaColors.background(context),
        appBar: AppBar(
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          backgroundColor: _BidayaColors.appBar(context),
          foregroundColor: Colors.white,
          centerTitle: true,
          title: Text(
            volume.title,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w100,
            ),
          ),
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: _SectionHeader(
                  volume: volume,
                  index: widget.volumeIndex,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SearchBox(
                controller: _controller,
                hint: 'ابحث داخل ${volume.title}',
                onChanged: (value) => setState(() => _query = value),
                onClear: () {
                  _controller.clear();
                  setState(() => _query = '');
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              sliver: SliverList.separated(
                itemCount: _query.trim().isEmpty
                    ? volume.chapters.length
                    : pages.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (_query.trim().isEmpty) {
                    final chapter = volume.chapters[index];
                    return _ChapterTile(
                      chapter: chapter,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _BidayaReaderScreen(
                            book: widget.book,
                            volumeIndex: widget.volumeIndex,
                            initialPageIndex: chapter.pageIndex,
                            endPageIndex: chapter.endPageIndex,
                            chapterTitle: chapter.title,
                          ),
                        ),
                      ),
                    );
                  }

                  final page = pages[index];
                  return _PageResultTile(
                    page: page,
                    query: _query,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _BidayaReaderScreen(
                          book: widget.book,
                          volumeIndex: widget.volumeIndex,
                          initialPageIndex: page.indexInVolume,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BidayaReaderScreen extends StatefulWidget {
  final _BidayaBook book;
  final int volumeIndex;
  final int initialPageIndex;
  final int? endPageIndex;
  final String? chapterTitle;

  const _BidayaReaderScreen({
    required this.book,
    required this.volumeIndex,
    required this.initialPageIndex,
    this.endPageIndex,
    this.chapterTitle,
  });

  @override
  State<_BidayaReaderScreen> createState() => _BidayaReaderScreenState();
}

class _BidayaReaderScreenState extends State<_BidayaReaderScreen> {
  late final PageController _controller;
  late final int _startIndex;
  late final int _endIndex;
  late int _currentIndex;

  _BidayaVolume get volume => widget.book.volumes[widget.volumeIndex];
  int get _localIndex => _currentIndex - _startIndex;
  int get _topicPageCount => _endIndex - _startIndex + 1;

  @override
  void initState() {
    super.initState();
    final lastIndex = volume.pages.length - 1;
    _startIndex = widget.initialPageIndex.clamp(0, lastIndex).toInt();
    _endIndex = (widget.endPageIndex ?? lastIndex)
        .clamp(_startIndex, lastIndex)
        .toInt();
    _currentIndex = _startIndex;
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = volume.pages[_currentIndex];
    final title = widget.chapterTitle ?? volume.title;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _BidayaColors.paper(context),
        appBar: AppBar(
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          backgroundColor: _BidayaColors.paper(context),
          foregroundColor: _BidayaColors.ink(context),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 15,
                  fontWeight: FontWeight.w100,
                ),
              ),
              Text(
                'صفحة ${current.displayPage} • ${_ArabicDigits.convert(_topicPageCount)} صفحات',
                style: TextStyle(
                  color: _BidayaColors.muted(context),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11,
                  fontWeight: FontWeight.w100,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'اشرحلي',
              icon: const Icon(Icons.auto_awesome_rounded),
              onPressed: () {
                final current = volume.pages[_currentIndex];
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoriesAiChatScreen(
                      pageText: current.text,
                      pageNumber: current.displayPage,
                      volumeTitle: current.volumeTitle,
                      chapterTitle: widget.chapterTitle,
                      footnote: current.footnote,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: 'موضوعات القسم',
              icon: const Icon(Icons.list_alt_rounded),
              onPressed: _showPagesSheet,
            ),
          ],
        ),
        body: PageView.builder(
          controller: _controller,
          reverse: true,
          onPageChanged: (index) =>
              setState(() => _currentIndex = _startIndex + index),
          itemCount: _topicPageCount,
          itemBuilder: (context, index) {
            final page = volume.pages[_startIndex + index];
            return _ReaderPage(page: page);
          },
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            decoration: BoxDecoration(
              color: _BidayaColors.paper(context),
              border: Border(top: BorderSide(color: _BidayaColors.line(context))),
            ),
            child: Row(
              children: [
                _NavButton(
                  icon: Icons.chevron_left_rounded,
                  enabled: _localIndex < _topicPageCount - 1,
                  onTap: () => _controller.nextPage(
                    duration: 240.ms,
                    curve: Curves.easeOut,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${_ArabicDigits.convert(_localIndex + 1)} / ${_ArabicDigits.convert(_topicPageCount)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _BidayaColors.ink(context),
                      fontFamily: 'NotoSansArabic',
                      fontWeight: FontWeight.w100,
                    ),
                  ),
                ),
                _NavButton(
                  icon: Icons.chevron_right_rounded,
                  enabled: _localIndex > 0,
                  onTap: () => _controller.previousPage(
                    duration: 240.ms,
                    curve: Curves.easeOut,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPagesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _BidayaColors.background(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: FractionallySizedBox(
            heightFactor: 0.72,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _BidayaColors.line(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        color: _BidayaColors.teal,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'موضوعات ${volume.title}',
                        style: TextStyle(
                          color: _BidayaColors.ink(context),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 16,
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                    itemCount: volume.chapters.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final chapter = volume.chapters[index];
                      final selected =
                          _currentIndex >= chapter.pageIndex &&
                          _currentIndex <= chapter.endPageIndex;
                      return _TopicSheetTile(
                        chapter: chapter,
                        selected: selected,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _BidayaReaderScreen(
                                book: widget.book,
                                volumeIndex: widget.volumeIndex,
                                initialPageIndex: chapter.pageIndex,
                                endPageIndex: chapter.endPageIndex,
                                chapterTitle: chapter.title,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AppBarBackdrop extends StatelessWidget {
  const _AppBarBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: _BidayaColors.heroGradient(context),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(height: 1, color: Colors.white24),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final _BidayaBook book;

  const _HeroPanel({required this.book});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: _BidayaColors.heroGradient(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: _BidayaColors.ink(context).withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: _BidayaColors.gold,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'البداية والنهاية',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'NotoSansArabic',
                          fontSize: 23,
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'للحافظ ابن كثير الدمشقي',
                        style: TextStyle(
                          color: Color(0xFFC7D7D2),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                          fontWeight: FontWeight.w100,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _HeroBadge(icon: Icons.cloud_off_rounded, label: 'بدون إنترنت'),
                _HeroBadge(
                  icon: Icons.history_edu_rounded,
                  label: 'مختارات مرتبة',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _HeroStat(
                  label: 'الأقسام',
                  value: _ArabicDigits.convert(book.volumes.length),
                ),
                const SizedBox(width: 10),
                _HeroStat(
                  label: 'الموضوعات',
                  value: _ArabicDigits.convert(book.chapterCount),
                ),
                const SizedBox(width: 10),
                _HeroStat(
                  label: 'الصفحات',
                  value: _ArabicDigits.convert(book.pageCount),
                ),
              ],
            ),
          ],
        ),
      ).animate().fade(duration: 450.ms).slideY(begin: -0.08),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _BidayaColors.gold, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w100,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'NotoSansArabic',
                fontSize: 15,
                fontWeight: FontWeight.w100,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Color(0xFFB4C9C2),
                fontFamily: 'NotoSansArabic',
                fontSize: 11,
                fontWeight: FontWeight.w100,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String hint;

  const _SearchBox({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.hint = 'ابحث في الكتاب',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: _BidayaColors.shadow(context).withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: TextStyle(
            color: _BidayaColors.ink(context),
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w100,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: _BidayaColors.muted(context),
              fontFamily: 'NotoSansArabic',
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _BidayaColors.teal,
            ),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'مسح البحث',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: onClear,
                  ),
            filled: true,
            fillColor: _BidayaColors.surface(context),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _BidayaColors.line(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _BidayaColors.line(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: _BidayaColors.teal,
                width: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final _BidayaVolume volume;
  final int index;
  final VoidCallback onTap;

  const _SectionCard({
    required this.volume,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = index.isEven ? _BidayaColors.teal : _BidayaColors.gold;
    final accentDark = index.isEven
        ? const Color(0xFF0D5E54)
        : const Color(0xFF9A6E1D);

    return Material(
      color: _BidayaColors.surface(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _BidayaColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.07),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, accentDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _ArabicDigits.convert(index + 1),
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'NotoSansArabic',
                        fontSize: 22,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'قسم',
                      style: TextStyle(
                        color: Color(0xFFE9F5F1),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _ArabicOrdinals.name(index + 1),
                      style: TextStyle(
                        color: accent,
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      volume.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _BidayaColors.ink(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 17,
                        height: 1.35,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetaChip(
                          icon: Icons.list_alt_rounded,
                          label:
                              '${_ArabicDigits.convert(volume.chapters.length)} موضوع',
                        ),
                        _MetaChip(
                          icon: Icons.menu_book_rounded,
                          label:
                              '${_ArabicDigits.convert(volume.pages.length)} صفحة',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: accent,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final _BidayaVolume volume;
  final int index;

  const _SectionHeader({required this.volume, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: _BidayaColors.volumeGradient(context),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: _BidayaColors.shadow(context).withValues(alpha: 0.10),
            blurRadius: 24,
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
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: _BidayaColors.gold,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _ArabicOrdinals.name(index + 1),
                  style: TextStyle(
                    color: Color(0xFFCFE1DC),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13,
                    fontWeight: FontWeight.w100,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            volume.title,
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'NotoSansArabic',
              fontSize: 22,
              height: 1.35,
              fontWeight: FontWeight.w100,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeaderStat(
                icon: Icons.list_alt_rounded,
                value: _ArabicDigits.convert(volume.chapters.length),
                label: 'موضوع',
              ),
              const SizedBox(width: 10),
              _HeaderStat(
                icon: Icons.menu_book_rounded,
                value: _ArabicDigits.convert(volume.pages.length),
                label: 'صفحة',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _HeaderStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _BidayaColors.gold, size: 18),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'NotoSansArabic',
                fontSize: 15,
                fontWeight: FontWeight.w100,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Color(0xFFCFE1DC),
                fontFamily: 'NotoSansArabic',
                fontSize: 12,
                fontWeight: FontWeight.w100,
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: _BidayaColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _BidayaColors.line(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _BidayaColors.muted(context), size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: _BidayaColors.muted(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w100,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  final _BidayaChapter chapter;
  final VoidCallback onTap;

  const _ChapterTile({required this.chapter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meta = chapter.pageCount == 1
        ? 'صفحة ${chapter.displayPage}'
        : 'من صفحة ${chapter.displayPage} إلى ${chapter.endDisplayPage} • ${_ArabicDigits.convert(chapter.pageCount)} صفحات';

    return Material(
      color: _BidayaColors.surface(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            color: _BidayaColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _BidayaColors.sage(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.article_rounded,
                  color: _BidayaColors.teal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chapter.title,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _BidayaColors.ink(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 15.5,
                        height: 1.45,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      meta,
                      style: TextStyle(
                        color: _BidayaColors.muted(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _BidayaColors.surfaceAlt(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _BidayaColors.teal,
                  size: 17,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicSheetTile extends StatelessWidget {
  final _BidayaChapter chapter;
  final bool selected;
  final VoidCallback onTap;

  const _TopicSheetTile({
    required this.chapter,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? _BidayaColors.sage(context)
          : _BidayaColors.surface(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? _BidayaColors.teal : _BidayaColors.line(context),
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? _BidayaColors.teal : _BidayaColors.muted(context),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chapter.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _BidayaColors.ink(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_ArabicDigits.convert(chapter.pageCount)} صفحات',
                      style: TextStyle(
                        color: _BidayaColors.muted(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageResultTile extends StatelessWidget {
  final _BidayaPage page;
  final String query;
  final VoidCallback onTap;

  const _PageResultTile({
    required this.page,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _BidayaColors.surface(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _BidayaColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _BidayaColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${page.volumeTitle} - صفحة ${page.displayPage}',
                      style: TextStyle(
                        color: _BidayaColors.ink(context),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_back_rounded,
                    color: _BidayaColors.teal,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                page.snippetFor(query),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _BidayaColors.body(context),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13.5,
                  height: 1.55,
                  fontWeight: FontWeight.w100,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReaderPage extends StatelessWidget {
  final _BidayaPage page;

  const _ReaderPage({required this.page});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 34),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 22),
          decoration: BoxDecoration(
            color: _BidayaColors.readerSurface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _BidayaColors.sage(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'صفحة ${page.displayPage}',
                    style: TextStyle(
                      color: _BidayaColors.teal,
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      fontWeight: FontWeight.w100,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                page.text,
                textAlign: TextAlign.justify,
                style: TextStyle(
                  color: _BidayaColors.body(context),
                  fontFamily: 'hadith',
                  fontSize: 22,
                  height: 1.95,
                  fontWeight: FontWeight.w100,
                ),
              ),
              if (page.footnote.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _BidayaColors.surfaceAlt(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _BidayaColors.line(context)),
                  ),
                  child: Text(
                    page.footnote,
                    style: TextStyle(
                      color: _BidayaColors.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      height: 1.6,
                      fontWeight: FontWeight.w100,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      style: IconButton.styleFrom(
        backgroundColor: enabled ? _BidayaColors.sage(context) : _BidayaColors.line(context),
        foregroundColor: enabled ? _BidayaColors.teal : _BidayaColors.muted(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: enabled ? onTap : null,
      icon: Icon(icon),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          decoration: BoxDecoration(
            color: _BidayaColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: _BidayaColors.teal),
              const SizedBox(height: 14),
              Text(
                'جاري فتح الكتاب...',
                style: TextStyle(
                  color: _BidayaColors.ink(context),
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w100,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object? error;
  final VoidCallback onDownload;

  const _ErrorView({this.error, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _BidayaColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _BidayaColors.line(context)),
            boxShadow: [
              BoxShadow(
                color: _BidayaColors.shadow(context).withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'كتاب البداية والنهاية غير محمّل على الجهاز بعد.\n$error',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _BidayaColors.ink(context),
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w100,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onDownload,
                icon: const Icon(Icons.download_rounded),
                label: const Text('تنزيل البداية والنهاية'),
              ),
            ],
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _BidayaColors.surface(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _BidayaColors.line(context)),
        ),
        child: Column(
          children: [
            Icon(Icons.search_off_rounded, color: _BidayaColors.muted(context)),
            const SizedBox(height: 8),
            Text(
              'لا توجد نتائج مطابقة',
              style: TextStyle(
                color: _BidayaColors.muted(context),
                fontFamily: 'NotoSansArabic',
                fontWeight: FontWeight.w100,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// بيتنفذ في isolate تاني عن طريق compute، عشان فك ملف كبير
// ما يجمّدش الواجهة.
Map<String, dynamic> _decodeBidayaJson(String raw) {
  return jsonDecode(raw) as Map<String, dynamic>;
}

class _BidayaBook {
  final String title;
  final String author;
  final List<_BidayaVolume> volumes;

  const _BidayaBook({
    required this.title,
    required this.author,
    required this.volumes,
  });

  int get pageCount =>
      volumes.fold(0, (sum, volume) => sum + volume.pages.length);

  int get chapterCount =>
      volumes.fold(0, (sum, volume) => sum + volume.chapters.length);

  // الملف ثابت، فبنفكّه مرة واحدة وبنعيد استخدامه في كل فتح للشاشة.
  static Future<_BidayaBook>? _cached;

  static Future<_BidayaBook> load() {
    return _cached ??= _loadOnce();
  }

  static void invalidateCache() {
    _cached = null;
  }

  static Future<_BidayaBook> _loadOnce() async {
    final raw = await BookContentService.instance.readBookJson('al_bidaya_wa_nihaya');
    // فك الـ JSON في isolate تاني بدل ما يجمّد الواجهة.
    final map = await compute(_decodeBidayaJson, raw);
    final volumesJson = (map['volumes'] as List<dynamic>? ?? []);
    final volumes = <_BidayaVolume>[];

    for (var volumeIndex = 0; volumeIndex < volumesJson.length; volumeIndex++) {
      final volumeMap = volumesJson[volumeIndex] as Map<String, dynamic>;
      final title = volumeMap['title'] as String? ?? 'الجزء ${volumeIndex + 1}';
      final pagesJson = (volumeMap['pages'] as List<dynamic>? ?? []);
      final pages = <_BidayaPage>[];

      for (var pageIndex = 0; pageIndex < pagesJson.length; pageIndex++) {
        final pageMap = pagesJson[pageIndex] as Map<String, dynamic>;
        pages.add(
          _BidayaPage(
            volumeIndex: volumeIndex,
            indexInVolume: pageIndex,
            volumeTitle: title,
            pageNumber: pageMap['page']?.toString() ?? '',
            title: pageMap['title'] as String? ?? '', // ← جديد
            text: pageMap['text'] as String? ?? '',
            footnote: pageMap['footnote'] as String? ?? '',
          ),
        );
      }

      volumes.add(
        _BidayaVolume(
          title: title,
          pages: pages,
          chapters: _BidayaChapter.buildFromPages(pages),
        ),
      );
    }

    return _BidayaBook(
      title: map['title'] as String? ?? 'البداية والنهاية',
      author: map['author'] as String? ?? 'ابن كثير',
      volumes: volumes,
    );
  }

  List<_BidayaPage> search(String query) {
    final normalized = _BidayaChapter._plainArabic(query.trim());
    if (normalized.isEmpty) return const [];
    final results = <_BidayaPage>[];
    for (final volume in volumes) {
      for (final page in volume.pages) {
        if (page.searchText.contains(normalized)) {
          results.add(page);
        }
      }
    }
    return results;
  }
}

class _BidayaVolume {
  final String title;
  final List<_BidayaPage> pages;
  final List<_BidayaChapter> chapters;

  const _BidayaVolume({
    required this.title,
    required this.pages,
    required this.chapters,
  });
}

class _BidayaChapter {
  static const int _maxPagesPerTopic = 12;

  final String title;
  final int pageIndex;
  final int endPageIndex;
  final String displayPage;
  final String endDisplayPage;

  const _BidayaChapter({
    required this.title,
    required this.pageIndex,
    required this.endPageIndex,
    required this.displayPage,
    required this.endDisplayPage,
  });

  int get pageCount => endPageIndex - pageIndex + 1;

  static List<_BidayaChapter> buildFromPages(List<_BidayaPage> pages) {
    if (pages.isEmpty) return const [];

    final starts = <_ChapterStart>[];
    for (final page in pages) {
      final title = page.title.trim().isNotEmpty
          ? _cleanTitle(page.title)
          : _extractTitle(page.text);

      if (title == null || title.isEmpty) continue;
      if (starts.isNotEmpty && starts.last.title == title) continue;

      starts.add(_ChapterStart(title: title, pageIndex: page.indexInVolume));
    }

    if (starts.isEmpty || starts.first.pageIndex > 0) {
      starts.insert(
        0,
        _ChapterStart(title: _openingTitle(pages), pageIndex: 0),
      );
    }

    final chapters = <_BidayaChapter>[];
    for (var i = 0; i < starts.length; i++) {
      final start = starts[i].pageIndex;
      final end = i + 1 < starts.length
          ? math.max(start, starts[i + 1].pageIndex - 1)
          : pages.length - 1;

      var chunkStart = start;
      var part = 1;
      while (chunkStart <= end) {
        final chunkEnd = math.min(chunkStart + _maxPagesPerTopic - 1, end);
        final title = part == 1
            ? starts[i].title
            : '${starts[i].title} - متابعة ${_ArabicDigits.convert(part)}';

        chapters.add(
          _BidayaChapter(
            title: title,
            pageIndex: chunkStart,
            endPageIndex: chunkEnd,
            displayPage: pages[chunkStart].displayPage,
            endDisplayPage: pages[chunkEnd].displayPage,
          ),
        );

        chunkStart = chunkEnd + 1;
        part++;
      }
    }

    return chapters;
  }

  static String? _extractTitle(String text) {
    final cleaned = _plainArabic(text);
    if (cleaned.isEmpty) return null;

    var candidate = cleaned;
    candidate = candidate.replaceFirst(
      RegExp(r'^بسم الله الرحمن الرحيم\s*'),
      '',
    );
    candidate = candidate.replaceFirst(RegExp(r'^اللهم يسر وأعن\.?\s*'), '');
    candidate = candidate.trim();

    final headingPattern = RegExp(
      r'^(كتاب|باب|فصل|ذكر|صفة|قصة|غزوة|سرية|سنة|حجة|ابتداء|خلق|بيان|تفسير|مقدمة|مسألة|تنبيه|خبر)\s+[^.،؛:]{8,130}',
    );

    final match = headingPattern.firstMatch(candidate);
    if (match == null) return null;

    final title = _cleanTitle(match.group(0)!);
    if (title.contains('القسم:') || title.contains('الكتاب :')) return null;
    return title;
  }

  static String _openingTitle(List<_BidayaPage> pages) {
    if (pages.first.volumeIndex == 0) return 'مقدمة المصنف رحمه الله';
    return pages.first.volumeTitle;
  }

  static String _plainArabic(String value) {
    return value
        .replaceAll('\u200c', ' ')
        .replaceAll('\u0640', '')
        .replaceAll(
          RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _cleanTitle(String value) {
    var title = _plainArabic(value);
    for (final marker in const [
      ' قال الله تعالى',
      ' قال الإمام',
      ' قال الحافظ',
      ' قال البخاري',
      ' قال ابن',
      ' قال أبو',
      ' وهو ',
      ' وهم ',
      ' وقد ',
    ]) {
      final index = title.indexOf(marker);
      if (index > 18) {
        title = title.substring(0, index).trim();
      }
    }

    title = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    return title.length > 110 ? '${title.substring(0, 110)}...' : title;
  }
}

class _ChapterStart {
  final String title;
  final int pageIndex;

  const _ChapterStart({required this.title, required this.pageIndex});
}

class _BidayaPage {
  final int volumeIndex;
  final int indexInVolume;
  final String volumeTitle;
  final String pageNumber;
  final String title; // ← جديد
  final String text;
  final String footnote;

  const _BidayaPage({
    required this.volumeIndex,
    required this.indexInVolume,
    required this.volumeTitle,
    required this.pageNumber,
    this.title = '', // ← جديد
    required this.text,
    required this.footnote,
  });

  String get displayPage {
    final value = pageNumber.trim().isEmpty
        ? '${indexInVolume + 1}'
        : pageNumber;
    return _ArabicDigits.convert(value);
  }

  String get searchText => _BidayaChapter._plainArabic('$text $footnote');

  String get preview {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return compact.length <= 160 ? compact : '${compact.substring(0, 160)}...';
  }

  String snippetFor(String query) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final q = query.trim();
    if (q.isEmpty) return preview;
    final index = compact.indexOf(q);
    if (index == -1) return preview;
    final start = (index - 70).clamp(0, compact.length);
    final end = (index + q.length + 110).clamp(0, compact.length);
    final prefix = start > 0 ? '... ' : '';
    final suffix = end < compact.length ? ' ...' : '';
    return '$prefix${compact.substring(start, end)}$suffix';
  }
}

class _BidayaColors {
  _BidayaColors._();

  static const Color teal = Color(0xFF147A6F);
  static const Color gold = Color(0xFFD7A83B);

  static Color background(BuildContext context) =>
      AppScreenColors.background(context);

  static Color paper(BuildContext context) => AppScreenColors.isDark(context)
      ? AppScreenColors.surfaceAlt(context)
      : const Color(0xFFFBF7EF);

  static Color surface(BuildContext context) => AppScreenColors.surface(context);

  static Color surfaceAlt(BuildContext context) =>
      AppScreenColors.surfaceAlt(context);

  static Color readerSurface(BuildContext context) =>
      AppScreenColors.isDark(context)
          ? AppScreenColors.surfaceAlt(context)
          : const Color(0xFFFFFCF6);

  static Color ink(BuildContext context) => AppScreenColors.text(context);

  static Color body(BuildContext context) => AppScreenColors.isDark(context)
      ? AppScreenColors.muted(context)
      : const Color(0xFF243B37);

  static Color muted(BuildContext context) => AppScreenColors.muted(context);

  static Color line(BuildContext context) => AppScreenColors.border(context);

  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);

  static Color sage(BuildContext context) => AppScreenColors.isDark(context)
      ? AppThemeColors.emerald.withValues(alpha: 0.14)
      : const Color(0xFFE7F1EC);

  static Color appBar(BuildContext context) => AppScreenColors.isDark(context)
      ? AppThemeColors.darkSurface
      : const Color(0xFF0C2824);

  static LinearGradient heroGradient(BuildContext context) {
    if (AppScreenColors.isDark(context)) {
      return LinearGradient(
        colors: [
          AppThemeColors.darkSurfaceAlt,
          AppThemeColors.darkSurface,
          AppThemeColors.darkBackground,
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      );
    }
    return const LinearGradient(
      colors: [Color(0xFF102623), Color(0xFF186F63)],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );
  }

  static LinearGradient volumeGradient(BuildContext context) {
    if (AppScreenColors.isDark(context)) {
      return LinearGradient(
        colors: [
          AppThemeColors.emerald.withValues(alpha: 0.28),
          AppThemeColors.darkSurfaceAlt,
          AppThemeColors.darkSurface,
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      );
    }
    return const LinearGradient(
      colors: [Color(0xFF12342F), Color(0xFF1C7A6E)],
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );
  }
}

class _ArabicDigits {
  static const List<String> _digits = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static String convert(Object value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\d'),
      (match) => _digits[int.parse(match.group(0)!)],
    );
  }
}

class _ArabicOrdinals {
  static const List<String> _names = [
    'الأول',
    'الثاني',
    'الثالث',
    'الرابع',
    'الخامس',
    'السادس',
    'السابع',
    'الثامن',
    'التاسع',
    'العاشر',
  ];

  static String name(int value) {
    if (value > 0 && value <= _names.length) {
      return 'القسم ${_names[value - 1]}';
    }
    return 'القسم ${_ArabicDigits.convert(value)}';
  }
}
