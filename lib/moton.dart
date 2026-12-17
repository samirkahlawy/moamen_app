import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';

const Color _motonGreen = Color(0xFF1E8B6F);

Color _motonBackground(BuildContext context) =>
    AppScreenColors.background(context);

Color _motonInk(BuildContext context) => AppScreenColors.text(context);

Color _motonMuted(BuildContext context) => AppScreenColors.muted(context);

Color _motonSurface(BuildContext context) => AppScreenColors.surface(context);

Color _motonBorder(BuildContext context, {double darkAlpha = 0.0}) =>
    AppScreenColors.isDark(context)
    ? Colors.white.withValues(alpha: darkAlpha)
    : const Color(0xFFE1E8E4);

class MotonScreen extends StatefulWidget {
  const MotonScreen({super.key});

  @override
  State<MotonScreen> createState() => _MotonScreenState();
}

class _MotonScreenState extends State<MotonScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'الكل';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_MotonBook> get _filteredBooks {
    return _motonBooks
        .where((book) {
          final matchesCategory =
              _selectedCategory == 'الكل' || book.science == _selectedCategory;
          final matchesQuery =
              _query.isEmpty || book.searchText.contains(_query);
          return matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final books = _filteredBooks;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _motonBackground(context),
        appBar: AppBar(
          title: Text(
            'المتون العلمية',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w100,
              color: _motonInk(context),
            ),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: _motonSurface(context),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _motonInk(context),
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _MotonSearchHeader(
                controller: _searchController,
                selectedCategory: _selectedCategory,
                onCategorySelected: (category) {
                  setState(() => _selectedCategory = category);
                },
              ),
              Expanded(
                child: books.isEmpty
                    ? const _MotonEmptyState()
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
                        itemCount: books.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final book = books[index];
                          return _MotonBookCard(
                            book: book,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      _MotonReaderScreen(book: book),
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
      ),
    );
  }
}

class _MotonSearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const _MotonSearchHeader({
    required this.controller,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _motonSurface(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'ابحث باسم المتن أو العلم...',
                hintStyle: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  color: _motonInk(context).withValues(alpha: 0.42),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _motonGreen,
                ),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: controller.clear,
                      ),
                filled: true,
                fillColor: _motonBackground(context),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: _motonBorder(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide(color: _motonBorder(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(color: _motonGreen, width: 1.4),
                ),
              ),
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 14,
                color: _motonInk(context),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _motonCategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = _motonCategories[index];
                  final selected = category == selectedCategory;
                  return _CategoryChip(
                    label: category,
                    selected: selected,
                    onTap: () => onCategorySelected(category),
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

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? _motonGreen : _motonBackground(context),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _motonGreen : _motonBorder(context),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _motonInk(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 12.5,
              fontWeight: FontWeight.w100,
            ),
          ),
        ),
      ),
    );
  }
}

class _MotonBookCard extends StatelessWidget {
  final _MotonBook book;
  final VoidCallback onTap;

  const _MotonBookCard({required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: _motonSurface(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: book.accent.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: book.accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(book.icon, color: book.accent, size: 27),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _motonInk(context),
                              fontFamily: 'NotoSansArabic',
                              fontSize: 16,
                              fontWeight: FontWeight.w200,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            book.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _motonMuted(context),
                              fontFamily: 'NotoSansArabic',
                              fontSize: 12,
                              fontWeight: FontWeight.w200,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: book.accent.withValues(alpha: 0.65),
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  book.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _motonMuted(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14,
                    fontWeight: FontWeight.w200,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 11),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _InfoPill(label: book.science, color: book.accent),
                    _InfoPill(
                      label: book.level,
                      color: const Color(0xFF8A6B22),
                    ),
                    _InfoPill(
                      label: book.amount,
                      color: const Color(0xFF4E6FAE),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color color;

  const _InfoPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontFamily: 'NotoSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w200,
          ),
        ),
      ),
    );
  }
}

class _MotonEmptyState extends StatelessWidget {
  const _MotonEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: _motonGreen.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                color: _motonGreen,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد متون مطابقة',
              style: TextStyle(
                color: _motonInk(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MotonReaderScreen extends StatefulWidget {
  final _MotonBook book;

  const _MotonReaderScreen({required this.book});

  @override
  State<_MotonReaderScreen> createState() => _MotonReaderScreenState();
}

class _MotonReaderScreenState extends State<_MotonReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _sectionKeys = [];
  late final Future<_MotonLoadedContent> _contentFuture;
  _MotonLoadedContent? _loadedContent;

  @override
  void initState() {
    super.initState();
    _contentFuture = _loadMotonContent(widget.book).then((content) {
      _syncSectionKeys(content.sections.length);
      if (mounted) {
        setState(() => _loadedContent = content);
      }
      return content;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _syncSectionKeys(int count) {
    while (_sectionKeys.length < count) {
      _sectionKeys.add(GlobalKey());
    }
    if (_sectionKeys.length > count) {
      _sectionKeys.removeRange(count, _sectionKeys.length);
    }
  }

  void _scrollToSection(int index) {
    final content = _loadedContent;
    if (content == null || index < 0 || index >= content.sections.length) {
      return;
    }

    final targetContext = _sectionKeys[index].currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        alignment: 0.04,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // SliverList builds lazily. Move close to the requested section using the
    // cumulative text length, then finish with ensureVisible after it is built.
    final totalLength = content.sections.fold<int>(
      0,
      (sum, section) => sum + section.text.length + 180,
    );
    final precedingLength = content.sections
        .take(index)
        .fold<int>(0, (sum, section) => sum + section.text.length + 180);
    final ratio = totalLength == 0 ? 0.0 : precedingLength / totalLength;
    final estimatedOffset = (_scrollController.position.maxScrollExtent * ratio)
        .clamp(0.0, _scrollController.position.maxScrollExtent);

    _scrollController.jumpTo(estimatedOffset);
    var retries = 0;
    void finishScroll(Duration _) {
      if (!mounted) return;
      final context = _sectionKeys[index].currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          alignment: 0.04,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      } else if (retries++ < 4) {
        WidgetsBinding.instance.addPostFrameCallback(finishScroll);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback(finishScroll);
  }

  void _showTopicsSheet(_MotonLoadedContent content) {
    if (content.sections.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.30),
      builder: (sheetContext) {
        return _MotonTopicsSheet(
          book: widget.book,
          content: content,
          onTopicSelected: (index) {
            Navigator.of(sheetContext).pop();
            Future<void>.delayed(const Duration(milliseconds: 280), () {
              if (mounted) _scrollToSection(index);
            });
          },
        );
      },
    );
  }

  Widget _buildReaderContent(_MotonLoadedContent content) {
    final sectionCount = content.sections.length;
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      cacheExtent: 900,
      slivers: [
        SliverToBoxAdapter(
          child: _ReaderHero(
            book: widget.book,
            onTopicsPressed: () => _showTopicsSheet(content),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return Padding(
                  key: _sectionKeys[index],
                  padding: EdgeInsets.only(
                    bottom: index == sectionCount - 1 ? 0 : 12,
                  ),
                  child: RepaintBoundary(
                    child: _MotonTextSection(section: content.sections[index]),
                  ),
                );
              },
              childCount: sectionCount,
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              addSemanticIndexes: true,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _motonBackground(context),
        appBar: AppBar(
          title: Text(
            widget.book.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w200,
              color: _motonInk(context),
            ),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: _motonSurface(context),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _motonInk(context),
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            IconButton(
              tooltip: 'موضوعات المتن',
              icon: Icon(Icons.toc_rounded, color: _motonInk(context)),
              onPressed: _loadedContent == null
                  ? null
                  : () => _showTopicsSheet(_loadedContent!),
            ),
          ],
        ),
        body: FutureBuilder<_MotonLoadedContent>(
          future: _contentFuture,
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return _buildReaderContent(snapshot.data!);
            }

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _ReaderHero(book: widget.book, onTopicsPressed: null),
                ),
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: _motonGreen),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MotonTopicsSheet extends StatefulWidget {
  final _MotonBook book;
  final _MotonLoadedContent content;
  final ValueChanged<int> onTopicSelected;

  const _MotonTopicsSheet({
    required this.book,
    required this.content,
    required this.onTopicSelected,
  });

  @override
  State<_MotonTopicsSheet> createState() => _MotonTopicsSheetState();
}

class _MotonTopicsSheetState extends State<_MotonTopicsSheet> {
  final TextEditingController _topicSearchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _topicSearchController.addListener(() {
      setState(() => _query = _topicSearchController.text.trim());
    });
  }

  @override
  void dispose() {
    _topicSearchController.dispose();
    super.dispose();
  }

  List<int> get _filteredIndexes {
    if (_query.isEmpty) {
      return List<int>.generate(
        widget.content.sections.length,
        (index) => index,
      );
    }

    return List<int>.generate(widget.content.sections.length, (index) => index)
        .where((index) {
          final section = widget.content.sections[index];
          return section.title.contains(_query) ||
              section.text.contains(_query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final filteredIndexes = _filteredIndexes;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.48,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, controller) {
          return Container(
            decoration: BoxDecoration(
              color: _motonSurface(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _motonSurface(context),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppScreenColors.isDark(context)
                                ? Colors.white.withValues(alpha: 0.15)
                                : const Color(0xFFDDE8E3),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    widget.book.accent.withValues(alpha: 0.18),
                                    widget.book.accent.withValues(alpha: 0.08),
                                  ],
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                ),
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: Icon(
                                Icons.format_list_bulleted_rounded,
                                color: widget.book.accent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فهرس ${widget.book.subtitle}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _motonInk(context),
                                      fontFamily: 'NotoSansArabic',
                                      fontSize: 18,
                                      fontWeight: FontWeight.w300,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${widget.content.sections.length} عنوان • اضغط للانتقال مباشرة',
                                    style: TextStyle(
                                      color: _motonMuted(context),
                                      fontFamily: 'NotoSansArabic',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w200,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'إغلاق',
                              icon: const Icon(Icons.close_rounded),
                              color: _motonMuted(context),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _topicSearchController,
                          textDirection: TextDirection.rtl,
                          decoration: InputDecoration(
                            hintText: 'ابحث داخل العناوين...',
                            hintStyle: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 12.5,
                              color: _motonInk(context).withValues(alpha: 0.38),
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: widget.book.accent,
                              size: 21,
                            ),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 19,
                                    ),
                                    onPressed: _topicSearchController.clear,
                                  ),
                            filled: true,
                            fillColor: AppScreenColors.isDark(context)
                                ? Colors.white.withValues(alpha: 0.07)
                                : const Color(0xFFF4F8F6),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          style: TextStyle(
                            color: _motonInk(context),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13.5,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: filteredIndexes.isEmpty
                      ? const _MotonTopicsEmptyState()
                      : ListView.separated(
                          controller: controller,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            14,
                            14,
                            14,
                            bottomPadding + 18,
                          ),
                          itemCount: filteredIndexes.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 9),
                          itemBuilder: (context, listIndex) {
                            final originalIndex = filteredIndexes[listIndex];
                            final section =
                                widget.content.sections[originalIndex];
                            return _MotonTopicTile(
                              index: originalIndex,
                              title: section.title,
                              kind: section.kind,
                              accent: widget.book.accent,
                              onTap: () =>
                                  widget.onTopicSelected(originalIndex),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MotonTopicTile extends StatelessWidget {
  final int index;
  final String title;
  final _MotonSectionKind kind;
  final Color accent;
  final VoidCallback onTap;

  const _MotonTopicTile({
    required this.index,
    required this.title,
    required this.kind,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = kind == _MotonSectionKind.verse
        ? Icons.format_quote_rounded
        : Icons.article_rounded;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: _motonSurface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppScreenColors.isDark(context)
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE6EFEB),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: accent,
                      fontFamily: 'NotoSansArabic',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w200,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Icon(icon, color: accent.withValues(alpha: 0.82), size: 18),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _motonInk(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 14.2,
                      fontWeight: FontWeight.w200,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppScreenColors.isDark(context)
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFF3F8F6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppScreenColors.isDark(context)
                          ? Colors.white.withValues(alpha: 0.12)
                          : const Color(0xFFE4EEE9),
                    ),
                  ),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _motonMuted(context),
                    size: 20,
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

class _MotonTopicsEmptyState extends StatelessWidget {
  const _MotonTopicsEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: _motonGreen.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                color: _motonGreen,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'لا توجد عناوين مطابقة',
              style: TextStyle(
                color: _motonInk(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 15,
                fontWeight: FontWeight.w200,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderHero extends StatelessWidget {
  final _MotonBook book;
  final VoidCallback? onTopicsPressed;

  const _ReaderHero({required this.book, required this.onTopicsPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _motonSurface(context),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: book.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: book.accent.withValues(alpha: 0.14)),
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
                        color: book.accent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(book.icon, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _motonInk(context),
                              fontFamily: 'NotoSansArabic',
                              fontSize: 18,
                              fontWeight: FontWeight.w200,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _motonMuted(context),
                              fontFamily: 'NotoSansArabic',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w200,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  book.description,
                  style: TextStyle(
                    color: _motonMuted(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13,
                    fontWeight: FontWeight.w200,
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _InfoPill(label: book.science, color: book.accent),
                    _InfoPill(
                      label: book.level,
                      color: const Color(0xFF8A6B22),
                    ),
                    _InfoPill(
                      label: book.amount,
                      color: const Color(0xFF4E6FAE),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: onTopicsPressed,
                    icon: const Icon(Icons.toc_rounded, size: 20),
                    label: const Text(
                      'موضوعات المتن',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13,
                        fontWeight: FontWeight.w200,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: book.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: book.accent.withValues(
                        alpha: 0.22,
                      ),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MotonTextSection extends StatelessWidget {
  final _MotonSection section;

  const _MotonTextSection({required this.section});

  @override
  Widget build(BuildContext context) {
    final isVerse = section.kind == _MotonSectionKind.verse;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _motonSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _motonBorder(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(section.icon, color: _motonGreen, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    section.title,
                    style: TextStyle(
                      color: _motonInk(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 17,
                      fontWeight: FontWeight.w200,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SelectableText(
              section.text,
              textDirection: TextDirection.rtl,
              textAlign: isVerse ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                color: _motonInk(context),
                fontFamily: isVerse ? 'Amiri' : 'NotoSansArabic',
                fontSize: isVerse ? 22 : 15,
                fontWeight: isVerse ? FontWeight.normal : FontWeight.w600,
                height: isVerse ? 2.25 : 1.9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MotonLoadedContent {
  final List<_MotonSection> sections;

  const _MotonLoadedContent({required this.sections});
}

// Record passed to the parse isolate — both fields must be sendable across isolates.
typedef _ParseArgs = ({String assetName, String rawText});

List<_MotonSection> _parseMotonSectionsIsolate(_ParseArgs args) {
  final text = args.rawText
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .trim();
  if (text.isEmpty) return const [];

  return switch (args.assetName) {
    'alfiyyah_ibn_malik.txt' => _parseNumberedPoem(text),
    'shatibiyyah.txt' => _parsePoemByHeadings(text),
    'al_tahawiyyah.txt' => _parseKnownHeadingProse(
      text,
      headings: _tahawiyyahHeadings,
      defaultTitle: 'المقدمة',
    ),
    'al_waraqat.txt' => _parseAlWaraqat(text),
    'al_bayquniyyah.txt' => _parsePoemByHeadings(text),
    _ => _parsePoemByHeadings(text),
  };
}

Future<_MotonLoadedContent> _loadMotonContent(_MotonBook book) async {
  try {
    final rawText = await rootBundle.loadString(book.assetPath);
    final assetName = book.assetPath.split('/').last;
    final sections = await compute(_parseMotonSectionsIsolate, (
      assetName: assetName,
      rawText: rawText,
    ));
    if (sections.isNotEmpty) {
      return _MotonLoadedContent(sections: sections);
    }
  } catch (_) {
    // The embedded data keeps the reader usable if an asset is unavailable.
  }

  return _MotonLoadedContent(sections: book.sections);
}

List<_MotonSection> _parseNumberedPoem(String text) {
  final sections = <_MotonSection>[];
  final currentText = <String>[];
  var currentTitle = 'المقدمة';
  var expectingVerseCompletion = false;
  final numberedVerse = RegExp(r'^\d+\s*[-–]');

  void saveCurrent() {
    final joined = currentText.join('\n').trim();
    if (joined.isEmpty) return;
    sections.add(
      _MotonSection(
        title: currentTitle,
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: joined,
      ),
    );
    currentText.clear();
  }

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || _isMotonMetadataLine(line)) continue;
    if (line == 'متن ألفية ابن مالك') continue;

    if (numberedVerse.hasMatch(line)) {
      currentText.add(line);
      expectingVerseCompletion = true;
      continue;
    }

    if (expectingVerseCompletion) {
      currentText.add(line);
      expectingVerseCompletion = false;
      continue;
    }

    saveCurrent();
    currentTitle = line;
  }

  saveCurrent();
  return sections;
}

List<_MotonSection> _parsePoemByHeadings(String text) {
  final sections = <_MotonSection>[];
  final currentText = <String>[];
  var currentTitle = 'نص المتن كامل';

  void saveCurrent() {
    final joined = currentText.join('\n').trim();
    if (joined.isEmpty) return;
    sections.add(
      _MotonSection(
        title: currentTitle,
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: joined,
      ),
    );
    currentText.clear();
  }

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || _isMotonMetadataLine(line)) continue;

    if (_isMotonPoemHeading(line)) {
      saveCurrent();
      currentTitle = line;
      continue;
    }

    currentText.add(line);
  }

  saveCurrent();
  return sections;
}

List<_MotonSection> _parseKnownHeadingProse(
  String text, {
  required Set<String> headings,
  required String defaultTitle,
}) {
  final sections = <_MotonSection>[];
  final currentText = <String>[];
  var currentTitle = defaultTitle;

  void saveCurrent() {
    final joined = currentText.join('\n\n').trim();
    if (joined.isEmpty) return;
    sections.add(
      _MotonSection(
        title: currentTitle,
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: joined,
      ),
    );
    currentText.clear();
  }

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || _isMotonMetadataLine(line)) continue;

    if (headings.contains(line)) {
      saveCurrent();
      currentTitle = line;
      continue;
    }

    currentText.add(line);
  }

  saveCurrent();
  return sections;
}

List<_MotonSection> _parseAlWaraqat(String text) {
  final sections = <_MotonSection>[];
  final currentText = <String>[];
  var currentTitle = 'المقدمة وتعريف أصول الفقه';

  void saveCurrent() {
    final joined = currentText.join('\n\n').trim();
    if (joined.isEmpty) return;
    sections.add(
      _MotonSection(
        title: currentTitle,
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: joined,
      ),
    );
    currentText.clear();
  }

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || _isMotonMetadataLine(line)) continue;
    if (line.startsWith('متن الورقات')) continue;

    final plainLine = _stripArabicMarks(line);
    final isHeading =
        plainLine.startsWith('فصل ') ||
        plainLine.startsWith('باب ') ||
        _isAlWaraqatTopicHeading(plainLine);
    if (isHeading) {
      saveCurrent();
      currentTitle = _alWaraqatSectionTitle(plainLine);
      continue;
    }

    currentText.add(line);
  }

  saveCurrent();
  return sections;
}


bool _isAlWaraqatTopicHeading(String line) {
  if (line.length > 90) return false;
  const starts = <String>{
    'الأمر',
    'النهي',
    'العام',
    'الخاص',
    'المجمل',
    'المبين',
    'الظاهر',
    'المؤول',
    'الأفعال',
    'النسخ',
    'الإجماع',
    'الأخبار',
    'القياس',
    'الحظر',
    'الإباحة',
    'ترتيب الأدلة',
    'صفة المفتي',
    'صفة المستفتي',
    'الاجتهاد',
  };
  return starts.any((title) => line == title || line.startsWith('$title '));
}

String _alWaraqatSectionTitle(String line) {
  final plainLine = _stripArabicMarks(line);
  if (plainLine.contains('أبواب أصول الفقه')) {
    return 'أبواب أصول الفقه';
  }
  if (plainLine.contains('أقسام الكلام')) {
    return 'أقسام الكلام والحقيقة والمجاز';
  }
  if (plainLine.contains('والأمر')) return 'الأمر';
  if (plainLine.contains('النهي')) return 'النهي';
  if (plainLine.contains('العام') || plainLine.contains('الخاص')) {
    return 'العام والخاص';
  }
  if (plainLine.contains('المجمل')) return 'المجمل والمبين';
  if (plainLine.contains('الأفعال')) return 'الأفعال';
  if (plainLine.contains('النسخ')) return 'الناسخ والمنسوخ';
  if (plainLine.contains('الإجماع')) return 'الإجماع';
  if (plainLine.contains('الخبر')) return 'الأخبار';
  if (plainLine.contains('القياس')) return 'القياس';
  if (plainLine.contains('الحظر')) return 'الحظر والإباحة وترتيب الأدلة';
  if (plainLine.contains('المفتي')) return 'المفتي والمستفتي والاجتهاد';
  if (plainLine.contains('أصول الفقه')) return 'تعريف أصول الفقه';
  return 'فصل في أصول الفقه';
}

bool _isMotonPoemHeading(String line) {
  final plainLine = _stripArabicMarks(
    line,
  ).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (plainLine.isEmpty || plainLine.length > 120) return false;

  final withoutDecoration = plainLine
      .replaceAll(RegExp(r'^[\-–—:•■◆\s]+'), '')
      .replaceAll(RegExp(r'[\-–—:•■◆\s]+$'), '')
      .trim();

  return _poemHeadings.contains(line) ||
      _poemHeadings.contains(plainLine) ||
      withoutDecoration == 'المقدمة' ||
      withoutDecoration == 'خاتمة' ||
      withoutDecoration == 'الخاتمة' ||
      withoutDecoration == 'خطبة الكتاب' ||
      withoutDecoration.startsWith('باب ') ||
      withoutDecoration.startsWith('فصل ') ||
      withoutDecoration.startsWith('سورة ') ||
      withoutDecoration.startsWith('ومن سورة ') ||
      withoutDecoration.startsWith('ذكر ');
}

bool _isMotonMetadataLine(String line) {
  final plain = _stripArabicMarks(line);
  return plain.startsWith('تصنيف:') ||
      plain.startsWith('*') ||
      RegExp(r'^ص\s*[0-9٠-٩]+\s*[-–—]').hasMatch(plain) ||
      RegExp(r'^صفحة\s*[0-9٠-٩]+').hasMatch(plain);
}

String _stripArabicMarks(String text) {
  return text.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '').trim();
}

const Set<String> _poemHeadings = {
  'صفات الحروف',
  'النون الساكنة والتنوين',
  'الميم والنون المشددتين',
  'الميم الساكنة',
  'لام آل ولام الفعل',
  'المثلين والمتقاربين والمتجانسين',
  'أقسام المد',
  'أحكام المد',
  'أقسام المد اللازم',
};

const Set<String> _tahawiyyahHeadings = {
  'المقدمة',
  'الإيمان بالله تعالى',
  'الإيمان بنبوة النبي محمد ﷺ',
  'الإيمان بالقرآن الكريم',
  'كفر من قال بالتشبيه',
  'رؤية الله حق',
  'الإيمان بالإسراء والمعراج',
  'الإيمان بالحوض والشفاعة والميثاق',
  'الإيمان بعلم الله',
  'الأعمال بالخواتيم',
  'الإيمان بالقضاء والقدر',
  'الإيمان بالعرش والكرسي',
  'الإيمان بالملائكة والنبيين والكتب السماوية',
  'حرمة الخوض في ذات الله والجدال في دين الله وقرآنه',
  'الرد على المرجئة',
  'تعريف الإيمان',
  'أهل الكبائر من المؤمنين لا يخلدون في النار',
  'وجوب طاعة الأئمة والولاة',
  'اتباع أهل السنة والجماعة',
  'وجوب الحج والجهاد إلى يوم القيامة',
  'الإيمان بالملائكة والبرزخ',
  'الإيمان بيوم القيامة وما فيه من المشاهد',
  'الإيمان بالجنة والنار',
  'أفعال العباد خلق الله وكسب من العباد',
  'التكليف بما يطاق',
  'الله هو الغني ونحن الفقراء إليه',
  'حب أصحاب النبي ﷺ',
  'الأنبياء أفضل من الأولياء',
  'الإيمان بأشراط الساعة',
  'لا يجوز تصديق الكهنة والعرافين',
  'إن الدين عند الله الإسلام',
  'الخاتمة',
};

enum _MotonSectionKind { verse, prose }

class _MotonSection {
  final String title;
  final String text;
  final IconData icon;
  final _MotonSectionKind kind;

  const _MotonSection({
    required this.title,
    required this.text,
    required this.icon,
    required this.kind,
  });
}

class _MotonBook {
  final String title;
  final String subtitle;
  final String assetPath;
  final String author;
  final String science;
  final String level;
  final String amount;
  final String description;
  final Color accent;
  final IconData icon;
  final List<_MotonSection> sections;

  const _MotonBook({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.author,
    required this.science,
    required this.level,
    required this.amount,
    required this.description,
    required this.accent,
    required this.icon,
    required this.sections,
  });

  String get searchText =>
      '$title $subtitle $author $science $level $amount $description';
}

const List<String> _motonCategories = [
  'الكل',
  'القراءات',
  'النحو',
  'التجويد',
  'أصول الفقه',
  'مصطلح الحديث',
  'العقيدة',
];

const List<_MotonBook> _motonBooks = [
  _MotonBook(
    title: 'حرز الأماني ووجه التهاني',
    subtitle: 'متن الشاطبية',
    assetPath: 'assets/data/moton/shatibiyyah.txt',
    author: 'الإمام القاسم بن فيره الشاطبي',
    science: 'القراءات',
    level: 'متقدم',
    amount: '١١٧٣ بيتًا',
    accent: Color(0xFF148E82),
    icon: Icons.menu_book_rounded,
    description:
        'من أشهر متون القراءات السبع، يجمع أصول القراءة وفرش الحروف ورموز الأئمة والرواة.',
    sections: [
      _MotonSection(
        title: 'خطبة الكتاب',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''
١ - بَدَأْتُ بِبِسْمِ اْللهُ فيِ النَّظْمِ أوَّلاَ ... تَبَارَكَ رَحْمَاناً رَحِيماً وَمَوْئِلَا

٢ - وَثَنَّيْتُ صَلَّى اللهُ رَبِّي عَلَى الِرَّضَا ... مُحَمَّدٍ الْمُهْدى إلَى النَّاسِ مُرْسَلَا

٣ - وَعِتْرَتِهِ ثُمَ الصَّحَابَةِ ثُمّ مَنْ ... تَلاَهُمْ عَلَى اْلإِحْسَانِ بِالخَيْرِ وُبَّلَا

٤ - وَثَلَّثْتُ أنَّ اْلَحَمْدَ لِلهِ دائِماً ... وَمَا لَيْسَ مَبْدُوءًا بِهِ أجْذَمُ الْعَلَا

٥ - وَبَعْدُ فَحَبْلُ اللهِ فِينَا كِتَابُهُ ... فَجَاهِدْ بِهِ حِبْلَ الْعِدَا مُتَحَبِّلَا

٦ - وَأَخْلِقْ بهِ إذْ لَيْسَ يَخْلُقُ جِدَّةً ... جَدِيداً مُوَاليهِ عَلَى الْجِدِّ مُقْبِلَا

٧ - وَقَارِئُهُ الْمَرْضِيُّ قَرَّ مِثَالُهُ ... كاَلاتْرُجِّ حَالَيْهِ مُرِيحًا وَمُوكِلَا

٨ - هُوَ الْمُرْتَضَى أَمًّا إِذَا كَانَ أُمَّهً ... وَيَمَّمَهُ ظِلُّ الرَّزَانَةِ قَنْقَلَا

٩ - هُوَ الْحُرُّ إِنْ كانَ الْحَرِيَّ حَوَارِياً ... لَهُ بِتَحَرِّيهِ إلَى أَنْ تَنَبَّلَا

ص2 – (مقدمة)

١٠ - وَإِنَّ كِتَابَ اللهِ أَوْثَقُ شَافِعٍ ... وَأَغْنَى غَنَاءٍ وَاهِباً مُتَفَضِّلَا

١١ - وَخَيْرُ جَلِيسٍ لاَ يُمَلُّ حَدِيثُهُ ... وَتَرْدَادُهُ يَزْدَادُ فِيهِ تَجَمُّلاً

١٢ - وَحَيْثُ الْفَتى يَرْتَاعُ فِي ظُلُمَاتِهِ ... مِنَ اْلقَبرِ يَلْقَاهُ سَناً مُتَهَلِّلاً

١٣ - هُنَالِكَ يَهْنِيهِ مَقِيلاً وَرَوْضَةً ... وَمِنْ أَجْلِهِ فِي ذِرْوَةِ الْعِزِّ يُجْتُلَى

١٤ - يُنَاشِدُ في إرْضَائِهِ لحبِيِبِهِ ... وَأَجْدِرْ بِهِ سُؤْلاً إلَيْهِ مُوَصَّلَا

١٥ - فَيَا أَيُّهَا الْقَارِي بِهِ مُتَمَسِّكاً ... مُجِلاًّ لَهُ فِي كُلِّ حَالٍ مُبَجِّلا

١٦ - هَنِيئاً مَرِيئاً وَالِدَاكَ عَلَيْهِما ... مَلاَبِسُ أَنْوَارٍ مِنَ التَّاجِ وَالحُلاْ

١٧ - فَما ظَنُّكُمْ بالنَّجْلِ عِنْدَ جَزَائِهِ ... أُولَئِكَ أَهْلُ اللهِ والصَّفَوَةُ المَلَا

١٨ - أُولُو الْبِرِّ وَالإِحْسَانِ وَالصَّبْرِ وَالتُّقَى ... حُلاَهُمُ بِهَا جَاءَ الْقُرَانُ مُفَصَّلَا

١٩ - عَلَيْكَ بِهَا مَا عِشْتَ فِيهَا مُنَافِساً ... وَبِعْ نَفْسَكَ الدُّنْيَا بِأَنْفَاسِهَا الْعُلَا

٢٠ - جَزَى اللهُ بِالْخَيْرَاتِ عَنَّا أَئِمَّةً ... لَنَا نَقَلُوا القُرَآنَ عَذْباً وَسَلْسَلَا

٢١ - فَمِنْهُمْ بُدُورٌ سَبْعَةٌ قَدْ تَوَسَّطَتْ ... سَمَاءَ الْعُلَى واَلْعَدْلِ زُهْراً وَكُمَّلَا

٢٢ - لَهَا شُهُبٌ عَنْهَا اُسْتَنَارَتْ فَنَوَّرَتْ ... سَوَادَ الدُّجَى حَتَّى تَفَرَّق وَانْجَلَا

٢٣ - وَسَوْفَ تَرَاهُمْ وَاحِداً بَعْدَ وَاحِدٍ ... مَعَ اثْنَيْنِ مِنْ أَصْحَابِهِ مُتَمَثِّلَا

ص3 – (مقدمة)

٢٤ - تَخَيَّرَهُمْ نُقَّادُهُمْ كُلَّ بَارِعٍ ... وَلَيْسَ عَلَى قُرْآنِهِ مُتَأَكِّلَا

٢٥ - فَأَمَّا الْكَرِيمُ السِّرِّ في الطيِّبِ نَافِعٌ ... فَذَاكَ الَّذِي اخْتَارَ الْمَدينَةَ مَنْزِلَا

٢٦ - وَقَالُونُ عِيْسَى ثُمَّ عُثْمانُ وَرْشُهُمْ ... بِصُحْبَتِهِ المَجْدَ الرَّفِيعَ تَأَثَّلَا

٢٧ - وَمَكَّةُ عَبْدُ اللهِ فِيهَا مُقَامُهُ ... هُوَ اُبْنُ كَثِيرٍ كاثِرُ الْقَوْمِ مُعْتَلَا

٢٨ - رَوى أَحْمَدُ الْبَزِّيْ لَهُ وَمُحَمَّدٌ ... عَلَى سَنَدٍ وَهْوَ المُلَقَّبُ قُنْبُلَا

٢٩ - وَأَمَّا الإْمَامُ المَازِنِيُّ صَرِيحُهُمْ ... أَبُو عَمْرٍو الْبَصْرِيْ فَوَالِدُهُ الْعَلَا

٣٠ - أَفَاضَ عَلَى يَحْيَى الْيَزِيْدِيِّ سَيْبَهُ ... فَأَصْبَحَ بِالْعَذْبِ الْفُرَاتِ مُعَلَّلَا

٣١ - أَبُو عُمَرَ الدُّورِي وَصَالِحُهُمْ أَبُو ... شُعَيْبٍ هُوَ السُّوسِيُّ عَنْهُ تَقَبَّلَا

٣٢ - وَأَمَّا دِمَشْقُ الشَّامِ دَارُ ابْنِ عَامِرٍ ... فَتْلِكَ بِعَبْدِ اللهِ طَابَتْ مُحَلَّلَا

٣٣ - هِشَامٌ وَعَبْدُ اللهِ وَهْوَ انْتِسَابُهُ ... لِذَكْوَانَ بِالإِسْنَادِ عَنْهُ تَنَقَّلَا

٣٤ - وَبِالْكُوفَةِ الْغَرَّاءِ مِنْهُمْ ثَلاَتَةٌ ... أَذَاعُوا فَقَدْ ضَاعَتْ شَذاً وَقَرَنْفُلَا

٣٥ - فَأَمَّا أَبُو بَكْرٍ وَعَاصِمٌ اسْمُهُ ... فَشُعْبَةُ رَاوِيهِ المُبَرِّزُ أَفْضَلَا

٣٦ - وَذَاكَ ابْنُ عَيَّاشٍ أَبُو بَكْرٍ الرِّضَا ... وَحَفْصٌ وَبِاْلإتْقَانِ كانَ مُفضَّلَا

٣٧ - وَحَمْزَةُ مَا أَزْكاهُ مِنْ مُتَوَرِّعٍ ... إِمَاماً صَبُوراً لِلقُرانِ مُرَتِّلَا

ص4 – (مقدمة)

٣٨ - رَوَى خَلَفٌ عَنْهُ وَخَلاَّدٌ الَّذِي ... رَوَاهُ سُلَيْمٌ مُتْقِناً وَمُحَصَّلَا

٣٩ - وَأَمَّا عَلِيٌّ فَالْكِسَائِيُّ نَعْتُهُ ... لِمَا كانَ في الإِحْرَامِ فِيهِ تَسَرْبَلَا

٤٠ - رَوَى لَيْثُهُمْ عَنْهُ أَبُو الْحَارِثِ الرِّضاَ ... وَحَفْصٌ هُوَ الدُّورِيْ وَفيِ الذِّكْرِ قَدْ خَلَا

٤١ - أَبُو عَمْرِهِمْ والْيحْصَبِيُّ ابْنُ عَامِرٍ ... صَرِيحٌ وَبَاقِيهِمْ أَحَاطَ بِهِ الْوَلَا

٤٢ - لَهُمْ طُرُقٌ يُهْدَى بِهَا كُلُّ طَارِقٍ ... وَلاَ طَارِقٌ يُخْشَى بِهاَ مُتَمَحِّلاً

٤٣ - وَهُنَّ الَّلوَاتِي لِلْمُوَاتِي نَصَبْتُهاَ ... مَنَاصِبَ فَانْصَبْ فِي نِصَابِكَ مُفْضِلَا

٤٤ - وَهَا أَنَا ذَا أَسْعَى لَعَلَّ حُرُوفَهُمْ ... يَطُوعُ بِهَا نَظْمُ الْقَوَافِيْ مُسَهِّلَا

٤٥ - جَعَلْتُ أَبَا جَادٍ عَلَى كُلِّ قَارِئٍ ... دَلِيلاً عَلَى المَنْظُومِ أَوَّلَ أَوَّلَا

٤٦ - وَمِنْ بَعْدِ ذِكْرِي الْحَرْفَ أُسْمِي رِجَالَهُ ... مَتَى تَنْقَضِي آتِيكَ بِالْوَاوِ فَيْصَلَا

٤٧ - سِوَى أَحْرُفٍ لاَ رِيبَةٌ فِي اتِّصَالِهَا ... وَبالَّلفْظِ أَسْتَغْنِي عَنِ الْقَيْدِ إِنْ جَلَا

٤٨ - وَرُبَّ مَكاَنٍ كَرَّرَ الْحَرْفَ قَبْلَهَا ... لِمَا عَارِضٍ وَالأَمْرُ لَيْسَ مُهَوِّلاَ

ص5 – (مقدمة)

٤٩ - وَمِنْهُنَّ لِلْكُوفِيِّ ثَاءٌ مُثَلَّتٌ ... وَسِتَّتُهُمْ بِالْخَاءِ لَيْسَ بِأَغْفَلَا

٥٠ - عَنَيْتُ الأُلَى أَثْبَتُّهُمْ بَعْدَ نَافِعٍ ... وَكُوفٍ وَشَامٍ ذَالُهُمْ لَيْسَ مُغْفَلَا

٥١ - وَكُوفٍ مَعَ المَكِّيِّ بِالظَّاءِ مُعْجَماً ... وَكُوفٍ وَبَصْرٍ غَيْنُهُمْ لَيْسَ مُهْمَلَا

٥٢ - وَذُو النَّقْطِ شِينٌ لِلْكِسَائِي وَحَمْزَةٍ ... وَقُلْ فِيهِمَا مَعْ شُعْبَةٍ صُحْبَةٌ تَلَا

٥٣ - صِحَابٌ هَمَا مَعْ حَفْصِهِمْ عَمَّ نَافِعٌ ... وَشَامٍ سَمَا فِي نَافِعٍ وَفَتَى الْعَلَا

٥٤ - وَمَكٍّ وَحَقٌّ فِيهِ وَابْنِ الْعَلاَءِ قُلْ ... وَقُلْ فِيهِمَا وَالْيَحْصُبِي نَفَرٌ حَلَا

٥٥ - وَحِرْمِيٌّ الْمَكِّيُّ فِيهِ وَنَافِعٍ ... وَحِصْنٌ عَنِ الْكُوفِي وَنَافِعِهِمْ عَلَا

٥٦ - وَمَهْماَ أَتَتْ مِنْ قَبْلُ أَوْ بَعْدُ كِلْمَةٌ ... فَكُنْ عِنْدَ شَرْطِي وَاقْضِ بِالْوَاوِ فَيْصَلَا

٥٧ - وَمَا كانَ ذَا ضِدٍّ فَإِنِّي بَضِدِّهِ ... غَنّيٌّ فَزَاحِمْ بِالذَّكاءِ لِتَفْضُلَا

٥٨ - كَمَدٍّ وَإِثْبَاتٍ وَفَتْحٍ وَمُدْغَمٍ ... وَهَمْزٍ وَنَقْلٍ وَاخْتِلاَسٍ تَحَصَّلَا

٥٩ - وَجَزْمٍ وَتَذْكِيرٍ وَغَيْبٍ وَخِفَّةٍ ... وَجَمْعٍ وَتَنْوِينٍ وَتَحْرِيكٍ اْعَمِلَا

٦٠ - وَحَيْثُ جَرَى التَّحْرِيكُ غَيْرَ مُقَيَّدٍ ... هُوَ الْفَتْحُ وَالإِسْكانُ آخَاهُ مَنْزِلَا

٦١ - وَآخَيْتُ بَيْنَ النُّونِ وَالْيَا وَفَتْحِهِمْ ... وَكَسْرٍ وَبَيْنَ النَّصْبِ وَالخَفْضِ مُنْزِلَا

ص6 – (مقدمة)

٦٢ - وَحَيْثُ أَقُولُ الضَّمُّ وَالرَّفْعُ سَاكِتا ... فَغَيْرُهُمُ بِالْفَتْحِ وَالنَّصْبِ أَقْبَلَا

٦٣ - وَفي الرَّفْعِ وَالتَّذْكِيرِ وَالْغَيْبِ جُمْلَةٌ ... عَلَى لَفْظِهَا أَطْلَقْتُ مَنْ قَيَّدَ الْعُلَا

٦٤ - وَقبْلَ وبَعْدَ الْحَرْفِ آتِي بِكُلِّ مَا ... رَمَزْتُ بِهِ فِي الْجَمْعِ إِذْ لَيْسَ مُشْكِلاَ

٦٥ - وَسَوْفَ أُسَمِّي حَيْثُ يَسْمَحُ نَظْمُهُ ... بِهِ مُوضِحاً جِيْداً مُعَمًّا وَمُخْوَلَا

٦٦ - وَمَنْ كانَ ذَا بَابٍ لَهُ فِيهِ مَذْهَبٌ ... فَلاَ بُدَّ أَنْ يُسْمَى فَيُدْرَى وَيُعْقَلَا

٦٧ - أَهَلَّتْ فَلَبَّتْهَا المَعَانِي لُبَابُهاَ ... وَصُغْتُ بِهَا مَا سَاغَ عَذْباً مُسَلْسَلَا

٦٨ - وَفي يُسْرِهَا التَّيْسِيرُ رُمْتُ اخْتَصَارَهُ ... فَأَجْنَتْ بِعَوْنِ اللهِ مِنْهُ مُؤَمَّلَا

٦٩ - وَأَلْفَافُهَا زَادَتْ بِنَشْرِ فَوَائِدٍ ... فَلَفَّتْ حَيَاءً وَجْهَهَا أَنْ تُفَضَّلَا

٧٠ - وَسَمَّيْتُهاَ "حِرْزَ الأَمَانِيْ" تَيَمُّنا ... وَوَجْهَ التَّهانِي فَاهْنِهِ مُتَقبِّلَا

٧١ - وَنَادَيْتُ أللَّهُمَّ يَا خَيْرَ سَامِعٍ ... أَعِذْنِي مِنَ التَّسْمِيعِ قَوْلاً وَمِفْعَلَا

٧٢ - إِلَيكَ يَدِي مِنْكَ الأَيَادِي تَمُدُّهَا ... أَجِرْنِي فَلاَ أَجْرِي بِجَوْرٍ قَأَخْطَلَا

٧٣ - أَمِينَ وَأَمْناً لِلأَمِينِ بِسِرِّهَا ... وَإنْ عَثَرَتْ فَهْوَ الأَمُونُ تَحَمُّلَا

٧٤ - أَقُولُ لِحُرٍ وَالْمُرُوءةُ مَرْؤُهَا ... لإخْوَتِهِ الْمِرْآةُ ذُو النُّورِ مِكْحَلَا

ص7 – (مقدمة)

٧٥ - أَخي أَيُّهَا الْمُجْتَازُ نَظْمِي بِبَابِهِ ... يُنَادَى عَلَيْهِ كَاسِدَ السُّوْقِ أَجْمِلَا

٧٦ - وَظُنَّ بِهِ خَيْراً وَسَامِحْ نَسِيجَهُ ... بِالاِغْضاَءِ وَالْحُسْنَى وَإِنْ كانَ هَلْهَلَا

٧٧ - وَسَلِّمْ لإِحْدَى الْحُسْنَيَيْنِ إِصَابَةٌ ... وَالاُخْرَى اجْتِهادٌ رَامَ صَوْباً فَأَمْحَلَا

٧٨ - وَإِنْ كانَ خَرْقُ فَادَّرِكْهُ بِفَضْلَةٍ ... مِنَ الْحِلْمِ ولْيُصْلِحْهُ مَنْ جَادَ مِقْوَلَا

٧٩ - وَقُلْ صَادِقًا لَوْلاَ الْوِئَامُ وَرُوحُهُ ... لَطاَحَ الأَنَامُ الْكُلُّ فِي الْخُلْفِ وَالْقِلَا

٨٠ - وَعِشْ سَالِماً صَدْراً وَعَنْ غِيبَةٍ فَغِبْ ... تُحَضَّرْ حِظَارَ الْقُدْسِ أَنْقَى مُغَسَّلاَ

٨١ - وَهذَا زَمَانُ الصَّبْرِ مَنْ لَكَ بِالَّتِي ... كَقَبْضٍ عَلَى جَمْرٍ فَتَنْجُو مِنَ الْبلَا

٨٢ - وَلَوْ أَنَّ عَيْناً سَاعَدتْ لتَوَكَّفَتْ ... سَحَائِبُهَا بِالدَّمْعِ دِيْماً وَهُطَّلَا

٨٣ - وَلكِنَّها عَنْ قَسْوَةِ الْقَلْبِ قَحْطُهاَ ... فَيَا ضَيْعَةَ الأَعْمَارِ تَمْشِى سَبَهْلَلَا

٨٤ - بِنَفسِي مَنِ اسْتَهْدَىَ إلَى اللهِ وَحْدَهُ ... وَكانَ لَهُ الْقُرْآنُ شِرْباً وَمَغْسَلَا

٨٥ - وَطَابَتْ عَلَيْهِ أَرْضُهُ فَتفَتَّقَتْ ... بِكُلِّ عَبِيرٍ حِينَ أَصْبَحَ مُخْضَلَا

٨٦ - فَطُوْبَى لَهُ وَالشَّوْقُ يَبْعَثُ هَمُّهُ ... وَزَنْدُ الأَسَى يَهْتَاجُ فِي الْقَلْبِ مُشْعِلَا

٨٧ - هُوَ المُجْتَبَى يَغْدُو عَلَى النَّاسِ كُلِّهِمْ ... قَرِيباً غَرِيباً مُسْتَمَالاً مُؤَمَّلَا

* * *
''',
      ),
      _MotonSection(
        title: 'باب الإستعاذة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''٨٨ - يَعُدُّ جَمِيعَ النَّاسِ مَوْلىً لأَنَّهُمْ ... عَلَى مَا قَضَاهُ اللهُ يُجْرُونَ أَفْعُلَا

٨٩ - يَرَى نَفْسَهُ بِالذَّمِّ أَوْلَى لأَنَّهَا ... عَلَى المَجْدِ لَمْ تَلْعقْ مِنَ الصَّبْرِ وَالْأَلَا

٩٠ - وَقَدْ قِيلَ كُنْ كَالْكَلْبِ يُقْصِيهِ ... أَهْلُهُ وَمَا يَأْتَلِي فِي نُصْحِهِمْ مُتَبَذِّلَا

٩١ - لَعَلَّ إِلهَ الْعَرْشِ يَا إِخْوَتِي يَقِي ... جَمَاعَتَنَا كُلَّ المَكاَرِهِ هُوَّلَا

٩٢ - وَيَجْعَلُنَا مِمَّنْ يَكُونُ كِتاَبُهُ ... شَفِيعاً لَهُمْ إِذْ مَا نَسُوْهُ فَيمْحَلَا

٩٣ - وَبِاللهِ حَوْلِى وَاعْتِصَامِي وَقُوَّتِى ... وَمَالِيَ إِلاَّ سِتْرُهُ مُتَجَلِّلَا

٩٤ - فَيَا رَبِّ أَنْتَ اللهُ حَسْبِي وَعُدَّتِي ... عَلَيْكَ اعْتِمَادِي ضَارِعاً مُتَوَكِّلَا

* * *

٩٥ - إِذَا مَا أَرَدْتَ الدَّهْرَ تَقْرَأُ فَاسْتَعِذْ ... جِهَاراً مِنَ الشَّيْطَانِ بِاللهِ مُسْجَلاَ

٩٦ - عَلَى مَا أَتَى فِي النَّحْلِ يُسْراً ... وَإِنْ تَزِدْ لِرَبِّكَ تَنْزِيهاً فَلَسْتَ مُجَهَّلَا

٩٧ - وَقَدْ ذَكَرُوا لَفْظَ الرَّسُولِ فَلَمْ يَزِدْ ... وَلَوْ صَحَّ هذَا النَّقْلُ لَمْ يُبْقِ مُجْمَلَا

٩٨ - وَفِيهِ مَقَالٌ فِي الأُصُولِ فُرُوعُهُ ... فَلاَ تَعْدُ مِنْهَا بَاسِقاً وَمُظَلِّلَا

٩٩ - وَإِخْفَاؤُهُ فَصْلٌ أَبَاهُ وَعُاَتُنَا ... وَكَمْ مِنْ فَتىً كالْمَهْدَوِي فِيهِ أَعْمَلَا

* * *''',
      ),
      _MotonSection(
        title: 'باب البسملة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''١٠٠ - وَبَسْمَلَ بَيْنَ السُّورَتَيْنِ بِسُنَّةٍ ... رِجَالٌ نَمَوْهاَ دِرْيَةً وَتَحَمُّلَا

١٠١ - وَوَصْلُكَ بَيْنَ السُّورَتَيْنِ فَصَاحَةٌ ... وَصِلْ وَاسْكُتَنْ كُلٌّ جَلاَيَاهُ حَصَّلَا

١٠٢ - وَلاَ نَصَّ كَلاَّ حُبَّ وجْهٌ ذَكَرْتُهُ ... وَفِيهاَ خِلاَفٌ جِيدُهُ وَاضِحُ الطُّلَا

١٠٣ - وسَكْتُهُمُ الْمُخْتَارُ دُونَ تَنَفُّسٍ ... وَبَعْضُهُمُ فِي الأَرْبِعِ الزُّهْرِ بَسْمَلَا

١٠٤ - لَهُمْ دُونَ نَصٍّ وَهْوَ فِيهِنَّ سَاكِتٌ ... لِحَمْزَةَ فَافْهَمْهُ وَلَيْسَ مُخَذَّلَا

١٠٥ - وَمَهْمَا تَصِلْهَا أَوْ بَدَأْتَ بَرَاءَةً ... لِتَنْزِيْلِهاَ بالسَّيْفِ لَسْتَ مُبَسْمِلَا

١٠٦ - وَلاَ بُدَّ مِنْهاَ فِي ابْتِدَائِكَ سُورَةً ... سِوَاهاَ وَفي الأَجْزَاءِ خَيَّرَ مَنْ تَلَا

١٠٧ - وَمَهْمَا تَصِلْهَا مَعْ أَوَاخِرِ سُورَةٍ فَلاَ تَقِفَنَّ الدَّهْرَ فِيهاَ فَتَثْقُلَا

* * *
''',
      ),
      _MotonSection(
        title: 'سورة أم القرآن',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''١٠٨ - وَمَالِكِ يَوْمِ الدِّينِ رَاوِيهِ نَاَصِرٌ ... وَعَنْدَ سِرَاطٍ وَالسِّرَاطَ لِ قُنْبُلَا

١٠٩ - بِحَيْثُ أَتَى وَالصَّادُ زَاياً اشِمَّهَا ... لَدَى خَلَفٍ وَاشْمِمْ لِخَلاَّدِ الاَوَّلَا

١١٠ - عَلَيْهِمْ إِلَيْهِمْ حَمْزَةٌ وَلَدَيْهِموُ ... جَمِيعاً بِضَمِّ الْهاءِ وَقْفاً وَمَوْصِلاَ

١١١ - وَصِلْ ضَمَّ مِيمِ الْجَمْعِ قَبْلَ مُحَرَّكٍ ... دِرَاكاً وَقاَلُونٌ بِتَخْيِيرِهِ جَلَا''',
      ),
      _MotonSection(
        title: 'باب الإدغام الكبير',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''١١٢ - وَمِنْ قَبْلِ هَمْزِ الْقَطْعِ صِلْهَا لِوَرْشِهِمْ ... وَأَسْكَنَهاَ الْبَاقُونَ بَعْدُ لِتَكْمُلَا

١١٣ - وَمِنْ دُونِ وَصْلٍ ضَمُّهَا قَبْلَ سَاكِنٍ ... لِكُلٍ وَبَعْدَ الْهَاءِ كَسْرُ فَتَى الْعَلَا

١١٤ - مَعَ الْكَسْرِ قَبْلَ الْهَا أَوِ الْيَاءِ سَاكِناً ... وَفي الْوَصْلِ كَسْرُ الْهَاءِ بالضَّمِّ شَمْلَلَا

١١٥ - كَمَا بِهِمُ الأَسْبَابُ ثُمَّ عَلَيْهِمُ الْـ ... قِتَالُ وَقِفْ لِلْكُلِّ بِالْكَسْرِ مُكْمِلَا

* * *

بَابُ الإدْغَامِ الْكَبِيرِ (٤٢)

١١٦ - وَدُونَكَ الاُِدْغَامَ الْكَبِيرَ وَقُطْبُهُ ... أَبُو عَمْرٍو الْبَصْرِيُّ فِيهِ تَحَفَّلَا

١١٧ - فَفِي كِلْمَةٍ عَنْهُ مَنَاسِككُّمْ وَمَا ... سَلَككُّمْ وَبَاقِي الْبَابِ لَيْسَ مُعَوَّلَا

١١٨ - وَمَا كَانَ مِنْ مِثْلَيْنِ فِي كِلْمَتَيْهِمَا ... فَلاَ بُدَّ مِنْ إدْغَامِ مَا كانَ أَوَّلَا

١١٩ - كَيَعْلَمُ مَا فِيهِ هُدًى وَطُبِعْ عَلَى ... قُلُوبِهِمُ وَالْعَفْوَ وَأْمُرْ تَمَثَّلَا

١٢٠ - إِذَا لَمْ يَكُنْ تَا مُخْبِرٍ أَوْ مُخَاطَبٍ ... أوِ الْمُكْتَسِي تنْوِينَهُ أَوْ مُثَقَّلَا

١٢١ - كَكُنْتُ تُرَاباً أَنْتَ تُكْرِهُ وَاسِعٌ ... عَلِيمٌ وَأَيْضاً تَمَّ مِيقاَتُ مُثِّلَا

١٢٢ - وَقَدْ أَظْهَرُوا فِي الْكَافِ يَحْزُنْكَ كُفْرُهُ ... إِذِ النُّونُ تُخْفَى قَبْلَهَا لِتُجَمَّلَا

١٢٣ - وَعِنْدَهُمُ الْوَجْهَانِ في كُلِّ مَوْضِعٍ ... تَسَمَّى لِأَجْلِ الْحَذْفِ فِيهِ مُعَلَّلَا

ص11 – باب إدغام الحرفين المتقاربين في كلمة وفي كلمتين

١٢٤ - كَيَبْتَغِ مَجْزُوماً وَإِنْ يَكُ كاذِبا ... وَيَخْلُ لَكُمْ عَنْ عَالِمٍ طَيِّبِ الْخَلَا

١٢٥ - وَيَا قَوْمِ مَالِي ثُمَّ يَا قَوْمِ مَنْ بِلاَ ... خِلاَفٍ عَلَى الْإِدْغَامِ لاَ شَكَّ أُرْسِلَا

١٢٦ - وَإِظْهَارُ قَوْمٍ آلَ لُوطٍ لِكَوْنِهِ ... قَلِيلَ حُرُوفٍ رَدَّه مَنُْ تَنَبَّلَا

١٢٧ - بِإِدْغاَمِ لَكَ كَيْدًا وَلَوْ حَجَّ مُظْهِرٌ ... بِإِعْلاَلِ ثَانِيهِ إِذَا صَحَّ لاَعْتَلَا

١٢٨ - فَإِبْدَالُهُ مِنْ هَمْزَةٍ هَاءٌ اَصْلُهَا ... وَقَدْ قَالَ بَعْضُ النَّاسِ مِنْ وَاوٍ ابْدِلَا

١٢٩ - وَوَاوَ هُوَ الْمَضْمومُ هَاءً َكَهُو وَمَنْ ... فَأَدْغِمْ وَمَنْ يُظْهِرْ فَبِالْمَدِّ عَلَّلَا

١٣٠ - وَيَأْتِيَ يَوْمٌ أَدْغَمُوهُ وَنَحْوَهُ ... وَلاَ فَرْقَ يُنْجِي مَنْ عَلَى الْمَدِّ عَوَّلَا

١٣١ - وَقَبْلَ يَئِسْنَ الْيَاءُ في الَّلاءِ عَارِضٌ ... سُكُونًا أَوَ اصْلاً فَهُوَ يُظْهِرُ مُسْهِلَا''',
      ),
      _MotonSection(
        title: 'باب إدغام الحرفين المتقاربين في كلمة وفي كلمتين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''

١٣٢ - وَإِنْ كِلْمَةٌ حَرْفَانِ فِيهَا تَقَارَبَا ... فإِدْغَامُهُ لِلْقَافِ في الْكافِ مُجْتَلَا

١٣٣ - وَهذَا إِذَا مَا قَبْلَهُ مُتَحَرِّكٌ ... مُبِينٌ وَبَعْدَ الْكافِ مِيمٌ تَخَلَّلَا

١٣٤ - كَيَرْزُقُكُمْ وَاثقَكُّمُوا وَخَلَقكُّمُو ... وَمِيثَاقَكُمْ أَظْهِرْ وَنَرْزُقُكَ انْجَلَا

١٣٥ - وَاِدْغَامُ ذِي التَّحْرِيمِ طَلَّقَكُنَّ قُلْ ... أَحَقُّ وَبِالتَّأْنِيثِ وَالْجَمْعِ أُثْقِلَا

١٣٦ - وَمَهْماَ يَكُونَا كِلْمَتَيْنِ فَمُدْغِمٌ ... أَوَائِلَ كِلْمِ الْبَيْتِ بَعْدُ عَلَى الْوِلَا

ص12 – باب إدغام الحرفين المتقاربين في كلمة وفي كلمتين
١٣٧ - شِفَا لَمْ تَضِقْ نَفْسًا بِهَا رُمْ دَوَا ضنٍ ... ثَوَى كانَ ذَا حُسْنٍ سَأَى مِنْهُ قَدْ جَلَا

١٣٨ - إِذَا لَمْ يُنَوَّنْ أَوْ يَكُنْ تَا مُخَاطَبٍ ... وَمَا لَيْسَ مَجْزُومًا وَلاَ مُتَثَقِّلَا

١٣٩ - فَزُحْزِحْ عَنِ النَّارِ الَّذِي حَاهُ مُدْغَمٌ ... وَفي الْكاَفِ قَافٌ وَهْوَ في الْقَافِ أُدْخِلَا

١٤٠ - خَلَقْ كُلَّ شَيْءٍ لَكْ قُصُوراً وأُظْهِرَا ... إِذَا سَكَنَ الْحَرْفُ الَّذِي قَبْلُ أُقْبِلاَ

١٤١ - وَفي ذِي المَعَارِجِ تَعْرُجُ الْجِيمُ مُدْغَمٌ ... وَمِنْ قَبْلُ أَخْرَج شَّطْأَهُ قَدْ تَثَقَّلَا

١٤٢ - وَعِنْدَ سَبِيلاً شِينُ ذِي الْعَرْشِ مُدْغَمٌ ... وَضَادَ لِبَعْضِ شَأْنِهِمْ مُدْغَمًا تَلَا

١٤٣ - وَفي زُوِّجَتْ سِينُ النُّفُوسِ وَمُدْغَمٌ ... لَهُ الرَّاْسُ شَيْبًا بِاخْتِلاَفٍ تَوَصَّلَا

١٤٤ - وَلِلدَّالِ كِلْمٌ تُرْبُ سَهْلٍ ذَكَا شَذاً ... ضَفَا ثَمَّ زُهْدٌ صِدْقُهُ ظَاهِرٌ جلَا

١٤٥ - وَلَمْ تُدَّغَمْ مَفْتُوحَةً بَعْدَ سَاكِنٍ ... بِحَرْفٍ بِغَيْرِ التَّاءِ فَاعْلَمْهُ وَاعْمَلَا

١٤٦ - وَفِي عَشْرِهَا وَالطَّاءِ تُدْغَمُ تَاؤُهَا ... وَفي أَحْرُفٍ وَجْهَانِ عَنْهُ تَهَلَّلَا

١٤٧ - فَمَعْ حُمِّلُوا التَّوْرَاةَ ثُمَّ الزَّكَاةَ قُلْ ... وَقُلْ آتِ ذَا الْ وَلْتَأْتِ طَائِفَةٌ عَلَا

١٤٨ - وَفي جِئْتِ شَيْئًا أَظْهَرُوا لِخِطَابِهِ ... وَنُقْصَانِهِ وَالْكَسْرُ الاِدْغَامَ سَهَّلَا

ص13 – باب هاء الكناية
١٤٩ - وَفي خَمْسَةٍ وَهْيَ الأَوائِلُ ثَاؤُهَا ... وَفي الصَّادِ ثُمَّ السِّينِ ذَالٌ تَدَخَّلَا

١٥٠ - وَفي الَّلامِ رَاءٌ وَهْيَ في الرَّا وَأُظْهِرَا ... إِذا انْفَتَحَا بَعدَ المُسَكَّنِ مُنْرَلَا

١٥١ - سِوَى قالَ ثُمَّ النُّونُ تُدْغَمُ فِيهِمَا ... عَلَى إِثْرِ تَحْرِيكٍ سِوَى نَحْنُ مُسْجَلَا

١٥٢ - وَتُسْكُنُ عَنْهُ الْمِيمُ مِنْ قَبْلِ بَائِهَا ... عَلَى إِثْرِ تَحْرِيكٍ فَتَخْفَى تَنَزُّلَا

١٥٣ - وَفي مَنْ يَشَاءُ با يُعَذِّبُ حَيْثُمَا ... أَتَى مُدْغَمٌ فَادْرِ الأُصُولَ لِتَأْصُلَا

١٥٤ - وَلاَ يَمْنَعُ الإِدْغامُ إِذْ هُوَ عَارِضٌ ... إِمَالَةَ كَالأَبْرَارِ وَالنَّارِ أَثْقِلَا

١٥٥ - وَأَشْمِمْ وَرُمْ فِي غَيْرِ بَاءٍ وَمِيمِهَا ... مَعَ الْبَاءِ أَوْ مِيمٍ وَكُنْ مُتَأَمِّلاَ

١٥٦ - وَإِدْغَامُ حَرْفٍ قَبْلَهُ صَحَّ سَاكِنٌ ... عَسِيرٌ وَبِالإِخْفَاءِ طَبَّقَ مَفْصِلَا

١٥٧ - خُذِ الْعَفْوَ وَأْمُرْ ثُمَّ مِنْ بَعْدِ ظُلْمِهِ ... وَفي المَهْدِ ثُمَّ الخُلْدِ وَالْعِلْمِ فَاشْمُلَا

* * *''',
      ),
      _MotonSection(
        title: 'باب هاء الكناية',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ولم يصلوا ها مضمر قبل ساكن
وما قبله التحريك للكل وصلا
وما قبله التسكين لابن كثيرهم
وفيه مهانا معه حفص أخو ولا
وسكن يؤده مع نوله ونصله
ونؤته منها فاعتبر صافيا حلا
وعنهم وعن حفص فألقه ويتقه
حمى صفوة قوم بخلف وأنهلا
وقل بسكون القاف والقصر حفصهم
ويأته لدى طه بالإسكان يجتلا
وفي الكل قصر الهاء بأن لسانه
بخلف وفي طه بوجهين بجلا
وإسكان يرضه يمنه لبس طيب
بخلفهما والقصر فاذكره نوفلا
له الرحب والزلزال خيرا يره بها
وشرا يره حرفيه سكن ليسهلا
وعى نفر أرجئه بالهمز ساكنا
وفي الهاء ضم لف دعواه حرملا
وأسكن نصيرا فاز واكسر لغيرهم
وصلها جوادا دون ريب لتوصلا''',
      ),
      _MotonSection(
        title: 'باب المد والقصر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''إذا ألف أو ياؤها بعد كسرة
أو الواو عن ضم لقي الهمز طولا
فإن ينفصل فالقصر بادره طالبا
بخلفهما يرويك درا ومخضلا
كجيء وعن سوء وشاء اتصاله
و مفصوله في أمها أمره إل
وما بعد همز ثابت أو مغير
فقصر وقد يروى لورش مطولا
ووسطه قوم كآمن هؤلاء
ءآلهة آتى للإيمان مثلا
سوى ياء إسرائيل أوبعد ساكن
صحيح كقرآن ومسئولا اسألا
وما بعد همز الوصل ايت وبعضهم
يؤاخذكم الآن مستفهما تلا
وعادا الأولى وابن غلبون طاهر
بقصر جميع الباب قال وقولا
وعن كلهم بالمد ما قبل ساكن
وعند سكون الوقف وجهان أصلا
ومد له عند الفواتح مشبعا
وفي عين الوجهان والطول فضلا
وفي نحو طه القصر إذ ليس ساكن
وما في ألف من حرف مد فيمطلا
وإن تسكن اليا بين فتح وهمزة
بكلمة أو واو فوجهان جملا
بطول وقصر وصل ورش ووقفه
وعند سكون الوقف للكل أعملا
وعنهم سقوط المد فيه وورشهم
يوافقهم في حيث لا همز مدخلا
وفي واو سوآت خلاف لورشهم
وعن كل الموءودة اقصر وموئلا''',
      ),
      _MotonSection(
        title: 'باب الهمزتين من كلمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وتسهيل أخرى همزتين بكلمة
سما وبذات الفتح خلف لتجملا
وقل ألفا عن أهل مصر تبدلت
لورش وفي بغداد يروى مسهلا
وحققها في فصلت صحبة ءأع
جمي والأولى أسقطن لتسهلا
وهمزة أذهبتم في الأحقاف شفعت
بأخرى كما دامت وصالا موصلا
وفي نون في أن كان شفع حمزة
وشعبة أيضا والدمشقي مسهلا
وفي آل عمران عن ابن كثير هم
يشفع أن يؤتى إلى ما تسهلا
وطه وفي الأعراف والشعرا بها
ءآمنتم للكل ثالثا أبدلا
وحقق ثان صحبة ولقنبل
بإسقاطه الأولى بطه تقبلا
وفي كلها حفص وأبدل قنبل
في الأعراف منها الواو والملك موصلا
وإن همز وصل بين لام مسكن
وهمزة الاستفهام فامدده مبدلا
فلكل ذا أولى ويقصره الذي
يسهل عن كل كالآن مثلا
ولا مد بين الهمزتين هنا ولا
بحيث ثلاث يتفقن تنزلا
وأضرب جمع الهمزتين ثلاثة
ءأنذرتهم أم لم أئنا اءنزلا
ومدك قبل الفتح والكسر حجة
بها لذ وقبل الكسر خلف له ولا
وفي سبعة لا خلف عنه بمريم
وفي حرفي الأعراف والشعرا العلا
أئنك آئفكا معا فوق صادها
وفي فصلت حرف وبالخلف سهلا
وآئمة بالخلف قد مد وحده
وسهل سما وصفا وفي النحو أبدلا
ومدك قبل الضم لبى حبيبه
بخلفهما برا وجاء ليفصلا
وفي آل عمران رووا لهشامهم
كحفص وفي الباقي كقالون واعتلا''',
      ),
      _MotonSection(
        title: 'باب الهمزتين من كلمتين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وأسقط الاولى في اتفاقهما معا
إذا كانتا من كلمتين فتى العلا
كجا أمرنا من السما إن أوليا
أولئك أنواع اتفاق تجملا
وقالون والبزي في الفتح وافقا
وفي غيره كاليا وكالواو سهلا
وبالسوء إلا أبدلا ثم أدغما
وفيه خلاف عنهما ليس مقفلا
والاخرى كمد عند ورش وقنبل
وقد قيل محض المد عنها تبدلا
وفي هؤلاء إن والبغا إن لورشهم
بياء خفيف الكسر بعضهم تلا
وإن حرف مد قبل همز مغير
يجز قصره والمد ما زال أعدلا
وتسهيل الأخرى في اختلافهما سما
تفيء إلى مع جاء أمة أنزلا
نشاء أصبنا والسماء أو ائتنا
فنوعان قل كاليا وكالواو سهلا
ونوعان منها أبد لا منها وقل
يشاء إلى كالياء أقيس معدلا
وعن أكثر القراء تبدل واوها
وكل بهمز الكل يبدا مفصلا
والإبدال محض والمسهل بين ما
هو الهمز والحرف الذي منه أشكلا''',
      ),
      _MotonSection(
        title: 'باب الهمز المفرد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''إذا سكنت فاء من الفعل همزة
فورش يريها حرف مد مبدلا
سوى جملة الإيواء والواو عنه
تفتح إثر الضم نحو مؤجلا
ويبدل للسوسي كل مسكن
من الهمز مدا غير مجزوم أهملا
تسؤ ونشأ ست وعشر يشأ ومع
يهيىء وننسأها ينبأ تكملا
وهيىء وأنبئهم ونبيء بأربع
وأرجئ معا واقرأ ثلاثا فحصلا
وتؤوي وتؤويه أخف بهمزه
ورئيا بترك الهمز يشبه الأمتلا
ومؤصدة أوصدت يشبه كله
تخيره أهل الأداء معللا
وبارئكم بالهمز حال سكونه
وقال ابن غلبون بياء تبدلا
ووالاه في بئر وفي بئس ورشهم
وفي الذئب ورش والكسائي فأبدلا
وفي لؤلوء في العرف والنكر شعبة
ويالتكلم الدوري والإبدال يجتلا
وورش لئلا والنسيء بيائه
وأدغم في ياء النسي فثقلا
وإبدال أخرى الهمزتين لكلهم
إذا سكنت عزم كآدم أوهلا''',
      ),
      _MotonSection(
        title: 'باب نقل حركة الهمزة إلى الساكن قبلها',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحرك لورش كل ساكن آخر
صحيح بشكل الهمز وأحذفه مسهلا
وعن حمزة في الوقف خلف وعنده
روى خلف في الوصل سكتا مقللا
ويسكت في شيء وشيئا وبعضهم
لدى اللام للتعريف عن حمزة تلا
وشيء وشيئا لم يزد ولنافع
لدى يونس الان الآن بالنقل نقلا
وقل عادا الأولى بإسكان لامه
وتنوينه بالكسر كاسيه ظللا
وأدغم باقيهم وبالنقل وصلهم
وبدؤهمو والبدء بالأصل فضلا
لقالون والبصري وتهمز واوه
لقالون حال النقل بدءا وموصلا
وتبدا بهمز الوصل في النقل كله
وإن كنت معتدا بعارضه فلا
ونقل ردا عن نافع وكتابيه
بالإسكان عن ورش أصح تقبلا''',
      ),
      _MotonSection(
        title: 'باب وقف حمزة وهشام على الهمز',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحمزة عند الوقف سهل همزة
إذا كان وسطا أو تطرف منزلا
فأبدله عنه حرف مد مسكنا
ومن قبله تحريكه قد تنزلا
وحرك به ما قبله متسكنا
وأسقطه حتى يرجع اللفظ أسهلا
سوى أنه من بعد ما ألف جرى
يسهله مهما توسط مدخلا
ويبدله مهما تطرف مثله
ويقصر أو يمضي على المد أطولا
ويدغم فيه الواو والياء مبدلا
إذا زيدتا من قبل حتى يفصلا
ويسمع بعد الكسر والضم همزه
لدى فتحه ياء وواوا محولا
وفي غير هذا بين بين ومثله
يقول هشام ما تطرف مسهلا
ورئيا على إظهاره وإدغامه
وبعض بكسر الها لياء تحولا
كقولك أنبئهم ونبئهم وقد
رووا أنه بالخط كان مسهلا
ففي اليا يلي والواو والحذف رسمه
والأخفش بعد الكسر ذا الضم أبدلا
بياء وعنه الواو في عكسه ومن
حكى فيهما كاليا وكالواو أعضلا
ومستهزءون الحذف فيه ونحوه
وضم وكسر قبل قيل وأخملا
وما فيه يلفى واسطا بزوائد
دخلن عليه فيه وجهان أعملا
كما ها ويا واللام والبا ونحوها
ولامات تعريف لمن قد تأملا
وأشمم ورم فيما سوى متبدل
بها حرف مد واعرف الباب محفلا
وما واو اصلي تسكن قبله
أو اليا فعن بعض بالإدغام حملا
وما قبله التحريك أو ألف محر
ركا طرفا فالبعض بالروم سهلا
ومن لم يرم واعتد محضا سكونه
وألحق مفتوحا فقد شذ موغلا
وفي الهمز أنحاء وعند نحاته
يضيء سناه كلما اسود أليلا''',
      ),
      _MotonSection(
        title: 'باب الإظهار والإدغام',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''سأذكر ألفاظا تليها حروفها
بالإظهار والإدغام تروى وتجتلا
فدونك إذ في بيتها وحروفها
وما بعد بالتقييد قده مذللا
سأسمي وبعد الواو تسمو حروف من
تسمى على سيما تروق مقبلا
وفي دال قد أيضا وتاء مؤنث
وفي هل وبل فاحتل بذهنك أحيلا
ذكر ذال إذ
نعم إذ تمشت زينب صال دلها
سمي جمال واصلا من توصلا
فإظهارها أجرى دوام نسيمها
وأظهر ريا قوله واصف جلا
وأدغم ضنكا واصل توم دره
وأدغم مولى وجده دائم ولا
ذكر دال قد
وقد سحبت ذيلا ضفا ظل زرنب
جلته صباه شائقا ومعللا
فأظهرها نجم بدا دل واضحا
وأدغم ورش ضر ظمآن وامتلا
وأدغم مرو واكف ضير ذابل
زوى ظله وغر تسداه كلكلا
وفي حرف زينا خلاف ومظهر
هشام بصاد حرفه متحملا
ذكر تاء التأنيث
وأبدت سنا ثغر صفت زرق ظلمه
جمعن ورودا باردا عطر الطلا
فإظهاره در نمته بدوره
وأدغم ورش ظافرا ومخولا
وأظهر كهف وافر سيب جوده
زكي وفي عصرة ومحللا
وأظهر راويه هشام لهدمت
وفي وجبت خلف ابن ذكوان يفتلا
ذكر لام هل وبل
ألا بل وهل تروي ثنا ظعن زينب
سمير نواها طلح ضر ومبتلا
فأدغمها راو وأدغم فاضل
وقور ثناه سر تيما وقد حلا
وبل في النسا خلادهم بخلافه
وفي هل ترى الإدغام حب وحملا
وأظهر لدى واع نبيل ضمانه
وفي الرعد هل واستوف لا زاجرا هلا''',
      ),
      _MotonSection(
        title: 'باب اتفاقهم في إدغام إذ وقد وتاء التأنيث وهل وبل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ولا خلف في الإدغام إذ ذل ظالم
وقد تيمت دعد وسيما تبتلا
وقامت تريه دمية طيب وصفها
وقل بل وهل راها لبيب ويعقلا
وما أول المثلين فيه مسكن
فلا بد من إدغامه متمثلا''',
      ),
      _MotonSection(
        title: 'باب حروف قربت مخارجها',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وإدغام باء الجزم في الفاء قد رسا
حميدا وخير في يتب قاصدا ولا
ومع جزمه يفعل بذلك سلموا
ونخسف بهم راعوا وشذا تثقلا
وعذت على إدغام ونبذتها
شواهد حماد وأورثتمو حلا
له شرعه والراء جزما بلامها
كواصبر لحكم طال بالخلف يذبلا
وياسين أظهر عن فتى حقه بدا
ونون وفيه الخلف عن ورشهم خلا
وحرمي نصر صاد مريم من يرد
ثواب لبثت الفرد والجمع وصلا
وطاسين عند الميم فاز اتخذتمو
أخذتم وفي الإفراد عاشر دغفلا
وفي اركب هدى بر قريب بخلفهم
كما ضاع جا يلهث له دار جهلا
وقالون ذو خلف وفي البقرة فقل
يعذب دنا بالخلف جودا ومو بلا''',
      ),
      _MotonSection(
        title: 'باب أحكام النون الساكنة والتنوين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وكلهم التنوين والنون أدغموا
بلا غنة في اللام والرا ليجملا
وكل بينموا أدغموا مع غنة
وفي الواو واليا دونها خلف تلا
وعندهما للكل أظهر بكلمة
مخافة أشباه المضاعف أثقلا
وعند حروف الحلق للكل أظهرا
ألا هاج حكم عم خاليه غفلا
وقلبهما ميما لدى البا وأخفيا
على غنة عند البواقي ليكملا''',
      ),
      _MotonSection(
        title: 'باب الفتح والإمالة وبين اللفظين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحمزة منهم والكسائي بعده
أمالا ذوات الياء حيث تأصلا
وتثنية الأسماء تكشفها وإن
رددت إليك الفعل صادفت منهلا
هدى واشتراه والهوى وهداهم
وفي ألف التأنيث في الكل ميلا
وكيف جرت فعلى ففيها وجودها
وإن ضم أو يفتح فعالى فحصلا
وفي اسم في الاستفهام أنى وفي متى
معا وعسى أيضا أمالا وقل بلى
وما رسموا بالياء غير لدى وما
زكى وإلى من بعد حتى وقل على
وكل ثلاثي يزيد فإنه
ممال كزكاها وأنجى مع ابتلى
ولكن أحيا عنهما بعد واوه
وفيما سواه للكسائي ميلا
ورءياي والرءيا ومرضات كيفما
أتى وخطايا مثله متقبلا
ومحياهمو أيضا وحق تقاته
وفي قد هداني ليس أمرك مشكلا
وفي الكهف أنساني ومن قبل جاء من
عصاني وأوصاني بمريم يجتلى
وفيها وفي طس آتاني الذي
أذعت به حتى تضوع مندلا
وحرف تلاها مع طحاها وفي سجى
وحرف دحاها وهي وبالواو تبتلى
وأما ضحاها والضحى والربا مع الـ
قوى فأمالاها وبالواو تختلى
ورؤياك مع مثواي عنه لحفصهم
ومحياي مشكاة هداي قد انجلى
ومما أمالاه أواخر آي ما
بطه وآي النجم كي تتعدلا
وفي الشمس والأعلى وفي الليل والضحى
وفي اقرأ وفي والنازعات تميلا
ومن تحتها ثم القيامة ثم في الـ
معارج يا منهال أفلحت منهلا
رمى صحبة أعمى في الإسراء ثانيا
سوى وسدى في الوقف عنهم تسبلا
وراء تراءى فاز في شعرائه
وأعمى في الاسرا حكم صحبة أولا
وما بعد راء شاع حكما وحفصهم
يوالي بمجراها وفي هود أنزلا
نأى شرع يمن باختلاف وشعبة
في الاسرا وهم والنون ضؤء سنا تلا
إناه له شاف وقل أو كلاهما
شفا ولكسر أولياء تميلا
وذو الراء ورش بين بين وفي أرا
كهم وذوات اليا له الخلف جملا
ولكن رءوس الآي قد فتحها
له غير ما ها فيه فاحضر مكملا
وكيف أتت فعلى وآخر آي ما
تقدم للبصري سوى راهما اعتلى
ويا ويلتى أنى وياحسرتى طووا
وعن غيره قسها ويا أسفى العلا
وكيف الثلاثي غير زاغت بماضي
أمل خاب خافوا طاب ضاقت فتجملا
وحاق وزاغوا جاء شاء وزاد فز
وجاء ابن ذكوان وفي سثاء ميلا
فزادهم الأولى وفي الغير خلفه
وقل صحبه بل ران واصحب معدلا
وفي ألفات قبل راطرف أتت
بكسرأمل تدعى حميدا وتقبلا
ومع كافرين الكافرين بيائه
وهار روى مرو بخلف صدحلا
بدر وجبارين وابحار تمموا
وورش جميع الباب كان مقللا
وهذان عنه باختلاف ومعه في الـ
ـبوار وفي القهار حمزة قللا
وإضجاع ذي راءين حج رواته
كالأبرار والتقليل جادل فيصلا
وأضجاع أنصارى تميم وسارعو
نسارع والباري وبارئكم تلا
وآذانهم طغيانهم ويسارعو
ن آذاننا عنه الجواري تمثلا
يواري أواري في العقود بخلفه
ضعافا وحرفا النمل آتيك قولا
بخلف ضممناه مشارب لا مع
وآنية في هل أتاك لأعدلا
وفي الكافرون عابدون وعابد
وخلفهم في الناس في الجر حصلا
حمارك والمحراب إكراههن
والحمار وفي الإكرام عمران مثلا
وكل بخلف لابن ذكوان غير ما
يجر من المحراب فأعلم لتعملا
ولا يمنع الإسكان في الوقف عارضا
إمالة ما للكسر في الوصل ميلا
وقبل سكون قف بما في أصولهم
وذو الراء فيه الخلف في الوصل يجتلى
كموسى الهدى عيسى بن مريم والقرى
اللتي مع ذكرى الدار فافهم محصلا
وقد فخموا التنوين وقفا ورققوا
وتفخيمهم في النصب أجمع أشملا
مسمى ومولى رفعه مع جره
ومنصوبه غزى وتترا تزيلا''',
      ),
      _MotonSection(
        title: 'باب مذهب الكسائي في إمالة هاء التأنيث في الوقف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفي هاء تأنيث الوقوف وقبلها
ممال الكسائي غير عشر ليعدلا
ويجمعها حق ضغاط عص خظا
وأكهر بعد الياء يسكن ميلا
أو لكسر والإسكان ليس بحاجز
ويضعف بعد الفتح والضم أرجلا
لعبره مائه وجهه وليكه وبعضهم
سوى ألف عند الكسائي ميلا''',
      ),
      _MotonSection(
        title: 'باب مذاهبهم في الراءات',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ورقق ورش كل راء وقبلها
مسكنة ياء أو الكسر موصلا
ولم ير فصلا ساكنا بعد كسرة
سوى حرف الاستعلا سوى الخا فكملا
وفخمها في الاعجمي وفي إرم
وتكريرها حتى يرى متعدلا
وتفخيمه ذكرا وسترا وبابه
لدى جلة الأصحاب أعمر أرحلا
في شرر عنه يرقق كلهم
وحيران بالتفخيم بعض تقبلا
وفي الراء عن ورش سوى ما ذكرته
مذاهب شذت في الأداء توقلا
ولا بد من ترقيقها بعد كسرة
إذا سكنت يا صاح للسبعة الملا
وما حرف الاستعلاء بعد فراؤه
لكلهم التفخيم فيها تذللا
ويجمعها قظ خص ضغط وخلفهم
بفرق جرى بين المشايخ سلسلا
وما بعد كسر عارض أو مفصل
ففخم فهذا حكمه متبذلا
وما بعده كسر أو اليا فما لهم
بترقيقه نص وثيق فيمثلا
وما لقياس في القراءة مدخل
فدونك ما فيه الرضا متكفلا
وترقيقها مكسورة عند وصلهم
وتفخيمها في الوقف أجمع أشملا
ولكنها في وقفهم مع غيرها
ترقق بعد الكسر أو ما تميلا
أو الياء تأتي بالسكون ورومهم
كما وصلهم فابل الذكاء مصقلا
وفيما عدا هذا الذي قد وصفته
على الأصل بالتفخيم كن متعملا''',
      ),
      _MotonSection(
        title: 'باب اللامات',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وغلظ ورش فتح لام لصادها
أو الطاء أو للظاء قبل تنزلا
إذا فتحت أو سكنت كصلاتهم
ومطلع أيضا ثم ظل ويوصلا
وفي طال خلف مع فصالا وعندما
يسكن وقفا والمفخم فضلا
وحكم ذوات الياء منها كهذه
وعند رءوس الآي ترقيقها اعتلا
وكل لدى اسم الله من بعد كسرة
يرققها حتى يروق مرتلا
كما فخموه بعد فتح وضمة
فتم نظام الشمل وصلا وفيصلا''',
      ),
      _MotonSection(
        title: 'باب الوقف على أواخر الكلم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''والإسكان أصل الوقف وهو اشتقاقه
من الوقف عن تحريك حرف تعزلا
وعند أبي عمرو وكوفيهم به
من الروم والإشمام سمت تجملا
وأكثر أعلام القران يراهما
لسائرهم أولى العلائق مطولا
ورومك إسماع المحرك واقفا
بصوت خفي كل دان تنولا
والاشمام إطباق الشفاه بعيد ما
يسكن لا صوت هناك فيصحلا
وفعلهما في الضم والرفع وارد
ورومك عند الكسر والجر وصلا
ولم يره في الفتح والنصب قارئ
وعند إمام النحو في الكل أعملا
وما نوع التحريك إلا للازم
بناء وإعرابا غدا متنقلا
وفي هاء تأنيث وميم الجميع قل
وعارض شكل لم يكونا ليدخلا
وفي الهاء للإضمار قوم أبوهما
ومن قبله ضم أو الكسر مثلا
أو اما هما واو وياء وبعضهم
يرى لهما في كل حال محللا''',
      ),
      _MotonSection(
        title: 'باب الوقف على مرسوم الخط',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وكوفيهم والمازني ونافع
عنوا باتباع الخط في وقف الابتلا
ولابن كثير يرتضى وابن عامر
وما اختلفوا فيه حر أن يفصلا
إذا كتبت بالتاء هاء مؤنث
فبالهاء قف حقا رضى ومعولا
وفي اللات مع مرضات مع ذات بهجة
ولات رضى هيهات هاديه رفلا
وقف يا أبه كفؤا دنا وكأين
الوقوف بنون وهو بالياء حصلا
ومال لدى الفرقان والكهف والنسا
وسال على ما حج والخلف رتلا
ويا أيها فوق الدخان وأيها
لدى النور والرحمن رافقن حملا
وفي الها على الإتباع ضم ابن عامر
لدى الوصل والمرسوم فيهن أخيلا
وقف ويكأنه ويكأن برسمه
وبالياء قف رفقا وبالكاف حللا
وأيا بأيا ما شفا وسواهما
بما وبوادي النمل باليا سنا تلا
وفيمه وممه قف وعمه لمه بمه
بخلف عن البزي وادفع مُجَهِّلا''',
      ),
      _MotonSection(
        title: 'باب مذاهبهم في ياءات الإضافة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وليست بلام الفعل ياء إضافة
وما هي من نفس الأصول فتشكلا
ولكنها كالهاء والكاف كل ما
تليه يرى للهاء والكاف مدخلا
وفي مائتي ياء وعشر منيفة
وثنتين خلف القوم أحكيه مجملا
فتسعون مع همز بفتح وتسعها
سما فتحها إلا مواضع هملا
فأرني وتفتني اتبعني سكونها
لكل وترحمني أكن ولقد جلا
ذروني وادعوني اذكروني فتحها
دواء وأوزعني معا جاد هطلا
ليبلوني معه سبيلي لنافع
وعنه وللبصري ثمان تنخلا
بيوسف إني الأولان ولي بها
وضيفي ويسر لي ودوني تمثلا
وياءان في اجعل لي وأربع إذ حمت
هداها ولكني بها اثنان وكلا
وتحتي وقل في هود إني أراكمو
وقل فطرن في هود هاديه أوصلا
ويحزنني حرميهم تعدانني
حشرتني اعمى تأمروني وصلا
أرهطي سما مولى ومالي لوى
لعلي سما كفوا معي نفر العلا
عماد وتحت النمل عندي حسنة
إلى دره بالخلف وافق موهلا
وثنتان مع خمسين مع كسر همزة
بفتح أولي حكم سوى ماتعزلا
بناتي وأنصاري عبادي ولعنتي
وما بعده إن شاء بالفتح أهملا
وفي إخوتي ورش يدي عن أولي حمى
وفي رسلي أصل كسا وافي الملا
وأمي وأجري سكنا دين صحبة
دعاءي وآباءي لكوف تجملا
وحزني وتوفيقي ظلال وكلهم
يصدقني انظرني وأخرتني إلى
وذريتي يدعونني وخطابه
وعشر يليها الهمز بالضم مشكلا
فعن نافع فافتح وأسكن لكلهم
بعهدي وآتوني لتفتح مقفلا
وفي اللام للتعريف أربع عشرة
فإسكانها فاش وعهدي في علا
وقل لعبادي كان شرعا وفي الندا
حمى شاع آياتي كما فاح منزلا
فخمس عبادي اعدد وعهدي أرادني
وربي الذي آتان آياتي الحلا
وأهلكني منها وفي صاد مسني
مع الأنبيا ربي في الاعراف كملا
وسبع بهمز الوصل فردا وفتحهم
أخي مع إني حقه ليتني حلا
ونفسي سما ذكري سما قومي الرضا
حميد هدى بعدي سما صفوه ولا
ومع غير همز في ثلاثين خلفهم
ومحياي جي بالخلف والفتح خولا
وعم علا وجهي وبيتي بنوح عن
لوى وسواه عد أصلا ليحفلا
ومع شركاءي من وراءي دونوا
ولي دين عن هاد بخلف له الحلا
مماتي أتى أرضي صراطي ابن عامر
وفي النمل ما لي دم لمن راق نوفلا
ولي نعجة ما كان لي اثنين مع معي
ثمان علا والظلة الثان عن جلا
ومع تومنوا لي يؤمنوا بي جا ويا
عبادي صف والحذف عن شاكر دلا
وفتح ولي فيها لورش وحفصهم
ومالي في يس سكن فتكملا''',
      ),
      _MotonSection(
        title: 'باب ياءات الزوائد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ودونك ياءات تسمى زوائدا
لأن كن عن خط المصاحف معزلا
وتثبت في الحالين درا لوامعا
بخلف وأولي النمل حمزة كملا
وفي الوصل حماد شكور إمامه
وجملتها ستون واثنان فاعقلا
فيسري إلى الداع الجوار المناد يه
دين يؤتين مع أن تعلمني ولا
وأخرتني الاسرا وتتبعن سما
وفي الكهف نبغي يات في هود رفلا
سما ودعاءي في جنا حلو هديه
وفي اتبعوني أهدكم حقه بلا
وإن ترني عنهم تمدونني سما
فريقا ويدع الداع هاك جنا حلا
وفي الفجر بالوادي دنا جريانه
وفي الوقف بالوجهين وافق قنبلا
وأكرمني معه أهانن إذ هدى
وحذفهما للمازني عد أعدلا
وفي النمل آتاني ويفتح عن أولي
حمى وخلاف الوقف بين حلا علا
ومع كالجواب الباد حق جناهما
وفي المهتد الإسرا وتحت أخو حلا
وفي اتبعن في آل عمران عنهما
وكيدون في الأعراف حج ليحملا
بخلف وتؤتوني يوسف حقه
وفي هود تسألني حواريه جملا
وتخزون فيها حج أشركتمون قد
هدان اتقون يا أولي اخشون مع ولا
وعنه وخافوني ومن يتقي زكا
بيوسف وافى كالصحيح معللا
وفي المتعالي دره والتلاق والت
تناد درا باغيه بالخلف جهلا
ومع دعوة الداعي دعاني حلا جنا
وليسا لقالون عن الغر سبلا
نذيري لورش ثم تردين ترجمون
فاعتزلون ستة نذري جلا
وعيدي ثلاث ينقذون يكذبون
قال نكيري أربع عنه وصلا
فبشر عباد افتح وقف ساكنا يدا
وواتبعوني حج في الزخرف العلا
وفي الكهف تسألني عن الكل ياؤه
على رسمه والحذف بالخلف مثلا
وفي نرتعي خلف زكا وجميعهم
بالاثبات تحت النمل يهديني تلا
فهذي أصول القوم حال اطرادها
أجابت بعون الله فانتظمت حلا
وإني لأرجوه لنظم حروفهم
نفائس أعلاق تنفس عطلا
سأمضي على شرطي وبالله أكتفي
وما خاب ذو جد إذا هو''',
      ),
      _MotonSection(
        title: 'سورة البقرة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وما يخدعون الفتح من قبل ساكن
وبعد ذكا والغير كالحرف أولا
وخفف كوف يكذبون وياؤه
بفتح وللباقين ضم وثقلا
وقيل وغيض ثم جئ يشمها
لدى كسرها ضما رجال لتكملا
وحيل بإشمام وسيق كما رسا
وسيء وسيئت كان راويه أنبلا
وها هو بعد الواو والفا ولامها
وها هي أسكن راضيا باردا حلا
وثم هو رفقا بان والضم غيرهم
وكسر وعن كل يمل هو انجلى
وفي فأزل اللام خفف لحمزة
وزد ألفا من قبله فتكملا
وآدم فارفع ناصبا كلماته
بكسر وللمكي عكس تحولا
ويقبل الاولى أنثوا دون حاجز
وعدنا جميعا دون ما ألف حلا
وإسكان بارئكم ويأمركم له
ويأمرهم أيضا وتأمرهم تلا
وينصركم أيضا ويشعركم وكم
جليل عن الدوري مختلسا جلا
وفيها وفي الأعراف نغفر بنونه
ولا ضم واكسر فاءه حين ظللا
وذكر هنا أصلا وللشام أنثوا
وعن نافع معه في الأعراف وصلا
وجمعا وفردا في النبئ وفي النبوءة
الهمز كل غير نافع أبدلا
وقالون في الأحزاب في للنبي مع
بيوت النبي الياء شدد مبدلا
وفي الصابئين الهمز والصابؤن خذ
وهزؤا وكفؤا في السواكن فصلا
وضم لباقيهم وحمزة وقفه
بواو وحفص واقفا ثم موصلا
وبالغيب عما تعملون هنا دنا
وغيبك في الثاني إلى صفوه دلا
خطيئته التوحيد عن غير نافع
ولا يعبدون الغيب شايع دخللا
وقل حسنا شكرا وحسنا بضمه
وساكنه الباقون واحسن مقولا
وتظاهرون الظاء خفف ثابتا
وعنهم لدى التحريم أيضا تحللا
وحمزة أسرى في أسارى وضمهم
تفادوهمو والمد إذ راق نفلا
وحيث أتاك القدس إسكان داله
دواء وللباقين بالضم أرسلا
وينزل خففه وتنزل مثله
وننزل حق وهو في الحجر ثقلا
وخفف للبصري بسبحان والذي
في الأنعام للمكي على أن ينزلا
ومنزلها التخفيف حق شفاؤه
وخفف عنهم ينزل الغيث مسجلا
وجبريل فتح الجيم والرا وبعدها
وعى همزة مكسورة صحبة ولا
بحيث أتى والياء يحذف شعبة
ومكيهم في الجيم بالفتح وكلا
ودع ياء ميكائيل والهمز قبله
على حجة والياء يحذف أجملا
ولكن خفيف والشياطين رفعه
كما شرطوا والعكس نحو سما العلا
وننسخ به ضم وكسر كفى وننـ
ـسها مثله من غير همز ذكت إلى
عليم وقالوا الواو الاولى سقوطها
وكن فيكون النصب في الرفع كفلا
وفي آل عمران في الاولى ومريم
وفي الطول عنه وهو باللفظ أعملا
وفي النحل مع يس بالعطف نصبه
كفى راويا وانقاد معناه يعملا
وتسأل ضموا التاء واللام حركوا
برفع خلودا وهو من بعيد نفي لا
وفيها وفي نص النساء ثلاثة
أواخر إبراهام لاح وجملا
ومع آخر الأنعام حرفا براءة
أخيرا وتحت الرعد حرف تنزلا
وفي مريم والنحل خمسة أحرف
وآخر ما في العنكبوت منزلا
وفي النجم والشورى وفي الذاريات
والحديد ويروي في امتحانه الاولا
ووجهان فيه لابن ذكوان ههنا
وواتخذوا بالفتح عم وأوغلا
وأرنا وأرني ساكنا الكسر دم يدا
وفي فصلت يروي صفا دره كلا
وأخفاهما طلق وخف ابن عامر
فامتعه أوصى بوصى كما اعتلا
وفي أم يقولون الخطاب كما علا
شفا ورءوف قصر صحبته حلا
وخاطب عما يعملون كما شفا
ولام موليها على الفتح كملا
وفي يعملون الغيب حل وساكن
بحرفيه يطوع وفي الطاء ثقلا
وفي التاء ياء شاع والريح وحدا
وفي الكهف معها والشريعة وصلا
وفي النمل والأعراف والروم ثانيا
وفاطر دم شكرا وفي الحجر فصلا
وفي سورة الشورى ومن تحت رعده
خصوص وفي الفرقان زاكيه هللا
وأي خطاب بعد عم ولو ترى
وفي إذ يرون الياء بالضم كللا
وحيث أتى خطوات الطاء ساكن
وقل ضمه عن زاهد كيف رتلا
وضمك أولى الساكنين لثالث
يضم لزوما كسره في ند حلا
قل ادعوا أو انقص قالت اخرج أن اعبدوا
ومحظورا انظر مع قد استهزئ اعتلا
سوى أو وقل لابن العلا وبكسره
لتنوينه قال ابن ذكوان مقولا
بخلف له في رحمة وخبيثة
ورفعك ليس البر ينصب في علا
ولكن خفيف وارفع البر عم في
هما وموص ثقله صح شلشلا
وفدية نون وارفع الخفض بعد في
طعام لدى غصن دنا وتذللا
مساكين مجموعا وليس منونا
ويفتح منه النون عم وأبجلا
ونقل قران والقران دواؤنا
وفي تكملوا قل شعبة الميم ثقلا
وكسر بيوت والبيوت يضم عن
حمى جلة وجها على الأصل أقبلا
ولا تقتلوهم بعده يقتلوكمو
فإن قتلوكم قصرها شاع وانجلا
وبالرفع نونه فلا رفث ولا
فسوق ولا حقا وزان مجملا
وفتحك سين السلم أصل رضى دنا
وحتى يقول الرفع في اللام أولا
وفي التاء فاضمم وافتح الجيم ترجع
الأمور سما نصا وحيث تنزلا
وإثم كبير شاع بالثا مثلثا
وغيرهما بالباء نقطه اسفلا
قل العفو للبصري رفع وبعده
لأعنتكم بالخلف أحمد سهلا
ويطهرن في الطاء السكون وهاؤه
يضم وخف إذ سما كيف عولا
وضم يخافا فاز والكل أدغموا
تضارر وضم الراء حق وذو جلا
وقصر أتيتم من ربا وأتيتمو
هنا دار وجها ليس إلا مبجلا
معا قدر حرك من صحاب وحيث جا
يضم تمسوهن وامدده شلشلا
وصية ارفع صفو حرميه رضى
ويبصط عنهم غير قنبل اعتلا
وبالسين باقيهم وفي الخلق بصطة
وقل فيهما الوجهان قولا موصلا
يضاعفه ارفع في الحديد وههنا
سما شكره والعين في الكل ثقلا
كما دار واقصر مع مضعفة وقل
عسيتم بكسر السين حيث أتى انجلى
دفاع بها والحج فتح وساكن
وقصر خصوصا غرفة ضم ذو ولا
ولا بيع نونه ولا خلة ولا
شفاعة وارفعهن ذا أسوة تلا
ولا لغو لاتأثيم لا بيع مع ولا
خلال بإبراهيم والطور وصلا
ومد أنا في الوصل مع ضم همزة
وفتح أتى والخلف في الكسر بجلا
وننشزها ذاك وبالراء غيرهم
وصل يتسنه دون هاء شمردلا
وبالوصل قال اعلم مع الجزم شافع
فصرهن ضم الصاد بالكسر فصلا
وجزءا وجزء ضم الإسكان صف وحي
ثما أكلها ذكرا وفي الغير ذو حلا
وفي ربوة في المؤمنين وههنا
على فتح ضم الراء نبهت كفلا
وفي الوصل للبزي شدد تيمموا
وتاء توفى في النسا عنه مجملا
وفي آل عمران له لا تفرقوا
والأنعام فيها فتفرق مثلا
وعند العقود التاء في لا تعاونوا
ويروي ثلاثا في تلقف مثلا
تنزل عنه أربع وتناصرون
نارا تلظى إذ تلقون ثقلا
تكلم مع حرفي تولوا بهودها
وفي نورها والإمتحان وبعد لا
في الأنفال أيضا ثم فيها تنازعوا
تبرجن في الأحزاب مع أن تبدلا
وفي التوبة الغراء قل هل تربصو
ن عنه وجمع الساكنين هنا انجلى
تميز يروي ثم حرف تخيرون
عنه تلهى قبله الهاء وصلا
وفي الحجرات التاء في لتعارفوا
وبعد ولا حرفان من قبله جلا
وكنتم تمنون الذي مع تفكهون
عنه على وجهين فافهم محصلا
نعما معا في النون فتح كما شفا
وإخفاء كسر العين صيغ به حلا
ويا ونكفر عن كرام وجزمه
أتى شافيا والغير بالرفع وكلا
ويحسب كسر السين مستقبلا سما
رضاه ولم يلزم قياسا مؤصلا
وقل فأذنوا بالمد واكسر فتى صفا
وميسرة بالضم في السين أصلا
وتصدقوا خف نما ترجعون قل
بضم وفتح عن سوى ولد العلا
وفي أن تضل الكسر فاز وخففوا
فتذكر حقا وارفع الرا فتعدلا
تجارة انصب رفعه في النسا ثوى
وحاضرة معها هنا عاصم تلا
وحق رهان ضم كسر وفتحة
وقصر ويغفر مع يعذب سما العلا
شذا الجزم والتوحيد في وكتابه
شريف وفي التحريم جمع حمى علا
وبيتي وعهدي فاذكروني مضافها
وربي وبي مني وإني معا حلا''',
      ),
      _MotonSection(
        title: 'سورة آل عمران',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وإضجاعك التوراة ما رد حسنه
وقلل في وجود وبالخلف بللا
وفي تغلبون الغيب مع تحشرون في
رضا وترون الغيب خص وخللا
ورضوان اضمم غير ثاني العقود كسره
صح إن الدين بالفتح رفلا
وفي يقتلون الثان قال يقاتلو
ن حمزة وهو الحبر ساد مقتلا
وفي بلد ميت مع الميت خففوا
صفا نفرا والميتة الخف خولا
وميتا لدى الأنعام والحجرات خذ
وما لم يمت للكل جاء مثقلا
وكفلها الكوفي ثقيلا وسكنوا
وضعت وضموا ساكنا صح كفلا
وقل زكريا دون همز جميعه
صحاب ورفع غير شعبة الاولا
وذكر فناداه وأضجعه شاهدا
ومن بعد أن الله يكسر في كلا
مع الكهف والإسراء يبشركم سما
نعم ضم حرك واكسر الضم أثقلا
نعم عم في الشورى وفي التوبة اعكسوا
لحمزة مع كاف مع الحجر أولا
نعلمه بالياء نص أئمة
وبالكسر أني أخلق أعتاد أفصلا
وفي طائرا طيرا بها وعقودها
خصوصا وياء في نوفيهمو علا
ولا ألف في ها هأنتم زكا جنا
وسهل أخا حمد وكم مبدل جلا
وفي هائه التنبيه من ثابت هدى
وإبداله من همزة زان جملا
ويحتمل الوجهين عن غيرهم وكم
وجيه به الوجهين للكل حملا
ويقصر في التنبيه ذو القصر مذهبا
وذو البدل الوجهان عنه مسهلا
وضم وحرك تعملون الكتاب مع
مشددة من بعد بالكسر ذللا
ورفع ولا يأمركمو روحه سما
وبالتاء آتينا مع الضم خولا
وكسر لما فيه وبالغيب ترجعو
ن عاد وفي تبغون حاكيه عولا
وبالكسر حج البيت عن شاهد وغيب
ما تفعلوا لن تكفروه لهم تلا
يضركم بكسر الضاد مع جزم رائه
سما ويضم الغير والراء ثقلا
وفيما هنا قل منزلين ومنزلو
ن لليحصبي في العنكبوت مثقلا
وحق نصير كسر واو مسومي
ن قل سارعوا لا واو قبل كما انجلى
وقرح بضم القاف والقرح صحبه
ومع مد كائن كسر همزته دلا
ولا ياء مكسورا وقاتل بعده
يمد وفتح الضم والكسر ذو ولا
وحرك عين الرعب ضما كما رسا
ورعبا ويغشى أنثوا شائعا تلا
وقل كله لله بالرفع حامدا
بما يعملون الغيب شايع دخللا
ومتم ومتنا مت في ضم كسرها
صفا نفر وردا وحفص هنا اجتلا
وبالغيب عنه تجمعون وضم في
يغل وفتح الضم إذ شاع كفلا
بما قتلوا التشديد لبى وبعده
وفي الحج للشامي والآخر كملا
دراك وقد قالا في الأنعام قتلوا
وبالخلف غيبا يحسبن له ولا
وأن اكسروا رفقا ويحزن غير الان
بياء بضم واكسر الضم أحفلا
وخاطب حرفا يحسبن فخذ وقل
بما يعملون الغيب حق وذو ملا
يميز مع الأنفال فاكسر سكونه
وشدده بعد الفتح والضم شلشلا
سنكتب ياء ضم مع فتح ضمه
وقتل ارفعوا مع يا نقول فيكملا
وبالزبر الشامي كذا رسمهم وبال
كتاب هشام واكشف الرسم مجملا
صفا حق غيب يكتمون يبيننـ
ـن لا تحسبن الغيب كيف سما اعتلا
وحقا بضم البا فلا يحسبنهم
وغيب وفيه العطف أو جاء مبدلا
هنا قاتلوا أخر شفاء وبعد في
براءة أخر يقتلون شمردلا
وياءاتها وجهي وإني كلاهما
ومني واجعل لي وأنصاري الملا''',
      ),
      _MotonSection(
        title: 'سورة النساء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وكوفيهم تساءلون مخففا
وحمزة والأرحام بالخفض جملا
وقصر قياما عم يصلون ضم كم
صفا نافع بالرفع واحدة جلا
ويوصي بفتح الصاد صح كما دنا
ووافق حفص في الأخير مجملا
وفي أم مع في أمها فلأمه
لدى الوصل ضم الهمز بالكسر شمللا
وفي أمهات النحل والنور والزمر
مع النجم شاف واكسر الميم فيصلا
وندخله نون مع طلاق وفوق مع
نكفر نعذب معه في الفتح إذ كلا
وهذان هاتين اللذان اللذين قل
يشدد للمكي فذانك دم حلا
وضم هنا كرها وعند براءة
شهاب وفي الأحقاف ثبت معقلا
وفي الكل فافتح يا مبينة دنا
صحيحا وكسر الجمع كم شرفا علا
وفي محصنات فاكسر الصاد راويا
وفي المحصنات اكسر له غير أولا
وضم وكسر في أحل صحابه
وجوه وفي أحصن عن نفر العلا
مع الحج ضموا مدخلا خصه وسل
فسل حركوا بالنقل راشده دلا
وفي عاقدت قصر ثوى ومع الحدي
ـد فتح سكون البخل والضم شمللا
وفي حسنه حرمي رفع وضمهم
تسوى نما حقا وعم مثقلا
ولامستم اقصر تحتها وبها شفا
ورفع قليل منهم النصب كللا
وأنث يكن عن دارم تظلمون غي
ـب شهد دنا إدغام بيت في حلا
وإشمام صاد ساكن قبل داله
كأصدق زايا شاع وارتاح أشملا
وفيها وتحت الفتح قل فتثبتوا
من الثبت والغير البيان تبدلا
وعم فتى قصر السلام مؤخرا
وغير أولي بالرفع في حق نهشلا
ونؤتيه باليا في حماه وضم يد
خلون وفتح الضم حق صرى حلا
وفي مريم والطول الأول عنهم
وفي الثان دم صفوا وفي فاطر حلا
ويصالحا فضمم وسكن مخففا
مع القصر واكسر لامه ثابتا تلا
وتلووا بحذف الواو الاولى ولامه
فضم سكونا لست فيه مجهلا
ونزل فتح الضم والكسر حصنه
وأنزل عنهم عاصم بعد نزلا
ويا سوف نؤتيهم عزيز وحمزة
سيوتيهم في الدرك كوف تحملا
بالإسكان تعدوا سكنوه وخففوا
خصوصا وأخفى العين قالون مسهلا
وفي الانبيا ضم الزبور وههنا
زبورا وفي الإسرا لحمزة أسجلا''',
      ),
      _MotonSection(
        title: 'سورة المائدة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وسكن معا شنآن صح كلاهما
وفي كسر أن صدوكم حامد دلا
مع القصر شدد ياء قاسية شفا
وأرجلكم بالنصب عم رضا علا
وفي رسلنا مع رسلكم ثم رسلهم
وفي سبلنا في الضم الإسكان حصلا
وفي كلمات السحت عم نهى فتى
وكيف أتى أذن به نافع تلا
ورحما سوى الشامي ونذرا صحابهم
حموه ونكرا شرع حق له علا
ونكر دنا والعين فارفع وعطفها
رضى والجروح ارفع رضى نفر ملا
وحمزة وليحكم بكسر ونصبه
يحركه تبغون خاطب كملا
وقبل يقول الواو غصن ورافع
سوى ابن العلا من يرتدد عم مرسلا
وحرك بالإدغام للغير داله
وبالخفض والكفار راويه حصلا
وبا عبد اضمم واخفض التاء بعد فز
رسالته اجمع واكسر التا كما اعتلا
صفا وتكون الرفع حج شهوده
وعقدتم التخفيف من صحبه ولا
وفي العين فامدد مقسطا فجزاء نو
ونوا مثل ما في خفضه الرفع ثملا
وكفارة نون طعام برفع خف
ضه دم غنى واقصر قياما له ملا
وضم استحق افتح لحفص وكسره
وفي الأوليان الأولين فطب صلا
وضم الغيوب يكسران عيونا الـ
ـعيون شيوخا دانه صحبه ملا
جيوب منير دون شك وساحر
بسحر بها مع هود والصف شمللا
وخاطب في هل يستطيع رواته
وربك رفع الباء بالنصب رتلا
ويوم برفع خذ وإني ثلاثها
ولي ويدي أمي مضافاتها العلا''',
      ),
      _MotonSection(
        title: 'سورة الأنعام',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وصحبة يصرف فتح ضم وراؤه
بكسر وذكر لم يكن شاع وانجلا
وفتنتهم بالرفع عن دين كامل
وبا ربنا بالنصب شرف وصلا
نكذب نصب الرفع فاز عليمه
وفي ونكون انصبه في كسبه علا
وللدار حذف اللام الاخرى ابن عامر
والآخرة المرفوع بالخفض وكلا
وعم علا لا يعقلون وتحتها
خطابا وقل في يوسف عم نيطلا
وياسين من أصل ولا يكذبونك الـ
خفيف أتى رحبا وطاب تأولا
أريت في الاستفهام لا عين راجع
وعن نافع سهل وكم مبدل جلا
إذا فتحت شدد لشام وههنا
فتحنا وفي الأعراف واقتربت كلا
وبالغدوة الشامي بالضم ههنا
وعن ألف واو وفي الكهف وصلا
وإن بفتح عم نصرا وبعدكم
نما يستبين صحبه ذكروا ولا
سبيل برفع خذ ويقض بضم سا
كن مع ضم الكسر شدد وأهملا
نعم دون إلباس وذكر مضجعا
توفاه واستهواه حمزة منسلا
معا خفية في ضمه كسر شعبة
أنجبت للكوفي أنجى تحولا
قل الله ينجيكم يثقل معهم
هشام وشام ينسينك ثقلا
وحرفي رأى كلا أمل مزن صحبة
وفي همزة حسن وفي الراء يجتلا
بخلف وخلف فيهما مع مضمر
مصيب وعن عثمان في الكل قللا
وقبل السكون الرا أمل في صفا يد
بخلف وقل في الهمز خلف يقي صلا
وقف فيه كالأولى ونحو رأت رأوا
رأيت بفتح الكل وقفا وموصلا
وخفف نونا قبل في الله من له
بخلف أتى والخذف لم يك أولا
وفي درجات النون مع يوسف ثوى
ووالليسع الحرفان حرك مثقلا
وسكن شفاء واقتده حذف هائه
شفاء وبالتحريك بالكسر كفلا
ومد بخلف ماج والكل واقف
بإسكانه يذكو عبيرا ومندلا
وتبدونها تخفون مع تجعلونه
على غيبه حقا وينذر صندلا
وبينكم ارفع في صفا نفر وجا
على اقصر وفتح الكسر والرفع ثملا
وعنهم بنصب الليل واكسر بمستقر
ر القاف حقا خرقوا ثقله انجلى
وضمان مع ياسين في ثمر شفا
ودارست حق مده ولقد حلا
وحرك وسكن كافيا واكسر انها
حمى صوبه بالخلف در وأوبلا
وخاطب فيها يؤمنون كما فشا
وصحبه كفؤ في الشريعة وصلا
وكسر وفتح ضم في قبلا حمى
ظهيرا وللكوفي في الكهف وصلا
وقل كلمات دون ما الف ثوى
وفي يونس والطول حاميه ظللا
وشدد حفص منزل وابن عامر وحرم فتح الضم والكسر إذ علا
وفصل إذ ثنى يضلون ضم مع
يضلوا الذي في يونس ثابتا ولا
رسالات فرد وافتحوا دون علة
وضيقا مع الفرقان حرك مثقلا
بكسر سوى المكي ورا حرجا هنا
على كسرها إلف صفا وتوسلا
ويصعد خف ساكن دم ومده
صحيح وخف العين داوم صندلا
ونحشر مع ثان بيونس وهو في
سبا مع نقول اليا في الاربع عملا
وخاطب شام يعملون ومن تكو
ن فيها وتحت النمل ذكره شلشلا
مكانات مد النون في الكل شعبة
بزعمهم الحرفان بالضم رتلا
وزين في ضم وكسر ورفع قتـ
ـل أولادهم بالنصب شاميهم تلا
ويخفض عنه الرفع في شركاؤهم
وفي مصحف الشامين بالياء مثلا
ومفعوله بين المضافين فاصل
ولم يلف غير الظرف في الشعر فيصلا
كلله در اليوم من لامها فلا
تلم من مليمي النحو إلا مجهلا
ومع رسمه زج القلوص أبي مزا
دة الأخفش النحوي أنشد مجملا
وإن يكن أنث كفؤ صدق وميتة
دنا كافيا وافتح حصاد كذي حلا
نما وسكون المعز حصن وأنثوا يكون كما في دينهم ميتة كلا
وتذكرون الكل خف على شذا
وأن اكسروا شرعا وبالخف كملا
ويأتيهم شاف مع النحل فارقوا
مع الروم مداة خفيفا وعدلا
وكسر وفتح خف في قيما ذكا
ويا آتها وجهي مماتي مقبلا
وربي صراطي ثم إني ثلاثة
ومحياي والإسكان صح تحملا''',
      ),
      _MotonSection(
        title: 'سورة الأعراف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وتذكرون الغيب زد قبل تائه
كريما وخف الذال كم شرفا علا
مع الزخرف اعكس تخرجون بفتحة
وضم وأولى الروم شافية مثلا
بخلف مضى في الروم لا يخرجون في
رضا ولباس الرفع في حق نهشلا
وخالصة أصل ولا يعملون قل
لشعبة في الثاني ويفتح شمللا
وخفف شفا حكما وما الواو دع كفى
وحيث نعم بالكسر في العين رتلا
وأن لعنة التخفيف والرفع نصه
سما ما خلا البزي وفي النور أوصلا
ويغشي بها والرعد ثقل صحبة
ووالشمس مع عطف الثلاثة كملا
وفي النحل معه في الأخيرين حفصهم
ونشرا سكون الضم في الكل ذللا
وفي النون فتح الضم شاف وعاصم روى نونه بالباء نقطة اسفلا
ورا من آله غيره خفض رفعه
بكل رسا والخف أبلغكم حلا
مع أحقافها والواو زد بعد مفسديـ
ـن كفؤا وبالإخبار إنكم علا
ألا وعلى الحرمي إن لنا هنا
وأو أمن الإسكان حرميه كلا
علي على خصوا وفي ساحر بها
ويونس سحار شفا وتسلسلا
وفي الكل تلقف خف حفص وضم في
سنقتل واكسر ضمه متثقلا
وحرك ذكا حسن وفي يقتلون خذ
معا يعرشون الكسر ضم كذي صلا
وفي يعكفون الضم يكسر شافيا
وأنجى بحذف الياء والنون كفلا
ودكاء لا تنوين وامداده هامزا
شفا وعن الكوفي في الكهف وصلا
وجمع رسالاتي حمته ذكوره
وفي الرشد حرك وافتح الضم شلشلا
وفي الكهف حسناه وضم حليهم
بكسر شفا واف والاتباع ذو حلا
وخاطب يرحمنا ويغفر لنا شذا
ويا ربنا رفع لغيرهما انجلا
وميم ابن أم اكسر معا كفؤ صحبة
وآصارهم بالجمع والمد كللا
خطيئاتكم وحده عنه ورفعه
كما ألفوا والغير بالكسر عدلا
ولكن خطايا حج فيها ونوحها
ومعذرة رفع سوى حفصهم تلا
وبيس بياء أم والهمز كهفه
ومثل رئيس غير هذين عولا
وبيئس اسكن بين فتحين صادقا
بخلف وخفف يمسكون صفا ولا
ويقصر ذريات مع فتح تائه
وفي الطور في الثاني ظهير تحملا
وياسين دم غصنا ويكسر رفع أو
ول الطور للبصري وبالمد كم حلا
يقولوا معا غيب حميد وحيث يل
حدون بفتح الضم والكسر فصلا
وفي النحل والاه الكسائي وجزمهم
يذرهم شفا والياء غصن تهدلا
وحرك وضم الكسر وامداده هامزا
ولا نون شركا عن شذا نفر ملا
ولا يتبعوكم خف مع فتح بائه
ويتبعهم في الظلة احتل واعتلا
وقل طائف طيف رضى حقه ويا
يمدون فاضمم واكسر الضم أعدلا
وربي معي بعدي وإني كلاهما
ذعذابي آياتي مضافاتها العلا''',
      ),
      _MotonSection(
        title: 'سورة الأنفال',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفي مردفين الدال يفتح نافع
وعن قنبل يروى وليس معولا
ويغشي سما خفا وفي ضمه افتحوا
وفي الكسر حقا والنعاس ارفعوا ولا
وتخفيفهم في الأولين هنا ول
كن الله وارفع هاءه شاع كفلا
وموهن بالتخفيف ذاع وفيه لم
ينون لحفص كيد بالخفض عولا
وبعد وإن الفتح عم علا وفي
هما العدوة اكسر حقا الضم واعدلا
ومن حيي اكسر مظهرا إذ صفا هدى
وإذ يتوفى أنثوه له ملا
وبالغيب فيها تحسبن كما فشا
عميما وقل في النور فاشيه كحلا
وإنهم افتح كافيا واكسروا لشعـ
ـة السلم واكسر في القتال فطب صلا
وثاني يكن غصن وثالثها ثوى
وضعفا بفتح الضم فاشيه نفلا
وفي الروم صف عن خلف فصل وأنث ان
يكون مع الأسرى الأسارى حلا حلا
ولايتهم يتهم بالكسر فز وبكهفه
شفا ومعا إني بياءين أقبلا''',
      ),
      _MotonSection(
        title: 'سورة التوبة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ويكسر لا أيمان عند ابن عامر
ووحد حق مسجد الله الاولا
عشيراتكم بالجمع صدق ونونوا
عزير رضا نص وبالكسر وكلا
يضاهون ضم الهاء يكسر عاصم
وزد همزة مضمومة عنه واعقلا
يضل بضم الياء مع فتح ضاده
صحاب ولم يخشوا هناك مضللا
وان تقبل التذكير شاع وصاله
ورحمة المرفوع بالخفض فاقبلا
ويعف بنون دون ضم وفاؤه
يضم تعذب تاه بالنون وصلا
وفي ذاله كسر وطائفة بنصـ
ـب مرفوعه عن عاصم كله اعتلا
وحق بضم السوء مع ثان فتحها
وتحريك ورش قربة ضمه جلا
ومن تحتها المكي يجر وزاد من
صلاتك وحد وافتح التا شذا علا
ووحد لهم في هود ترجيء همزه
صفا نفر مع مرجؤن وقد حلا
وعم بلا واو الذين وضم في
من اسس مع كسر وبنيانه ولا
وجرف سكون الضم في صفو كامل
تقطع فتح الضم في كامل علا
يزيغ على فصل يرون مخاطب
فشا ومعي فيها بياءين حملا''',
      ),
      _MotonSection(
        title: 'سورة يونس',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وإضجاع را كل الفواتح ذكره
حمى غير حفص طاويا صحبة ولا
وكم صحبة يا كاف والخلف ياسر
ها صف رضى حلوا وتحت جنى حلا
شفا صادقا حم مختار صحبة
وبصر وهم أدرى وبالخلف مثلا
وذو الرا لورش بين بين ونافع
لدى مريم ها يا وحا جيده حلا
نفصل يا حق علا ساحر ظبي
وحيث ضياء وافق الهمز قنبلا
وفي قضي الفتحان مع ألف هنا
وقل أجل المرفوع بالنصب كملا
وقصر ولا هاد بخلف زكا وفي الـ
قيامة لا الأولى وبالحال أولا
وخاطب عما يشركون هنا شذا
وفي الروم والحرفين في النحل أولا
يسيركم قل فيه ينشركم كفى
متاع سوى حفص برفع تحملا
وإسكان قطعا دون ريب وروده
وفي باء تبلو التاء شاع تنزلا
ويالا يهدي اكسر صفيا وهاه نل
وأخفى بنو حمد وخفف شلشلا
ولكن خفيف ورافع الناس عنهما
وخاطب فيها يجمعون له ملا
ويعزب كسر الضم مع سبأ رسا
وأصغر فارفعه وأكبر فيصلا
مع المد قطع السحر حكم تبوءا
بيا وقف حفص لم يصح فيحملا
وتتبعان النون خف مدا وما
ج بالفتح والإسكان قبل مثقلا
وفي أنه اكسر شافيا وبنونه
ونجعل صف والخف ننج رضى علا
وذاك هو الثاني ونفسي ياؤها
وربي مع أجري وإني ولي حلا''',
      ),
      _MotonSection(
        title: 'سورة هود',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وإني لكم بالفتح حق رواته
وباديء بعد الدال بالهمز حللا
ومن كل نون مع قد أفلح عالما
فعميت اضممه وثقل شذا علا
وفي ضم مجراها سواهم وفتح يا
بني هنا نص وفي الكل عولا
وآخر لقمان يواليه أحمد
وسكنه زاك وشيخه الاولا
وفي عمل فتح ورفع ونونوا
وغير ارفعوا إلا الكسائي ذا الملا
وتسألن خف الكهف ظل حمى وها
هنا غصنه وافتح هنا نونه دلا
ويومئذ مع سال فافتح آتى رضا
وفي النمل حصن قبله النون ثملا
ثمود مع الفرقان والعنكبوت لم
ينون على فصل وفي النجم فصلا
نما لثمود نونوا واخفضوا رضى
ويعقوب نصب الرفع عن فاضل كلا
هنا قال سلم كسره وسكونه
وقصر وفوق الطور شاع تنزلا
وفاسر أن اسر الوصل أصل دنا وها
هنا حق إلا امراتك ارفع وأبدلا
وفي سعدوا فاضمم صحابا وسل به
وخف وإن كلا إلى صفوه دلا
وفيها وفي ياسين والطارق العلى
يشدد لما كامل نص فاعتلا
وفي زخرف في نص لسن بخلفه
ويرجع فيه الضم والفتح إذ علا
وخاطب عما يعلمون هنا وآ
خر النمل علما عم وارتاد منزلا
وياآتها عني وإني ثمانيا
وضيفي ولكني ونصحي فاقبلا
شقاقي وتوفيقي ورهطي عدها
ومع فطرن أجري معا تحصي مكملا''',
      ),
      _MotonSection(
        title: 'سورة يوسف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ويا أبت افتح حيث جا لابن عامر
ووحد للمكي آيات الولا
غيابات في الحرفين بالجمع نافع
وتأمننا للكل يخفي مفصلا
وأدغم مع إشمامه البعض عنهم
ونرتع ونلعب ياء حصن تطولا
ويرتع سكون الكسر في العين ذو حمى
وبشراي حذف الياء ثبت وميلا
شفاء وقلل جهبذا وكلاهما
عن ابن العلا والفتح عنه تفضلا
وهيت بكسر أصل كفو وهمزه
لسان وضم التا لوا خلفه دلا
وفي كاف فتح اللام في مخلصا ثوى
وفي المخلصين الكل حصن تجملا
معا وصل حاشا حج دأبا لحفصهم
فحرك وخاطب يعصرون شمردلا
ونكتل بيا شاف وحيث يشاء نو
ن دار وحفظا حافظا شاع عقلا
وفتيته فتيانه عن شذا ورد
بالإخبار في قالوا أئنك دغفلا
وييأس معا واستيأس استيأسوا وتيـ
أسوا اقلب عن البزي بخلف وأبدلا
ويوحى إليهم كسر حاء جميعها
ونو علا يوحي إليه شذا علا
وثاني ننجي احذف وشدد وحركا
كذا نل وخفف كذبوا ثابتا تلا
وأني وإني الخمس ربي بأربع
أراني معا نفسي ليحزنني حلا
وفي إخوتي حزني سبيلي بي ولي
لعلي آباءي أبي فاخش موحلا''',
      ),
      _MotonSection(
        title: 'سورة الرعد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وزرع نخيل غير صنوان اولا
لدى خفضها رفع على حقه طلا
وذكر تسقى عاصم وابن عامر
وقل بعده باليا يفضل شلشلا
وما كرر استفهامه نحو آئذا
أئنا فذو استفهام الكل أولا
سوى نافع في النمل والشام مخبر
سوى النازعات مع إذا وقعت ولا
ودون عناد عم في العنكبوت مخـ
ـبرا وهو في الثاني أتى راشدا ولا
سوى العنكبوت وهو في النمل كن رضا
وزاده نونا إننا عنهما اعتلى
وعم رضا في النازعات وهم على
أصولهم وامدد لوا حافظ بلا
وهاد ووال قف وواق بيائه
وباق دناهل يستوي صحبة تلا
وويثبت في تخفيفه حق ناصر
وفي الكافر الكفار بالجمع ذللا''',
      ),
      _MotonSection(
        title: 'سورة إبراهيم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفي الخفض في الله الذي الرفع عم خا
لق امدده واكسر وارفع لقاف شلشلا
وفي النور واخفض كل فيها والأرض ها
هنا مصرخي اكسر حمزة مجملا
كها وصل اوللساكنين وقطرب
حكاها مع الفقراء مع ولد العلا
وضم كفا حصن يضلوا يضل عن
وأفئدة باليا بخلف له ولا
وفي لتزول الفتح وارفعه راشدا
وما كان لي إني عبادي خذ ملا''',
      ),
      _MotonSection(
        title: 'سورة الحجر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ورب خفيف إذ نما سكرت دنا
تنزل ضم التا لشعبة مثلا
وبالنون فيها واكسر الزاي وانصب الـ
ملائكة المرفوع عن شائد علا
وثقل للمكي نون تبشرو
ن واكسره حرميا وما الحذف أولا
ويقنط معه يقنطون وتقنطوا
وهن بكسر النون رافقن حملا
ومنجوهم خف وفي العنكبوت نن
جين شفا منجوك صحبته دلا
قدرنا بها والنمل صف وعباد مع
بناتي وأني ثم إني فاعقلا''',
      ),
      _MotonSection(
        title: 'سورة النحل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وينبت نون صح يدعون عاصم
وفي شركاي الخلف في الهمز هلهلا
ومن قبل فيهم يكسر النون نافع
معا يتوفاهم لحمزة وصلا
سما كاملا يهدي بضم وفتحة
وخاطب تروا شرعا والاخر في كلا
ورا مفرطون اكسر أضا يتفيؤ الـ
مؤنث للبصري قبل تقبلا
وحق صحاب ضم نسقيكمو معا
لشعبة خاطب يجحدون معللا
وظعنكمو إسكانه ذائع ونج
زين الذين النون داعيه نولا
ملكت وعنه نص الاخفش ياءه
وعنه روى النقاش نونا موهلا
سوى الشام ضموا واكسروا فتنوا لهم
ويكسر في ضيق مع النمل دخللا''',
      ),
      _MotonSection(
        title: 'سورة الإسراء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ويتخذوا غيب حلا ليسوء نو
ن راو وضم الهمز والمد عدلا
سما ويلقاه يضم مشددا
كفى يبلغن امدده واكسر شمردلا
وعن كلهم شدد وفا أف كلها
بفتح دنا كفؤا ونو على اعتلا
وبالفتح والتحريك خطأ مصوب
وحركه المكي ومد وجملا
وخاطب في يسرف شهود وضمنا
بحرفيه بالقسطاس كسر شذ علا
وسيئة في همزه اضمم وهائه
وذكر ولا تنوين ذكرا مكملا
وخفف مع الفرقان واضمم ليذكروا
شفاء وفي الفرقان يذكر فصلا
وفي مريم بالعكس حق شفاؤه
يقولون عن دار وفي الثان نزلا
سما كفله أنث يسبح عن حمى
شفا واكسروا إسكان رجلك عملا
ويخسف حق نونه ويعيدكم
فيغرقكم واثنان يرسل يرسلا
خلافك فافتح مع سكون وقصره
سما صف نآى أخر معا همزه ملا
تفجر في الاولى كتقتل ثابت
وعم ندى كسفا بتحريكه ولا
وفي سبأ حفص مع الشعراء قل
وفي الروم سكن ليس بالخلف مشكلا
وقل قال الأولى كيف دار وضم تا
علمت رضى والياء في ربي انجلى''',
      ),
      _MotonSection(
        title: 'سورة الكهف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وسكتة حفص دون قطع لطيفة
على ألف التنوين في عوجا بلا
وفي نون من راق ومرقدنا ولا
م بل ران والباقون لا سكت موصلا
ومن لدنه في الضم أسكن مشمه
ومن بعده كسران عن شعبة اعتلا
وضم وسكن ثم ضم لغيره
وكلهم في الها على أصله تلا
وقل مرفقا فتح مع الكسر عمه
وتزور للشامي كتحمر وصلا
وتزاور التخفيف في الزاي ثابت
وحرميهم ملئت في اللام ثقلا
بورقكم الإسكان في صفو حلوه
وفيه عن الباقين كسر تأصلا
وحذفك للتنوين من مائة شفا
وتشرك خطاب وهو بالجزم كملا
وفي ثمر ضميه يفتح عاصم
بحرفيه والإسكان في الميم حصلا
ودع ميم خيرا منهما حكم ثابت
وفي الوصل لكنا فمد له ملا
وذكر تكن شاف وفي الحق جره
على رفعه حبر سعيد تأولا
وعقبا سكون الضم نص فتى ويا
نسير وإلى فتحها نفر ملا
وفي النون أنث والجبال برفعهم
ويوم يقول النون حمزة فضلا
لمهلكهم ضموا ومهلك أهله
سوى عاصم والكسر في اللام عولا
وها كسر أنسانيه ضم لحفصهم
ومعه عليه الله في الفتح وصلا
لتغرق فتح الضم والكسر غيبة
وقل أهلها بالرفع راويه فصلا
ومد وخفف ياء زاكية سما
ونو لدني خف صاحبه إلى
وسكن وأشمم ضمة الدال صادقا
تخذت فخفف واكسر الخاء دم حلا
ومن بعد بالتخفيف يبدل ههنا
وفوق وتحت الملك كافيه ظللا
فأتبع خفف في الثلاثة ذاكرا
وحاميه بالمد صحبته كلا
وفي الهمز ياء عنهمو وصحابهم
جزاء فنون وانصب الرفع واقبلا
على حق السدين سدا صحاب حق
ق الضم مفتوح وياسين شد علا
ويأجوج مأجوج اهمز الكل ناصرا
وفي يفقهون الضم والكسر شكلا
وحرك بها والمؤمنين ومده
خراجا شفا واعكس فخرج له ملا
ومكنني أظهر دليلا وسكنوا
مع الضم في الصدفين عن شعبة الملا
كما حقه ضماه واهمز مسكنا
لدى ردما أئتوني وقبل اكسر الولا
لشعبة والثاني فشا صف بخلفه
ولا كسر وابدأ فيهما الياء مبدلا
وزد بل همز الوصل والغير فيهما
بقطعهما والمد بدءا وموصلا
وطاء فما اسطاعوا لحمزة شددوا
وأن تنفذ التذكير شاف تأولا
ثلاث معي دوني وربي بأربع
وما قبل إن شاء المضافات تجتلا''',
      ),
      _MotonSection(
        title: 'سورة مريم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحرفا يرث بالجزم حلو رضى وقل
خلقت خلقنا شاع وجها مجملا
وضم بكيا كسره عنهما وقل
عتيا صليا مع جثيا شذا علا
وهمز أهب باليا جرى حلو بحره
بخلف ونسيا فتحه فائز علا
ومن تحتها اكسر واخفض الدهر عن شذا
وخف تساقط فاصلا فتحملا
وبالضم والتخفيف والكسر حفصهم
وفي رفع قول الحق نصب ند كلا
وكسر وأن الله ذاك وأخبروا
بخلف إذا ما ممت موفين وصلا
وننجي خفيفا رض مقاما بضمه
دنا رئيا أبدل مدغما باسطا ملا
وولدا بها والزخرف اضمم وسكنن
شفاء وفي نوح شفا حقه ولا
وفيها وفي الشورى يكاد أتى رضا
وطا يتفطرن اكسروا غير اثقلا
وفي التاء نون ساكن حج في صفا
كمال وفي الشورى حلا صفوه ولا
ورائي واجعل لي وإني كلاهما
وربي وآتاني مضافاتها العلا''',
      ),
      _MotonSection(
        title: 'سورة طه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''لحمزة فاضمم كسرها اهله امكثوا
معا وافتحوا إني أنا دائما حلا
ونون بها والنازعات طوى ذكا
وفي اخترتك اخترناك فاز وثقلا
وانا وشام قطع أشدد وضم في اب
تدا غيره واضمم وأشركه كلكلا
مع الزخرف اقصر بعد فتح وساكن
مهادا ثوى واضمم سوى في ند كلا
ويكسر باقيهم وفي سدى
ممال وقوف في الأصول تأصلا
فيسحتكم ضم وكسر صحابهم
وتخفيف قالوا إن عالمه دلا
وهذين في هذان حج وثقله
دنا فاجمعوا صل وافتح الميم حولا
وقل ساحر سحر شفا وتلقف ار
فع الجزم مع أنثى يخيل مقبلا
وأنجيتكم واعدتكم ما رزقتكم شفا
لا تخف بالقصر والجزم فصلا
وحا فيحل الضم في كسره رضا
وفي لام يحلل عنه وافى محللا
وفي ملكنا ضم شفا وافتحوا أولي
نهى وحملنا ضم واكسر مثقلا
كما عند حرمي وخاطب يبصروا
شذا وبكسر اللام تخلفه حلا
دارك ومع ياء بننفخ ضمه
وفي ضمه افتح عن سوى ولد العلا
وبالقصر للمكي واجزم فلا يخف
وأنك لا في كسره صفوة العلا
وبالضم ترضى صف رضا يأتهم مؤن
نث عن أولي حفظ لعلي أخي حلا
وذكري معا إني معا لي معا حشر
تني عين نفسي إنني رأسي انجلا''',
      ),
      _MotonSection(
        title: 'سورة الأنبياء عليهم السلام',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وقل قال عن شهد وآخرها علا
وقل أولم لا واو داريه وصلا
وتسمع فتح الضم والكسر غيبة
سوى اليحصبي والصم بالرفع وكلا
وقال به في النمل والروم دارم
ومثقال مع لقمان بالرفع أكملا
جذاذا بكسر الضم راو ونونه
ليحصنكم صافي وأنث عن كلا
وسكن بين الكسر والقصر صحبة
وحرم وننجي احذف وثقل كذي صلا
وللكتب اجمع عن شذا ومضافها
معي مسني إني عبادي مجتلا''',
      ),
      _MotonSection(
        title: 'سورة الحج',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''كارى معا شفا ومحرك
وليقطع بكسر اللام كم جيده حلا
ليوفوا ابن ذكوان ليطوفوا له
ليقضوا سوى بزيهم نفر جلا
ومع فاطر انصب لؤلؤا نظم إلفه
ورفع سواء غير حفص تنخلا
وغير صحاب في الشريعة ثم ولـ
ـيوفوا فحركه لشعبة أثقلا
فتخطفه عن نافع مثله وقل
معا منسكا بالكسر في السين شلشلا
ويدفع حق بين فتحيه ساكن
يدافع والمضموم في أذن اعتلا
نعم حفظوا والفتح في تا يقاتلو
ن عم علاه هدمت خف إذ دلا
وبصري أهلكنا بتاء وضمها
يعدون فيه الغيب شايع دخللا
وفي سبأ حرفان معها معاجزيـ
ـن حق بلا مد وفي الجيم ثقلا
والأول مع لقمان يدعون غلبوا
سوى شعبة والياء بيتي جملا''',
      ),
      _MotonSection(
        title: 'سورة المؤمنون',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''اماناتهم وحد وفي سال داريا
صلاتهم شاف وعظما كذي صلا
مع العظم واضمم واكسر الضم حقه
بتنبت والمفتوح سيناء ذللا
وضم وفتح منزلا غير شعبة
ونون تترا حقه واكسر الولا
وأن ثوى والنون خفف كفى وته
جزون بضم واكسر الضم أجملا
وفي لام لله الأخيرين حذفها
وفي الهاء رفع الجر عن ولد العلا
وعالم خفض الرفع عن نفر وفتـ
ـح شقوتنا وامدد وحركه شلشلا
وكسرك سخريا بها وبصادها
على ضمة أعطى شفاء وأكملا
وفي أنهم كسر شريف وترجعو
ن في الضم فتح واكسر الجيم واكملا
وفي قال كم قل دون شك وبعده
شفا وبها ياء لعلي عللا''',
      ),
      _MotonSection(
        title: 'سورة النور',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحق وفرضنا ثقيلا ورأفة
يحركه المكي وأربع أولا
صحاب وغير الحفص خامسة الأخيـ
ـر أن غضب التخفيف والكسر أدخلا
ويرفع بعد الجر يشهد شائع
وغير أولي بالنصب صاحبه كلا
ودري اكسر ضمة حجة رضا
وفي مدة والهمز صحبته حلا
فتح البا كذا صف ويوقد الـ
مؤنث صف شرعا وحق تفعلا
وما نون البزي سحاب ورفعهم
لدى ظلمات جر دار وأوصلا
كما استخلف اضممه مع الكسر صادقا
وفي يبدلن الخف صاحبه دلا
وثاني ثلاث ارفع سوى صحبة وقف
ولا وقف قبل النصب إن قلت أبدلا''',
      ),
      _MotonSection(
        title: 'سورة الفرقان',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ونأكل منها النون شاع وجزمنا
ويجعل برفع دل صافيه كملا
ونحشر يا دار علا فيقول نو
ن شام وخاطب تستطيعون عملا
ونزل زده النون وارفع وخف والـ
ملائكة المرفوع ينصب دخللا
تشقق خف الشين مع قاف غالب
ويأمر شاف واجمعوا سرجا ولا
ولم يقتروا اضمم عم والكسر ضم ثق
يضاعف ويخلد رفع جزم كذي صلا
ووحد ذرياتنا حفظ صحبة
ويلقون فاضممه وحرك مثقلا
سوى صحبة والياء قومي وليتني
وكم لو وليت تورث القلب أنصلا''',
      ),
      _MotonSection(
        title: 'سورة الشعراء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفي حاذرون المد ماثل فارهيـ
ـن وذاع وخلق اضمم وحرك به العلا
كما في ند والأيكة اللام ساكن
مع الهمز واخفضه وفي صاد غيطلا
وفي نزل التخفيف والروح والأميـ
ـن رفعهما علو سما وتبجلا
وأنث يكن لليحصبي وارفع آية
وفا فتوكل واو ظمآنه حلا
ويا خمس أجري مع عبادي ولي معي
معا مع أبي إني معا ربي انجلى
ويخفون خاطب يعلنون على رضا
تمدونني الإدغام فاز مثقلا
مع السوق ساقيها وسوق اهمزوا زكا
ووجه بهمز بعده الواو وكلا
نقولن فاضمم رابعا ونبيتنـ
ـنه ومعا في النون خاطب شمردلا
ومع فتح أن الناس ما بعد مكرهم
لكوف وأما يشركون ند حلا
وشدد وصل وامدد بل أدارك الذي
ذكا قبله يذكرون له حلا
بهادي معا تهتدي فشا العمي ناصبا
وباليا لكل قف وفي الروم شمللا
وآتوه فاقصر وافتح الضم علمه
فشا تفعلون الغيب حق له ولا
ومالي وأوزعني وإني كلاهما
ليبلوني الياءات في قول من بلا''',
      ),
      _MotonSection(
        title: 'سورة القصص',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفي نري الفتحان مع ألف ويا
ئه وثلاث رفعها بعد شكلا
وحزنا بضم مع سكون شفا ويصـ
ـدر اضمم وكسر الضم ظاميه أنهلا
وجذوة اضمم فزت والفتح نل وصح
به كهف ضم الرهب واسكنه ذبلا
يصدقني ارفع جزمه في نصوصه
وقل قال موسى واحذف الواو دخللا
نما نفرا بالضم والفتح يرجعو
ن سحران ثق في ساحران فتقبلا
ويجبى خليط يعقلون حفظته
وفي خسف الفتحتين حفص تنخلا
وعندي وذو الثنيا وإني أربع
لعلي معا ربي ثلاث معي اعتلا''',
      ),
      _MotonSection(
        title: 'سورة العنكبوت',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''يروا صحبة خاطب وحرك ومد في النـ
ـشاءة حقا وهو حيث تنزلا
مودة المرفوع حق رواته
ونونه وانصب بينكم عم صندلا
ويدعون نجم حافظ وموحد
هنا آية من ربه صحبة دلا
وفي ونقول الياء حصن ويرجعو
ن صفو وحرف الروم صافيه حللا
وذات ثلاث سكنت بانبوئنـ
ـن مع خفه والهمز بالياء شمللا
وإسكان ول فاكسر كما حج جا ندى
وربي عبادي أرضي اليابها انجلى
ومن سورة الروم إلى سورة سبأ
وعاقبة الثاني سما وبنونه
نذيق زكا للعالمين اكسروا علا
ليربوا خطاب ضم والواو ساكن
أتى واجمعوا آثاركم شرفا علا
وينفع كوفي وفي الطول حصنه
ورحمة ارفع فائزا ومحصلا
ويتخذ المرفوع غير صحابهم
تصعر بمد خف إذ شرعه حلا
وفي نعمة حرك وذكر هاؤها
وضم ولا تنوين عن حسن اعتلا
سوى ابن العلا والبحر أخفي سكونه
فشا خلقه التحريك حصن تطولا
لما صبروا فاكسر وخفف شذا وقل
بما يعملون اثنان عن ولد العلا
وبالهمز كل اللاء والياء بعده
ذكا وبياء ساكن حج هملا
وكالياء مكسورا لورش وعنهما
وقف مسكنا والهمز زاكيه بجلا
وتظاهرون اضممه واكسر لعاصم
وفي الهاء خفف وامدد الظاء ذبلا
وخففه ثبت وفي قد سمع كما
هنا وهناك الظاء خفف نوفلا
وحق صحاب قصر وصل الظنون والر
سول السبيلا وهو في الوقف في حلا
مقام لحفص ضم والثان عم في الد
خان وآتوها علة المد ذو حلا
وفي الكل ضم الكسر في أسوة ندى
وقصر كفا حق يضاعف مثقلا
وباليا وفتح العين رفع العذاب حصـ
ـن حسن وتعمل نؤت بالياء شمللا
وقرن افتح إذ نصوا يكون له ثوى
يحل سوى البصري وخاتم وكلا
بفتح نما ساداتنا اجمع بكسرة
كفى وكثيرا نقطة تحت نفلا''',
      ),
      _MotonSection(
        title: 'سورة سبأ وفاطر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وعالم قل علام شاع ورفع خفـ
ـضه عم من رجز أليم معا ولا
على رفع خفض الميم دل عليمه
ونخسف نشأ نسقط بها الياء شمللا
وفي الريح رفع صح منسأته سكو
ن همزته ماض وأبدله إذ حلا
مساكنهم سكنه واقصر على شذا
وفي الكاف فافتح عالما فتبجلا
نجازي بياء وافتح الزاي والكفو
ر رفع سماكم صاب أكل أضف حلا
وحق لوا باعد بقصر مشددا
وصدق للكوفي جاء مثقلا
وفزع فتح الضم والكسر كامل
ومن أذن اضمم حلو شرع تسلسلا
وفي الغرفة التوحيد فاز ويهمز التـ
ـتناوش حلوا صحبة وتوصلا
وأجري عبادي ربي اليا فضافها
وقل رفع غير الله بالخفض شكلا
ونجزي بياء ضم مع فتح زايه
وكل به ارفع وهو عن ولد العلا
وفي السيء المخفوض همزا سكونه
فشا بينات قصر حق فتى علا''',
      ),
      _MotonSection(
        title: 'سورة يس',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وتنزيل نصب الرفع كهف صحابه
وخفف فعززنا لشعبة محملا
وما عملته يحذف الهاء صحبة
ووالقمر ارفعه سما ولقد حلا
وخا يخصمون افتح سما لذ وأخف حل
وبر وسكنه وخفف فتكملا
وساكن شغل ضم ذكرا وكسر في
ظلال بضم واقصر اللام شلشلا
وقل جبلا مع كسر ضميه ثقله
أخو نصرة واضمم وسكن كذي حلا
وننكسه فاضممه وحرك لعاصم
وحمزة واكسر عنهما الضم أثقلا
لينذر دم غصنا والاحقاف هم بها
بخلف هدى ما لي وإني معا حلا''',
      ),
      _MotonSection(
        title: 'سورة الصافات',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وصفا وزجرا ذكرا ادغم حمزة
وذروا بلا روم بها التا فثقلا
وخلادهم بالخلف فالملقيات فالـ
ـمغيرات في ذكرا وصبحا فحصلا
بزينة نون في ند والكواكب ان
صبوا صفوة يسمعون شذا علا
بثقليه واضمم تا عجبت شذا وسا
كن معا أو آباؤنا كيف بللا
وفي ينزفون الزاى فاكسر شذا وقل
في الأخرى ثوى واضمم يزفون فاكملا
وماذا ترى بالضم والكسر شائع
وإالياس حذف الهمز بالخلف مثلا
وغير صحاب رفعه الله ربكم
ورب وإلياس بالكسر وصلا
مع القصر مع إسكان كسر دناغي
وإني وذو الثنيا وأني أجملا''',
      ),
      _MotonSection(
        title: 'سورة ص',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وضم فواق شاع خالصة أضف
له الرحب وحد عبدنا قبل دخللا
وفي يوعدون دم حلا وبقاف دم
وثقل غساقا معا شائد علا
وآخر للبصري بضم وقصره
ووصل اتخذناهم حلا شرعة ولا
وفالحق في نصر وخذياء لي معا
وإني وبعدي مسني لعنتي إلى''',
      ),
      _MotonSection(
        title: 'سورة الزمر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''أمن خف حرمي فشا مد سالما
مع الكسر حق عبده اجمع شمردلا
وقل كاشفات ممسكات منونا
ورحمته مع ضره النصب حملا
وضم قضى واكسر وحرك وبعد رفـ
ـع شاف مفازات اجمعوا شاع صندلا
وزد تأمروني النون كهفا وعم خف
فه فتحت خفف وفي النبأ العلا
لكوف وخذ يا تأمروني أرادني
وإني معا مع يا عبادي فحصلا''',
      ),
      _MotonSection(
        title: 'سورة المؤمن',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ويدعون خاطب إذ لوى هاء منهم
بكاف كفى أو أن زد الهمز ثملا
وسكن لهم واضمم بيظهر واكسرن
ورفع الفساد انصب إلى عاقل حلا
فأطلع ارفع غير حفص وقلب نو
ونوا من حميد أدخلوا نفر صلا
على الوصل واضمم كسره يتذكرو
ن كهف سما واحفظ مضافاتها العلا
ذروني وادعوني وإني ثلاثة
لعلي وفي مالي وأمري مع إلى''',
      ),
      _MotonSection(
        title: 'سورة فصلت',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وإسكان نحسات به كسره ذكا
وقول مميل السين لليث أخملا
ونحشر ياء ضم مع فتح ضمه
وأعداء خذ والجمع عم عقنقلا
لدى ثمرات ثم يا شركائي الـ
مضاف ويا ربي به الخلف بجلا''',
      ),
      _MotonSection(
        title: 'سورة الشورى والزخرف والدخان',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ويوحى بفتح الحاء دان ويفعلو
ن غير صحاب يعلم ارفع كما اعتلا
بما كسبت لا فاء عم كبير في
كبائر فيها ثم في النجم شمللا
ويرسل فارفع مع فيوحي مسكنا
أتانا وأن كنتم بكسر شذا العلا
وينشأ في ضم وثقل صحابه
عباد برفع الدال في عند غلغلا
وسكن وزد همزا كواو أؤشهدوا
أمينا وفيه المد بالخلف بللا
وقل قال عن كفؤ وسقفا بضمه
وتحريكه بالضم ذكر أنبلا
وحكم صحاب قصر همزة جاءنا
وأسورة سكن وبالقصر عدلا
وفي سلفا ضما شريف وصاده
يصدون كسر الضم في حق نهشلا
ءآلهة كوف يحقق ثانيا
وقل ألفا للكل ثالثا أبدلا
وفي تشتهيه تشتهي حق صحبة
وفي ترجعون الغيب شايع دخللا
وفي قيلة اكسر واكسر الضم بعد في
نصير وخاطب تعملون كما انجلى
بتحتي عبادي اليا ويغلي دنا علا
ورب السموات اخفضوا الرفع ثملا
وضم اعتلوه اكسر غنى إنك افتحوا
ربيعا وقل إني ولي الياء حملا''',
      ),
      _MotonSection(
        title: 'سورة الشريعة والأحقاف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''معا رفع آيات على كسرة شفا
وإن وفي أضمر بتوكيد اولا
لنجزي يا نص سما وغشاوة
به الفتح والإسكان والقصر شملا
ووالساعة ارفع غير حمزة حسنا الـ
محسن إحسانا لكوف تحولا
وغير صحاب أحسن ارفع وقبله
وبعد بياء ضم فعلان وصلا
وقل عن هشام أدغموا تعدانني
نوفيهم باليا له حق نهشلا
وقل لا ترى بالغيب واضمم وبعده
مساكنهم بالرفع فاشيه نولا
وياء ولكني ويا تعدانني
وإني وأوزعني بها خلف من بلا
ومن سورة محمد ﷺ إلى سورة الرحمن عز وجل
وبالضم واقصر واكسر التاء قاتلوا
على حجة والقصر في آسن دلا
وفي آنفا خلف هدى وبضمهم
وكسر وتحريك وأملي حصلا
وأسرارهم فاكسر صحابا ونبلون
نكم نعلم اليا صف ونبلو واقبلا
وفي يؤمنوا حق وبعد ثلاثة
وفي ياء يؤتيه غدير تسلسلا
وبالضم ضرا شاع والكسر عنهما
بلام كلام الله والقصر وكلا
بما يعملون حج حرك شطأه
دعا ماجد واقصر فآزره ملا
وفي يعملون دم يقول بياء اذ
صفا واكسروا أدبار إذ فاز دخللا
وباليا ينادي قف دليلا بخلفه
وقل مثل ما بالرفع شمم صندلا
وفي الصعقة اقصر مسكن العين راويا
وقوم بخفض الميم شرف حملا
وبصر وأتبعنا بواتبعت وما
ألتنا اكسروا دنيا وإن افتحوا الجلا
رضا يصعقون اضممه كم نص والمسي
طرون لسان عاب بالخلف زملا
وصاد كزاي قام بالخلف ضبعه
وكذب يرويه هشام مثقلا
تمارونه وافتحوا شذا
مناءة للمكي زد لهمز واحفلا
ويهمز ضيزى خشعا خاشعا شفا
حميدا وخاطب تعملون فطب كلا''',
      ),
      _MotonSection(
        title: 'سورة الرحمن عز وجل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''والحب ذو الريحان رفع ثلاثها
بنصب كفى والنون بالخفض شكلا
ويخرج فاضمم وافتح الضم إذ حمى
وفي المنشآت الشين بالكسر فاحملا
صحيحا بخلف نفرغ الياء شائع
شواظ بكسر الضم مكيهم جلا
ورفع نحاس جر حق وكسر ميـ
ـم يطمث في الأولى ضم تهدى وتقبلا
وقال به لليث في الثان وحده
شيوخ ونص الليث بالضم الأولا
وقول الكسائي ضم أيهما تشا
وجيه وبعض المقرئين به تلا
وآخرها يا ذي الجلال ابن عامر
بواو ورسم الشام فيه تمثلا''',
      ),
      _MotonSection(
        title: 'سورة الواقعة والحديد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحور وعين خفض رفعهما شفا
وعربا سكون الضم صحح فاعتلى
وخف قدرنا دار وانضم شرب في
ندى الصفو واستفهام إنا صفا ولا
بموقع بالإسكان والقصر شائع
وقد أخذ ضم واكسر الخاء حولا
وميثاقكم عنه وكل كفى وأنـ
ـظرونا بقطع واكسر الضم فيصلا
ويؤخذ غير الشام مانزل الخفيـ
ـف إذعز والصادان من بعد دم صلا
واتاكم فاقصر حفيظا وقل هوالـ
ـغنى هوا حذف عم وصلا موصلا
ومن سورة المجادلة إلى سورة ن
وفي يتناجون اقصر النون ساكنا
وقدمه واضمم جيمه فتكملا
وكسر انشزوا فاضمم معا صفو خلفه
علا عم وامدد في المجالس نوفلا
وفي رسلي يخربون الثقيل حز
ومع دولة أنث يكون بخلف لا
وكسر جدار ضم والفتح واقصروا
ذوي أسوة إني بياء توصلا
ويفصل فتح الضم نص وصاده
بكسر ثوى والثقل شافيه كملا
وفي تمسكوا ثقل حلا ومتم لا
تنونه واخفض نوره عن شذا دلا
ولله زد لا وأنصاري نونا
سما وتنجيكم عن الشام ثقلا
وبعدي وأنصاري بياء إضافة
وخشب سكون الضم زاد رضا حلا
وخف لووا إلفا بما يعملون صف
أكون بواو وانصبوا الجزم حفلا
وبالغ لا تنوين مع خفض أمره
لحفص وبالتخفيف عرف رفلا
وضم نصوحا شعبة من تفوت
على القصر والتشديد شق تهللا
وآمنتمو في الهمزتين أصوله
وفي الوصل الأولى قنبل واوا أبدلا
فسحقا سكونا ضم مع غيب يعلمو
ن من رض معي باليا وأهلكني انجلى
ومن سورة ن إلى سورة القيامة
وضمهم في يزلقونك خالد
ومن قبله فاكسر وحرك روى حلا
ويخفى شفاء ماليه ماهيه فصل
وسلطانيه من دون هاء فتوصلا
ويذكرون يؤمنون مقاله
بخلف له داع ويعرج رتلا
وسال بهمز غصن دان وغيرهم
من الهمز أو من واو أو ياء أبدلا
ونزاعة فارفع سوى حفصهم وقل
شهاداتهم بالجمع حفص تقبلا
إلى نصب فاضمم وحرك به علا
كرام وقل ودا به الضم أعملا
دعائي وإني ثم بيتي مضافها
مع الواو فافتح إن كم شرفا علا
وعن كلهم أن المساجد فتحه
وفي أنه لما بكسر صوى العلا
ونسلكه يا كوف وفي قال إنما
هنا قل فشا نصا وطاب تقبلا
وقل لبدا في كسره الضم لازم
بخلف ويا ربي مضاف تجملا
ووطأ وطاء فاكسروه كما حكوا
ورب بخفض الرفع صحبته كلا
وثا ثلثه فانصب وفا نصفه ظبى
وثلثي سكون الضم لاح وجملا
ووالرجز ضم الكسر حفص إذا قل اذ
وأدبر فاهمزه وسكن عن اجتلا
فبادر وفا مستنفرة عم فتحه
وما يذكرون الغيب خص وخللا
ومن سورة القيامة إلى سورة النبأ
ورا برق افتح آمنا يذرون مع
يحبون حق كف يمنى علا علا
سلاسل نون إذ رووا صرفه لنا
وبالقصر قف من عن هدى خلفهم فلا
زكا وقواريرا فنونه إذ دنا
رضا صرفه واقصره في الوقف فيصلا
وفي الثان نون إذ روواصرفه وقل
يمد هشام واقفا معهم ولا
وعاليهم اسكن واكسر الضم إذ فشا
وخضر برفع الخفض عم حلا علا
واستبرق حرمي نصر وخاطبوا
تشاءون حصن وقتت واوه حلا
وبالهمز باقيهم قدرنا ثقيلا إذ
رسا وجمالات فوحد شذا علا
ومن سورة النبأ إلى سورة العلق
وقل لابثين القصر فاش وقل ولا
كذابا بتخفيف الكسائي أقبلا
وفي رفع با رب السموات خفضه
ذلول وفي الرحمن ناميه كملا
وناخرة بالمد صحبتهم وفي
تزكى تصدى الثان حرمي اثقلا
فتنفعه في رفعه نصب عاصم
وإنا صببنا فتحه ثبته تلا
وخفف حق سجرت ثقل نشرت
شريعة حق سعرت عن أولي ملا
وظا بضنين حق راو وخف في
فعد لك الكوفي وحقك يوم لا
وفي فاكهين اقصر علا وختامه
بفتح وقدم مده راشدا ولا
يصلا ثقيلا ضم عم رضا دنا
با تركبن اضمم حيا عم نهلا
ومحفوظ اخفض رفعه خص وهو في الـ
مجيد شفا والخف قدر رتلا
وبل يوثرون حز وتصلى يضم حز
صفا تسمع التذكير حق وذو جلا
وضم أولوا حق ولا غية لهم
مصيطر اشمم ضاع والخلف قللا
وبالسين لذ والوتر بالكسر شائع
فقدر يروي اليحصبي مثقلا
وأربع غيب بعد بل لا حصولها
يحضون فتح الضم بالمد ثملا
يعذب فافتحه ويوثق راويا
وياءان في ربي وفك ارفعن ولا
وبعد اخفضن واكسر ومد منونا
مع الرفع إطعام ندى عم فانهلا
ومؤصدة فاهمز معا عن فتى حمى
ولا عم في والشمس بالفاء وانجلى
ومن سورة العلق إلى آخر القرآن
وعن قنبل قصرا روى ابن مجاهد
رآه ولم يأخذ به متعملا
ومطلع كسر اللام رحب وحرفي الـ
برية فاهمز آهلا متأهلا
وتا ترون اضمم في الأولى كما رسا
وجمع بالتشديد شافية كملا
وصحبة الضمين في عمد وعوا
لإيلاف باليا غير شاميهم تلا
وإيلاف كل وهو في الخط ساقط
ولي دين قل في الكافرين تحصلا
وها أبي بالإسكان دونوا
وحمالة المرفوع بالنصب نزلا''',
      ),
      _MotonSection(
        title: 'باب التكبير',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''روى القلب ذكر الله فاستسق مقبلا
ولا تعد روض الذاكرين فتمحلا
وآثر عن الآثار مثراة عذبه
وما مثله للعبد حصنا وموئلا
ولا عمل أنجى له من عذابه
غداة الجزا من ذكره متقبلا
ومن شغل القرآن عنه لسانه
ينل خير أجر الذاكرين مكملا
وما أفضل الأعمال إلا افتتاحه
مع الختم حلا وارتحاله موصلا
وفيه عن المكين تكبيرهم مع الـ
خواتم قرب الختم يروى مسلسلا
إذا كبروا في آخر الناس أردفوا
مع الحمد حتى المفلحون توسلا
وقال به البزي من آخر الضحى
وبعض له من آخر الليل وصلا
فإن شئت فاقطع دونه أو عليه أو
صل الكل دون القطع معه مبسملا
ما قبله من ساكن أو منون
فللساكنين اكسره في الوصل مرسلا
وأدرج على إعرابه ما سواهما
ولا تصلن هاء الضمير لتوصلا
وقل لفظه الله أكبر وقبله
لأحمد زاد ابن الحباب فهللا
وقيل بهذا عن أبي الفتح فارس
وعن قنبل بعض بتكبيره تلا''',
      ),
      _MotonSection(
        title: 'باب مخارج الحروف وصفاتها التي يحتاج القارئ إليها',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وهاك موازين الحروف وما حكى
جهابذة النقاد فيها محصلا
ولا ريبة في عينهن ولا ربا
وعند صليل الزيف يصدق الابتلا
ولا بد في تعيينهن من الأولى
عنوا بالمعاني عاملين وقولا
فأبدا منها بالمخارج مردفا
لهن بمشهور الصفات مفصلا
ثلاث بأقصى الحلق واثنان وسطه
وحرفان منها أول الحلق جملا
وحرف له أقصى اللسان وفوقه
من الحنك احفظه وحرف بأسفلا
ووسطهما منه ثلاث وحافة الـ
لسان فأقصاها لحرف تطولا
إلى ما يلي الأضراس وهو لديهما
يعز وباليمنى يكون مقللا
وحرف بأدناها إلى منتهاه قد
يلي الحنك الأعلى ودونه ذو ولا
وحرف يدانيه إلى الظهر مدخل
وكم حاذق مع سيبويه به اجتلى
ومن طرف هن الثلاث لقطرب
ويحيى مع الجرمي معناه قولا
ومنه ومن عليا الثنايا ثلاثة
ومنه ومن أطرافها مثلها انجلى
ومنه ومن بين بين الثنايا ثلاثة
وحرف من أطراف الثنايا هي العلا
ومن باطن السفلى من الشفتين قل
وللشفتين اجعل ثلاثا لتعدلا
وفي أول من كلم بيتين جمعها
سوى أربع فيهن كلمة أولا
أهاع حشا غا وخلا قارئ كما
جرى شرط يسرى ضارع لاح نوفلا
رعى طهر دين تمه ظل ذي ثنا
صفا سجل زهد في وجوه بني ملا
وغنة تنوين ونون وميم وإن
سكن ولا إظهار في الأنف يجتلى
وجهر ورخو وانفتاح صفاتها
ومستفل فاجمع بالأضداد أشملا
فمهموسها عشر (حثت كسف شخصه)
(أجدت كقطب) للشديدة مثلا
وما بين رخو والشديدة (عمرنل)
و(واي) حروف المد والرخو كملا
و(قظ خص ضغط) سبع علو ومطبق
هو الضاد والظا أعجما وإن اهملا
وصاد وسين مهملان وزايها
صفير وشين بالتفشي تعملا
ومنجرف لام وراء وكررت
كما المستطيل الضاد ليس بأغفلا
كما الألف الهاوي و (آوي) لعلة
وفي (قطب جد) خمس قلقلة علا
وأعرفهن القاف كل يعدها
فهذا مع التوفيق كاف محصلا
وقد وفق الله الكريم بمنه
لإكمالها حسناء ميمونة الجلا
وأبياتها ألف تزيد ثلاثة
ومع مائة سبعين زهرا وكملا
وقد كسيت منها المعاني عناية
كما عريت عن كل عوراء مفصلا
وتمت بحمد الله في الخلق سهلة
منزهة عن منطق الهجر مقولا
ولكنها تبغي من الناس كفؤها
أخا ثقة يعفو ويغضي تجملا
وليس لها إلا ذنوب وليها
فيا طيب الأنفاس أحسن تأولا
وقل رحم الرحمن حيا وميتا
فتى كان للإنصاف والحلم معقلا
عسى الله يدني سعيه بجوازه
وإن كان زيفا غير خاف مزللا
فيا خير غفار ويا خير راحم
ويا خير مأمول جدا وتفضلا
أقل عثرتي وانفع بها وبقصدها
حنانيك يا الله يا رافع العلا
وآخر دعوانا بتوفيق ربنا
أن الحمد لله الذي وحده علا
وبعد صلاة الله ثم سلامه
على سيد الخلق الرضا متنخلا
محمد المختار للمجد كعبة
صلاة تباري الريح مسكا ومندلا
وتبدي على أصحابه نفحاتها
بغير تناه زرنبا وقرنفلا''',
      ),
    ],
  ),
  _MotonBook(
    title: 'الخلاصة الألفية',
    subtitle: 'ألفية ابن مالك',
    assetPath: 'assets/data/moton/alfiyyah_ibn_malik.txt',
    author: 'الإمام محمد بن عبد الله بن مالك',
    science: 'النحو',
    level: 'متوسط',
    amount: 'نحو ١٠٠٠ بيت',
    accent: Color(0xFF4B7FD5),
    icon: Icons.edit_note_rounded,
    description:
        'منظومة جامعة في النحو والصرف، يعتمدها الطلاب بعد المداخل المختصرة لضبط أبواب العربية.',
    sections: [
      _MotonSection(
        title: 'المقدمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''متن ألفية ابن مالك
1- قَالَ مُحَمَّدٌ هُوَ ابْنُ مَالِك''',
      ),
      _MotonSection(
        title: 'أَحْمَدُ رَبِّي اللهَ خَيْرَ مَالِكِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''2- مُصَلِّياً عَلَى النَّبيِّ الْمُصْطفَى''',
      ),
      _MotonSection(
        title: 'وآلِهِ المُسْتكْمِلِينَ الشَّرَفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''3- وَأَسْتعِينُ اللهَ فِي ألْفِيَّهْ''',
      ),
      _MotonSection(
        title: 'مَقَاصِدُ النَّحْوِ بِهَا مَحْوِيَّهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''4- تُقَرِّبُ الأقْصى بِلَفْظٍ مُوجَزِ''',
      ),
      _MotonSection(
        title: 'وَتَبْسُطُ الْبَذْلَ بِوَعْدٍ مُنْجَزِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''5- وَتَقْتَضي رِضاً بِغَيرِ سُخْطِ''',
      ),
      _MotonSection(
        title: 'فَائِقَةً ألْفِيَّةَ ابْنِ مُعْطِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''6- وَهْوَ بِسَبْقٍ حَائِزٌ تَفْضِيلاَ''',
      ),
      _MotonSection(
        title: 'مُسْتَوْجِبٌ ثَنَائِيَ الْجَمِيلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''7- واللهُ يَقْضِي بِهِبَاتٍ وَافِرَهْ''',
      ),
      _MotonSection(
        title: 'الكلام وما يتألف منه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''8- كَلامُنَا لَفْظٌ مُفِيدٌ كاسْتَقِمْ''',
      ),
      _MotonSection(
        title: 'وَاسْمٌ وَفِعْلٌ ثُمَّ حَرْفٌ الْكَلِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''9- واحِدُهُ كَلِمَةٌ والقَوْلُ عَمْ''',
      ),
      _MotonSection(
        title: 'وَكِلْمَةٌ بِهَا كَلاَمٌ قَدْ يُؤَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''10- بالجَرِّ وَالْتَّنْوِينِ وَالنِّدَا وَأَلْ''',
      ),
      _MotonSection(
        title: 'وَمُسْنَدٍ لِلاِسْمِ تَمْيِيزٌ حَصَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''11- بتَا فَعَلْتَ وَأَتَتْ وَيَا افْعَلِي''',
      ),
      _MotonSection(
        title: 'وَنُونِ أقْبِلَنَّ فِعْلٌ يَنْجَلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''12- سِوَاهُمَا الْحَرْفُ كَهَلْ وَفي وَلَمْ''',
      ),
      _MotonSection(
        title: 'فِعْلٌ مُضَارِعٌ يَلِي لَمْ كَيَشَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''13- وَمَاضِيَ الأفْعَالِ بِالتَّا مِزْ وَسِمْ''',
      ),
      _MotonSection(
        title: 'بِالنُّونِ فِعْلَ الأمْرِ إِنْ أمْرٌ فُهِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''14- واَلأَمْرُ إنْ لَمْ يَكُ لِلنُّونِ مَحَلْ''',
      ),
      _MotonSection(
        title: 'المعرب والمبني',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''15- وَالاسْمُ مِنْهُ مُعْرَبٌ وَمَبْنِي''',
      ),
      _MotonSection(
        title: 'لِشَبَهٍ مِنَ الْحُرُوفِ مُدْنِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''16- كالشَّبَهِ الْوَضْعِيِّ فِي اسْمَيْ جِئْتَنَا''',
      ),
      _MotonSection(
        title: 'والمَعْنَوِيِّ في مَتَى وَفِي هُنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''17- وَكَنيِابَةٍ عَنِ الفِعْلِ بلا''',
      ),
      _MotonSection(
        title: 'تَأَثُّرٍ وَكافْتِقَارٍ أُصِّلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''18- وَمُعْرَبُ الأَسْمَاءِ مَا قَدْ سَلِمَا''',
      ),
      _MotonSection(
        title: 'مِنْ شَبَهِ الْحَرْفِ كأَرْضٍ وَسُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''19- وَفِعْلُ أَمْرٍ وَمُضِيٍّ بُنِيَا''',
      ),
      _MotonSection(
        title: 'وَأعْرَبُوا مُضَارِعاً إنْ عَرِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''20- مِنْ نُونِ تَوْكِيدٍ مُبَاشِرٍ وَمِنْ''',
      ),
      _MotonSection(
        title: 'نُونِ إنَاثٍ كَيَرُعْنَ مَنْ فُتِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''21- وَكُلُّ حَرفٍ مُسْتَحِقُّ لِلْبِنَا''',
      ),
      _MotonSection(
        title: 'وَالأَصْلُ فِي الْمَبْنِيِّ أنْ يُسَكَّنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''22- وَمِنْهُ ذُو فَتْحٍ وذُو كَسْرٍ وَضَمْ''',
      ),
      _MotonSection(
        title: 'كَأيْنَ أمْسِ حَيْثُ وَالسَّاكِنُ كَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''23- وَالْرَّفْعَ وَالنَّصْبَ اجْعَلَنْ إعْرَاباً''',
      ),
      _MotonSection(
        title: 'لاِسْمٍ وَفِعْلٍ نَحْوُ لَنْ أهَابَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''24- والاسْمُ قَدْ خُصِّصَ بِالْجَرِّ كَمَا''',
      ),
      _MotonSection(
        title: 'قَدْ خُصِّصَ الْفِعْلُ بِأنْ يَنْجَزِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''25- فَارْفَعْ بِضَمٍّ وانْصِبَنْ فَتْحاً وَجُرّ''',
      ),
      _MotonSection(
        title: 'كَسْراً كَذِكْرُ اللهِ عَبْدَهُ يَسُرّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''26- واجْزِمْ بِتَسْكينٍ وَغَيْرُ مَا ذُكِرْ''',
      ),
      _MotonSection(
        title: 'يَنُوبُ نَحْوُ جَا أخُو بَنِي نَمِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''27- وَارْفَعْ بَوَاوٍ وانْصِبَنَّ بِالأَلِفْ''',
      ),
      _MotonSection(
        title: 'واجْرُرْ بِيَاءٍ مَا مِنَ الأسْمَا أَصِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''28- منْ ذَاكَ ذُو إنْ صُحْبَةً أَبَانَا''',
      ),
      _MotonSection(
        title: 'وَالْفَمُ حَيْثُ الْمِيمُ مِنْهُ بَانَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''29- أَبٌ أخٌ حَمٌ كَذَاكَ وَهَنُ''',
      ),
      _MotonSection(
        title: 'والنَّقْصُ فِي هذا الأَخِيرِ أَحْسَنُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''30- وَفِي أبٍ وَتَالِيَيْهِ يَنْدُرُ''',
      ),
      _MotonSection(
        title: 'وَقَصْرُهَا مِنْ نَقْصِهِنَّ أَشْهَرُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''31- وَشَرْطُ ذَا الإعْرَابِ أنْ يُضَفْنَ لا''',
      ),
      _MotonSection(
        title: 'لِلْيَا كَجَا أخُو أبِيكَ ذَا اعْتِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''32- بِالأَلِفِ ارْفَعِ الْمُثَنَّى وَكِلا''',
      ),
      _MotonSection(
        title: 'إِذَا بِمُضَمَرٍ مُضَافاً وُصِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''33- كِلْتَا كَذَاكَ اثْنَانِ واثْنَتَانِ''',
      ),
      _MotonSection(
        title: 'كَابْنَيْنِ وَابْنَتَينِ يَجْرِيَانِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''34- وَتَخْلُفُ الْيَا فِي جَمِيعِهَا الأَلِفْ''',
      ),
      _MotonSection(
        title: 'جَرًّا وَنَصْباً بَعْدَ فَتْحٍ قَدْ أُلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''35- وَارْفَعْ بِوَاوٍ وَبِيَا اجْرُرْ وانْصِبِ''',
      ),
      _MotonSection(
        title: 'سَالِمَ جَمْعِ عَامِرٍ وَمُذْنِبِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''36- وَشِبْهِ ذَيْنِ وَبِهِ عِشْرُونَا''',
      ),
      _MotonSection(
        title: 'وَبَابُهُ أُلْحِقَ وَالأَهْلُونَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''37- أُولُو وَعَالَمُونَ عِلِّيُّونَا''',
      ),
      _MotonSection(
        title: 'وَأَرَضُونَ شَذَّ وَالسِّنُونَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''38- وَبَابُهُ وَمِثْلَ حِينٍ قَدْ يَرِدْ''',
      ),
      _MotonSection(
        title: 'ذَا الْبابُ وَهْوَ عِنْدَ قَوْم يَطَّرِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''39- وَنُونَ مَجْمُوعٍ وَمَا بِهِ الْتَحَقْ''',
      ),
      _MotonSection(
        title: 'فَافْتَحْ وَقَلَّ مَنْ بِكَسْرِهِ نَطَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''40- وَنُونُ مَاثُنِّيَ وَالْمُلْحَقِ بِهْ''',
      ),
      _MotonSection(
        title: 'بِعَكْسِ ذَاكَ اسْتَعْمَلُوهُ فَانْتَبِهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''41- وَمَا بِتَا وَأَلِفٍ قَدْ جُمِعَا''',
      ),
      _MotonSection(
        title: 'يُكْسَرُ فِي الْجَرِّ وَفي النَّصْبِ مَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''42- كَذَا أُولاَتُ وَالَّذي اسْماً قَدْ جُعِلْ''',
      ),
      _MotonSection(
        title: 'كَأذْرِعَاتٍ فِيهِ ذَا أيْضاً قُبِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''43- وَجُرَّ بِالْفَتْحَةِ مَالا يَنْصَرِفْ''',
      ),
      _MotonSection(
        title: 'مَالَمْ يُضَفْ أَوْيَكُ بَعْدَ ألْ رَدِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''44- وَاجْعَلْ لِنَحْوِ يَفْعَلاَنِ النُّونَا''',
      ),
      _MotonSection(
        title: 'رَفْعاً وَتَدْعِينَ وَتَسْأَلُونَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''45- وَحَذْفُهَا لِلْجَزْمِ وَالنَّصْبِ سِمَهْ''',
      ),
      _MotonSection(
        title: 'كَلَمْ تَكُونِي لِتَرُومِي مَظْلَمَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''46- وَسَمِّ مُعْتَلاًّ مِنَ الأَسْمَاءِ مَا''',
      ),
      _MotonSection(
        title: 'كالْمُصْطَفى والمُرتْقَيِ مَكَارِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''47- فَالأوَّلُ الإعْرَابُ فِيهِ قُدِّرَا''',
      ),
      _MotonSection(
        title: 'جَمِيعُهُ وَهْوَ الَّذي قَدْ قُصِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''48- وَالثَّانِ مَنْقُوصٌ وَنْصْبُهُ ظَهَرْ''',
      ),
      _MotonSection(
        title: 'وَرَفْعُهُ يُنْوَى كَذَا أيْضاً يُجَرّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''49- وَأَيُّ فِعْلٍ آخِرٌ مِنْهُ أَلِفْ''',
      ),
      _MotonSection(
        title: 'أوْ وَاوٌ أوْ يَاءٌ فَمُعْتَلاًّ عُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''50- فَالأَلِفَ انْوِ فِيهِ غَيْرَ الجَزْمِ''',
      ),
      _MotonSection(
        title: 'وَأبْدِ نَصْبَ مَاكَيَدْعُو يَرْمِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''51- وَالرَّفْعَ فِيهِمَا انْوِ وَاحْذِفْ جَازِماً''',
      ),
      _MotonSection(
        title: 'النكرة والمعرفة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''52- نَكِرَةٌ قَابِلُ أَلْ مُؤَثِّرَا''',
      ),
      _MotonSection(
        title: 'أوْ وَاقِعٌ مَوْقِعَ مَا قَدْ ذُكِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''53- وَغَيْرُهُ مَعْرِفَةٌ كَهُمْ وَذِي''',
      ),
      _MotonSection(
        title: 'وَهِنْدَ وَابْنِي وَالغُلامِ وَالَّذِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''54- فَمَا لِذِي غَيْبَةٍ أوْ حُضُورِ''',
      ),
      _MotonSection(
        title: 'كَأنْتَ وَهْوَ سَمّ بِالضّمِيرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''55- وَذُو اتِّصَالٍ مِنْهُ مَالاَ يُبْتَدَا''',
      ),
      _MotonSection(
        title: 'وَلاَ يَلِي إِلا اخْتِيَاراً أبَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''56- كَالْيَاءِ وَالْكَافِ مِنِ ابْنِي أكْرَمَكْ''',
      ),
      _MotonSection(
        title: 'وَالْيَاءِ والهَا مِنْ سَليهِ مَا مَلَكْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''57- وَكُلّ مُضْمَرٍ لَهُ الْبِنَا يَجِبْ''',
      ),
      _MotonSection(
        title: 'وَلَفْظُ مَاجُرَّ كَلْفظِ مَا نُصِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''58- لِلرَّفْعِ وَالنَّصبِ وَجَرٍّنَا صَلَحْ''',
      ),
      _MotonSection(
        title: 'كَاعْرِفْ بِنَا فَإنَّنَا نِلْنَا الْمِنَحْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''59- وَأَلِفٌ وَالوَاوُ وَالنُّونُ لِمَا''',
      ),
      _MotonSection(
        title: 'غاَبَ وَغَيْرِهِ كَقَامَا واعْلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''60- وَمِنْ ضَمِيرِ الرَّفْعِ مَا يَسْتَتِرُ''',
      ),
      _MotonSection(
        title: 'كافْعَلْ أوَافِقْ نَغْتَبِطْ إذْ تَشْكُرُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''61- وَذُو ارْتِفَاعٍ وانْفِصَالٍ أنَا هُوْ''',
      ),
      _MotonSection(
        title: 'وَأَنْتَ وَالفُرُوعُ لا تَشْتَبِهُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''62- وَذُو انْتِصَابٍ فِي انْفِصَالٍ جُعِلا''',
      ),
      _MotonSection(
        title: 'إيّايَ والتَّفْرِيعُ لَيْسَ مُشْكِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''63- وَفِي اخْتِيَارٍ لا يَجِيءُ المنُفصِلْ''',
      ),
      _MotonSection(
        title: 'إذَا تَأَتَّى أنْ يَجِيء المُتَّصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''64- وَصِلْ أوِ افْصِلْ هَاءَ سَلْنِيهِ وَمَا''',
      ),
      _MotonSection(
        title: 'أشْبَهَهُ في كُنْتُهُ الخُلْفُ انْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''65- كَذَاكَ خِلْتَنيهِ واتِّصَالا''',
      ),
      _MotonSection(
        title: 'أخْتَارُ غَيْرِي اخْتَارَ الانْفِصَالا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''66- وَقَدِّمِ الأَخَصَّ فِي اتِّصَالِ''',
      ),
      _MotonSection(
        title: 'وَقَدِّمَنْ مَا شِئْتَ في انْفِصَالِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''67- وَفِي اتِّحَادِ الرُّتْبَةِ الْزَمْ فَصْلاَ''',
      ),
      _MotonSection(
        title: 'وَقَدْ يُبِيحُ الْغَيْبُ فِيهِ وَصْلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''68- وَقَبْلَ يَا النَّفْسِ مَعَ الْفِعْلِ التُزِمْ''',
      ),
      _MotonSection(
        title: 'نُونُ وِقَايَةٍ وَلَيْسي قَدْ نُظِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''69- وَلَيْتَني فَشَا وَلَيْتي نَدَرا''',
      ),
      _MotonSection(
        title: 'وَمَعْ لَعَلَّ اعْكِسْ وَكُنْ مُخَيَّرا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''70- فِي الْبَاقِيَاتِ واضْطِراراً خَفَّفا''',
      ),
      _MotonSection(
        title: 'مِنِّي وَعَنِّي بَعْضُ مَنْ قَدْ سَلَفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''71- وَفِي لَدُنِّي لَدُني قَلَّ وَفِي''',
      ),
      _MotonSection(
        title: 'العَلَمُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''72- اسْمٌ يُعَيِّنُ المُسَمَّى مُطْلَقاً''',
      ),
      _MotonSection(
        title: 'عَلَمُهُ كَجَعَفَرٍ وَخِرْنِقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''73- وَقَرَنٍ وَعَدَنٍ وَلاحِقِ''',
      ),
      _MotonSection(
        title: 'وَشَذْقَمٍ وَهَيْلَةٍ وَوَاشِقِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''74- وَاسْمَاً أتَى وَكُنْيَتةً وَلَقَبَا''',
      ),
      _MotonSection(
        title: 'وَأخِّرَنْ ذَا إنْ سِوَاهُ صَحِبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''75- وَإنْ يَكُونَا مُفْرَدَيْنِ فَأَضِفْ''',
      ),
      _MotonSection(
        title: 'حَتْماً وإلاَّ أَتْبِعِ الَّذِي رَدِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''76- وَمنْهُ مَنْقُولٌ كَفَضْلٍ وَأَسَدْ''',
      ),
      _MotonSection(
        title: 'وَذُو ارْتِجَالٍ كَسُعَادَ وَأُدَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''77- وَجُمْلَةٌ وَمَا بِمَزجٍ رُكِّبَا''',
      ),
      _MotonSection(
        title: 'ذَا إنْ بِغَيْرِ وَيْهِ تَمَّ أُعْرِبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''78- وَشَاعَ فِي الأعْلاَمِ ذُو الإضَافَهْ''',
      ),
      _MotonSection(
        title: 'كَعَبْدِ شَمْسٍ وأَبِي قُحَافَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''79- وَوَضَعُوا لِبَعْضِ الأجْنَاسِ عَلَمْ''',
      ),
      _MotonSection(
        title: 'كَعَلَمِ الأشْخَاصِ لَفْظاً وَهْوَ عَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''80- مِنْ ذَاكَ أُمُّ عِرْيَطٍ لِلعَقْرَبِ''',
      ),
      _MotonSection(
        title: 'وَهكَذَا ثُعَالَةٌ لِلثَّعْلبِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''81- وَمِثْلُهُ بَرَّةُ لِلمَبَرَّه''',
      ),
      _MotonSection(
        title: 'اسم الإشارة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''82- بِذَا لِمُفْرَدٍ مُذَكَّرٍ أشِرْ''',
      ),
      _MotonSection(
        title: 'بِذِي وَذِهْ تِي تَا عَلَى الأُنْثَى اقْتَصِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''83- وذَانِ تَانِ لِلمُثَنَّى المُرْتَفِعْ''',
      ),
      _MotonSection(
        title: 'وَفِي سِوَاهُ ذَيْنِ تَيْنِ اذْكُرْ تُطِعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''84- وَبِأُولَى أشِرْ لِجَمْعٍ مُطْلَقَا''',
      ),
      _MotonSection(
        title: 'وَالمَدُّ أوْلَى وَلَدَى البُعْدِ انْطِقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''85- بِالْكَاف حَرْفاً أوْ مَعَهْ''',
      ),
      _MotonSection(
        title: 'واللامُ إِنْ قَدَّمْتَ هَا مُمتَنِعهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''86- وَبِهُنَا أوْ هاهُنَا أشِرْ إلِى''',
      ),
      _MotonSection(
        title: 'دَانِى الْمكَانِ وَبِهِ الْكَافَ صِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''87- فِي البُعْدِ أوْ بِثَمَّ فُهْ أوْ هَنَّا''',
      ),
      _MotonSection(
        title: 'الاسم الموصول',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''88- مَوْصُولُ الاسْمَاءِ الَّذِي الأَنْثى الَّتي''',
      ),
      _MotonSection(
        title: 'وَالْيَا إذَا مَاثُنِّيا لا تُثْبِتِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''89- بَلْ مَا تَلِيهِ أَوْلِهِ الْعَلاَمَهْ''',
      ),
      _MotonSection(
        title: 'والنُّونُ إنْ تُشْدَدْ فَلا مَلامَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''90- وَالنُّونُ مِنْ ذَيْنِ وَتَيْنِ شُدِّدَا''',
      ),
      _MotonSection(
        title: 'أيْضاً وَتَعْوِيضٌ بِذَاكَ قُصِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''91- جَمْعُ الَّذِي الأُلَى الَّذِينَ مُطْلَقا''',
      ),
      _MotonSection(
        title: 'وَبَعْضُهُمْ بِالوَاوِ رَفْعاً نَطَقَاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''92- بالَّلاتِ والّلاِءِ الَّتِي قَدْ جُمِعَا''',
      ),
      _MotonSection(
        title: 'وَالَّلاءِ كالَّذِينَ نَزْراً وَقَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''93- وَمَنْ وَمَا وَأَلْ تُسَاوِي مَا ذُكِرْ''',
      ),
      _MotonSection(
        title: 'وَهكَذَا ذُو عِنْدَ طَيِّءٍ شُهِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''94- وَكَالَّتي أيْضاً لَدَيْهِمْ ذَاتُ''',
      ),
      _MotonSection(
        title: 'وَمَوْضِعَ اللاتِي أتَى ذَوَاتُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''95- وَمِثْلُ مَا ذَا بَعْدَ مَا اسْتِفْهَامِ''',
      ),
      _MotonSection(
        title: 'أوْ مَنْ إذَا لَمْ تُلْغَ فِي الْكَلاَمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''96- وَكُلُّهَا يَلْزَمُ بَعْدَهُ صِلَهْ''',
      ),
      _MotonSection(
        title: 'عَلَى ضَمِيرٍ لائِقٍ مُشْتَمِلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''97- وَجُمْلَةٌ أوْ شِبْهُهَا الَّذِي وُصِلْ''',
      ),
      _MotonSection(
        title: 'بِهِ كَمَنْ عِنْدِي الَّذِي ابْنُهُ كُفِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''98- وَصِفَةٌ صَرِيحَةٌ صِلَةُ ألْ''',
      ),
      _MotonSection(
        title: 'وَكَوْنُهَا بِمُعْرَبِ الأَفْعَالِ قَلَّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''99- أيٌّ كَمَا وَأُعْرِبَتْ مَا لَمْ تُضَفْ''',
      ),
      _MotonSection(
        title: 'وَصَدْرُ وَصْلِهَا ضَمِيرٌ انْحَذَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''100- وَبَعْضُهُمْ أعْرَبَ مُطْلَقاً وَفِي''',
      ),
      _MotonSection(
        title: 'ذَا الْحَذْفِ أيّاً غَيْرُ أيٍّ يَقْتَفي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''101- إنْ يُستَطَلْ وَصْلٌ وَإنْ لَمْ يُسْتَطَلْ''',
      ),
      _MotonSection(
        title: 'فَالْحَذْفُ نَزْرٌ وَأَبَوْا أنْ يُخْتَزَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''102- إِنْ صَلَحَ الْبَاقِي لِوَصْلٍ مُكْمِلِ''',
      ),
      _MotonSection(
        title: 'وَالْحَذْفُ عِنْدَهُمْ كَثِيرٌ مُنْجَلي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''103- فِي عَائِدٍ مُتَّصِلٍ إنِ انْتَصَبْ''',
      ),
      _MotonSection(
        title: 'بِفِعْلٍ أوْ وَصْفٍ كَمَنْ نَرْجُو يَهَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''104- كَذَاكَ حَذْفُ مَا بِوَصْفٍ خُفِضَا''',
      ),
      _MotonSection(
        title: 'كَأنْتَ قَاضٍ بَعْدَ أمْرٍ مِنْ قَضَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''105- كَذَا الَّذِي جُرَّ بِمَا الْمَوْصُولَ جَرْ''',
      ),
      _MotonSection(
        title: 'المُعَرَّف بأداة التعريف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''106- أَلْ حَرْفُ تَعْرِيفٍ أو الَّلامُ فَقَطْ''',
      ),
      _MotonSection(
        title: 'فَنَمَطٌ عَرَّفْتَ قُلْ فِيهِ النَّمَطْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''107- وَقَدْ تُزَادُ لازِماً كَالَّلاتِ''',
      ),
      _MotonSection(
        title: 'والآنَ والَّذِينَ ثُمَّ الَّلاتِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''108- وَلاضْطِرَارٍ كَبَناتَ الأوْبَرِ''',
      ),
      _MotonSection(
        title: 'كَذَاَ وَطِبْتَ الَّنفْسَ يَا قَيْسُ السَّرِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''109- وَبَعْضُ الأعْلاَمِ عَلَيْهِ دَخَلاَ''',
      ),
      _MotonSection(
        title: 'لِلَمْح مَا قَدْ كَانَ عَنْهُ نُقِلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''110- كَالفَضْلِ وَالْحَارِثِ وَالنُّعْمَانِ''',
      ),
      _MotonSection(
        title: 'فَذِكْرُ ذَا وَحَذْفُهُ سِيَّانِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''111- وَقَدْ يَصِيرُ عَلَماً بِالْغَلَبَهْ''',
      ),
      _MotonSection(
        title: 'مُضَافٌ أوْ مَصْحُوبُ ألْ كَالعَقَبَةْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''112- وَحَذْفَ ألْ ذِي إن تُنَادِ أوْتُضِفْ''',
      ),
      _MotonSection(
        title: 'الابتداء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''113- مُبْتَدأٌ زَيْدٌ وَعَاذِرٌ خَبَرْ''',
      ),
      _MotonSection(
        title: 'إنْ قُلْتَ زَيْدٌ عَاذِرٌ مَنِ اعْتَذَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''114- وَأَوَّلٌ مُبْتَدأٌ وَالثَّانِي''',
      ),
      _MotonSection(
        title: 'فَاعِلٌ اغْنَى فِي أَسَارٍ ذَانِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''115- وَقِسْ وَكَاسْتِفْهَامٍ النَّفْيُ وَقَدْ''',
      ),
      _MotonSection(
        title: 'يَجُوزُ نَحْوُ فَائِزٌ أُولُو الرَّشَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''116- وَالثَّانِ مُبْتَداً وَذَا الْوَصْفُ خَبَرْ''',
      ),
      _MotonSection(
        title: 'إنْ في سِوَى الإِفْرَادِ طِبْقاً اسْتقَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''117- وَرَفَعُوا مُبْتَدَأً بالاِبْتِدَا''',
      ),
      _MotonSection(
        title: 'كَذَاكَ رَفْعُ خَبَرٍ بِالْمُبْتَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''118- وَالْخَبَرُ الْجُزْءُ الْمُتِمُّ الفَائِدَهْ''',
      ),
      _MotonSection(
        title: 'كَاللهُ بَرٌّ وَالأَيَادِي شَاهِدَه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''119- وَمُفْرَداً وَيَأْتِي جُمْلَهْ''',
      ),
      _MotonSection(
        title: 'حَاوِيَةً مَعْنَى الَّذِي سِيقَتْ لَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''120- وَإنْ تكُنْ إيَّاهُ مَعْنىً اكْتَفَى''',
      ),
      _MotonSection(
        title: 'بِهَا كَنُطْقي اللهُ حَسْبِي وَكَفَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''121- والمُفْرَدُ الجَامِدُ فَارِغٌ وَإنْ''',
      ),
      _MotonSection(
        title: 'يُشْتَقَّ فَهْوَ ذُو ضَمِيرٍ مُسْتكِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''122- وَأَبْرِزَنْهُ مُطْلَقاً حَيْثُ تَلا''',
      ),
      _MotonSection(
        title: 'مَا لَيْسَ مَعْنَاهُ لَهُ مُحَصَّلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''123- وَأَخْبَرُوا بِظَرْفٍ أوْ بِحَرْفِ جَرْ''',
      ),
      _MotonSection(
        title: 'نَاوِينَ مَعْنَى كَائِنٍ أوِ اسْتََقَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''124- وَلا يَكُونُ اسْمُ زَمَانٍ خَبَرَا''',
      ),
      _MotonSection(
        title: 'عَنْ جُثَّةٍ وَإِنْ يُفِدْ فَأخْبِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''125- وَلاَ يَجُوزُ الابْتِدَا بِالنَّكِرَهْ''',
      ),
      _MotonSection(
        title: 'مَا لَمْ تُفِدْ كَعِنْدَ زَيْدٍ نَمِرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''126- وَهَلْ فَتَىً فِيكُم فَمَا خِلٌّ لَنَا''',
      ),
      _MotonSection(
        title: 'وَرَجُلٌ مِنَ الكِرَامِ عِنْدَنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''127- وَرَغْبَةٌ فِي الخَيْرِ خَيْرٌ وَعَمَلْ''',
      ),
      _MotonSection(
        title: 'بِرٍّ يَزِينُ وَلْيُقَسْ مَا لَمْ يُقَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''128- وَالأَصْلُ فِي الأَخْبَارِ أنْ تُؤَخَّرَا''',
      ),
      _MotonSection(
        title: 'وَجَوَّزُوا التَّقدِيمَ إذْ لا ضَرَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''129- فَامْنَعْهُ حِينَ يَسْتَوِي الْجُزْءانِ''',
      ),
      _MotonSection(
        title: 'عُرْفًا وَنُكْراً عَادِمَيْ بَيَانِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''130- كَذَا إذَا مَا الْفِعْلُ كَانَ الْخَبَرَا''',
      ),
      _MotonSection(
        title: 'أوْ قُصِدَ اسْتِعمَالُهُ مُنْحَصِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''131- أوْ كَانَ مُسْنَداً لِذِي لامِ ابْتِدَا''',
      ),
      _MotonSection(
        title: 'أوْ لازِمِ الصَّدْرِ كَمَنْ لِي مُنْجِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''132- وَنَحْوُ عِنْدِي دِرْهَمٌ وَلِيَ وَطَرْ''',
      ),
      _MotonSection(
        title: 'مُلْتَزَمٌ فِيهِ تَقَدُّمُ الْخَبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''133- كَذَا إذا عَادَ عَلَيْهِ مُضْمَرُ''',
      ),
      _MotonSection(
        title: 'مِمَّا بِهِ عَنْهُ مُبِيناً يُخْبَرُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''134- كَذَا إذَا يَسْتَوْجِبُ التَّصْدِيرا''',
      ),
      _MotonSection(
        title: 'كَأيْنَ مَنْ عَلِمْتَهُ نَصِيراَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''135- وَخَبَرَ الْمَحْصُورِ قَدِّمْ أبَدَا''',
      ),
      _MotonSection(
        title: 'كَمَالَنَا إلاَّ اتِّبَاعُ أحْمَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''136- وَحَذْفُ مَا يُعْلَمُ جَائِزٌ كَمَا''',
      ),
      _MotonSection(
        title: 'تَقُولُ زَيْدٌ بَعْدَ مَنْ عِنْدَكُما',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''137- وَفِي جَوَابِ كَيْفَ زَيْدٌ قُلْ دَنِفْ''',
      ),
      _MotonSection(
        title: 'فَزَيْدٌ اسْتُغْنِيَ عَنْهُ إذْ عُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''138- وَبَعْدَ لَوْلا غَالِباً حَذْفُ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'حَتْمٌ وَفِي نَصِّ يَمينٍ ذَا اسْتَقَرّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''139- وَبَعْدَ وَاوٍ عَيَّنَتْ مَفْهُومَ مَعْ''',
      ),
      _MotonSection(
        title: 'كَمِثْلِ كُلُّ صَانِعٍ وَمَا صَنَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''140- وَقَبْلَ حَالٍ لاَ يَكُونُ خَبَرَا''',
      ),
      _MotonSection(
        title: 'عَنِ الَّذِي خَبَرُهُ قَدْ أُضْمِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''141- كَضَرْبِيَ العَبْدَ مُسِيئاً وأتَمْ''',
      ),
      _MotonSection(
        title: 'تَبْيِينيَ الْحَقَّ مَنُوطاً بِالحِكَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''142- وَأخْبَرُوا بِاثْنَيْنِ أوْ بِأكْثَرا''',
      ),
      _MotonSection(
        title: 'كان وأخواتها',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''143- تَرْفَعُ كَانَ المبْتَدَا اسْماً وَالْخبَرْ''',
      ),
      _MotonSection(
        title: 'تَنْصِبُهُ كَكَانَ سَيِّداً عُمَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''144- كَكَانَ ظَلَّ بَاتَ أضْحَى أصْبَحَا''',
      ),
      _MotonSection(
        title: 'أمْسى وَصَارَ لَيْسَ زَالَ بَرِحَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''145- فَتِىءَ وَانْفَكَّ وَهذِى الأرْبَعَهْ''',
      ),
      _MotonSection(
        title: 'لِشِبْهِ نَفْيٍ أوْ لِنَفْيٍ مُتْبَعَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''146- وَمِثْلُ كَانَ دَامَ مَسْبُوقاً بِمَا''',
      ),
      _MotonSection(
        title: 'كَأعْطِ مَادُمْتَ مُصِيباً دِرْهَما',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''147- وَغَيْرُ مَاضٍ مِثْلَهُ قَدْ عَمِلاَ''',
      ),
      _MotonSection(
        title: 'إنْ كانَ غَيْرُ الْمَاضِ مِنْهُ اسْتُعْمِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''148- وَفِي جَمِيعِهَا تَوَسُّطَ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'أَجِزْ وَكُلٌّ سَبْقَهُ دَامَ حَظَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''149- كَذَاكَ سَبْقُ خَبَرٍ مَا النَّافِيَهْ''',
      ),
      _MotonSection(
        title: 'فَجىء بها مَتْلُوَّةً لاَ تَالِيَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''150- وَمَنْعُ سَبْقِ خَبَرٍ لَيْسَ اصْطُفِي''',
      ),
      _MotonSection(
        title: 'وَذُو تَمَامٍ مَا بِرَفْعٍ يَكْتَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''151- وَمَا سِوَاهُ نَاقِصٌ والنَّقْصُ فِي''',
      ),
      _MotonSection(
        title: 'فَتِىءَ لَيْسَ زَالَ دَائِماً قُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''152- وَلا يَلِي الْعَامِلَ مَعْمُولُ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'إلاَّ إذَا ظَرْفاً أَتَى أوْ حَرْفَ جَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''153- وَمُضْمَرَ الشَّانِ اسْماً انْوِ إِنْ وَقَعْ''',
      ),
      _MotonSection(
        title: 'مُوهِمُ مَا اسْتَبَانَ أَنَّهُ امْتَنَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''154- وَقَدْ تُزَادُ كَانَ فِي حَشْوٍ كَمَا''',
      ),
      _MotonSection(
        title: 'كَانَ أصَحَّ عِلْمَ مَنْ تَقَدَّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''155- وَيَحْذِفُونَهَا وَيُبْقُونَ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ إِنْ وَلَوْ كَثيراً ذَا اشْتَهَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''156- وَبَعْدَ أنْ تَعْوِيضُ مَا عَنْهَا ارْتُكِبْ''',
      ),
      _MotonSection(
        title: 'كَمِثْلِ أمَّا أنْتَ بَرًّا فَاقْتَرِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''157- وَمِنْ مُضَارِعٍ لِكَانَ مُنْجَزِمْ''',
      ),
      _MotonSection(
        title: 'فصلّ في ما ولا ولات وإن المشبّهات بليس',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''158- إِعْمَالَ لَيْسَ أُعْمِلَتْ مَا دُونَ إنْ''',
      ),
      _MotonSection(
        title: 'مَعَ بَقَا النَّفْي وَتَرْتيبٍ زُكِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''159- وَسَبْقَ حَرْفِ جَرٍّ أوْ ظَرْفٍ كَمَا''',
      ),
      _MotonSection(
        title: 'بِي أنْتَ مَعْنِياًّ أجَازَ العُلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''160- وَرَفْعَ مَعْطُوفٍ بِلكِنْ أوْ بِبَلْ''',
      ),
      _MotonSection(
        title: 'مِنْ بَعْدِ مَنْصوُبٍ بِمَا الزم حَيْثُ حَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''161- وَبَعْدَ مَا وَلَيْسَ جَرَّ البَا الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ لا وَنَفْي كَانَ قَدْ يُجَرّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''162- فِي النَّكِرَاتِ أُعْمِلَتْ كَلَيْسَ لا''',
      ),
      _MotonSection(
        title: 'وَقَدْ تَلِي لاَتَ وَإنْ ذَا الْعَمَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''163- وَمَا لِلاَتَ فِي سِوَى حِينٍ عَمَلْ''',
      ),
      _MotonSection(
        title: 'أفْعَالُ المُقَارَبَةِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''164- كَكَانَ كَادَ وَعَسَى لَكِنْ نَدَرْ''',
      ),
      _MotonSection(
        title: 'غَيْرُ مُضَارِعٍ لِهذَيْنِ خَبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''165- وَكَوْنُهُ بِدُونِ أنْ بَعْدَ عَسَى''',
      ),
      _MotonSection(
        title: 'نَزْرٌ وَكَادَ الأَمْرُ فِيهِ عُكِسَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''166- وَكَعَسَى حَرَى ولَكِنْ جُعِلاَ''',
      ),
      _MotonSection(
        title: 'خَبَرُهَا حَتماً بِأَنْ مُتَّصِلاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''167- وَأَلْزَمُوا اخْلَوْلَقَ أَنْ مِثْلَ حَرَى''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ أَوْشَكَ انْتِفَا أَنْ نَزُرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''168- وَمِثْلُ كَادَ فِي الأصَحِّ كَرَبَا''',
      ),
      _MotonSection(
        title: 'وَتَرْكُ أنْ مَعْ ذِي الشُّرُوعِ وَجَبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''169- كَأَنْشَأَ السَّائِقُ يَحْدُو وَطَفِقْ''',
      ),
      _MotonSection(
        title: 'كَذَا جَعَلْتُ وَأَخَذْتُ وَعَلِقُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''170- وَاسْتَعْمَلُوا مُضَارِعاً لأَوْشَكَا''',
      ),
      _MotonSection(
        title: 'وَكَادَ لا غَيْرُ وَزَادُوا مُوشِكَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''171- بَعْدَ عَسَى اخْلَوْلَقَ أوْشَكْ قَدْ يَرِدْ''',
      ),
      _MotonSection(
        title: 'غِنىً بِأَنْ يَفْعَلَ عَنْ ثَانٍ فُقِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''172- وَجَرِّدَنْ عَسَى أوِ ارْفَعْ مُضْمَرَا''',
      ),
      _MotonSection(
        title: 'بِهَا إذَا اسْمٌ قَبْلَهَا قَدْ ذُكِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''173- وَالفَتْحَ وَالكَسْرَ أجِزْ فِي السِّينِ مِنْ''',
      ),
      _MotonSection(
        title: 'إنَّ وَأَخَوَاتُهَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''174- لإِنَّ أنَّ لَيْتَ لكِنَّ لَعَلّ''',
      ),
      _MotonSection(
        title: 'كَأنَّ عَكْسُ مَا لِكَانَ منْ عَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''175- كَإنَّ زَيْداً عَالِمٌ بِأَنِّي''',
      ),
      _MotonSection(
        title: 'كُفْءٌ وَلكِنَّ ابْنَهُ ذُو ضِغْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''176- وَرَاعِ ذَا التَّرْتِيبَ إلاَّ فِي الَّذِي''',
      ),
      _MotonSection(
        title: 'كَلَيْتَ فِيهَا أوْ هُنَا غَيْرَ الْبَذِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''177- وَهَمْزَ إِنَّ افْتَحْ لِسَدِّ مَصْدَرِ''',
      ),
      _MotonSection(
        title: 'مَسَدَّهَا وَفِي سِوَى ذَاكَ اكْسِرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''178- فَاكْسِرْ فِي الابْتِدَا وَفِي بَدْءِ صِلَهْ''',
      ),
      _MotonSection(
        title: 'وَحَيْثُ إِنَّ لِيَمِينٍ مُكْمِلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''179- أوْ حُكِيَتْ بِالْقَوْلِ أوْ حَلَّتْ مَحَلّ''',
      ),
      _MotonSection(
        title: 'حَالٍ كَزُرْتُهُ وَإِنِّي ذُو أَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''180- وَكَسَرُوا مِنْ بَعْدِ فِعْلٍ علِّقَا''',
      ),
      _MotonSection(
        title: 'بِالَّلامِ كَاعْلَمْ إِنَّهُ لَذُو تُقَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''181- بَعْدَ إِذَا فُجَاءَةٍ أوْ قَسَمِ''',
      ),
      _MotonSection(
        title: 'لاَ لاَمَ بَعْدَهُ بِوَجْهَيْنِ نُمِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''182- مَعْ تِلْوِفَا الْجَزَا وَذَا يَطَّرِدُ''',
      ),
      _MotonSection(
        title: 'فِي نَحْوِ خَيْرُ الْقَوْلِ إِنِّي أَحْمَدُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''183- وَبَعْدَ ذَاتِ الْكَسْرِ تَصْحَبُ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'لامُ ابْتِدَاءِ نَحْوُ إنِّي لَوَزَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''184- وَلاَ يَلِي ذِي الَّلامَ مَا قَدْ نُفِيَا''',
      ),
      _MotonSection(
        title: 'وَلاَ مِنَ الأَفْعَالَ مَا كَرَضِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''185- وَقَدْ يَلِيَهَا مَعَ قَدْ كَإنّ ذَا''',
      ),
      _MotonSection(
        title: 'لَقَد سمَا عَلَى الْعِدَا مُسْتَحْوِذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''186- وَتَصْحَبُ الْوَاسِطَ مَعْمُولَ الْخَبَرْ''',
      ),
      _MotonSection(
        title: 'وَالْفَصْلَ وَاسْماً حَلَّ قَبْلَهُ الْخَبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''187- وَوَصْلُ مَا بِذِي الحُرُوفِ مُبْطِلٌ''',
      ),
      _MotonSection(
        title: 'إعْمَالَهَا وَقَدْ يُبَقَّى العَمَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''188- وَجَائِزٌ رَفْعُكَ مَعْطُوفاً عَلَى''',
      ),
      _MotonSection(
        title: 'مَنْصُوبِ إنَّ بَعْدَ أنْ تَسْتَكْمِلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''189- وَأُلْحِقَتْ بِإنَّ لكِنَّ وَأنَّ''',
      ),
      _MotonSection(
        title: 'منْ دُونِ لَيْتَ وَلَعَلَّ وَكَأَنَّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''190- وَخُفِّفَتْ إنَّ فَقَلَّ الْعَمَلُ''',
      ),
      _MotonSection(
        title: 'وَتَلْزَمُ الَّلامُ إذَا مَا تُهْمَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''191- وَرُبَّمَا اسْتُغْنِيَ عَنْهَا إنْ بَدَا''',
      ),
      _MotonSection(
        title: 'مَا نَاطِقٌ أرَادَهُ مُعْتَمِداً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''192- وَالْفِعْلُ إنْ لَمْ يَكُ نَاسِخاً فَلاَ''',
      ),
      _MotonSection(
        title: 'تُلْفِيهِ غَالِباً بإِنْ ذِي مُوصَلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''193- وَإنْ تُخَفَّفُ أَنَّ فَاسْمُهَا اسْتَكَنّ''',
      ),
      _MotonSection(
        title: 'وَالْخَبَر اجْعَلْ جُمْلَةً منْ بَعْدِ أَنّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''194- وإِنْ يَكُنْ فِعْلاً وَلَمْ يَكُنْ دُعَا''',
      ),
      _MotonSection(
        title: 'وَلَمْ يَكُنْ تَصْرِيفُه مُمْتَنِعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''195- فَالأَحْسَنُ الْفَصْلُ بِقَدْ أوْ نَفْي أوْ''',
      ),
      _MotonSection(
        title: 'تَنْفِيسٍ أوْ لَوْ وَقَلِيلٌ ذِكْرُ لَوْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''196- وَخُفِّفَتْ كَأَنَّ أيْضاً فَنُوِي''',
      ),
      _MotonSection(
        title: 'لاَ الّتِي لِنَفْي الْجِنْس',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''197- عَمَلَ إنَّ اجْعَلْ لِلاَفِي نَكِرَهْ''',
      ),
      _MotonSection(
        title: 'مُفْرَدَةً جَاءَتْكَ أوْ مُكَرَّرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''198- فَانْصِبْ بِهَا مُضَافاً أوْ مُضَارِعَهْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ ذَاكَ الْخَبَرَ اذْكُرْ رَافِعَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''199- وَرَكِّبِ الْمُفْرَدَ فَاتِحاً كَلاَ''',
      ),
      _MotonSection(
        title: 'حَوْلَ وَلاَ قُوَّةَ وَالثَّانِ اجْعَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''200- مَرْفُوعاً أوْ مَنْصُوباً أوْ مُرَكَّباً''',
      ),
      _MotonSection(
        title: 'وَإِنْ رَفَعْتَ أوّلاً لاَ تَنْصِبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''201- وَمُفْرَداً نَعْتاً لِمَبْنىٍّ يَلي''',
      ),
      _MotonSection(
        title: 'فَافْتَحْ أَوِ انْصِبَنْ أوِ ارْفَعْ تَعْدِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''202- وَغَيْرَ مَا يَلِي وَغَيْرَ الْمُفْرَدِ''',
      ),
      _MotonSection(
        title: 'لا تَبْنِ وَانِصِبْهُ أوِ الرَّفْعَ اقْصِدِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''203- وَالْعَطْفُ إنْ لَمْ تَتَكَرَّرْ لا احْكُما''',
      ),
      _MotonSection(
        title: 'لَهُ بِمَا لِلنَّعْتِ ذِي الْفَصْلِ انْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''204- وَأَعْطِ لاَ مَعْ هَمْزَةِ استِفْهَامِ''',
      ),
      _MotonSection(
        title: 'مَا تَسْتَحِقُّ دُونَ الاسْتِفْهَامِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''205- وَشَاعَ فِي ذَا البَابِ إسْقَاطُ الخَبَرْ''',
      ),
      _MotonSection(
        title: 'ظَنَّ وَأَخَوَاتُهَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''206- انْصِبْ بِفِعْلِ الْقَلْبِ جُزْأَي ابْتِداَ''',
      ),
      _MotonSection(
        title: 'أعْنِي رأَى خَالَ عَلِمْتُ وَجَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''207- ظَنَّ حَسِبْتُ وَزَعَمتُ مَعَ عَدْ''',
      ),
      _MotonSection(
        title: 'حَجَا دَرَى وَجَعَلَ اللَّذْ كَاْعْتَقَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''208- وَهَبْ تَعَلَّمْ وَالَّتِي كَصَيَّرا''',
      ),
      _MotonSection(
        title: 'أيْضاً بِهَا انْصِبْ مُبْتَداً وَخَبَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''209- وَخُصّ بِالتَّعْلِيقِ والإلْغَاءِ مَا''',
      ),
      _MotonSection(
        title: 'مِنْ قَبْلِ هَبْ والأَمْرَ هَبْ قَدْ أُلْزِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''210- كَذَا تَعَلَّمْ وَلِغَيْرِ الْمَاضِ مِنْ''',
      ),
      _MotonSection(
        title: 'سِوَاهُمَا اجْعَلْ كُلَّ مَالَهُ زُكِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''211- وَجَوِّزِ الإِلْغَاءَ لا فِي الابْتِدَا''',
      ),
      _MotonSection(
        title: 'وانْوِ ضَمِيرَ الشَّانِ أوْ لامَ ابْتِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''212- فِي مُوهِمٍ إلْغَاءَ مَا تَقَّدمَا''',
      ),
      _MotonSection(
        title: 'والْتَزِمِ التَّعلِيقَ قَبْلَ نَفْيِ مَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''213- وَإنْ وَلا لامُ ابْتداءٍ أوْ قَسَمْ''',
      ),
      _MotonSection(
        title: 'كَذَا والاسْتِفْهَامُ ذَا لَهُ انْحَتَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''214- لِعِلْمِ عِرْفَانٍ وَظَنِّ تُهَمَه''',
      ),
      _MotonSection(
        title: 'تَعْدِيةٌ لِوَاحِدٍ مُلْتَزَمَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''215- وَلِرَأى الرُّؤيا انْمِ مَا لِعَلِمَا''',
      ),
      _MotonSection(
        title: 'طَالِبَ مَفْعُولَيْنِ مِنْ قَبْلُ انْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''216- ولاَ تُجِزْ هُنَا بِلاَ دَلِيلِ''',
      ),
      _MotonSection(
        title: 'سُقُوطَ مَفْعْولَيْنِ أوْ مَفْعُولِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''217- وَكتَظُنُّ اجْعلْ تَقُولُ إنْ وَلِي''',
      ),
      _MotonSection(
        title: 'مُسْتَفْهَماً بِهِ وَلَمْ يَنْفَصِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''218- بِغَيْرِ ظَرْفٍ أوْ كَظَرْفٍ أوْ عَمَلْ''',
      ),
      _MotonSection(
        title: 'وَإنْ بِبعْضٍ ذِي فَصَلْتَ يُحْتَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''219- وَأُجْرِيَ القَوْلُ كَظَنٍّ مُطْلَقَا''',
      ),
      _MotonSection(
        title: 'أَعْلَمَ وأَرَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''220- إلى ثَلاَثةٍ رَأى وَعَلِمَا''',
      ),
      _MotonSection(
        title: 'عَدّوْا إذا صَارَا أرَى وأعْلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''221- ومَا لِمَفْعُولَيْ عَلِمْتُ مُطْلَقَا''',
      ),
      _MotonSection(
        title: 'لِلثَّانِ وَالثَّالِثِ أيْضاً حُقِّقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''222- وَإنْ تَعَدَّيَا لِوَاحدٍ بِلا''',
      ),
      _MotonSection(
        title: 'هَمْزٍ فَلاِثْنَيْنِ بِهِ تَوَصَّلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''223- وَالثَّانِ مِنْهُمَا كَثَانِي اثْنَيْ كَسَا''',
      ),
      _MotonSection(
        title: 'فَهْوَ بِهِ فِي كُلِّ حُكْمٍ ذُو ائْتِسَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''224- وَكَأرَى السَّابِقِ نَبَّا أخْبَرا''',
      ),
      _MotonSection(
        title: 'الفاعل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''225- اَلْفَاعِلُ الَّذِي كَمَرْفُوعَيْ أَتَى''',
      ),
      _MotonSection(
        title: 'زَيْدٌ مُنِيراً وَجْهُهُ نِعْمَ الْفَتَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''226- وَبَعْدَ فِعْلٍ فَاعلٌ فَإنْ ظَهَرْ''',
      ),
      _MotonSection(
        title: 'فَهْوَ وَإلاّ فَضَمِيرٌ اسْتَتَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''227- وَجَرِّدِ الْفِعْلَ إذَا مَا أُسْنِدَا''',
      ),
      _MotonSection(
        title: 'لاِثْنَيْنِ أَوْ جَمْعٍ كَفَازَ الشُّهَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''228- وَقَدْ يُقَالُ سَعِدَا وَسَعِدوا''',
      ),
      _MotonSection(
        title: 'وَالْفِعْلُ لِلظَّاهِرِ بَعْدُ مُسْنَدُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''229- وَيَرْفَعُ الْفَاعِلَ فِعْلٌ أُضْمِرَا''',
      ),
      _MotonSection(
        title: 'كَمِثْلِ: زَيْدٌ فِي جَوَابِ: مَنْ قَرَا؟',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''230- وَتَاءُ تَأنِيثٍ تَليِ المَاضِي إذَا''',
      ),
      _MotonSection(
        title: 'كَانَ لأِنْثَى كَأَبَتً هِنْدُ الأَذَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''231- وَإِنَّمَا تَلْزَمُ فِعْلَ مُضْمرِ''',
      ),
      _MotonSection(
        title: 'مُتَّصِلٍ أَوْ مُفْهِمٍ ذَاتَ حَرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''232- وَقَدْ يُبِيْحُ الْفَصْلُ تَرْكَ التّاءِ فِي''',
      ),
      _MotonSection(
        title: 'نَحْوِ أَتَى الْقَاضِيَ بِنْتُ الْوَاقِفِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''233- وَالْحَذْفُ مَعْ فَصْلٍ بِإلاَّ فُضِّلاَ''',
      ),
      _MotonSection(
        title: 'كَمَا زَكَا إِلاَّ فَتَاةُ ابْنِ الْعَلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''234- والْحَذْفُ قَدْ يَأْتِي بلا فَصْلٍ وَمَعْ''',
      ),
      _MotonSection(
        title: 'ضميرِ ذِي المْجَازِ فِي شِعْرٍ وَقَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''235- وَالتَّاءُ مَعْ جَمْعٍ سِوَى السَّالِمِ مِنْ''',
      ),
      _MotonSection(
        title: 'مُذَكَّرٍ كَالتَّاءِ مَعْ إِحْدَى اللَّبِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''236- وَالْحَذْفَ فِي نِعْمَ الْفَتاةُ اسْتَحْسَنُوا''',
      ),
      _MotonSection(
        title: 'لأِنَّ قَصْدَ الْجِنْسِ فِيهِ بَيِّنُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''237- والأصْلُ فِي الْفَاعِل أَنْ يَتَّصِلاَ''',
      ),
      _MotonSection(
        title: 'وَالأَصْلُ فِي الْمَفْعُولِ أَنْ يَنْفَصِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''238- وَقَدْ يُجَاءُ بِخِلاَفِ الأَصْلِ''',
      ),
      _MotonSection(
        title: 'وَقَدْ يَجِي الْمَفْعُولُ قَبْلَ الْفِعْلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''239- وَأَخِّرِ الْمَفْعُولَ إِنْ لَبْسٌ حُذِرْ''',
      ),
      _MotonSection(
        title: 'أَوْ أُضْمِرَ الْفَاعِلُ غَيْرَ مُنْحَصِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''240- وَمَا بِإلاَّ أَوْ بِإِنَّمَا انْحَصَرْ''',
      ),
      _MotonSection(
        title: 'أَخِّرْ وَقَدْ يَسْبِقُ إِنْ قَصْدٌ ظَهَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''241- وَشَاعَ نَحْوُ خَافَ رَبَّهُ عُمَرْ''',
      ),
      _MotonSection(
        title: 'النائب عن الفاعل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''242- يَنُوبُ مَفْعُولٌ بِهِ عَنْ فَاعِلِ''',
      ),
      _MotonSection(
        title: 'فِيما لَهُ كَنيِلَ خَيْرُ نَائِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''243- فَأَوَّلَ الْفِعْلِ اضْمُمَنْ وَالمُتَّصِلْ…بِالآخِرِ اكْسِرْ فِي مُضِيٍّ كَوُصِلْ
244- وَاجْعَلْهُ مِنْ مُضَارِعٍ مُنْفَتِحَا''',
      ),
      _MotonSection(
        title: 'كَيَنْتَحِي الْمَقُولِ فِيهِ يُنْتَحَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''245- وَالثَّانِيَ التَّالِيَ تَا الْمَطَاوَعَهْ''',
      ),
      _MotonSection(
        title: 'كَالأَوَّلِ اجْعَلْهُ بِلاَ مُنَازَعَهُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''246- وَثَالِثَ الَّذِي بِهَمْزِ الْوَصْلِ''',
      ),
      _MotonSection(
        title: 'كَالأَوَّلِ اجْعَلَنَّهُ كَاسْتُحْلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''247- وَاكْسِرْ أَوَ اشْمِمْ فَا ثُلاَثِيٍّ أُعِلّ''',
      ),
      _MotonSection(
        title: 'عَيْناً وَضَمٌّ جَاكَبُوعَ فَاحْتُمِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''248- وَإِنْ بِشَكْلٍ خِيفَ لَبْسٌ يُجْتَنَبْ''',
      ),
      _MotonSection(
        title: 'وَمَا لِبَاعَ قَدْ يُرَى لِنَحْوِ حَبّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''249- وَمَا لِفَا بَاعَ لِمَا الْعَيْنُ تَلِي''',
      ),
      _MotonSection(
        title: 'فِي اخْتَارَ وَانْقَادَ وَشِبْهٍ يَنْجَلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''250- وَقَابِلٌ مِنْ ظَرْفٍ أوْ مِنْ مَصْدَرِ''',
      ),
      _MotonSection(
        title: 'أَوْ حَرْفِ جَرٍّ بِنَيِابَةٍ حَرِى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''251- وَلاَ يَنُوبُ بَعْضُ هذِي إِنْ وُجِدْ''',
      ),
      _MotonSection(
        title: 'فِي اللَّفْظِ مَفْعُولٌ بِهِ وَقَدْ يَرِدُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''252- وَبِاتِّفَاقٍ قَدْ يَنُوبُ الثَّانِ مِنْ''',
      ),
      _MotonSection(
        title: 'بَابِ كَسَا فِيمَا الْتِباسُهُ أُمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''253- فِي بَابِ ظَنَّ وَأَرَى الْمَنْعُ اشْتَهَرْ''',
      ),
      _MotonSection(
        title: 'وَلاَ أَرَى مَنْعاً إذَا القْصَدُ ظَهَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''254- وَمَا سِوَى النَّائِبِ ممَّا عُلِّقَا''',
      ),
      _MotonSection(
        title: 'اشتغال العامل عن المعمول',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''255- إِنْ مُضْمَرُ اسْمٍ سَابِقٍ فِعْلاً شَغَلْ''',
      ),
      _MotonSection(
        title: 'عَنْهُ بِنَصْبِ لَفْظِهِ أَوِ الْمَحَلّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''256- فَالسَّابِقَ انْصِبْهُ بِفعْلٍ أُضْمِرَا''',
      ),
      _MotonSection(
        title: 'حَتْماً مُوَافِقٍ لِمَا قَدْ أُظْهِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''257- وَالنَّصْبُ حَتْمٌ إَنْ تَلاَ السَّابِقُ مَا''',
      ),
      _MotonSection(
        title: 'يَخْتَصُّ بِالْفِعْلِ كَإِنْ وَحَيْثُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''258- وَإنْ تَلاَ السَّابِقُ مَا بِالِابْتدَا''',
      ),
      _MotonSection(
        title: 'يَخْتَصُّ فالرَّفْعَ الْتَزِمْهُ أَبَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''259- كَذَا إذَا الْفِعْلُ تَلاَ مَا لَمْ يَرِدْ''',
      ),
      _MotonSection(
        title: 'مَا قَبْلُ مَعْمُولاً لِمَا بَعْدُ وُجِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''260- وَاخْتِيرَ نَصْبُ قَبْلَ فِعْلٍ ذِي طَلَبْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ مَا إِيلاَؤُهُ الْفِعْلَ غَلَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''261- وَبَعْدَ عَاطِفٍ بِلاَ فَصْلٍ عَلَى''',
      ),
      _MotonSection(
        title: 'مَعْمُولِ فِعْلٍ مُسْتَقِرٍّ أَوَّلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''262- وَإِنْ تَلاَ الْمَعْطُوفُ فِعْلاً مُخْبَرَا''',
      ),
      _MotonSection(
        title: 'بِهِ عَنِ اسْمٍ فَاعْطِفَنْ مُخَيَّرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''263- وَالرَّفْعُ فِي غَيرِ الَّذي مَرَّ رَجَحْ''',
      ),
      _MotonSection(
        title: 'فَمَا أُبِيحَ افْعَلْ وَدَعْ مَا لَمْ يُبَحْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''264- وَفَصْلُ مَشْغُولٍ بِحَرْفِ جَرِّ''',
      ),
      _MotonSection(
        title: 'أَوْ بِإِضَافَةٍ كَوَصْلٍ يَجْرِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''265- وَسَوِّ في ذَا الْبَابِ وَصْفاً ذَا عَمَلْ''',
      ),
      _MotonSection(
        title: 'بِالْفِعْلِ إِنْ لَمْ يَكُ مَانعٌ حَصَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''266- وَعُلْقَةٌ حَاصِلَةٌ بِتَابِعِ''',
      ),
      _MotonSection(
        title: 'تعدي الفعل ولزومه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''267- عَلاَمَةُ الْفِعْلِ الْمُعَدَّى أَنْ تَصِلْ''',
      ),
      _MotonSection(
        title: 'هَا غَيْرِ مَصْدَرٍ بِهِ نَحْوُ عَمِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''268- فَانْصِبْ بِهِ مَفْعولَهُ إِنْ لَمْ يَنُبْ''',
      ),
      _MotonSection(
        title: 'عَنْ فَاعِلٍ نَحْوُ تَدَبَّرْتُ الْكُتُبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''269- وَلاَزِمٌ غيْرُ المُعَدَّى وَحْتِمْ''',
      ),
      _MotonSection(
        title: 'لُزُومُ أَفْعَالِ السَّجَايَا كَنَهِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''270- كَذَا افْعَلَلَّ وَالْمُضَاهِي اقْعَنْسَسَا''',
      ),
      _MotonSection(
        title: 'وَمَا اقْتَضَى نَظَافَةً أَوْ دَنَسَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''271- أَوْ عَرَضاً أَوْ طَاوَعَ المُعَدَّى''',
      ),
      _MotonSection(
        title: 'لِوَاحِدٍ كَمَدَّهُ فَامْتدَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''272- وَعَدِّ لاَزِماً بِحَرْفِ جَرِّ''',
      ),
      _MotonSection(
        title: 'وَإِنْ حُذِفْ فَالنَّصْبُ لْلِمُنْجَرِّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''273- نَقْلاً وَفِي أَنَّ وَأَنْ يَطَّرِدُ''',
      ),
      _MotonSection(
        title: 'مَعْ أَمْنِ لَبْسٍ كَعَجِبْتُ أَنْ يَدُوا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''274- وَالأَصْلُ سَبْقُ فَاعِلٍ مَعْنىً كَمَنْ''',
      ),
      _MotonSection(
        title: 'مِنْ أَلْبِسَنْ مَنْ زارَكُمْ نَسْجَ الْيَمَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''275- وَيَلْزَمُ الأَصْلُ لِمُوجِبٍ عَرَا''',
      ),
      _MotonSection(
        title: 'وَتَرْكُ ذَاكَ الأَصْلِ حَتْماً قَدْ يُرَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''276- وَحَذْفَ فَضْلَةٍ أَجِزْ إِنْ لَمْ يَضِرْ''',
      ),
      _MotonSection(
        title: 'كَحذْفِ مَا سِيقَ جَوَاباً أَوْ حُصِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''277- وَيُحْذَفُ النَّاصِبُهَا إِنْ عُلِما''',
      ),
      _MotonSection(
        title: 'التنازع في العمل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''278- إِنْ عَامِلاَنِ اقْتَضَيَا فِي اسْمٍ عَمَلْ''',
      ),
      _MotonSection(
        title: 'قَبْلُ فَلِلْوَاحِدِ مِنْهُمَا الْعَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''279- وَالثَّانِ أَوْلَى عِنْدَ أَهْلِ الْبَصْرَهْ''',
      ),
      _MotonSection(
        title: 'وَاخْتَارَ عَكْساً غَيْرُهُمْ ذَا أُسْرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''280- وَأَعْمِلِ الْمُهْمَلَ فِي ضَميِرِ مَا''',
      ),
      _MotonSection(
        title: 'تَنَازَعَاهُ والْتَزِمْ مَا الْتُزِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''281- كَيُحْسِنَانِ وَيُسِيءُ ابْنَاكَا''',
      ),
      _MotonSection(
        title: 'وَقَدْ بَغَى وَاعْتَدَيَا عَبْدَاكَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''282- وَلاَ تَجِىءْ مَعْ أَوَّلٍ قَدْ أُهْمِلاَ''',
      ),
      _MotonSection(
        title: 'بِمُضْمَرٍ لِغَيْرِ رَفْعٍ أُوهِلاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''283- بَلْ حَذْفَهُ الْزَمْ إِنْ يَكُنْ غَيْرَ خَبَرْ''',
      ),
      _MotonSection(
        title: 'وَأَخِّرَنْهُ إِنْ يَكُنْ هُوَ الْخَبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''284- وَأَظْهِرِ انْ يَكُنْ ضَمِيرٌ خَبَرا''',
      ),
      _MotonSection(
        title: 'لِغَيْرِ مَا يُطَابِقُ الْمُفَسِّرا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''285- نَحْوُ أََظُنُّ وَيَظُنَّانِي أَخَا''',
      ),
      _MotonSection(
        title: 'المفعول المطلق',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''286- اَلْمَصْدَرُ اسْمُ مَا سِوَى الزَّمَانِ مِنْ''',
      ),
      _MotonSection(
        title: 'مَدْلُولَيِ الْفِعْلِ كَأَمْنٍ مِنْ أَمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''287- بِمِثْلِهِ أَوْ فِعْلٍ أوْ وَصْفٍ نُصِبْ''',
      ),
      _MotonSection(
        title: 'وَكَوْنُهُ أَصْلاً لِهذَيْنِ انْتُخِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''288- تَوْكِيداً أوْ نَوْعاً يُبِينُ أَوْ عَدَدْ''',
      ),
      _MotonSection(
        title: 'كَسِرْتُ سَيْرَتَيْنِ سَيْرَ ذِي رَشَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''289- وَقَدْ يَنُوبُ عَنْهُ مَا عَلَيْهِ دَلّ''',
      ),
      _MotonSection(
        title: 'كَجِدَّ كُلَّ الْجِدِّ وَافْرَحِ الْجَذَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''290- وَمَا لِتَوْكِيدٍ فَوَحِّدْ أَبَدَا''',
      ),
      _MotonSection(
        title: 'وَثَنِّ وَاجْمَعْ غَيْرَهُ وَأَفْرِداَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''291- وَحَذْفُ عَامِلِ الْمُؤَكِّدِ امْتَنعْ''',
      ),
      _MotonSection(
        title: 'وَفِي سِوَاهُ لِدَلِيلٍ مُتَّسَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''292- وَالْحَذْفُ حَتْمٌ مَعَ آتٍ بَدَلاَ''',
      ),
      _MotonSection(
        title: 'مِنْ فِعْلِهِ كَنَدْلاً اللَّذْ كَانْدُلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''293- وَمَا لِتَفْصِيلٍ كَإمَّا مَنَّا''',
      ),
      _MotonSection(
        title: 'عَامِلُهُ يُحْذَفُ حَيْثُ عَنَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''294- كَذَا مُكَرَّرٌ وَذُو حَصْرٍ وَرَدْ''',
      ),
      _MotonSection(
        title: 'نَائِبَ فِعْلٍ لاِسْمِ عَيْنٍ اسْتَنَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''295- وَمِنْهُ مَا يَدْعُونَهُ مُؤَكِّدَا''',
      ),
      _MotonSection(
        title: 'لِنَفْسهِ أَوْ غَيْرِهِ فَالْمُبْتَداَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''296- نَحْوُ لَهُ عَلَيَّ أَلْف عُرْفَا''',
      ),
      _MotonSection(
        title: 'وَالثَّانِ كَابْنِي أَنْتَ حقَّاً صِرْفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''297- كَذَاكَ ذُو للَتَّشبِيهِ بَعْدَ جُمْلَهْ''',
      ),
      _MotonSection(
        title: 'المفعول له',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''298- يُنْصَبُ مَفْعُولاً لَه الْمصْدَرُ إِنْ''',
      ),
      _MotonSection(
        title: 'أَبَانَ تَعْلِيلاً كَجُدْ شُكْراً وَدنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''299- وَهْو بِمَا يَعْمَلُ فِيهِ مُتَّحدْ''',
      ),
      _MotonSection(
        title: 'وَقْتاً وَفَاعِلاً وَإنْ شَرْطٌ فُقِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''300- فَاجْرُرْهُ بِالْحَرْفِ وَلَيْسَ يَمْتَنِعْ''',
      ),
      _MotonSection(
        title: 'مَعَ الشُّرُوطِ كَلِزُهْدٍ ذَا قَنِعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''301- وَقَلَّ أَنْ يَصْحَبَهَا الْمُجَرَّدُ''',
      ),
      _MotonSection(
        title: 'وَالْعَكْسُ فِي مَصْحُوبِ أَلْ وَأنْشَدُوا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''302- "لاَ أَقْعُدُ الْجُبْنَ عَنِ الْهَيْجَاءِ''',
      ),
      _MotonSection(
        title: 'المفعول فيه وهو المسمى ظرفاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''303- اَلظَّرْفُ وقتٌ أَوْ مَكَانٌ ضُمِّنَا''',
      ),
      _MotonSection(
        title: 'فِي بِاطِّرَادٍ كَهُنَا امْكُثْ أَزْمُنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''304- فَانْصِبْهُ بِالْوَاقِعِ فِيهِ مُظْهَرَا''',
      ),
      _MotonSection(
        title: 'كَانَ وَإِلاَّ فَانْوِهِ مُقَدَّرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''305- وَكُلُّ وَقْتٍ قَابِلٌ ذَاكَ وَمَا''',
      ),
      _MotonSection(
        title: 'يَقْبَلُهُ الْمَكَانُ إلا مُبْهَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''306- نَحْوُ الجِهَاتِِ وَالمَقَادِيرِ وَمَا''',
      ),
      _MotonSection(
        title: 'صِيغَ مِنَ الْفِعْلِ كَمَرْمَى مِنْ رَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''307- وَشَرْطُ كَوْنِ ذَا مقِيساً أَنْ يَقَعْ''',
      ),
      _MotonSection(
        title: 'ظَرْفاً لِمَا فِي أَصْلِهِ مَعَهْ اجْتَمَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''308- وَمَا يُرَى ظَرْفاً وَغَيْرَ ظَرْفِ''',
      ),
      _MotonSection(
        title: 'فَذَاكَ ذُو تَصَرُّفٍ فِي الْعُرْفِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''309- وَغَيْرُ ذِي التَّصَرُّفِ الَّذِي لَزِمْ''',
      ),
      _MotonSection(
        title: 'ظَرْفِيَّةً أَوْ شِبْهَهَا مِنَ الْكَلْمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''310- وَقَدْ يَنُوبُ عَنْ مَكَانٍ مَصْدَرُ''',
      ),
      _MotonSection(
        title: 'المفعول معه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''311- يُنْصَبُ تَالِي الوَاوِ مَفْعُولاً مَعَهْ''',
      ),
      _MotonSection(
        title: 'فِي نَحْوِ سِيرِي وَالطَّرِيقَ مُسْرِعَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''312- بِمَا مِنَ الْفِعْلِ وَشِبْهِهِ سَبَقْ''',
      ),
      _MotonSection(
        title: 'ذَا النَّصْبُ لاَ بِالْوَاوِ فِي الْقَوْلِ الأَحَقّْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''313- وَبَعْدَ مَا اسْتِفْهَامٍ أوْ كَيْفَ نَصَبْ''',
      ),
      _MotonSection(
        title: 'بِفِعْلِ كَوْنٍ مُضْمَرٍ بَعْضُ الْعَرَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''314- وَالْعَطْفُ إنْ يُمْكِنْ بِلاَ ضَعْفٍ أَحَقْ''',
      ),
      _MotonSection(
        title: 'وَالنَّصْبُ مُخْتَارٌ لَدَى ضَعْفِ النَّسَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''315- وَالنَّصْبُ إِنْ لَمْ يَجُزِ الْعَطْفُ يَجِبْ''',
      ),
      _MotonSection(
        title: 'الاستثناء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''316- مَا اسْتَثْنَتِ الاَّ مَعْ تَمَامٍ يَنْتَصِبْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ نَفْيٍ أَوْ كَنَفْيٍ انْتُخِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''317- إتْبَاعُ مَا اتَّصَلَ وَانْصِبْ مَا انْقَطَعْ''',
      ),
      _MotonSection(
        title: 'وَعَنْ تَمِيمٍ فِيهِ إِبْدَالٌ وَقَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''318- وَغَيْرُ نَصْبِ سَابِقٍ فِي النَّفْيِ قَدْ''',
      ),
      _MotonSection(
        title: 'يَأْتِي وَلكِنْ نَصْبَهُ اخْتَرْ إِنْ وَرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''319- وَإِنْ يُفَرَّغْ سَابِقٌ إلاَّ لِمَا''',
      ),
      _MotonSection(
        title: 'بَعْدُ يَكُنْ كَمَا لَوِ الاَّ عُدِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''320- وَأَلْغِ إلاَّ ذَاتَ تَوْكيدٍ كَلاَ''',
      ),
      _MotonSection(
        title: 'تَمْرُرْ بِهِمْ إِلاَّ اَلْفَتَى إِلاَّ اَلْعَلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''321- وإنْ تُكَرَّرْ لاَ لِتَوكيدٍ فَمَعْ''',
      ),
      _MotonSection(
        title: 'تَفْرِيغٍ التَّأْثِيرَ بِالْعَامِلِ دَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''322- في وَاحِدٍ مِمَّا بِإلاَّ اسْتُثْني''',
      ),
      _MotonSection(
        title: 'وَلَيْسَ عَنْ نَصْبِ سِوَاهُ مُغْنيِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''323- وَدُونَ تَفْرِيغٍ مَعَ التَّقَدُّمِ''',
      ),
      _MotonSection(
        title: 'نَصْبَ الجْمَيعِ احْكُمْ بَهِ والتْزَمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''324- وَانْصِبْ لِتَأْخِيرٍ وَجِيءْ بِوَاحِدٍ''',
      ),
      _MotonSection(
        title: 'مِنْهَا كَمَا لَوْ كَانَ دُونَ زَائَدِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''325- كلم يَفُوا إِلاَّ امْرُؤٌ إِلاَّ عَلِي''',
      ),
      _MotonSection(
        title: 'وَحُكْمُهَا في الْقَصْدِ حُكْمُ الأَوَّلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''326- وَاسْتَثْنِ مَجْرُوراً بِغَيْرٍ مُعْرَبَا''',
      ),
      _MotonSection(
        title: 'بِمَا لِمُسْتَثْنىً بِإلاَّ نُسِبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''327- وَلِسِوىً سُوىً سَواءٍ اجْعَلاَ''',
      ),
      _MotonSection(
        title: 'عَلَى الأَصَحِّ مَا لِغَيْرٍ جُعِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''328- وَاسْتَثْنِ نَاصِباً بِلَيْسَ وَخَلاَ''',
      ),
      _MotonSection(
        title: 'وَبِعَدَا وَبِيَكُونُ بَعْدَ لاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''329- وَاجْرُرْ بِسَابِقَيْ يَكونُ إِنْ تُرِدْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ مَا انْصِبْ وَانْجِرَارٌ قَدْ يَرِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''330- وَحَيْثُ جَرَّا فَهُمَا حَرْفَانِ''',
      ),
      _MotonSection(
        title: 'كَمَا هُمَا إِنْ نَصَبَا فِعْلاَنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''331- وَكَخَلاَ حَاشَا وَلاَ تَصْحَبُ مَا''',
      ),
      _MotonSection(
        title: 'الحال',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''332- الْحَالُ وَصْفٌ فَضْلَةٌ مُنْتَصِبُ''',
      ),
      _MotonSection(
        title: 'مُفْهِمُ فِي حَالِ كَفَرْداً أَذْهَبُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''333- وَكَوْنُهُ مُنْتَقِلاً مُشْتَقَّا''',
      ),
      _MotonSection(
        title: 'يَغْلِبُ لكِنْ لَيْسَ مُسْتَحَقَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''334- وَيكْثُرُ الْجُمُودُ فِي سِعْرٍ وَفِي''',
      ),
      _MotonSection(
        title: 'مُبْدِي تَأَوُّلٍ بِلاَ تَكَلُّفِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''335- كَبِعْهُ مُدّاً بِكَذَا يَدًّا بِيَدْ''',
      ),
      _MotonSection(
        title: 'وَكَرَّ زَيْدٌ أَسَداً أَيْ كَأَسَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''336- وَالْحَالُ إِنْ عُرِّفَ لَفْظاً فَاعْتَقِدْ''',
      ),
      _MotonSection(
        title: 'تنْكِيرَهُ مَعْنى كَوَحْدَكَ اجْتَهِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''337- وَمَصْدَرٌ مُنكَّرٌ حَالاً يَقَعْ''',
      ),
      _MotonSection(
        title: 'بِكَثْرَةٍ كَبَغْتَةً زَيْدٌ طَلَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''338- وَلَمْ يُنكَّرْ غَالِباً ذُو الْحَالِ إِنْ''',
      ),
      _MotonSection(
        title: 'لَمْ يَتَأَخَّرْ أَوْ يُخَصَّصْ أَوْ يَبِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''339- مِنْ بَعْدِ نَفْيٍ أَوْ مُضَاهِيهِ كَلاَ''',
      ),
      _MotonSection(
        title: 'يَبْغِ امْرُؤٌ عَلَى امْرِىءٍ مُسْتَسْهِلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''340- وَسَبْقَ حَالٍ مَا بِحَرْفٍ جُرَّ قَدْ''',
      ),
      _MotonSection(
        title: 'أَبَوْا وَلاَ أَمْنَعُهُ فَقَدْ وَرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''341- وَلاَ تُجِزْ حَالاً مِنَ الْمُضَافِ لَهْ''',
      ),
      _MotonSection(
        title: 'إِلاَّ إِذَا اقْتَضى الْمُضَافُ عَمَلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''342- أَوْ كَانَ جُزْءَ مَالَهُ أُضِيفَا''',
      ),
      _MotonSection(
        title: 'أَوْ مِثْلَ جُزْئِهِ فَلاَ تَحِيفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''343- وَالْحَالُ إنْ يُنْصَبْ بِفِعْلٍ صُرِّفَا''',
      ),
      _MotonSection(
        title: 'أَوْ صِفَةٍ أَشْبَهَتِ الْمُصَرَّفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''344- فَجائِزٌ تَقْدِيْمُه كَمُسْرِعَا''',
      ),
      _MotonSection(
        title: 'ذَا رَاحِلٌ وَمُخْلِصًا زَيْدٌ دعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''345- وَعَامِلٌ ضُمِّنَ مَعْنَى الْفِعْلِ لاَ''',
      ),
      _MotonSection(
        title: 'حُرُوفَهُ مُؤَخَّراً لَنْ يَعْمَلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''346- كَتِلْكَ لَيْتَ وَكَأَنَّ وَنَدَرْ''',
      ),
      _MotonSection(
        title: 'نَحْوُ سَعِيدٌ مُسْتَقِرّاً فِي هَجَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''347- وَنَحْوُ زَيْدٌ مُفْرَداً أَنْفَعُ مِنْ''',
      ),
      _MotonSection(
        title: 'عَمْروٍ مُعَاناً مُسْتَجَازٌ لَنْ يَهِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''348- وَالْحَالُ قَدْ يَجِيءُ ذَا تَعَدُّدِ''',
      ),
      _MotonSection(
        title: 'لِمُفْرَدٍ فَاعْلَمْ وَغَيْرِ مُفْرَدِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''349- وَعَامِلُ الْحالِ بِهَا قَدْ أُكَّدَا''',
      ),
      _MotonSection(
        title: 'فِي نَحْوِ لاَ تَعْثَ فِي الأرضِ مُفْسِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''350- وَإِنْ تُؤَكِّدْ جُمْلَةً فَمُضْمَرُ''',
      ),
      _MotonSection(
        title: 'عَامِلُهَا وَلَفْظُهَا يُؤَخَّرُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''351- وَمَوْضِعَ الْحَالِ تَجِيءُ جُمْلَهْ''',
      ),
      _MotonSection(
        title: 'كَجَاءَ زَيْدٌ وَهْوَ نَاوٍ رِحْلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''352- وَذَاتُ بدء بِمُضَارعٍ ثَبَتُ''',
      ),
      _MotonSection(
        title: 'حَوَتْ ضَمِيراً ومِنَ الْواوِ خَلَتْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''353- وَذَاتُ وَاوٍ بَعْدَهَا انْوِ مُبْتَدَا''',
      ),
      _MotonSection(
        title: 'لَهُ الْمُضَارعَ اجْعَلَنَّ مُسْنَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''354- وَجُمْلَةُ الْحاَلِ سِوَى مَا قُدِّمَا''',
      ),
      _MotonSection(
        title: 'بِوَاوٍ أوْ بِمُضْمَرٍ أَوْ بِهِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''355- وَالْحَالُ قَدْ يُحْذَفُ مَا فِيهَا عَمِلْ''',
      ),
      _MotonSection(
        title: 'التمييز',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''356- اِسمٌ بِمَعْنَى مِنْ مُبِينٌ نَكِرَهْ''',
      ),
      _MotonSection(
        title: 'يُنْصَبُ تَمْيِيزاً بِمَا قَدْ فَسَّرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''357- كَشِبْرٍ أرْضًّا وَقَفِيزٍ بُرًّا''',
      ),
      _MotonSection(
        title: 'وَمَنَوَيْنِ عَسَلاً وَتَمْرًا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''358- وَبَعْدَ ذِي وَشِبْهِهَا اجْرُرْهُ إِذَا''',
      ),
      _MotonSection(
        title: 'أَضَفْتهَا كَمُدُّ حِنْطَةٍ غِذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''359- وَالنَّصْبُ بَعْدَ مَا أُضِيفَ وَجَبَا''',
      ),
      _MotonSection(
        title: 'إِنْ كَانَ مِثْلَ مِلْءُ الأَرْضِ ذَهَبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''360- وَالْفَاعِلَ الْمَعْنِي انْصبَنْ بِأَفْعَلاَ''',
      ),
      _MotonSection(
        title: 'مُفَضِّلاً كَأَنْتَ أَعْلى مَنْزِلاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''361- وَبَعْدَ كُلِّ مَا اقْتَضَى تَعَجُّبَا''',
      ),
      _MotonSection(
        title: 'مَيِّزْ كَأَكْرِمْ بِأَبِي بَكْرٍ أَبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''362- وَاجْرُرْ بِمِنْ إِنْ شِئْتَ غَيْرَ ذِي الْعَدَدْ''',
      ),
      _MotonSection(
        title: 'وَالْفَاعِلِ الْمَعْنَى كَطِبْ نَفْساً تُفَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''363- وَعَامِلَ التَّمْيِيزِ قَدِّمْ مُطْلَقَا''',
      ),
      _MotonSection(
        title: 'باب حروف الجر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''364- هَاكَ حُرُوفَ الْجَرِّ وَهْيَ مِنْ إلىَ''',
      ),
      _MotonSection(
        title: 'حَتَّى خَلا حَاشَا عَدَا في عَنْ عَلَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''365- مُذْ مُنْذُ رُبَّ اللّامُ كَيْ وَاوٌ وَتَا''',
      ),
      _MotonSection(
        title: 'وَالكَافُ وَالْبَا وَلَعَلَّ وَمَتَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''366- بِالظّاهِرِ اخْصُصْ مُنْذُ مُذْ وَحَتَّى''',
      ),
      _MotonSection(
        title: 'وَالْكَافَ وَالْوَاوَ وَرُبَّ وَالتَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''367-وَاخْصُصْ بِمُذْ وَمُنْذُ وَقْتاً وَبِرُبْ''',
      ),
      _MotonSection(
        title: 'مُنكَّراً وَالتَّاءُ لله وَرَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''368- وَمَا رَوَوْا مِنْ نَحْوِ رُبَّهُ فَتَى''',
      ),
      _MotonSection(
        title: 'نَزْرٌ كَذَا كَهَا وَنَحْوُهُ أَتَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''369- بَعِّضْ وَبَيِّن وابْتَدِئْ فِي الأَمْكِنَةْ''',
      ),
      _MotonSection(
        title: 'بِمَنْ وَقَدْ تَأْتِي لِبَدْءِ الأَزْمِنَةْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''370- وَزِيدَ فِي نَفيٍ وَشِبْهِهِ فَجَرْ''',
      ),
      _MotonSection(
        title: 'نَكِرَةً كَمَا لِبَاغٍ مِنْ مَفَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''371- لِلاِنْتِهَا حَتَّى وَلَامُ وَإلَى''',
      ),
      _MotonSection(
        title: 'وَمِنْ وَبَاءٌ يُفْهِمَانِ بَدلاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''372- وَالّلامُ لِلْمِلْكِ وَشِبْهِهِ وَفِي''',
      ),
      _MotonSection(
        title: 'تَعْدِيَةٍ أَيْضاً وَتَعْلِيلٍ قُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''373- وَزِيدَ وَالظَّرْفِيَّةَ اسْتَبِنْ بِبا''',
      ),
      _MotonSection(
        title: 'وَفَي وَقَدْ يُبَيِّنَانِ السَّبَبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''374-بِالْبَا اسْتَعِنْ وَعَدِّ عَوِّضْ ألْصِقِ''',
      ),
      _MotonSection(
        title: 'وَمِثْلَ مَعْ وَمِنْ وَعَنْ بَهَا انْطِقِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''375- عَلَى لِلاِسْتِعْلَا وَمَعْنَى فِي وَعَنْ''',
      ),
      _MotonSection(
        title: 'بَعَنْ تَجَاوُزاَ عَنَى مَنْ قَدْ فَطَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''376- وَقَدْ تَجَي مَوْضِعَ بَعْدٍ وَعَلَى''',
      ),
      _MotonSection(
        title: 'كَمَا عَلَى مَوْضِعَ عَنْ قَدْ جُعِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''377- شَبِّهْ بِكَافٍ وَبِهَا التَّعْلِيلُ قَدْ''',
      ),
      _MotonSection(
        title: 'يُعْنَى وَزَائِداً لِتَوْكِيدٍ وَرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''378- وَاسْتُعْمِلَ اسماً وَكَذَا عَنْ وَعَلَى''',
      ),
      _MotonSection(
        title: 'أوْ أُولِيَا الْفِعْلَ كَجِئْتُ مُذْ دَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''380-وَإِنْ يَجُرّا فِيْ مُضِيٍّ فَكَمِنْ هُمَا''',
      ),
      _MotonSection(
        title: 'وَفِي الْحُضُورِ مَعْنَى فِي اسْتَبِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''381- وَبَعْدَ مِنْ وَعَنْ وَبَاءٍ زِيدَ ما''',
      ),
      _MotonSection(
        title: 'فَلَمْ يَعُقْ عَنْ عَمَلٍ قَدْ عُلِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''382- وَزِيْدَ بَعْدَ رُبِّ وَالْكَافِ فَكَفْ''',
      ),
      _MotonSection(
        title: 'وَقَدْ يَلِيْهِمَا وَجَرٌّ لَمْ يُكَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''383- وَحُذِفَتْ رُبَّ فَجَرَّتْ بَعْدَ بَلْ''',
      ),
      _MotonSection(
        title: 'وَالفَا وَبَعْد الْوَاوِ شَاعَ ذَا الْعَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''384- وَقَدْ يُجَرُّ بِسِوَى رُبَّ لَدَى''',
      ),
      _MotonSection(
        title: 'ممّا تُضِيفُ احْذِفْ كَطُورِ سِينَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''386- وَالثَّانِيَ اجْرُرْ وَانْوِ أَوْ فِي إذا''',
      ),
      _MotonSection(
        title: 'لَمْ يَصْلُحِ الّا ذَاكَ وَالّلامَ خُذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''387- لِمَا سِوَى ذَيْنِكَ وَاخْصُصْ أوَّلا''',
      ),
      _MotonSection(
        title: 'أوْ أعْطِهِ التَّعْرِيفَ بالَّذي تَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''388- وَإِنْ يُشَابِهِ المُضَافُ يَفْعَلُ''',
      ),
      _MotonSection(
        title: 'وَصْفاً فَعَنْ تَنْكِيرِهِ لا يُعْزَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''389- كَرُبَّ رَاجينَا عَظِيمِ الاْمَلِ''',
      ),
      _MotonSection(
        title: 'مُرَوَّعِ الْقَلْبِ قَلِيلِ الْحِيَلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''390- وَذِي الإضَافَةُ اسْمُهَا لَفْظِيَّهْ''',
      ),
      _MotonSection(
        title: 'وَتِلِكَ مَحْضَةٌ وَمعْنَويَّهْ .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''391- وَوَصْلُ ألْ بِذَا المُضَافِ مُغْتَفَرْ''',
      ),
      _MotonSection(
        title: 'إنْ وُصَلتْ بِالثَّانِ كَالْجَعْدِ الشَّعَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''392- أوْ بِالَّذِي لَهُ أُضِيْفَ الثَّانِي''',
      ),
      _MotonSection(
        title: 'كَزَيْدٌ الضَّارِبُ رَأْسِ الْجَانِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''393- وَكَوْنُهَا فِي الْوَصْفِ كَافٍ إنْ وَقَعْ''',
      ),
      _MotonSection(
        title: 'مُثَنَّى أوْ جَمْعاً سَبِيلَهُ اتَّبَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''394- وَرُبِّمَا أكْسَبَ ثَانٍ أوّلاً تأنِيثاً''',
      ),
      _MotonSection(
        title: 'مَعْنىً وَأوِّلْ مُوهِماً إذا وَرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''396- وَبَعْضُ الأسْمَاءِ يُضَافُ أبَدَا''',
      ),
      _MotonSection(
        title: 'وَبَعْضُ ذَا قَدْ يَأتِ لَفْظاً مُفْرَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''397- وَبَعْضُ مَا يُضَافُ حَتْماً امْتَنَعْ''',
      ),
      _MotonSection(
        title: 'إيلاؤُهُ اسماً ظَاهِراً حَيْثُ وَقَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''398- كَوَحْدَ لَبَّىْ وَدَوَالَىْ سَعْدَىْ''',
      ),
      _MotonSection(
        title: 'وَشَذَ إيلاءُ يَدَىْ لِلَبَّىْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''399- وَألْزَمُوا إضَافَةً إلَى الْجُمَلْ''',
      ),
      _MotonSection(
        title: 'حَيْثُ وَإذْ وَإَنْ يُنَوَّنْ يُحْتَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''400- إفْرَادُ إذْ وَمَا كَإذْ مَعْنىً كَإذْإ''',
      ),
      _MotonSection(
        title: 'ضِفْ جَوَازاً نَحْوُ حِينَ جَانُبِذْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''401-وَابْنِ أوِ اعْرِبْ مَا كَإذْ قَدْ أُجْرِيَا''',
      ),
      _MotonSection(
        title: 'واخْتَرْ بِنَا مَتْلُوِّ فِعْلٍ بُنِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''402- وَقَبْلَ فِعْلٍ مُعْربٍ أوْ مُبْتَدَا''',
      ),
      _MotonSection(
        title: 'اعْرِبْ وَمَنْ بَنَى فَلَنْ يُفَنَّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''403- وَأَلْزَمُوا إذا إضَافَةً إلَى''',
      ),
      _MotonSection(
        title: 'جُمَلِ الأفْعَالِ كـ هُنْ إذا اعْتَلَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''404- لِمُفْهِمِ اثنَيْنِ مُعَرَّفٍ بِلا''',
      ),
      _MotonSection(
        title: 'تَفَرُّقٍ أُضِيفَ كَلْتَا وَكِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''405-وَلا تُضِفْ لِمُفْرَدٍ مُعَرَّفِ''',
      ),
      _MotonSection(
        title: 'أيّاً وَإِنْ كَرَّرْتَهَا فَأضِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''406-أوْ تَنْوِ الأَجزَا وَاخْصُصَنْ بالمَعْرِفَهْ''',
      ),
      _MotonSection(
        title: 'مَوصُولَةً أيّاً وَبِالْعَكْسِ الصِّفَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''407- وَإنْ تكُنْ شَرْطاً أوِ اسْتِفْهَامَا''',
      ),
      _MotonSection(
        title: 'فَمُطْلَقاً كَمِّلْ بِهَا الكَلامَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''408- وَأَلْزَمُوا إضَافَةً لَدُنْ فَجَرْ''',
      ),
      _MotonSection(
        title: 'وَنَصْبُ غُدْوَةٍ بهَا عَنْهُمْ نَدَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''409-وَمَعَ مَعْ فِيهَا قَلِيلٌ وَنُقِلَ''',
      ),
      _MotonSection(
        title: 'فَتْحٌ وَكَسْرٌ لِسُكُونٍ يَتَّصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''410- وَاضْمُمْ بِنَاءً غَيْراً إنْ عَدِمْتَ مَا''',
      ),
      _MotonSection(
        title: 'لَهُ أُضِيفَ نَاوِياً مَا عُدِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''411- قَبْلُ كَغَيْرُ بَعْدُ حَسْبُ أوَّلُ''',
      ),
      _MotonSection(
        title: 'وَدُونَ وَالْجِهَاتُ أيْضاً وَعَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''412- وَأعْرَبُوا نَصْباً إذَا مَا نُكِّرَا''',
      ),
      _MotonSection(
        title: 'قَبْلاً وَمَا مِنْ بَعْدِهِ قَدْ ذُكِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''413- وَمَا يَلِي المُضَافَ يَأتِي خَلَفَا''',
      ),
      _MotonSection(
        title: 'عَنْهُ فِي الإعْرَابِ إذَا مَا حُذِفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''414- وَرُبَّمَا جَرُّوا الَّذِي أبْقَوْا كَمَا''',
      ),
      _MotonSection(
        title: 'قَدْ كَانَ قَبْلَ حَذْفِ مَا تَقَدَّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''415- لَكِنْ بِشَرْطِ أنْ يَكُونَ مَا حُذِفْ''',
      ),
      _MotonSection(
        title: 'مُمَاثِلاً لِمَا عَلَيْهِ قَدْ عُطِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''416- وَيُحْذَفُ الثَّانِي فَيَبْقَى الأَوَّلُ''',
      ),
      _MotonSection(
        title: 'كَحَالِهِ إذَا بِهِ يَتَّصِلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''417-بِشَرْطِ عَطْفٍ وَإَضَافَةٍ إلى''',
      ),
      _MotonSection(
        title: 'مَثْلَ الَّذِي لَهُ أضَفْتَ الأوَّلا .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''418- فَصْلَ مُضَافٍ شِبْهِ فِعْلٍ مَا نَصَبْ''',
      ),
      _MotonSection(
        title: 'مَفْعُولاً أوْ ظَرْفاً أجِزْ وَلَمْ يُعَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''419- فَصْلُ يَمِينٍ وَاضْطِرَاراً وُجِدَا''',
      ),
      _MotonSection(
        title: 'المضاف إلَى ياءِ المُتَكَلِّمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''420- آخِرَ مَا أُضِيفَ لِلْيَا اكْسِرْ إذَا''',
      ),
      _MotonSection(
        title: 'لَمْ يَكُ مُعْتَلاً كَرَامٍ وَقّذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''421-أَوْ يَكُ كَابْنَيْنِ وَزَيْدِيْنَ فَذِيْ''',
      ),
      _MotonSection(
        title: 'جَمِيعُهَا اليَا بَعْدُ فَتْحُهَا احْتُذِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''422- وَتُدْغَمُ اليَا فِيْهِ وَالْوَاوُ وَإنْ''',
      ),
      _MotonSection(
        title: 'مَا قَبْلَ وَاوٍ ضُمَّ فَاكْسِرْهُ يَهَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''423-وَألِفاً سَلِّمْ وَفِيْ الْمَقْصُورِ عَنْ''',
      ),
      _MotonSection(
        title: 'إعْمَالُ الْمَصْدَرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''424- بِفِعْلِهِ الْمَصْدَرَ الْحِقْ فِي الْعَمَلْ''',
      ),
      _MotonSection(
        title: 'مُضَافاً أوْ مُجَرَّداً أوْ مَعَ الَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''425- إنْ كَانَ فَعْلٌ مَعَ أنْ أوْ مَا يحِلّ''',
      ),
      _MotonSection(
        title: 'مَحَلَّهُ وَلِاسْمِ مَصْدَرٍ عَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''426- وَبَعْدَ جَرِّهِ الَّذِي أُضِيفَ لَهْ''',
      ),
      _MotonSection(
        title: 'كَمِّلْ بِنَصْبٍ أوْ بِرَفْعٍ عَمَلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''427- وَجُرَّ مَا يَتْبَعُ مَا جُرَّ وَمَنْ''',
      ),
      _MotonSection(
        title: 'إعْمَالُ اسْمِ الْفَاعِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''428- كَفِعْلِهِ اسمُ فَاعلٍ فِي الْعَمَلِ''',
      ),
      _MotonSection(
        title: 'إنْ كَانَ عَنْ مُضِيِّهِ بِمَعْزِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''429-وَوَلِيَ اسْتِفْهَاماَ أوْ حَرْفَ نِدَا''',
      ),
      _MotonSection(
        title: 'أوْ نَفْياً أوْ جَا صَفَةً أوْ مُسْنَداَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''430- وَقَدْ يَكُونُ نَعْتَ مَحْذُوفٍ عُرِفَ''',
      ),
      _MotonSection(
        title: 'فَيَسْتَحقُّ الْعَمَلَ الَّذِي وُصِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''431- وَإنْ يكُنْ صِلَةَ ألْ فَفِي الْمُضِي''',
      ),
      _MotonSection(
        title: 'وَغَيْرِهِ إعْمَالُهُ قَدْ ارْتُضِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''432- فَعَّالٌ أوْ مِفْعَالٌ أوْ فَعُولُ''',
      ),
      _MotonSection(
        title: 'فِي كَثْرَةٍ عَنْ فَاعِلٍ بَدِيلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''433- فَيَسْتَحِقُّ مَالهُ مِنْ عَمَلِ''',
      ),
      _MotonSection(
        title: 'وَفِيْ فَعِيلٍ قَلَّ ذَا وَفَعِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''434- وَمَا سِوَى الْمُفْرَدِ مثْلَهُ جَعِلْ''',
      ),
      _MotonSection(
        title: 'فِي الْحُكْمِ وَالشُّرُوطِ حَيْثُمَا عَمِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''435- وَانْصِبْ بِذِيْ الإعْمَالٍ تِلْواًوَ اخْفَضِ''',
      ),
      _MotonSection(
        title: 'وَهْوَ لِنَصْب مَا سِوَاهُ مقْتضِيْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''436- وَاجْرُرْ أوِ انْصِبْ الذي انْخَفَضْ''',
      ),
      _MotonSection(
        title: 'كَمُبْتَغِي جَاهٍ وَمالاً مَنْ نَهَضْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''437- وَكُلُّ مَا قُرِّرَ لاِسمِ فَاعِلِ''',
      ),
      _MotonSection(
        title: 'يُعْطَى اسْمَ مَفْعُولٍ بِلا تَفَاضُلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''438- فَهْوَ كَفِعْلٍ صِيْغَ لِلْمَفْعُولِ فِي''',
      ),
      _MotonSection(
        title: 'مَعْنَاهُ كَالْمُعْطَى كَفَافاً يَكْتَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''439- وَقَدْ يُضَافُ ذَا إلَى اسمٍ مُرْتَفِعْ''',
      ),
      _MotonSection(
        title: 'أبْنِيَةُ المَصَادِرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''440- فَعْلٌ قِيَاسُ مَصْدَرِ المُعَدَّى''',
      ),
      _MotonSection(
        title: 'مِنْ ذي ثَلاثَةٍ كَرَدَّ رَدَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''441- وَفَعِلَ اللازِمُ بَابُهُ فَعَلْ''',
      ),
      _MotonSection(
        title: 'كَفَرَحٍ وَكَجَوىً وَكَشَلَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''442- وَفَعَلَ اللازمُ مِثْلَ قَعَدَا''',
      ),
      _MotonSection(
        title: 'لَهُ فُعُولٌ بِاطِّرادٍ كَغّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''443- مَا لَمْ يَكُنْ مُسْتَوْ جِباً فِعَالا''',
      ),
      _MotonSection(
        title: 'أوْ فَعَلَاناً فَادْرِ أوْ فُعَالا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''444- فَأوَّلٌ لِذِيْ امْتِنَاعٍ كَأبَى''',
      ),
      _MotonSection(
        title: 'وَالثَّانِ لِلَّذِيْ اقْتَضَى تَقَلُّبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''445- لِلدَّا فُعَالٌ أوْ لِصَوْتٍ وَشَمَلْ''',
      ),
      _MotonSection(
        title: 'سَيْراً وَصَوْتاً الْفَعِيلُ كَصَهَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''446- فُعُولَةٌ فَعَالَةٌ لِفَعُلَا''',
      ),
      _MotonSection(
        title: 'كَسَهُلَ الأَمْرُ وَزَيْدٌ جَزُلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''447- وَمَا أتَى مُخَالِفاً لِمَا مَضَى''',
      ),
      _MotonSection(
        title: 'فَبَابُهُ النَّقْلُ كَسُخْطٍ وَرِضَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''448- وَغَيْرُ ذي ثَلَاثَةٍ مَقِيسُ''',
      ),
      _MotonSection(
        title: 'مَصْدَرِهِ كَقُدِّسَ التَّقْدِيسُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''449- وَزَكَّهِ تَزْكِيَةً وَأجْمِلا''',
      ),
      _MotonSection(
        title: 'إجْمَالَ مَنْ تَجَمُّلاً تَجَمِّلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''450- وَاسْتَعِذِ اسْتِعَاذَةً ثُمَّ أقِمْ''',
      ),
      _MotonSection(
        title: 'إقَامَةً وَغَالِباً ذَا التَّا لَزِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''451-وَمَا يَلِي الآخِرُ مُدَّ وَافْتَحَا''',
      ),
      _MotonSection(
        title: 'مَعَ كَسْرِ تِلْوَ الثَّانِ مَمَّا افْتُتِحَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''452- بهَمْزِ وَصْلٍ كَاصْطفى وَضُمَّ مَا''',
      ),
      _MotonSection(
        title: 'يَرْبَعُ فِي أمْثَالِ قَدْ تَلَمْلَما',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''453- فِعْلالٌ أوْ فَعْلَلَةٌ لِفَعْلَلا''',
      ),
      _MotonSection(
        title: 'وَاجْعَلْ مَقِيساً ثَانياً لَا أوَّلاً .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''454- لِفَاعَلَ الْفِعَالُ وَالْمُفَاعَلَه''',
      ),
      _MotonSection(
        title: 'وَغَيْرُ مَا مَرَّ السَّمَاعُ عَادَلَهْ .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''455- وَفَعْلَةٌ لِمَرَّةٍ كَجَلْسَهْ''',
      ),
      _MotonSection(
        title: 'وَفِعْلَةٌ لِهيئَةٍ كَجِلْسَةْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''456- فِي غَيْرِ ذِي الثُّلاثِ بالتَّا المَرَّهْ''',
      ),
      _MotonSection(
        title:
            'أبْنِيَةُ أسْمَاءِ الْفَاعِلِينَ والْمَفعُولِينَ وَالصَّفاتِ المُشَبَّهةِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''457- كَفَاعِلٍ صُغ اسْمَ فَاعِلٍ إذَا''',
      ),
      _MotonSection(
        title: 'مِنْ ذِي ثَلَاثَةٍ يَكُونُ كَغَذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''458- وَهُوَ قَلِيلٌ فِي فَعُلْتُ وَفَعِلْ''',
      ),
      _MotonSection(
        title: 'غَيْرَ مُعَدَّى بَلْ قِيَاسُهُ فَعِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''459-وَأفْعَلٌ فَعْلَانُ نَحْوُ أشِرِ''',
      ),
      _MotonSection(
        title: 'وَنَحْوُ صَدْيَانَ وَنَحْوُ الأَجْهَرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''460- وَفَعْلٌ أوْلَى وَفَعِيلٌ بِفَعُلْ''',
      ),
      _MotonSection(
        title: 'كَالضَّخْمِ وَالْجَمِيل وَالْفِعْلُ جَمُلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''461- وَأفعَلٌ فِيهِ قَلِيلٌ وَفَعَلْ''',
      ),
      _MotonSection(
        title: 'وَبِسِوَى الْفَاعِلِ قَدْ يَغْنَى فَعَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''462- وَزِنَةُ المُضَارِعِ اسْمُ فَاعِلِ''',
      ),
      _MotonSection(
        title: 'مِنْ غَيْرِ ذِي الثَّلاثِ كَالمُوَاصِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''463-مَعْ كَسْرِ مَتْلُوِّ الأخِيرِ مُطْلَقَا''',
      ),
      _MotonSection(
        title: 'وَضَمِّ مِيمٍ زَائدٍ قَدْ سَبَقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''464-وَإنْ فَتَحْتَ مَنْهُ مَا كَانَ انْكَسَرْ''',
      ),
      _MotonSection(
        title: 'صَارَ اسْمَ مَفْعُولٍ كَمِثْل المُنْتَظَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''465- وَفِي اسْمِ مَفْعُولِ الثُّلاثِيِّ اطَّرَدْ''',
      ),
      _MotonSection(
        title: 'زنَةُ مَفْعُولٍ كَآتٍ مِنْ قَصَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''466- وَنَابَ نَقْلاً عَنْهُ ذُو فَعِيلِ''',
      ),
      _MotonSection(
        title: 'الصِّفَةُ المُشَبَّهَةُ بِاسْمِ الْفَاعِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''467- صِفَةٌ اسْتًحْسِنَ جَرُّ فَاعِلِ''',
      ),
      _MotonSection(
        title: 'مَعْنىً بِهَا المُشْبِهَةُ اسْمَ الْفَاعِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''468- وَصَوْغُهَا مِنْ لَارِمٍ لِحَاضِرِ''',
      ),
      _MotonSection(
        title: 'كَطَاهِرِ الْقَلْبِ جَمِيلِ الظَّاهِرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''469- وَعَمَلُ اسْمِ فَاعِلِ الْمُعَدَّى''',
      ),
      _MotonSection(
        title: 'لَهَا عَلَى الْحَدِّ الَّذِيْ قَد حُدَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''470- وَسَبَقٌ مَا تَعْمَلُ فِيْهَ مُجْتَنَبْ''',
      ),
      _MotonSection(
        title: 'وَكَوْنهُ ذا سَبِبِيَّةٍ وَجَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''471- فَارْفَعْ بِهَا وَانْصِبْ وَجُرَّ مَعَ أَلْ''',
      ),
      _MotonSection(
        title: 'وَدُونُ ألْ مَصْحُوبَ ألْ وَمَااتَّصَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''472-بِهَا مُضَافاً أوْ مُجَرَّداً وَلا''',
      ),
      _MotonSection(
        title: 'تَجْرُرْ بِهَا مَعَ ألْ سُماً مِنْ ألْ خَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''473-وَمِنْ إضَافَةٍ لِتَالِيهَا وَمَا''',
      ),
      _MotonSection(
        title: 'التَّعَجُّبُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''474- بِأفْعَلَ انْطِقْ بَعْدَ مَا تَعَجُّبَا''',
      ),
      _MotonSection(
        title: 'أوْ جِئْ بِأفْعِلْ قَبْلَ مَجْرُورٍ ببَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''475- وَتِلْوَ أفْعَلَ انْصِبَنَّهُ كما''',
      ),
      _MotonSection(
        title: 'أوْفَى خَلِيلَيْنَا وَأصْدِقْ بِهِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''476- وَحَذْفَ مَا مِنْهُ تَعَجَّبْتَ اسْتَبِحْ''',
      ),
      _MotonSection(
        title: 'مَنْعُ تَصَرُّفٍ بِحُكْمٍ حُتِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''478- وَصُغْهُما مِنْ ثَلَاثٍ صُرِّفَا''',
      ),
      _MotonSection(
        title: 'قَابِلِ فَضْلٍ تَمَّ غَيْرِ ذِيْ انْتِفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''479- وَغَيْرِ ذِي وَصْفٍ يُضَاهِي أشْهَلَا''',
      ),
      _MotonSection(
        title: 'وَغَيْرِ سَالِكٍ سَبِيلَ فُعِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''480- وَأشْدِدَ أوْ أشَدَّ أوْ شِبْهُهُمَا''',
      ),
      _MotonSection(
        title: 'يَخْلُفُ مَا بَعْضَ الشُّروطِ عَدِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''481- وَمَصْدَرُ الْعَادِمِ بَعْدُ يَنْتَصِبْ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ أفْعَلْ جَرُّهُ بِالبَا يَجِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''482- وَبِالنُّدُورِ احْكُم لِغَيْرِ مَا ذُكِرْ''',
      ),
      _MotonSection(
        title: 'وَلا تَقِسْ عَلَى الّذِيْ مِنْهُ أُثِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''483- وَفِعْلُ هذَا الْبَابِ لَنْ يُقَدَّمَا''',
      ),
      _MotonSection(
        title: 'مَعْمُولُهُ وَوَصْلَهُ بِهِ الْزَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''484-وَفَصْلُهُ بِظِرْفٍ أوْ بِحَرْفِ جَرّ''',
      ),
      _MotonSection(
        title: 'نِعْمَ وَبِئْسَ وَمَا جَرَى مَجْرَاهُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''485- فِعْلانِ غُيْرُ مُتَصَرِّفَيْنِ''',
      ),
      _MotonSection(
        title: 'نِعْمَ وَبِئْسَ رَافِعَان اسْمَيْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''486- مُقَارِنَىْ ألْ أوْ مَضَا فَينِ لِمَا''',
      ),
      _MotonSection(
        title: 'قَارَنَهَا كَنِعِمَ عُقْبَىْ الْكرَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''487- وَيَرْفَعَانِ مُضْمَراً يُفَسِّرُهُ''',
      ),
      _MotonSection(
        title: 'مُمَيِّزٌ كَنِعْمَ قَوْماً مَعْشَرُهُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''488- وَجَمْعُ تَمْيِيزٍ وَفَاعِلٍ ظَهَرْ''',
      ),
      _MotonSection(
        title: 'فِيهِ خِلافٌ عَنْهُم قَدِ اشْتَهَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''489- وَمَا مُمَيّز وَقَيلَ فَاعِلُ''',
      ),
      _MotonSection(
        title: 'فِي نَحْوِ نِعْمَ مَا يَقُولُ الْفَاضِلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''490- وَيَذْكَرُ الْمَخْصُوصُ بَعْدُ مُبْتَدَا''',
      ),
      _MotonSection(
        title: 'أوْ خَبَرَ لَيْسَ يَبْدُو أبَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''491-وَإِنْ يُقَدَّمْ مُشْعِرٌ بِهِ كَفَى''',
      ),
      _MotonSection(
        title: 'كَالْعِلْمِ نِعْمَ الْمُقْتَنَى والْمُقْتَفَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''492- وَاجْعَلْ كَبِئس سَاء وَاجْعَلْ فَعُلا''',
      ),
      _MotonSection(
        title: 'مِنْ ذِي ثَلاثَةٍ كَنِعْمَ مُسْجَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''493- وَمِثْلُ نِعْمَ حَبِّذَا الْفَاعِلُ ذَا''',
      ),
      _MotonSection(
        title: 'وَإِنْ تُرِدْ ذَمّاً فَقُلْ لا حَبَّذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''494- وَأوْلِ ذَا الْمَخْصُوصَ أيّاً كَانَ لَا''',
      ),
      _MotonSection(
        title: 'تَعْدِلْ بِذَا فَهْوَ يُضَاهِي الْمَثَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''495-وَمَا سِوَى ذَا ارْفَعْ بِحَبَّ أوْ فَجُرْ''',
      ),
      _MotonSection(
        title: 'أفْعَلُ التَّفْضِيْلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''496- صُغْ مِنْ مَصُوغٍ مِنْهُ لِلتَّعَجُّبِ''',
      ),
      _MotonSection(
        title: 'افْعَلَ لِلتَّفْضِيلِ وَأْبَ الَّلذْ أُبِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''497- وَمَا بِهِ إلَى تَعَجُّبٍ وُصِلْ''',
      ),
      _MotonSection(
        title: 'لِمَانِعٍ بِهِ إلَى التَّفْضِيلِ صِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''498- وأفْعَلَ التَّفْضِيْل صِلْهُ أبَدَا''',
      ),
      _MotonSection(
        title: 'تَقْدِيراً أوْ لَفْظاً بِمَنْ إنْ جُرَّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''499- وَإنْ لِمَنْكُورٍ يُضَفْ أوْ جُرِّدَا''',
      ),
      _MotonSection(
        title: 'أُلْزِمَ تَذْكِيراً وَأنْ يُوَحَّدَا .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''500- وَتِلْوُ ألْ طِبْقٌ وَمَا لِمَعْرِفَهْ''',
      ),
      _MotonSection(
        title: 'أضِيفَ ذُو وَجْهَيْنِ عَنْ ذِيْ مَعْرِفَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''501- هذَا إذَا نَوَيْتَ مَعْنَى مِنْ وَإنْ''',
      ),
      _MotonSection(
        title: 'لَمْ تَنْوِ فَهْوَ طِبْقُ مَا بِه قُرِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''502- وَإنْ تكُنْ بِتِلْوِ مِنْ مُسْتَفْهِمَا''',
      ),
      _MotonSection(
        title: 'فَلَهُمَا كُنْ أبَداً مُقَدِّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''503- كَمِثْلِ مَمَّنْ أنْتَ خَيْرٌ وَلَدَى''',
      ),
      _MotonSection(
        title: 'إخْبَارٍ التَّقْدِيمُ نَزْراً وَرَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''504- وَرَفْعُهُ الظَّاهرَ نَزْرٌ وَمَتَى''',
      ),
      _MotonSection(
        title: 'عَاقبَ فِعْلاً فَكَثِيراً ثَبَتَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''505- كَلَنْ تَرَى فِي النَّاسِ مِنْ رَفِيقِ''',
      ),
      _MotonSection(
        title: 'النعت',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''506- يَتْبَعُ فِي الإعْرَابِ الأسْمَاء الأوَلْ''',
      ),
      _MotonSection(
        title: 'نَعْتٌ وَتوْكِيدٌ وَعَطْفٌ وَبَدَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''507- فَالنَّعْتُ تَابعٌ مُتِمٌّ مَا سَبَقْ''',
      ),
      _MotonSection(
        title: 'بِوَسْمِهِ أوْ وَسْمِ مَا بِهِ اعْتَلَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''508- فَلْيُعْطَ فِي التَّعْرِيفِ وَالتَّنْكِيرِ مَا''',
      ),
      _MotonSection(
        title: 'تَلا كَامْرُرْ بِقَوْمٍ كُرَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''509-وَهْوَ لَدَى التَّوْحِيدِ وَالتَّذْكِيرِ أوْ''',
      ),
      _MotonSection(
        title: 'سِوَاهُمَا كَالْفِعْلِ فَاقْفُ مَا قَفَوا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''510- وَانْعَتْ بَمشْتَقّ كَصَعْبٍ وَذَرِبْ''',
      ),
      _MotonSection(
        title: 'وَشِبْهِهِ كَذَا وَذِي وَالمُنْتَسِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''511-وَنَعَتُوا بِجُمْلَةٍ مُنكَّرَا''',
      ),
      _MotonSection(
        title: 'فَأُعْطِيَتْ مَا أُعْطِيَتْهُ خَبَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''512- وَامْنَعْ هُنَا إيقَاعَ ذَاتِ الطَّلَبِ''',
      ),
      _MotonSection(
        title: 'وَإنْ أتَتْ فالْقَوْلَ أضْمِرْ تُصِبِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''513- وَنَعَتُوا بِمصْدَرٍ كَثِيراً''',
      ),
      _MotonSection(
        title: 'فَالْتَزَمُوا الْإفْرَادَ وَالتَّذْكِيرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''514- وَنَعْتُ غَيْرِ وَاحِدٍ إذَا اخْتَلَف''',
      ),
      _MotonSection(
        title: 'فَعَاطِفاً فَرِّقْهُ لَا إذَا ائْتَلَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''515-وَنَعَتَ مَعْمُولَى وَحِيدَىْ مَعْنَى''',
      ),
      _MotonSection(
        title: 'وَعَمَلٍ اتْبِعْ بِغَيْرِ اسْتِثْنا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''516-وَإنْ نُعُوتٌ كَثُرَتْ وَقَدْ تَلَتْ''',
      ),
      _MotonSection(
        title: 'مُفْتَقِراً لِذِكْرِهِنَّ أتْبِعَتْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''517- وَاقْطَعْ أوَ اتْبعْ إنْ يَكُنْ مُعَيَّنا''',
      ),
      _MotonSection(
        title: 'بدُونِهَا أوْ بَعَضهَا اقْطَعْ مُعْلِنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''518- وَارْفَعْ أوِ انْصِبْ إنْ قَطَعْتَ مُضْمِرَا''',
      ),
      _MotonSection(
        title: 'مُبْتَدَأ أوْ نَاصِباً لَنْ يَظْهَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''519- وَمَا مِنَ المَنْعُوتِ وَالنَّعْتِ عُقِلْ''',
      ),
      _MotonSection(
        title: 'التوكيد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''520- بِالنَّفْسِ أوْ بِالعَيْنِ الاسْمُ أُكِّدَا''',
      ),
      _MotonSection(
        title: 'مَعَ ضَمِيرٍ طَابَقَ المُؤكَّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''521- وَاجْمَعْهُمَا بِأفْعُلٍ إنْ تَبِعَا''',
      ),
      _MotonSection(
        title: 'مَا لَيْسَ وَاحِداً تكُن مُتَّبِعاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''522- وَكُلاً اذْكُرْ فِي الشُّمُولِ وَكِلا''',
      ),
      _MotonSection(
        title: 'كِلْتَا جَمِيعاً بِالضَّمِيرِ مُوصَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''523- وَاسْتَعْمَلُوا أيْضاً كَكُلٍّ فَاعِلَهْ''',
      ),
      _MotonSection(
        title: 'مِنْ عَمَّ فِي التَّوكِيدِ مِثْلَ النَّافِلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''524- وَبَعْدَ كُلٍّ أكَّدُوا بِأجْمَعَا''',
      ),
      _MotonSection(
        title: 'جَمْعَاء أجْمَعِينَ ثُمَّ جُمَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''525- وَدُونَ كُلٍّ قَدْ يَجِيءُ أجْمَعُ''',
      ),
      _MotonSection(
        title: 'جَمْعَاءُ أجْمَعُونَ ثُمَّ جُمَعُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''226- وَإنْ يُفِدْ تَوْكِيدُ مَنْكُورٍ قُبِلْ''',
      ),
      _MotonSection(
        title: 'وَعَنْ نُحاةِ الْبَصْرَة المَنْعُ شَمِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''527- وَاغْنَ بكِلْتَا فِي مُثَنَّى وَكِلا''',
      ),
      _MotonSection(
        title: 'عَنْ وَزْنِ فَعْلاءَ وَوَزْنِ أفَعَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''528- وَإِنْ تُؤَكِّدِ الضَّمِيرَ المُتَّصِلْ''',
      ),
      _MotonSection(
        title: 'بِالنَّفْسِ وَالْعَيْنِ فَبَعْدَ المُنْفَصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''529- عَنَيْتُ ذَا الرَّفْعِ وَأكَّدُوا بِمَا''',
      ),
      _MotonSection(
        title: 'سِوَاهُمَا وَالْقَيْدُ لَنْ يُلْتَزَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''530- وَمَا مِنَ التَّوكِيدِ لَفْظِيٌّ يَجِي''',
      ),
      _MotonSection(
        title: 'مُكَرَّراً كَقَوْلِكَ ادْرُجِي ادْرُجِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''531- وَلا تُعِدْ لَفْظَ ضَمِيرٍ مُتَّصِلْ''',
      ),
      _MotonSection(
        title: 'إلا مَعَ اللَّفْظَ الَّذِي بِهِ وُصلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''532- كَذَا الْحُروفُ غَيْرُ مَا تَحَصَّلا''',
      ),
      _MotonSection(
        title: 'بِهِ جَوَابٌ كنَعمْ وَكَبَلَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''533- وَمضْمَرَ الرَّفْعِ الّذِي قَدِ انْفَصَلْ''',
      ),
      _MotonSection(
        title: 'العطف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''534- الْعَطْفُ إِمَّا ذُو بِيانِ أوْ نَسَقْ''',
      ),
      _MotonSection(
        title: 'وَالْغَرَضُ الآن بَيانُ سَبَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''535- فَذُو الْبَيَانِ تَابعٌ شِبْهُ الصِّفَهْ''',
      ),
      _MotonSection(
        title: 'حَقِيقَةُ الْقَصْدِ بِهِ مُنْكَشِفَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''536- فَأَوْلِيَنْهُ مِنْ وِفَاقِ الأَولِ''',
      ),
      _MotonSection(
        title: 'مَا مِنْ وَفَاقِ الأوَّلِ النَّعْتُ وَلي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''537- فَقَدْ يَكُونَانِ مُنكَّرَيْنَ''',
      ),
      _MotonSection(
        title: 'كَمَا يَكُونَانِ مُعَرَّفَيْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''538- وَصَالَحاً لِبَدَلِيَّةٍ يُرَى''',
      ),
      _MotonSection(
        title: 'فِي غَيْرِ نَحْوِ يَا غُلامُ يَعْمُرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''539- وَنَحْوِ بِشْرٍ تَابعِ الْبَكْرِيِّ''',
      ),
      _MotonSection(
        title: 'عَطْفُ النَّسقِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''540- تَالٍ بحَرْفٍ مُتْبعٍ عَطْفُ النَّسَقْ''',
      ),
      _MotonSection(
        title: 'كَاخصُصْ بوُدٍّ وَثَنَاءٍ مَنْ صَدَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''541- فَالْعَطْفُ مُطْلَقاً بِوَاوٍ ثُمَّ فَا''',
      ),
      _MotonSection(
        title: 'حَتَّى أمَ أوْ كَيفكَ صِدْقٌ وَوَفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''542- وَأتْبَعَت لَفْظاً فَحَسْبُ بَلْ وَلا''',
      ),
      _MotonSection(
        title: 'لَكِنْ كَلَمْ يَبْدُ امْرُؤٌ لَكِنْ طَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''543- فَاعْطِفْ بِوَاوٍ سَابِقاً أوْ لاحِقاً''',
      ),
      _MotonSection(
        title: 'فِي الْحُكْمِ أوْ مُصَاحِباً مُوَافِقاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''544- وَاخْصًصْ بِهَا عَطْفَ الَّذِيْ لا يُغْنِي''',
      ),
      _MotonSection(
        title: 'مَتْبُوعُهُ كَاصْطَفَّ هَذَا وابْنِيْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''545- وَالْفَاءُ لِلتَّرْتِيبِ باتِّصَالِ''',
      ),
      _MotonSection(
        title: 'وَثُمَّ لِلتَّرْتِيبِ بِانْفِصَالِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''546- وَاخَصُصْ بِفَاءٍ عطْفَ مَا لَيْسَ صَلَهْ''',
      ),
      _MotonSection(
        title: 'عَلَى الّذِي اسْتَقَرَّ أنَهُ الصِّلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''547- بَعَضاً بِحَتَّى اعْطِفْ عَلَى كُلٍّ وَلا''',
      ),
      _MotonSection(
        title: 'يَكُونُ إلا غَايَةَ الَّذِي تَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''548- وَأمْ بِهَا اعْطِفْ إثْرَ هَمْزِ التَّسْوِيَهْ''',
      ),
      _MotonSection(
        title: 'أوْ هَمْزَةٍ عَنْ لَفْظِ أيٍّ مُغْنِيَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''549- وَرَبَّمَا أُسْقِطَتِ الْهَمْزَةُ إن''',
      ),
      _MotonSection(
        title: 'كَان خَفَا المَعْنَى بِحَذْفِهَا أُمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''550- وَبِانْقِطَاعٍ وَبِمَعْنَى بَلْ وَفَتْ''',
      ),
      _MotonSection(
        title: 'إنْ تَكُ مَمَّا قُيِّدَتْ بِهِ خَلَتْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''551- خَيِّرْ أبِحْ قَسِّمْ بِأوْ وأَبْهِمِ''',
      ),
      _MotonSection(
        title: 'وَاشْكُكْ وَإضْرَابٌ بِهَا أيْضاً نُمِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''552- وَرُبَّمَا عَاقَبَتِ الْوَاوَ إذا''',
      ),
      _MotonSection(
        title: 'لَمْ يُلْفِ ذُو النُّطْقِ لِلَبْسٍ مَنْفَذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''553- وَمِثْلُ أوْ فِي الْقَصْدِ إمَّا الثَّانِيَهْ''',
      ),
      _MotonSection(
        title: 'فِي نَحْوِ إمَّا ذِي وَ إمَّا النَّائِيَه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''554- وَأوْلِ لَكِنْ نَفْياً أوْ نَهياً وَلَا''',
      ),
      _MotonSection(
        title: 'نِدَاءً أوْ أمْراً أوْ إثْبَاتاً تَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''555- وَبَلْ كَلكِنْ بَعْدَ مَصْحُوبَيْهَا''',
      ),
      _MotonSection(
        title: 'كَلَمْ أكُنْ فِي مَرْبَع بَلْ تَيْهَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''556- وَانْقُلْ بِهَا لِلثَّانِ حُكْمَ الأوَّلِ''',
      ),
      _MotonSection(
        title: 'فِي الْخَبَرِ المُثْبَتِ والأمْرِ الْجَلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''557- وَإِنْ عَلَى ضَمِيرِ رَفْعٍ مُتَّصِلْ''',
      ),
      _MotonSection(
        title: 'عَطَفْتَ فَافْصِلْ بِالضَّمِيْرِ المُنْفَصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''558- أوْ فَاصِلٍ مَا وَبِلَا فَصْلٍ يَرِدْ''',
      ),
      _MotonSection(
        title: 'فِي النَّظْمِ فَاشِياً وَضَعْفَهُ اعْتَقِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''559- وَعَوْدُ خَافِضٍ لَدَ عِطْفٍ عَلَى''',
      ),
      _MotonSection(
        title: 'ضَمِيرِ خَفْضٍ لازِماً قَدْ جُعِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''560- وِلَيْسَ عِنْدِيْ لَازِماً إذْ قَدْ أتَى''',
      ),
      _MotonSection(
        title: 'فِيْ النَّظْمِ والنَّثْرِ الصَّحِيحِ مُثْبَتَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''561- وَالفَاءُ قَدْ تَحْذَفُ مَعْ مَا عَطَفَتْ''',
      ),
      _MotonSection(
        title: 'وَالوَاوُ إذْ لا لَبْسَ وَهْيَ انْفَرَدَتْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''562- بِعَطْفِ عَامِلٍ مُزَالٍ قَدْ بَقي''',
      ),
      _MotonSection(
        title: 'مَعْمُولُه دفَعاً لِوَهْمٍ اتُّقِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''563- وَحَذْفَ مَتْبُوعٍ بَدَاَ هُنَا استَبِحْ''',
      ),
      _MotonSection(
        title: 'وَعَطْفَكُ الْفِعْلَ عَلَى الْفِعْلِ يَصِحْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''564- واعْطِفْ عَلَى اسْمٍ شِبْهِ فِعْلٍ فِعْلا''',
      ),
      _MotonSection(
        title: 'الْبَدَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''565- التَّابعُ المَقْصُودُ بالْحُكْمِ بلا''',
      ),
      _MotonSection(
        title: 'وَاسِطَةٍ هُوَ المُسَمَّى بَدَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''566- مُطَابَقاً أوْ بَعَضاً أوْ مَا يَشْتَمِلْ''',
      ),
      _MotonSection(
        title: 'عَلَيْهِ يُلْفى أوْ كَمَعْطُوفٍ بِبَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''567- وَذَا لِلاضْرَابِ اعْزُ إنْ قَصْداً صَحِبْ''',
      ),
      _MotonSection(
        title: 'وَدُونَ قَصْدٍ غَلَطٌ بِهِ سُلِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''568- كَزُرْهُ خَالِداً وَقَبِّلْهُ الْيَدَا''',
      ),
      _MotonSection(
        title: 'واعْرِفْهُ حَقَّهُ وَخُذْ نَبْلاً مُدَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''569- وَمِنْ ضَمِيرِ الْحَاضِرِ الظَّاهِرَ لا''',
      ),
      _MotonSection(
        title: 'تُبْدِلْهُ إلّا مَا إحَاطَةً جَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''570- أو اقْتَضَى بَعْضاً أوِ اشْتِمَالَا''',
      ),
      _MotonSection(
        title: 'كَإنَّك ابْتِهَاجَكَ اسْتَمَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''571- وَبَدَلُ المُضَمَّنِ الْهَمْزَ يَلِي''',
      ),
      _MotonSection(
        title: 'هَمْزاً كَمَنْ ذَا أسَعِيدٌ أمْ عَلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''572- وَيُبْدَلُ الْفِعْلُ مِنَ الْفعْلِ كَمَنْ''',
      ),
      _MotonSection(
        title: 'النِّدَاءُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''573- وَلِلْمُنَادَى النَّاءِ أوْ كَالنَّاءِ يَا''',
      ),
      _MotonSection(
        title: 'وَأيْ وَآ كَذا أيَا ثُمَّ هَيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''574- وَالهَمْزُ لِلدَّانِي وَوَا لِمَنْ نُدِبْ''',
      ),
      _MotonSection(
        title: 'أوْ يَا وَغَيْرُ وَا لَدَى اللَّبْسِ اجْتُنِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''575- وَغَيْرُ مَنْدُوبٍ وَمُضْمَرٍ وَمَا''',
      ),
      _MotonSection(
        title: 'جَا مُسْتَغَاثاً قَدْ يُعَرَّى فَاعْلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''576-وَذَاكَ فِي اسْمِ الْجِنْسِ وَالمُشَارِلَهْ''',
      ),
      _MotonSection(
        title: 'قَلَّ وَمَنْ يَمْنَعْهُ فَانْصُرْ عَاذِلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''577- وَابْنِ المُعَرَّفَ المُنَادَى المُفْرَدَا''',
      ),
      _MotonSection(
        title: 'عَلَى الَّذِي فِي رَفْعِهِ قَدْ عُهِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''578- وَانْوِ انضِمَامَ مَا بَنَوا قَبْلَ النَّدَا''',
      ),
      _MotonSection(
        title: 'وْلْيُجْرَ مُجْرَى ذِيْ بِنَاءٍ جُدِّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''579- وَالمُفْرَدَ المَنْكُورَ وَالْمُضَافَا''',
      ),
      _MotonSection(
        title: 'وَشِبْهَهُ انْصِبْ عَادِماً خَلافَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''580- وَنَحْوَ زَيْدٍ ضُمَّ وَافْتَحَنَّ مِنْ''',
      ),
      _MotonSection(
        title: 'نَحْوِ أزَيْدُ بْنَ سَعِيدٍ لا تَهِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''581-وَالضَّمُّ إنْ لَمْ يَلِ الابْنُ عَلَمَا''',
      ),
      _MotonSection(
        title: 'أويَلِ الابْنَ عَلَمٌ قَدْ حُتِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''582- وَاضْمُمْ أوِ انْصِبْ مَا اضْطِرَاراً نُوَّنَا''',
      ),
      _MotonSection(
        title: 'مَمَّا لَهُ اسْتِحقَاقُ ضَمٍّ بُيِّنا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''583-وَبِاْضْطِرَارٍ خُصَّ جَمْعُ يَا وَألْ''',
      ),
      _MotonSection(
        title: 'إلا مَعَ اللهِ ومَحْكِيِّ الْجُمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''584- وَالأْكْثَرُ اللَّهُمَّ بِالتَعْوِيضِ''',
      ),
      _MotonSection(
        title: 'فصْلٌ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''585- تَابعَ ذِيْ الضَّمِّ المُضَافَ دُونَ ألْ''',
      ),
      _MotonSection(
        title: 'ألْزِمُهُ نَصْباً كَأَزَيْدُ ذَا الْحِيَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''586- وَمَا سِوَاهُ ارْفَعْ أوِ انْصَبْ وَاجْعَلَا''',
      ),
      _MotonSection(
        title: 'كَمُسْتَقِلٍّ نَسَقاً وَبَدَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''587- وَإنْ يَكُنْ مَصْحُوبَ ألْ مَا نُسِقَا''',
      ),
      _MotonSection(
        title: 'ففِيهِ وَجْهَانِ وَرَفْعٌ يُنْتَقَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''588- وَأَيُّهَا مَصْحُوبَ ألْ بَعدُ صِفَهْ''',
      ),
      _MotonSection(
        title: 'يَلْزَمُ بِالرَّفْعِ لَدَى ذِيْ المَعْرِفَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''589- وَأيُّ هذَا أيُّهَا الَّذِيْ وَرَدْ''',
      ),
      _MotonSection(
        title: 'وَوَصْفُ أيٍّ بِسِوَى هذَا يُرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''590- وَذُو إشَارَةٍ كأيٍّ في الصِّفَه''',
      ),
      _MotonSection(
        title: 'إنْ كَانَ تَرْكُهَا يُفِيْتُ المَعْرِفَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''591- فِي نَحْوَ سَعْدَ سَعْدُ الأوْسِ يَنْتَصِبْ''',
      ),
      _MotonSection(
        title: 'المُنَادَى المُضَافُ إلَى يَاء المُتَكَلِّمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''592- وَاجْعَلْ مُنَادًى صَحَّ إنْ يُضِفْ لِيَا''',
      ),
      _MotonSection(
        title: 'كَعَبْدِ عَبْدِي عَبْدَا عَبْدِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''593-وَفَتْحٌ أوْ كَسْرٌ وَحَذْفُ الْيَا اسْتَمَرْ''',
      ),
      _MotonSection(
        title: 'فِيْ يَا ابْنَ أمَّ يَا ابْنَ عَمَّ لا مَفَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''594- وَفِي النِّدَا أبَتِ أمَّتِ عَرَضْ''',
      ),
      _MotonSection(
        title: 'أسماء لازَمَتِ النِّدَاءَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''595- وَفُلُ بَعْضَ مَا يُخَصُّ بالنَّدَا''',
      ),
      _MotonSection(
        title: 'لُؤْمَانُ نَوْمَانُ كَذَا واطَّرَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''596- فِي سَبِّ الأنْثَى وَزْنُ يَا خَبَاثِ''',
      ),
      _MotonSection(
        title: 'وَالأَمْرُ هَكَذَا مَنَ الثُّلَاثِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''597- وَشَاعَ فِي سَبِّ الذُّكُورِ فُعَلُ''',
      ),
      _MotonSection(
        title: 'باب الاِسْتِغَاثَةُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''598- إذَا اسْتُغِيثَ اسْمٌ مُنَادَى خُفِضَا''',
      ),
      _MotonSection(
        title: 'بِاللَّامِ مَفْتُوحاً كَيَا لَلْمُرْتَضَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''599- وَافْتَحْ مَعَ المَعْطُوفِ إنْ كَرَّرْتَ يَا''',
      ),
      _MotonSection(
        title: 'وَفِي سِوَى ذَلِكَ بِالْكَسْرِ ائْتِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''600- وَلَامُ مَا اسْتُغِيثَ عَاقَبَتْ ألِفْ''',
      ),
      _MotonSection(
        title: 'النُّدْبَةُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''601- مَا لِلْمُنَادَى اجْعَلْ لِمَنْدُوبٍ وَمَا''',
      ),
      _MotonSection(
        title: 'نُكِّرَ لَمْ يُنْدَبْ وَلا مَا أُبْهمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''602- وَيُنْدَبُ المَوْصُولُ بالَّذِيْ اشْتَهَرْ''',
      ),
      _MotonSection(
        title: 'كَبئْر زَمْزَمٍ يَلِي وَا منْ حَفَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''603- وَمُنْتَهَى المَنْدُوبِ صِلْهُ بِالأَلِفْ''',
      ),
      _MotonSection(
        title: 'مَتْلُوُّهَا إنْ كَانَ مِثْلَهَا حُذِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''604- كَذَاكَ تَنْوِينُ الَّذِيْ بِهِ كَمَلْ''',
      ),
      _MotonSection(
        title: 'مِنْ صِلَةٍ أوْ غَيْرِهَا نِلْتَ الأَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''605- وَالشَّكْلَ حَتْماً أوْلِهِ مُجَانِسَا''',
      ),
      _MotonSection(
        title: 'إنْ يَكُنْ الْفَتْحُ بِوَهْمٍ لابِسَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''606- وَوَاقِفاً زِدْ هَاءَ سَكْتٍ إنْ تُرِدْ''',
      ),
      _MotonSection(
        title: 'وَإِنْ تَشَأْ فَالمَدَّ وَالهَا لا تَزِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''607- وَقائِلٌ وَاعَبْدِيَا وَاعَبْدَا''',
      ),
      _MotonSection(
        title: 'باب التَّرْخِيمُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''608- تَرْخِيماً احذِفْ آخِرَ المُنَادَى''',
      ),
      _MotonSection(
        title: 'كَيَاسُعَا فِيمَنْ دَعَا سُعَادا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''609- وَجَوِّزَنْهُ مُطْلَقاً فِي كُلِّ مَا''',
      ),
      _MotonSection(
        title: 'أُنِّثَ بِالهَا وَالَّذِي قَدْ رُخِّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''610- بحَذْفهَا وَفِّرْهُ بَعْدُ وَاحْظُلَا''',
      ),
      _MotonSection(
        title: 'تَرْخِيمَ مَا مِنْ هذِهِ الْهَا قَدْ خَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''611- إلّا الرُّبَاعِيَّ فَمَا فَوقُ الْعَلَمْ''',
      ),
      _MotonSection(
        title: 'دُونَ إضَافَةٍ وَإسْنادٍ مُتَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''612- وَمَعَ الآخِرِ احذِفِ الَّذِيْ تَلا''',
      ),
      _MotonSection(
        title: 'إنْ زِيدَ لَيْناً سَاكِناً مُكِمِّلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''613- أرْبَعَةً فَصَاعِداً وَالْخُلْفُ فِي''',
      ),
      _MotonSection(
        title: 'وَاوْ وِيَاءٍ بِهِمَا فَتْحٌ قُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''614- وَالْعَجُزَ احْذِفْ مِنْ مُرَكَّب وَقَلْ''',
      ),
      _MotonSection(
        title: 'تَرْخِيمُ جُمْلَةٍ وَذَا عَمْرٌو نَقَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''615- وَإنْ نَوَيْتَ بَعْدَ حَذْفِ مَا حُذِفْ''',
      ),
      _MotonSection(
        title: 'فَالْبَاقِيَ اسْتَعْمِلْ بِمَا فِيهِ أُلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''616- وَاجْعَلْهُ إنْ لَمْ تَنْوِ مَحْذُوفاً كَمَا''',
      ),
      _MotonSection(
        title: 'لَوْ كَانَ بالآخِرِ وَضْعاً تُمِّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''617- فَقُلْ عَلَى الأَوَّلِ فِي ثَمُودَ يَا''',
      ),
      _MotonSection(
        title: 'ثَمُو وَيَا ثَمِي عَلَى الثَّانِي بِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''618- وَالْتزِمِ الأْوَّلَ فِي كَمُسْلِمَه''',
      ),
      _MotonSection(
        title: 'وَجَوَّزِ الْوَجْهَيْنِ فِي كَمَسْلَمَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''619- وَلاِضْطِرَارٍ رَخَّمُوا دُون نِدَا''',
      ),
      _MotonSection(
        title: 'الاختصاصُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''620- الاْخْتِصَاصُ كَنِدَاءٍ دُونَ يَا''',
      ),
      _MotonSection(
        title: 'كَأَيُّهَا الْفَتَى بإثْر أرْجُونِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''621- وَقَدْ يُرَى ذَا دُونَ أيّ تِلْوَ ألْ''',
      ),
      _MotonSection(
        title: 'التَّحْذِيْرُ وَالإِغْرَاءُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''622- إيَّاكَ وَالشَّرَّ وَنَحْوَهُ نَصَبْ''',
      ),
      _MotonSection(
        title: 'مُحَذَرٌ بِمَا اسْتِتَارُهُ وَجَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''623- وَدُونَ عَطْفٍ ذَا لإيَّا انْسُبْ وَمَا''',
      ),
      _MotonSection(
        title: 'سِوَاهُ سَتْرُ فِعْلِهِ لَنْ يَلْزَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''624-إلَّا مَعَ الْعَطْفِ أوِ التَّكْرَارِ''',
      ),
      _MotonSection(
        title: 'كَالضَّيْغَمَ يَا ذَا السَّارِيْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''625- وَشَذَّ إيايَ وَإيَّاهُ أشَذْ''',
      ),
      _MotonSection(
        title: 'وَعَنْ سَبِيِلِ الْقَصْدِ مَنْ قَاسَ انْتَبَذْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''626- وَكَمُحَذَّرٍ بِلاَ إيَّا اجْعَلا''',
      ),
      _MotonSection(
        title: 'أسْمَاءُ الأْفْعَالِ والأصْوَاتِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''627- مَا نَابَ عَنْ فِعْلٍ كَشَتَّانَ وَصَهْ''',
      ),
      _MotonSection(
        title: 'هُوَ اسْمُ فِعْلٍ وَكَذَا أوَّهْ وَمَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''628- وَمَا بِمَعْنَى افَعَلْ كَآمِينَ كَثُرْ''',
      ),
      _MotonSection(
        title: 'وَغَيْرُهُ كَوَيْ وَهَيْهَاتَ نَزُرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''629- وَالْفِعْلُ مِنْ أسْمَائِهِ عَلَيْكَا''',
      ),
      _MotonSection(
        title: 'وَهكَذَا دُونَكَ مَعْ إلَيْكَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''630- كَذَا رُوَيْدَ بَلْه نَاصِبَيْنِ''',
      ),
      _MotonSection(
        title: 'وَيَعْمَلاَنِ الْخَفْضَ مَصْدَرَيْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''631- وَمَا لِمَا تَنُوبُ عَنْهُ مِنْ عَمَلْ''',
      ),
      _MotonSection(
        title: 'لَهَا وَأخِّرْ مَا لِذِي فِيهِ العَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''632- وَاحْكُمْ بِتَنْكِيرِ الَّذي يُنَوَّنُ''',
      ),
      _MotonSection(
        title: 'مَنْهَا وَتَعْرِيفُ سِوَاهُ بَيَّنُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''633- وَمَا بِهِ خُوطِبَ مَالاَ يَعْقِلُ''',
      ),
      _MotonSection(
        title: 'مِنْ مُشْبِهِ اسْمِ الْفِعْلِ صَوْتاً يُجْعَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''634-كَذَا الَّذي أَجْدى حِكَايَةً كَقَبْ''',
      ),
      _MotonSection(
        title: 'نُونا التَّوْكِيدِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''635- لِلْفْعلِ تَوْكِيدٌ بِنُونَيْن هُمَا''',
      ),
      _MotonSection(
        title: 'كَنُونَيِ اذْهَبَنَّ وَاقْصِدَنْهُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''636- يُؤكِّدَانِ افْعَلْ وَيفْعَل آتِيَا''',
      ),
      _MotonSection(
        title: 'ذَا طَلَبً أوْ شَرْطاً أمَّا تَالِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''637- أوْ مُثْبتاً فِي قَسَمٍ مُسْتَقْبَلاَ''',
      ),
      _MotonSection(
        title: 'وَقَلَّ بَعْدَ مَا وَلَمْ وَبَعْدَ لاَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''638- وَغَيْرِ إمَّا مِنْ طَوالِبِ الْجَزَا''',
      ),
      _MotonSection(
        title: 'وَآخِرَ الْمُؤكِّدِ افْتَحْ كَابْرُزَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''639- وَاشْكُلْهُ قَبْلَ مُضْمَرٍ لَيْنٍ بِمَا''',
      ),
      _MotonSection(
        title: 'جَانَسَ مِنْ تَحَرُّكٍ قَدْ عُلِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''640- والْمُضْمَرَ احْذِفَنَّهُ إلاَّ الألِفْ''',
      ),
      _MotonSection(
        title: 'وإنْ يَكُنْ فِي آخِرِ الْفِعْلِ ألِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''641- فَاجْعَلْهُ مَنْهُ رَافِعاً غَيْرَ الْيَا''',
      ),
      _MotonSection(
        title: 'وَالْوَاوِ يَاءً كَاسْعَيَنَّ سَعْيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''642- وَاحْذِفْهُ مِنْ رَافِعِ هَاتَيْنِ وَفي''',
      ),
      _MotonSection(
        title: 'وَاوٍ وَيَا شكْلٌ مُجَانِسٌ قُفي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''643- نَحْوُ اخْشَيِنْ يَا هِنْدُ بِالْكسْرِ وَيَا''',
      ),
      _MotonSection(
        title: 'قَوْمُ اخْشَوُنْ وَاضْمُمْ وَقِسْ مُسَوِّيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''644- وَلَمْ تَقَعْ خَفِيفَةٌ بَعْدَ الأَلفِ''',
      ),
      _MotonSection(
        title: 'لَكِنْ شَدِيْدَةٌ وَكَسْرُهَا ألِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''645- وَألِفاً زِدْ قَبْلَهَا مُؤكِّدَا''',
      ),
      _MotonSection(
        title: 'فِعْلاً إلَى نُونِ الإنَاثِ أُسْنِدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''646-وَاحْذِفْ خَفِيفَةً لِسَاكِنٍ رَدِفَ''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ غَيْرِ فَتْحَةٍ إذَا تَقِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''647-وَارْدُدْ إذَا حَذَفْتَهَا فِي الْوَقْفِ مَا''',
      ),
      _MotonSection(
        title: 'مِنْ أجْلِهَا فِي الْوَصْلِ كَانَ عُدِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''648-وَأبْدِلَنْهَا بَعْدَ فَتْحٍ ألِفَا''',
      ),
      _MotonSection(
        title: 'مَا لا يَنْصَرِف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''649- الصَّرْفُ تَنْوِيْنٌ أتَى مُبَيِّنا''',
      ),
      _MotonSection(
        title: 'مَعْنَى بِهِ يَكُونُ الاسْمُ أمْكَنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''650-فَأَلِفُ التَّانِيْثِ مُطْلَقاً مَنَعْ''',
      ),
      _MotonSection(
        title: 'صَرْفَ الَّذِيْ حَوَاهُ كَيْفَمَا وَقَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''651- وَزِيْدَ فَعْلَانَ فِيْ وَصْفٍ سَلِمْ''',
      ),
      _MotonSection(
        title: 'مِنْ أنْ يُسَرى بِتَاءٍ تأْنِيْثٍ خُتِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''652- وَوَصْفُ أصْلِيٌ وَوَزْنُ أفْعَلَا''',
      ),
      _MotonSection(
        title: 'مَمْنُوعَ تَأْنِيْثٍ بِتَا كَأشْهَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''653- وَألْغِينَّ عَارِضَ الْوَصْفِيِّه''',
      ),
      _MotonSection(
        title: 'كَأرْبَعٍ وَعَارِضَ الإسميَّه',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''654- فَالأدْهَمُ الْقَيْدُ لِكَونِه وَضِعْ''',
      ),
      _MotonSection(
        title: 'فِيْ الأَصْلِ وَصْفاً انْصِرَافُهُ مُنِعَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''655-وَأجْدَلٌ وَأخْيَلٌ وَأفْعَى''',
      ),
      _MotonSection(
        title: 'مَصْرُوفَةٌ وَقَدْ يَنَلْنَ الْمَنْعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''656- وَمَنْعُ عَدْلٍ مَعَ وَصْفٍ مُعْتَبَرْ''',
      ),
      _MotonSection(
        title: 'فِي لَفْظٍ مَثْنَى وَثُلَاثَ وَأخَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''657-وَوَزْنُ مَثْنَى وَثُلَاثَ كَهُمَا''',
      ),
      _MotonSection(
        title: 'مِنْ وَاحِدٍ لأرْبَعٍ فَلْيُعْلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''658- وَكُنْ لِجَمْعٍ مُشْبِهٍ مَفاعِلا''',
      ),
      _MotonSection(
        title: 'أو المَفَاعِيلَ بِمَنْعٍ كَافِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''659-وَذَا اعَتِلَالٍ مِنْهُ كَالجَوَارِيَ''',
      ),
      _MotonSection(
        title: 'رَفْعاً وَجَرّاً كَسَارِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''660- وَلِسَرَاوِيلَ بِهذَا الْجَمْعِ''',
      ),
      _MotonSection(
        title: 'شَبِهٌ اقْتَضى عُمُومَ الْمَنْعِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''661- وَإنْ بِهِ سُمِّيَ أوْ بِمَا لَحِقْ''',
      ),
      _MotonSection(
        title: 'بِهِ فَالاْنْصِرَافُ مَنْعُهُ يَحِقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''662- وَالْعَلَمَ امْنَعْ صَرْفَهُ مُرَكَّبَا''',
      ),
      _MotonSection(
        title: 'تَرْكِيبَ مَزْجٍ نَحْوُ مَعْدِي كَرِبَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''663- كَذَاكَ حَاوِيْ زَائِدَىْ فَعْلانَا''',
      ),
      _MotonSection(
        title: 'كَغَطَفَانَ وَكَأصْبَهَانَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''664- كَذَا مُؤَنَّثُ بِهَاءٍ مُطْلَقاً''',
      ),
      _MotonSection(
        title: 'وَشَرْطُ مَنْع العَارِ كَوْنُهُ ارْتَقَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''665- فَوْقَ الثَّلاثِ أوْ كَجُورَ أوْ سَقَرْ''',
      ),
      _MotonSection(
        title: 'أو زَيْدٍ اسْمَ امْرَأةٍ لا اسْمَ ذَكَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''666- وَجْهَانِ فِي الْعَامِ تَذْكِيراً سَبَقْ''',
      ),
      _MotonSection(
        title: 'وَعُجْمَةً كهِنْدَ وَالمَنْعُ أحَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''667- والْعَجَمِيُ الْوَضْعِ وَالتَعريفِ مَعْ''',
      ),
      _MotonSection(
        title: 'زَيْدٍ عَلى الثَّلَاثِ صَرْفُهُ امْتَنَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''668- كَذَاكَ ذُو وَزْنٍ يَخُصُّ الْفِعْلا''',
      ),
      _MotonSection(
        title: 'أوْ غَالِبٍ كَأحْمَدٍ وَيَعَلَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''669- وَمَا يَصِيرُ عَلَماً مِنْ ذِيْ ألِفْ''',
      ),
      _MotonSection(
        title: 'زِيدَتْ لإلْحاقٍ فَلَيْسَ يَنْصَرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''670- وَالْعَلَمَ امْنَعْ صَرْفَهُ إنْ عُدِلا''',
      ),
      _MotonSection(
        title: 'كَفُعَلِ التَّوْكِيدِ أوْ كَثُعَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''671- وَالْعَدْلُ وَالتَّعْرِيفُ مَانِعاً سَحَرْ''',
      ),
      _MotonSection(
        title: 'إذَا بِهِ التَّعْيِينُ قَصْداً يُعْتَبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''672- وَاْبْنِ عَلَى الْكَسْرِ فَعَالِ علَمَا''',
      ),
      _MotonSection(
        title: 'مُؤنَّثاً وَهْوَ نَظِيرُ جُشَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''673- عِنْدَ تَمِيمٍ وَاصْرِفَنْ مَا نُكِّرَا''',
      ),
      _MotonSection(
        title: 'مِنْ كُلِّ مَا التَّعْرِيْفُ فِيهِ أَثَّرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''674- وَمَا يَكُونُ مِنْهُ مَنْقُوصاً فَفِي''',
      ),
      _MotonSection(
        title: 'إعْرَابِهِ نَهْجَ جَوَارٍ يَقْتَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''675-وَلاِضْطِرَارٍ أوْ تَنَاسُبٍ صُرِفْ''',
      ),
      _MotonSection(
        title: 'إعراب الفعل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''676- اِرْفَعْ مُضَارِعاً إذَا يُجَرَّدُ''',
      ),
      _MotonSection(
        title: 'مِنْ نَاصِبٍ وَجَازِمٍ كَتَسْعَدُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''677- وَبِلَنْ انْصِبْهُ وَكَيْ كَذَا بِأَنْ''',
      ),
      _MotonSection(
        title: 'لا بَعْدَ عِلْمٍ وَالّتِي مِنْ بَعْدِ ظَنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''678-فَانْصِبْ بِهَا وَالرَّفْعَ صَحِّحْ وَاعْتَقِدْ''',
      ),
      _MotonSection(
        title: 'تَخْفِيفَهَا مِنْ أنَّ فَهْوَ مُطَّرِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''679- وَبَعْضُهُمْ أَهْمَلَ أنْ حَمْلاً عَلَى''',
      ),
      _MotonSection(
        title: 'مَا أُخْتِهَا حَيْثُ اسْتَحَّتْ عَمَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''680- وَنَصَبُوا بِإذَنِ الْمُسْتَقْبَلا''',
      ),
      _MotonSection(
        title: 'إنْ صُدِّرَتْ والْفِعْلُ بَعْدُ مُوصَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''681- أوْ قَبْلَهُ الْيَمِينُ وانْصِبْ وارْفَعَا''',
      ),
      _MotonSection(
        title: 'إذَا إذَنْ مِنْ بَعْدِ عَطْفٍ وَقَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''682- وَبَيْنَ لَا وَلَامِ جَرٍّ الْتُزِمْ''',
      ),
      _MotonSection(
        title: 'إظْهَارُ أنْ نَاصِبَةً وَإنْ عُدِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''683- لا فَأَنْ اعْمِلْ مُظْهِراً أوْ مُضْمِراً''',
      ),
      _MotonSection(
        title: 'وَبَعْدَ نَفْي كَانَ حَتْماً أُضْمِرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''684- كَذَاكَ بَعْدَ أوْ إذَا يَصْلُحُ في''',
      ),
      _MotonSection(
        title: 'مَوْضِعِهَا حَتَّى أَوِ إلّا أنْ خَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''685- وَبَعْدَ حَتَّى هَكَذَا إضْمَارُ أنْ''',
      ),
      _MotonSection(
        title: 'حَتْمٌ كَجُدْ حَتَّى تَسُرَّ ذَا حَزَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''686- وَتِلْوَ حَتَّى حَالاً أوْ مُؤَوَّلاَ''',
      ),
      _MotonSection(
        title: 'بِهِ ارْفَعَنَّ وانْصِبِ الْمُسْتَقْبَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''687- وَبَعْدَ فَا جَوَابِ نَفْيٍ أوْ طَلَبْ''',
      ),
      _MotonSection(
        title: 'مَحْضَيْنِ أنْ وَسَتْرُهَا حَتْمٌ نَصَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''688- وَالوَاوُ كَالْفَا إنْ تُفِدْ مَفْهُومَ مَعْ''',
      ),
      _MotonSection(
        title: 'كَلا تَكُنْ جَلْداً وَتُظْهِرُ الْجَزَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''689- وَبَعْدَ غَيْرَ النَّفْي جَزْماً اعْتَمِدْ''',
      ),
      _MotonSection(
        title: 'إنْ تَسْقُطِ الْفَا وَالْجَزَاءُ قَدْ قُصِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''690- وَشَرْطُ جَزْمٍ بَعْدَ نَهْيٍ أنْ تَضَعْ''',
      ),
      _MotonSection(
        title: 'إنْ قَبْلَ لَا دُونَ تَخَالُفٍ يَقَعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''691- وَالأمْرُ إنْ كَانَ بِغَيْرِ افْعَلْ فَلا''',
      ),
      _MotonSection(
        title: 'تَنْصِبْ جَوَابَهُ وَجَزْمَهُ اقْبَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''692- والْفَعْلُ بَعْدَ الْفَاءِ فِي الرَّجَا نُصِبْ''',
      ),
      _MotonSection(
        title: 'كَنَصَبِ مَا إلَى التَّمَنِّى يَنْتَسِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''693- وَإنْ عَلَى اسْم خَالِصٍ فِعْلٌ عُطِفْ''',
      ),
      _MotonSection(
        title: 'تَنْصِبُهُ أنْ ثَابِتاً أوْ مُنْحَذِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''694- وَشَذَّ حَذْفُ أنْ وَنَصْبٌ فِي سِوَى''',
      ),
      _MotonSection(
        title: 'عوامل الجزم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''695- بِلَا وَلَامٍ طَالِباً ضَعْ جَزْمَا''',
      ),
      _MotonSection(
        title: 'فِي الْفِعلِ هكَذَا بِلَمْ وَلَمَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''696- وَاجْزِمْ بِإنْ وَمَنْ وَمَا وَمَهْمَا''',
      ),
      _MotonSection(
        title: 'أيٍّ مَتَى أيَّانَ أيْنَ إذْ مَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''697- وَحَيْثُمَا أنَّى وَحَرْفٌ إذْ مَا''',
      ),
      _MotonSection(
        title: 'كَإِنْ وَبَاقِي الأَدَوَاتِ أَسْمَا .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''698- فِعْلَيْنِ يَقْتَضِينَ شَرْطٌ قُدِّمَا''',
      ),
      _MotonSection(
        title: 'يَتْلُو الْجَزَاءَ وَجَوَاباً وُسِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''699-وَمَاضَيَيْن أوْ مُضَارِعَيْنِ''',
      ),
      _MotonSection(
        title: 'تُلْفِيهِمَا أوْ مُتَخَالِفَيْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''700- وَبَعْدَ مَاضٍ رَفْعُكَ الْجَزَا حَسَنْ''',
      ),
      _MotonSection(
        title: 'وَرَفْعُهُ بَعْدَ مُضَارعٍ وَهَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''701- وَاقْرُنْ بِفَا حَتْماً جَوَاباً لَوْ جُعِلْ''',
      ),
      _MotonSection(
        title: 'شَرْطاً لإِنْ أوْ غَيْرِهَا لَمْ يَنْجَعِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''702- وَتَخْلُفُ الْفَاءَ إذَا الْمُفَاجَأَهْ''',
      ),
      _MotonSection(
        title: 'كَإِنْ تَجُدْ إذَا لَنَا مُكَافَأَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''703- وَالْفِعْلُ مِنْ بَعْدِ الْجَزَا إنْ يَقْتَرِنْ''',
      ),
      _MotonSection(
        title: 'بِالْفَا أَوِ الْوَاوِ بِتثْلِيْثٍ قَمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''704- وَجَزْمٌ أوْ نَصْبٌ لِفِعْلٍ إثْرَ فَا''',
      ),
      _MotonSection(
        title: 'أوْ وَاوٍ إنْ بِالْجُمْلَتَيْنِ اكْتُنِفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''706- وَاحْذِفْ لَدَى اجْتِمَاعِ شَرْطٍ وَقَسَمْ''',
      ),
      _MotonSection(
        title: 'جَوَابَ مَا أخَّرْتَ فَهْوَ مُلْتَزَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''707-وَإنْ تَوَالَيَا وَقَبْلُ ذُو خَبَرْ''',
      ),
      _MotonSection(
        title: 'فَالشَّرْطَ رَجِّحْ مُطْلَقاً بِلَا حَذَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''708- وَرُبَّمَا رُجِّحَ بَعْدَ قَسَمِ''',
      ),
      _MotonSection(
        title: 'شَرْطٌ بِلَا ذِي خَبَرٍ مُقَدّم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''709- لَوْ حَرْفُ شَرْطٍ في مُضِيٍّ وَيَقِلْ''',
      ),
      _MotonSection(
        title: 'إيلاؤهُ مُسْتَقْبَلاً لكِنْ قُبِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''710- وَهْيَ فِي الاخْتِصَاصِ بِالْفِعْلِ كَإنْ''',
      ),
      _MotonSection(
        title: 'لكِنَّ لَوْ أنَّ بِهَا قَدْ تَقْتَرِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''711- وَإنْ مُضَارِعٌ تَلاهَا صُرِفَا''',
      ),
      _MotonSection(
        title: 'أما ولولا ولوما',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''712- أَمَّا كَمَهْمَا يَكُ مِنْ شَيءٍ وَفَا''',
      ),
      _MotonSection(
        title: 'لِتِلْوِ تِلْوَهَا وُجُوباً أُلِفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''713- وَحَذْفُ ذِيْ الفَا قَلَّ فِيْ نَثْرٍ إذَا''',
      ),
      _MotonSection(
        title: 'لَمْ يَكُ قَوْلٌ مَعَهَا قَدْ نُبِذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''714- لَولَا وَلَوْمَا يَلْزَمَانِ الاْبتِدَا''',
      ),
      _MotonSection(
        title: 'ألَّا أَلَا وَأَوْلِيَنْهَا الْفِعْلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''716-وَقَدْ يلِيهَا اسْمٌ بِفِعْلٍ مُضْمَرِ''',
      ),
      _MotonSection(
        title: 'الإخبار بالذي والألف واللام',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''717- مَا قِيلَ أخْبِرْ عَنْهُ بِالَّذيْ خَبَرْ''',
      ),
      _MotonSection(
        title: 'عَنِ الَّذي مُبْتَدأ قَبْلُ اسْتَقَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''718- وَمَا سِواهُمَا فَوَسِّطْهُ صِلَهْ''',
      ),
      _MotonSection(
        title: 'عَائِدُهَا خَلَفُ مُعْطِيْ التَّكْمِلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''719- نَحْوُ الَّذِيْ ضَرَبْتُهُ زَيْدٌ فَذَا''',
      ),
      _MotonSection(
        title: 'ضرَبْتُ زَيْداً كَانَ فَادْرِ الْمَأخَذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''720- وَباللَّذَيْنَ وَالَّذِينَ وَالَّتي''',
      ),
      _MotonSection(
        title: 'أَخْبِرْ مُرَاعِياً وِفَاقَ الْمُثْبتِ .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''721- قَبُولُ تَأْخيْرٍ وَتَعْرِيفٍ لِمَا''',
      ),
      _MotonSection(
        title: 'أُخْبِرَ عَنْهُ هَا هَنَا قَدْ حُتِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''722- كَذَا الْغِنَى عَنْهُ بِأَجْنَبِيٍّ''',
      ),
      _MotonSection(
        title: 'بِمُضْمَرٍ شَرْطٌ فَرَاعِ مَا رَعَوْا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''723- وَأَخْبَرُوا هَنَا بِألْ عَنْ بَعْضِ مَا''',
      ),
      _MotonSection(
        title: 'يَكُونُ فِيْهِ الْفِعْلُ قَدْ تقَدَّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''724- إنْ صَحَّ صَوْغُ صِلَةٍ مِنْهُ لألْ''',
      ),
      _MotonSection(
        title: 'كَصَوْغِ وَاقٍ مِنْ وَقَى اللهُّ الْبَطَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''725- وَإنْ يَكُنْ مَا رَفَعَتْ صِلَةُ ألْ''',
      ),
      _MotonSection(
        title: 'العدد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''726- ثَلَاثَةً بِالتَّاءِ قُلْ لِلعشَرَهْ''',
      ),
      _MotonSection(
        title: 'فِي عَدِّ مَا آحَادُهُ مُذَكّرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''727- في الضِّدِّ جَرِّدْ وَالْمُمَيِّزَ اجْرُرِ''',
      ),
      _MotonSection(
        title: 'جَمْعاً بِلَفْظِ قِلَّةٍ فِي الأكْثَرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''728- وَمِائَةً وَالأَلْفَ لِلْفَرْدِ أضِفْ''',
      ),
      _MotonSection(
        title: 'وَمِائَةٌ بِالجَمْعِ نَزْراً قَدْ رُدِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''729- وَأَحَدَ اذْكُرْ وَصَلَنْهُ بِعَشَرْ''',
      ),
      _MotonSection(
        title: 'مُرَكَّبَاً قَاصِدَ مَعْدُودٍ ذَكَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''730- وَقُلْ لَدَى التَّأْنِيْثِ إحْدَى عَشْرَةْ''',
      ),
      _MotonSection(
        title: 'وَالشِّينُ فِيهَا عَنْ تَمِيمٍ كَسْرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''731- وَمَعَ غَيْرِ أَحَدٍ وَإِحْدَى''',
      ),
      _MotonSection(
        title: 'مَا مَعْهُمَا فَعَلْتَ فَافْعَلْ قَصْدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''732- وَلِثَلَاثَةٍ وَتِسْعَةٍ وَمَا''',
      ),
      _MotonSection(
        title: 'بَيْنَهُمَا إنْ رُكِّبَا مَا قُدِّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''733- وَأَوْلِ عَشْرَةَ اثْنتَى وَعَشْرَا''',
      ),
      _MotonSection(
        title: 'إِثْنَيْ إذَا أُنْثَى تَشَا أوْ ذَكَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''734- وَالْيَا لِغَيْرِ الرَّفْعِ وَارْفَعْ بِالأَلِفْ''',
      ),
      _MotonSection(
        title: 'وَالْفَتْحُ فِي جُزْأَي سِوَاهُمَا ألِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''735- وَمَيِّزِ الْعِشْرِينَ للتِّسْعِينَا''',
      ),
      _MotonSection(
        title: 'بِوَاحدٍ كَأَرْبِعينَ حِينَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''736- وَمَيَّزُوا مُرَكَّباً بِمِثْلِ مَا''',
      ),
      _MotonSection(
        title: 'مُيِّزَ عِشْرُونَ فَسَوِّيَنَهُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''737- وَإنْ أُضِيفَ عَدَدٌ مُرَكَّبُ''',
      ),
      _MotonSection(
        title: 'يَبْقَ الْبِنَا وَعَجُزٌ قَدْ يُعْرَبُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''738- وَصُغْ مِنِ اثْنيْنِ فَمَا فَوْقُ إلَى''',
      ),
      _MotonSection(
        title: 'عَشَرَةٍ كَفَاعِلٍ مِنْ فَعَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''739- وَاخْتِمْهُ فِي التَّأْنِيثِ بِالتِّا وَمَتَى''',
      ),
      _MotonSection(
        title: 'ذَكَّرْتَ فَاذْكُرْ فَاعِلاً بِغَيْرِ تَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''740- وَإنْ تُرِدْ بَعْضَ الذِيْ مِنْهُ بُنِي''',
      ),
      _MotonSection(
        title: 'تُضِفْ إِليهِ مَثْلَ بَعْضٍ بَيِّنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''741- وَإنْ تُرِدْ جَعْلَ الأقَلِّ مِثْلَ مَا''',
      ),
      _MotonSection(
        title: 'فَوْقُ فَحُكْمَ جَاعِلٍ لَهُ احْكُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''742- وَإنْ أَرَدَتَ مَثْلَ ثَانِي اثْنَيْنِ''',
      ),
      _MotonSection(
        title: 'مُرِكَّباً فَجِئ بَتَرْكِيَبْينِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''743- أوْ فَاعِلاً بَحَالَتَيْهِ أضِفِ''',
      ),
      _MotonSection(
        title: 'إلَى مُرَكِّبٍ بِمَا تَنْوِيْ يَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''744- وَشَاعَ الاسْتِغْنَا بِحَادِيْ عَشَرَا''',
      ),
      _MotonSection(
        title: 'وَنَحْوِهِ وَقَبْلَ عِشْرِينَ اذْكُرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''745-وَبَابِهِ الْفَاعِلَ مِنْ لَفْظِ الْعَدَدْ''',
      ),
      _MotonSection(
        title: 'كم وكأين وكذا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''746- مَيِّزْ فِي الاسْتِفْهَامِ كَمْ بِمِثْلِ مَا مَيِّزْتَ عِشْرِينَ كَكَمْ شَخْصاً سَمَا
747- وَأَجِزَ انْ تَجُرَّهُ مَنْ مُضْمَرَا''',
      ),
      _MotonSection(
        title: 'إنْ وَلِيَتْ كَمْ حَرْفَ جَرٍّ مُظْهَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''748- وَاسْتَعْمِلنْهَا مُخْبِراً كَعَشَرَهْ''',
      ),
      _MotonSection(
        title: 'أوْ مِائَةٍ كَكَمْ رِجَالٍ أوْ مَرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''479- كَكَمْ كَأَيِّنْ وَكّذَا وَيَنْتَصِبْ''',
      ),
      _MotonSection(
        title: 'الحكاية',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''750- احْكِ بأيٍّ مَا لِمَنْكُورٍ سُئلْ''',
      ),
      _MotonSection(
        title: 'عَنْهُ بِهَا فِي الْوَقْفِ أوْ حِينَ تَصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''751- وَوَقْفاً احْكِ مَا لِمَنْكُوْرٍ بِمَنْ''',
      ),
      _MotonSection(
        title: 'وَالنُّونَ حَرِّكْ مُطْلَقاً وَأشْبِعَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''752- وَقُلْ مَنَانِ وَمَنَيْنِ بَعْدَ لي''',
      ),
      _MotonSection(
        title: 'إِلْفَانِ بِابْنَيْنِ وَسَكِّنْ تَعْدِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''753- وَقُلْ لِمَنْ قالَ أَتَتْ بِنْتٌ مَنَهْ''',
      ),
      _MotonSection(
        title: 'وَالنُّونُ قَبْلَ تَا الْمُثَّنَى مُسْكَنَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''754- وَالْفَتْحُ نَزْرٌ وَصِلِ التَّا وَالأَلِفْ''',
      ),
      _MotonSection(
        title: 'بِمَنْ بِإِثْرِ ذَا بِنِسْوَةٍ كَلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''755- وَقُلْ مَنُون وَمَنِينَ مُسْكَنَا''',
      ),
      _MotonSection(
        title: 'إنْ قِيلَ جَا قَوْمٌ لِقَوْمٍ فُطِنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''756- وَإنْ تَصِلْ فَلَفْظُ مَنْ لَا يَخْتَلِفْ''',
      ),
      _MotonSection(
        title: 'وَنَادِرٌ مَنُون فِي نَظْمٍ عُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''757- وَالْعَلَمَ احْكِيَنّهُ مِنْ بَعْدِ مَنْ''',
      ),
      _MotonSection(
        title: 'التأنيث',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''758- عَلَامَةُ التَّأنِيثِ تَاءٌ أوْ أَلِفْ''',
      ),
      _MotonSection(
        title: 'وَفِي أَسَامٍ قَدَّرُوا التَّا كَالْكَتِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''759- وَيُعْرَفُ التَّقْدِيرُ بِالضَّمِيرِ''',
      ),
      _MotonSection(
        title: 'وَنَحْوِهِ كَالرَّدِّ فِي التَّصْغِيرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''760- وَلَا تَلي فَارِقةً فَعُولاً''',
      ),
      _MotonSection(
        title: 'أصْلاً وَلَا الْمِفْعَالَ وَالْمِفْعِيلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''761- كَذَاكَ مِفْعَلٌ وَمَا تَلِيهِ''',
      ),
      _MotonSection(
        title: 'تَا الْفَرْقِ مِنْ ذِي فَشُذُوذٌ فِيهِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''762- وَمِنْ فَعِيلٍ كَقَتِيلٍ إنْ تَبِعْ''',
      ),
      _MotonSection(
        title: 'مَوْصوفهُ غَالباً التَّا تَمْتَنِعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''763- وَأَلِفُ التَّأْنِيْثِ ذَاتُ قَصْرِ''',
      ),
      _MotonSection(
        title: 'وذَاتُ مَدٍّ نَحْوُ انْثَى الْغُرِّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''764- وَالاشْتِهَارُ فِي مَبَانِي الأولَى''',
      ),
      _MotonSection(
        title: 'يُبْدِيهِ وَزْنُ أُرَبَى وَالطُّولَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''765- وَمَرَطَى وَوَزْنُ فَعْلَى جَمْعَا''',
      ),
      _MotonSection(
        title: 'أوْ مَصْدَراً أوْ صِفَةً كَشَبْعَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''766- وَكَحُبَارَى سُمَّهَى سِبَطْرَى''',
      ),
      _MotonSection(
        title: 'ذِكْرَى وَحِثِّيثَى مَعَ الْكُفُرَّى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''767- كَذَاكَ خُلَّيْطَى مَعَ الشُّقَّارَى''',
      ),
      _MotonSection(
        title: 'واعْزُ لِغَيْرِ هذِهِ اسْتِنْدَارَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''768- لِمَدِّهَا فَعْلَاءُ أفْعلَاءُ''',
      ),
      _MotonSection(
        title: 'مُثَلَّثَ الْعَيْنِ وَفَعْلاءُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''769- ثُمَّ فِعَالَا فُعْلُلَا فَاعُولا''',
      ),
      _MotonSection(
        title: 'وَفَاعِلَاءُ فِعْلِيَا مَفْعُولا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''770- وَمُطْلَقَ الْعَيْنِ فَعَالَا وَكَذَا''',
      ),
      _MotonSection(
        title: 'المقصور والممدود',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''771- إذَا اسْمٌ اسْتَوْجَبَ مِنْ قَبْلِ الطَّرَفْ''',
      ),
      _MotonSection(
        title: 'فَتْحاً وَكانَ ذَا نَظِيرٍ كَالأسَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''772- فَلِنَظِيرِهِ الْمُعَلِّ الآخِرِ''',
      ),
      _MotonSection(
        title: 'ثُبُوتُ قَصْبٍ بِقِيَاسٍ ظَاهِرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''773- كَفِعَلٍ وَفُعَلٍ فِي جَمْعِ مَا''',
      ),
      _MotonSection(
        title: 'كَفِعْلَة وفُعْلَةٍ نَحْوُ الدُّمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''774- وَمَا اسْتَحَقَّ قَبْلَ آخِرٍ ألِفْ''',
      ),
      _MotonSection(
        title: 'فَالمَدُّ فِي نَظيرِهِ حَتْماً عُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''775- كَمَصْدَرِ الْفِعْلِ الّذِيْ قَدْ بُدِئَا''',
      ),
      _MotonSection(
        title: 'بِهَمْزِ وَصْلٍ كَارْعَوَى وَكَارْتِأى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''776- وَالْعَادِمُ النَّظِيرِ ذَا قَصْرٍ وَذَا''',
      ),
      _MotonSection(
        title: 'مَدٍّ بِنَقْلٍ كَالْحِجَا وَكَالحِذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''777- وَقَصْرُ ذِي الْمَدِّ اضْطِرَاراً مُجْمَعُ''',
      ),
      _MotonSection(
        title: 'عَلَيْهِ والْعَكْسُ بِخُلفٍ يَقَعُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''778-كيفة تثنية المقصور والممـ''',
      ),
      _MotonSection(
        title: 'ـدود وجمعهما تصحيحاً',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''779- آخِرَ مَقْصُورٍ تُثَنَّى اجْعَلَهُ يَا''',
      ),
      _MotonSection(
        title: 'إنْ كَانَ عَنْ ثَلَاثَةٍ مُرْتَقِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''780- كَذَا الّذي الْيَا أَصْلُهُ نَحْوُ الْفَتَى''',
      ),
      _MotonSection(
        title: 'وَالْجَامِدُ الَّذِي أُمِيلَ كَمَتَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''781- فِي غَيْرِ ذَا تُقْلَبُ وَاواً الأَلِفْ''',
      ),
      _MotonSection(
        title: 'وَأَوْلِهَا مَا كَانَ قَبْلُ قَدْ أُلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''782- وَمَا كَصَحْرَاءَ بِوَاوٍ ثُنِّيَا''',
      ),
      _MotonSection(
        title: 'وَنَحَوُ عِلْبَاءٍ كِساءٍ وَحَيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''783- بِوَاوٍ أوْ هَمْزٍ وَغَيْرَ مَا ذُكِرْ''',
      ),
      _MotonSection(
        title: 'صَحِّحْ وَمَا شَذ عَلَى نَقْلٍ قُصِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''784- واحْذِفْ مِنَ الْمَقْصُورِ فِي جَمْع عَلَى''',
      ),
      _MotonSection(
        title: 'حَدِّ الْمُثَنَّى مَا بِه تَكَمَّلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''785- وَالْفَتْحَ أَبْقِ مُشْعِراً بِما حُذِفْ''',
      ),
      _MotonSection(
        title: 'وإنْ جَمَعْتَهُ بِتَاءٍ وَأَلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''786- فَالأَلِفَ اقْلِبْ قَلْبَهَا فِي التَّثْنِيَهْ''',
      ),
      _MotonSection(
        title: 'وَتَاءِ ذِي التَّا ألْزِمَنَّ تَنْحِيَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''787- وَالسَّالِمَ الْعَينِ الثُّلَاثِي اسْماً أَنِلْ''',
      ),
      _MotonSection(
        title: 'إِتْبَاعَ عَيْنٍ فَاءهُ بِمَا شُكِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''788- إنْ سَاكِنَ الْعَيْنِ مُؤِنَّثَاً بَدَا''',
      ),
      _MotonSection(
        title: 'مُخْتَتَماً بِالتَّاء أوْ مُجَرَّدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''789- وَسَكِّنِ التَّالِيَ غَيْرَ الْفَتْحِ أوْ''',
      ),
      _MotonSection(
        title: 'خَفِّفْهُ بِالفَتْحِ فَكُلّاً قَدْ رَوَوْا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''790- وَمَنَعُوا إتْبَاعَ نَحْوِ ذِرْوَهْ''',
      ),
      _MotonSection(
        title: 'وَزُبْيَةٍ وَشَذَّ كَسْرُ جِرْوَهْ .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''791- وَنَادِرٌ أوْ ذو اضْطِرَارٍ غَيْرُ مَا''',
      ),
      _MotonSection(
        title: 'جمع التكسير',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''792- أَفْعِلَةٌ أَفْعُلُ ثُمَّ فِعْلَهْ''',
      ),
      _MotonSection(
        title: 'ثُمَّتَ أَفْعَالٌ جُمُوعُ قِلَّةْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''793- وَبَعْضُ ذِي بِكَثْرَةٍ وَضْعاً يَفِي''',
      ),
      _MotonSection(
        title: 'كَأَرْجُلٍ وَالْعَكْسُ جَاء كَالصُّفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''794- لِفِعْلٍ اسماً صَحَّ عَيْناً أَفْعُلُ''',
      ),
      _MotonSection(
        title: 'وَلِلرُّبَاعِيِّ اسْماً أيْضاً يُجْعَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''795- إنْ كَانَ كَالْعَنَاقِ وَالذِّرَاعِ فِي''',
      ),
      _MotonSection(
        title: 'مَدٍّ وَتأْنِيثٍ وَعَدِّ الأَحْرُفِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''796- وَغَيْرُ مَا فِيهِ مُطَّرِدْ''',
      ),
      _MotonSection(
        title: 'مِنَ الثُّلَاثِي اسْماً بِأَفْعَالٍ يَرِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''797- وَغَالِباً أغْنَاهُمُ فِعْلَانُ''',
      ),
      _MotonSection(
        title: 'في فُعَلٍ كَقَولِهِمْ صِرْدَانُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''798-في اسْمٍ مُذَكَّرٍ رُبَابِيٍّ بِمَدّ''',
      ),
      _MotonSection(
        title: 'ثَالِثٍ افْعِلَةُ عَنْهُمُ اطَّرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''799- وَالْزَمْهُ فِي فَعَالٍ أوْ فِعَال ِ''',
      ),
      _MotonSection(
        title: 'مُصَاحِبَيْ تَضْعِيفٍ أوْ إِعْلَالِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''800- فُعْلٌ لِنَحْوٍ أَحْمَرٍ وَحَمْرَا''',
      ),
      _MotonSection(
        title: 'وَفِعْلَةٌ جَمْعاً بِنَقْلٍ يُدْرَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''801- وَفُعُلٌ لاسْمٍ رُبَاعِيٍّ بِمَدّ''',
      ),
      _MotonSection(
        title: 'وَفُعَلٌ جَمْعاً لفُعْلَةٍ عُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''803- وَنَحْوِ كُبْرَى وَلِفْعَلَةٍ فِعَلْ''',
      ),
      _MotonSection(
        title: 'وَقَدْ يَجِئُ جَمْعُهُ عَلَى فُعَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''804- في نَحْوِ رَامٍ اطّرَادٍ فُعَلَهْ''',
      ),
      _MotonSection(
        title: 'وَشَاعَ نَحْوُ كامِلٍ وَكَمَلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''805- فَعْلَى لِوَصْفٍ كَقَتِيلٍ وَزَمِنْ''',
      ),
      _MotonSection(
        title: 'وَهَالِكٍ وَمَيِّتٌ بِهِ قَمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''806- لِفُعْلٍ اسْماً صَحَّ لاماً فِعَلَهْ''',
      ),
      _MotonSection(
        title: 'وَالْوَضْعُ فِي فَعْلٍ وَفِعْلٍ قَلَّلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''807- وَفُعَّلٌ لِفَاعِلٍ وَفَاعِلَهْ''',
      ),
      _MotonSection(
        title: 'وَصْفَيْنِ نَحْوُ عَاذِلٍ وَعَاذلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''808- وَمِثْلُهُ الْفُعَّالَ فِيمَا ذُكِّرَا''',
      ),
      _MotonSection(
        title: 'وَذَانِ في الْمُعَلِّ لَاماً نَدَرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''809- فَعْلٌ وَفَعْلَةٌ فَعَالٌ لَهُمَا''',
      ),
      _MotonSection(
        title: 'وَقَلَّ فِيمَا عَيْنُهُ الْيَا مَنْهُمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''810- وَفَعَلٌ أيْضاً لَهُ فَعَالٌ''',
      ),
      _MotonSection(
        title: 'مَا لَمْ يَكُنْ في لامِهِ اعْتِلَالُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''811- أَوْيَكُ مُضْعَفاً وَمِثْلُ فَعَلِ''',
      ),
      _MotonSection(
        title: 'ذُو التَّا وَفِعْلٌ مَعَ فُعْلٍ فَاقْبَلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''812- وَفِيْ فَعِيلٍ وَصْفَ فَاعِلٍ وَرَدْ''',
      ),
      _MotonSection(
        title: 'كَذاكَ في أُنْثَاهُ أَيْضاً اطَّرَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''813- وَشَاعَ فِيْ وَصْفٍ عَلَى فَعْلَانَا''',
      ),
      _MotonSection(
        title: 'أوْ أُنْثَيَيْهِ أوْ عَلَى فُعْلَانَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''814- وَمِثْلُهُ فُعْلَانَةٌ وَالْزَمْهُ فِي''',
      ),
      _MotonSection(
        title: 'نَحْوِ طِوِيلٍ وَطوِيلَةٍ تَفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''815- وَبِفُعُولٍ فَعِلٌ نَحْوُ كَبِدْ''',
      ),
      _MotonSection(
        title: 'يُخَصُّ غَالِباً كَذَاكَ يَطِّرِدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''816- في فَعْلٍ اسْماً مُطْلَقَ الْفَا وَفَعَلْ''',
      ),
      _MotonSection(
        title: 'لَهُ ولِلْفُعَالِ فِعْلَانُ حَصَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''817- وَشَاعَ في حُوتٍ وَقَاعٍ مَعَ مَا''',
      ),
      _MotonSection(
        title: 'ضَاهَا هُمَا وَقَلَّ فِي غَيْرِهِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''818- وفَعْلاً اسْماً وَفَعِيلاً وَفَعَلْ''',
      ),
      _MotonSection(
        title: 'غَيْرَ مُعَلِّ الْعَيْنِ فُعْلَانٌ شَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''819- وَلِكَرِيمٍ وَبَخِيلٍ فُعَلا''',
      ),
      _MotonSection(
        title: 'كَذَا لِمَا ضَاهَاهُمَا قَدْ جُعِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''820- وَنَابَ عَنْهُ أَفْعِلَاءُ فِي الْمُعَلْ لَاماً وَمُضْعَفٍ وَغَيْرُ ذَاكَ قَلْ
821- فَوَاعِلٌ لِفَوْعَلٍ وَفَاعِلِ''',
      ),
      _MotonSection(
        title: 'وَفَاعِلاءَ مَعَ نَحْوِ كَاهِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''822- وَحَائَضٍ وَصَاهِلٍ وَفَاعِلَهْ''',
      ),
      _MotonSection(
        title: 'وَشَذَّ فِي الْفَارِسِ مَعْ مَا مَاثَلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''823- وَبَفَعَائِلَ اجْمَعْنَ فَعَالَه''',
      ),
      _MotonSection(
        title: 'وَشِبْهَهُ ذَا تَاءٍ أوْ مُزَالَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''824- وَبِالْفَعَالِي وَالْفَعَالَى جُمِعَا''',
      ),
      _MotonSection(
        title: 'صَحْرَاءُ وَالْعَذْرَاءُ وَالْقَيْسَ اتْبَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''825- وَاجْعَلْ فَعَالِيَّ لِغَيْرِ ذِيْ نَسَبْ''',
      ),
      _MotonSection(
        title: 'جُدِّدَ كَالْكُرْسِيِّ تَتْبَعِ الْعَرَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''826- وَبِفَعَالِلَ وَشِبْهِهِ انْطِقَا''',
      ),
      _MotonSection(
        title: 'فِي جَمْعِ مَا فَوْقَ الثَّلَاثَةِ ارْتَقَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''827- مِنْ غَيْرِ مَا مَضَى وَمِنْ خُمَاسِي''',
      ),
      _MotonSection(
        title: 'جُرِّدَ الآخِرَ انْفِ بِالْقِيَاسِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''828- وَالرَّابِعُ الشِّبِيهُ بِالْمَزِيدِ قَدْ''',
      ),
      _MotonSection(
        title: 'يُحْذَفُ دُونَ مَا بِه تَمَّ الْعَدَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''829- وَزَائِدَ الْعَادِي الرُّبَاعِي احْذِفْهُ مَا''',
      ),
      _MotonSection(
        title: 'لَمْ يَكُ لَيْناً إثْرَهُ اللَّذْ خَتْمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''830- وَالسِّينَ وَالتَّا مِنْ كَمُسْتَدْعٍ أزِلْ''',
      ),
      _MotonSection(
        title: 'إذْ بِبِنَا الْجَمِعِ بَقَاهُمَا مُخِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''831- وَالْمِيمُ أوْلَى مِنْ سِوَاهُ بِالْبَقَا''',
      ),
      _MotonSection(
        title: 'وَالهَمْزُ وَالْيَا مِثْلُهُ إنْ سَبَقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''832- وَالْيَاء لَا الْوَاوَ احْذِفْ إنْ جَمَعْتَ ما''',
      ),
      _MotonSection(
        title: 'كَحَيْزَبُونٍ فَهْوَ حَكْمٌ حُتِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''833- وَخَيَّرُوا فِي زَائِدَيْ سَرَنْدَى''',
      ),
      _MotonSection(
        title: 'التصغير',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''834- فُعَيْلاً اجْعَلْ الثُّلَاثِيَّ إذَا''',
      ),
      _MotonSection(
        title: 'صَغَرْتَهُ نَحْوُ قُذَىٍّ فِي قَذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''835- فَعُيْلِلٌ مَعَ فُعَيْعِلٍ لِمَا''',
      ),
      _MotonSection(
        title: 'فَاقَ كَجَعْلِ دِرْهَمٍ دُرَيْهِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''836- وَمَا بِهِ لِمُنْتَهَى الْجَمْعِ وُصِلْ''',
      ),
      _MotonSection(
        title: 'بِهِ إلَى أمْثِلَةِ التَّصْغِيرِ صِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''837- وَجَائِزٌ تَعْوِيضُ يَا قَبْلَ الطَّرَفْ''',
      ),
      _MotonSection(
        title: 'إنْ كَانَ بَعْضُ الاْسمِ فِيهِمَا انْحذَف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''838- وَحَائِدٌ عَنِ الْقِيَاسِ كُلُّ مَا''',
      ),
      _MotonSection(
        title: 'خَالَفَ فِي الْبَابَيْنِ حُكْماً رُسِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''839- لِتِلْوِيَا التَّصْغِيرِ مِنْ قَبْلِ عَلَمْ''',
      ),
      _MotonSection(
        title: 'تَأْنِيثٍ أوْ مَدَّتِهِ الْفَتْحُ انْحَتَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''840- كَذَاكَ مَا مَدَّةَ أَفْعَالٍ سَبَقْ''',
      ),
      _MotonSection(
        title: 'أوْ مَدَّ سَكْرَانَ وَمَا بِهِ الْتَحَقْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''841- وَأَلِفُ التَّأْنِيثِ حَيْثُ مُدَّا''',
      ),
      _MotonSection(
        title: 'وَتَاؤُهُ مُنْفَصِلَيْنِ عُدَّا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''842- كَذَا الْمَزِيدُ آخِراً لِلنَّسَبِ''',
      ),
      _MotonSection(
        title: 'وَعَجُزُ الْمُضَافِ وَالْمُرَكَّبِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''843- وَهَكَذَا زِيَادَتَا فَعْلَانَا''',
      ),
      _MotonSection(
        title: 'مِنْ بَعْدِ أرْبَعٍ كَزَعْفَرَاناَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''844- وَقَدِّرِ انْفِصَال مَا دَلَّ عَلَى''',
      ),
      _MotonSection(
        title: 'تَثْنِيَةٍ أوْ جَمْعِ تَصْحِيحٍ جَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''845- وأَلِفُ التَّأنيثِ ذُو الْقَصْرِ مَتَى''',
      ),
      _MotonSection(
        title: 'زَادَ عَلَى أرْبَعَةٍ لَنْ يَثْبُتَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''846- وَعِنْدَ تَصْغَيرِ حُبَارَى خَيِّرِ''',
      ),
      _MotonSection(
        title: 'بَيْنَ الْحُبَيْرَى فَادْرِ وَالْحُبَّيِّرِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''847- وَارْدُدْ لأَصْلِ ثانياً لَيْناً قُلِبْ''',
      ),
      _MotonSection(
        title: 'فَقِيمَةً صَيِّرْ قُوَيْمَةً تُصِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''848- وَشَذَّ في عِيْدٍ عُبَيدٌ وَخُتِمْ''',
      ),
      _MotonSection(
        title: 'لِلجَمْعِ مِنْ مَا لِتَصْغِيْرٍ عُلِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''849-والألِفُ الثَّانِ الْمَزيدُ يُجْعَلُ''',
      ),
      _MotonSection(
        title: 'وَاواً كَذَا ما الأصْلُ فِيهِ يُجْهَلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''850- وَكَمِّلِ الْمَنْقُوصَ فِي التَّصْغِيرِ مَا''',
      ),
      _MotonSection(
        title: 'لِمْ يَحْوِ غَيْر التَّاْ ثَالِثاً كَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''851- وَمَنْ بِتَرْخِيمٍ يُصَغِّرُ اكْتَفَى''',
      ),
      _MotonSection(
        title: 'بِالأَصْلِ كَالْعُطَيْفِ يَعْني الْمِعْطَفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''852- واخْتِمْ بِتَا التَّأْنِيثِ مَا صَغَرْتَ مِنْ''',
      ),
      _MotonSection(
        title: 'مُؤنَّثٍ عَارٍ ثُلَاثيٍّ كَسِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''853- مَا لَمْ يَكُنْ بِالتَّا يُرَى ذَا لَبْسِ''',
      ),
      _MotonSection(
        title: 'كَشَجَرٍ وَبَقَرٍ وَخَمْسِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''854- وَشَذَّ تَرْكٌ دُونَ لَبْسٍ وَنَدَرْ''',
      ),
      _MotonSection(
        title: 'لَحَاقٌ تَا فِيمَا ثُلَاثِيّاً كَثَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''855- وَصَغَّرُوا شُذُوذاً الَّذِي الَّتي''',
      ),
      _MotonSection(
        title: 'النسب',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''856- يَاءً كَيَا الْكُرْسيِّ زَادُوا لِلنَّسَبْ''',
      ),
      _MotonSection(
        title: 'وَكُلُّ مَا تَلِيهِ كَسْرُهُ وَجَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''857- وَمِثْلَهُ مِمَّا حَوَاهُ احْذِفْ وَتَا''',
      ),
      _MotonSection(
        title: 'تَأْنِيثٍ أوْ مَدَّتَهُ لَا تُثْبِتَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''858- وَإنْ تَكُنْ تَرْبَعُ ذَا ثَانٍ سَكَنْ''',
      ),
      _MotonSection(
        title: 'فَقَلْبُهَا وَاواً وَحَذْفُهَا حَسَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''859- لِشِبْهِهَا الْمُلْحِقِ وَالأَصْلِيِّ مَا''',
      ),
      _MotonSection(
        title: 'لَهَا ولِلأَصْليِّ قَلْبٌ يُعْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''860- وَالأَلِفَ الْجَائَزَ أَرْبَعَا أَزِلْ''',
      ),
      _MotonSection(
        title: 'كَذَاكَ يَا الْمَنْقُوصِ خَامِساً عُزِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''861- وَالْحَذْفُ في الْيَا رَابِعاً أَحَقُ مِنْ''',
      ),
      _MotonSection(
        title: 'قَلْبٍ وَحَتْمٌ قَلْبُ ثَالِثٍ يَعِنّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''862- وَأَوْلِ ذَا الْقَلْبِ انْفِتَاحاً وَفَعِلْ''',
      ),
      _MotonSection(
        title: 'وَفُعِلٌ عَيْنَهُمَا افْتَحْ وَفَعِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''863- وَقِيلَ في الْمَرْميّ مَرْمَويُّ''',
      ),
      _MotonSection(
        title: 'وَاْختِيرَ في اسْتِعْمَالِهِمْ مَرْمِيٌّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''864- وَنَحْوُ حَيٍّ فَتْحُ ثَانِيهِ يَجِبْ''',
      ),
      _MotonSection(
        title: 'وَارَدُدْهُ وَاواً إنْ يَكُنْ عَنْهُ قُلِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''865- وَعَلَمَ التَّثْنِيَةِ احْذِفْ للنَّسِبْ''',
      ),
      _MotonSection(
        title: 'وَمِثْلُ ذَا في جَمْعِ تَصْحِيحٍ وَجَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''866- وَثَالِثٌ مِنْ نَحْوِ طَيِّبٍ حُذِفْ''',
      ),
      _MotonSection(
        title: 'وَشَذَّ طَائِيٌّ مَقُولاً بِالأَلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''867- وَفَعَليٌّ في فَعِيلَةَ الْتُزِمْ''',
      ),
      _MotonSection(
        title: 'وَفُعَليٌّ فِي فَعَيْلَةٍ حُتِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''868- وأَلْحَقُوا مُعَلَّ لَامٍ عَرِيَا''',
      ),
      _MotonSection(
        title: 'مِنَ الْمِثَاليْنِ بِمَا التَّا أوليَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''869- وَتَمَّمُوا مَا كَانَ كَالطَوِيلَهْ''',
      ),
      _MotonSection(
        title: 'وَهكَذَا مَا كَانَ كالْجَلِيلَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''870- وَهَمْزُ ذِي مَدٍّ يُنَالُ فِي النَّسَبْ''',
      ),
      _MotonSection(
        title: 'مَا كَانَ في تَثْنِيةٍ لَهُ انْتَسِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''871- وَانْسُبْ لِصَدْرِ جُمْلَةٍ وَصَدْرِ مَا''',
      ),
      _MotonSection(
        title: 'رُكِّبَ مَزْجاً وَلِثَانٍ تَمَّمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''872- إضَافَةً مَبدوءةً بِابْنٍ أوَ ابْ''',
      ),
      _MotonSection(
        title: 'أوْ مَالَهُ التَّعْرِيفُ بِالثَّانِي وَجَبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''873- فِيمَا سِوَى هذَا انْسُبَنْ لِلأَوَّلِ''',
      ),
      _MotonSection(
        title: 'مَا لَمْ يُخَفْ لَبْسٌ كَعَبْدِ الأشْهَلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''874- وَاجْبُرْ بِرَدِّ اللَّامِ مَا مِنْهُ حُذِفْ''',
      ),
      _MotonSection(
        title: 'جَوَازاً إنْ لَمْ يَكُ رَدُّهُ أُلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''875- فِي جَمْعَي التَّصْحِيحِ أوْ فِيْ التَّثْنِيةِ''',
      ),
      _MotonSection(
        title: 'وَحَقُّ مَجْبُورٍ بِهذِي تَوْفِيَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''876- وَبِأَخٍ أُخْتاً وَبِابْنٍ بِنْتَا''',
      ),
      _MotonSection(
        title: 'أَلْحِقْ وَيُونُسُ أبَى حَذْفَ التَّا .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''877- وَضَاعِفِ الثَّانِيَ مِنْ ثُنَائِي''',
      ),
      _MotonSection(
        title: 'ثَانيهِ ذُولينٍ كَلا وَلَائِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''878- وَإِنْ يَكُنْ كَشِيَةٍ مَا الْفَا عَدِمْ''',
      ),
      _MotonSection(
        title: 'فَجَبْرُهُ وَفَتحٌ عيْنِهِ الْتُزِمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''879- وَالْوَاحِدَ اذْكُرْ نَاسِباً لِلْجَمْعِ إنْ لَمْ يُشَابِهْ وَاحِداً بالْوَضْعِ
880- وَمَعَ فَاعِلٍ وَفَعَّالٍ فَعِلْ''',
      ),
      _MotonSection(
        title: 'فِي نَسَبٍ أغْنَى عَنِ اليَا فَقُبِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''881- وَغَيْرُ مَا أَسْلَفُتُهُ مُقَرَّرَا''',
      ),
      _MotonSection(
        title: 'الوقف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''882- تَنْوِيناً إِثْرَ فَتْحٍ اجْعَلْ ألِفَا''',
      ),
      _MotonSection(
        title: 'وَقْفاً وَتِلْوَ غَيْرِ فَتْحٍ احْذِفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''883- وَاحْذِفْ لِوَقْفٍ فِي سِوَى اضْطِرَارِ''',
      ),
      _MotonSection(
        title: 'صِلَةَ غَيْرِ الْفَتْحِ فِي الإضْمَارِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''884- وَأَشْبَهَتْ إذاً مُنَوَّناً نُصِبْ''',
      ),
      _MotonSection(
        title: 'فَأَلِفاً فِي الوَقْفِ نُونَهَا قُلِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''885- وَحّذْفُ يَا الْمَنْقُوصِ ذِي التَّنْوِينِ ما لَمْ يُنْصَبَ أوْلَى مِنْ ثُبُوتِ فَاعْلَمَا
886- وَغَيْرُ ذِيْ التَّنْوِينِ بِالْعَكْسِ وَفِي''',
      ),
      _MotonSection(
        title: 'نَحْوِ مُرٍ لُزُومُ رَدِّ الْيَا اقْتُفِي .',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''887- وَغَيْرِ هَا التَّأْنِيثِ مِنْ مُحَرَّكِ''',
      ),
      _MotonSection(
        title: 'سَكِّنْهُ أوْ قِفْ رَائِمَ التَّحَرُّكِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''888- أَوْ أَشْمِمِ الضَّمَّةَ أَوْ قِفْ مُضَاعِفاً''',
      ),
      _MotonSection(
        title: 'مَا لَيْسَ هَمْزاً أوْ عَلِيلاً إنْ قَفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''889- مُحَرَّكاً وَحَرِكَاتٍ انْقُلَا''',
      ),
      _MotonSection(
        title: 'لسَاكِنٍ تَحْرِيكُهُ لَنْ يُحْظَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''890- وَنَقْلُ فَتْحٍ مِنْ سِوَى الْمَهْمُوزِ لَا''',
      ),
      _MotonSection(
        title: 'يَرَاهُ بَصْرِيٌّ وَكُوفٍ نَقَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''891- والنَّقْلُ إنْ يُعْدَمْ نَظِيرٌ مُمْتَنِعْ''',
      ),
      _MotonSection(
        title: 'وَذَاكَ فِي الْمَهْمُوزِ لَيْسَ يَمْتَنِعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''892- في الْوَقْفِ تَا تَأْنِيثِ الاسْمِ هَا جُعِلْ''',
      ),
      _MotonSection(
        title: 'إنْ لَمْ يَكُنْ بِسَاكِنٍ صَحَّ وُصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''893- وَقَلَّ ذَا فِي جَمْعِ تَصْحِيحٍ وَمَا''',
      ),
      _MotonSection(
        title: 'ضَاهَى وَغَيْرُ ذَيْنِ بِالْعَكْسِ انْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''894- وَقِفْ بِهَا السَّكْتِ عَلَى الفِعْلِ الْمُعلّ بَحَذْفِ آخِرٍ كَأَعْطِ مَنْ سَألْ
895- وَلَيْسَ حَتْماً فِي سِوَى مَا كَعِ أوْ''',
      ),
      _MotonSection(
        title: 'كَيَعِ مَجْزُوماً فَرَاعِ مَا رَاعَوا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text:
            '''896- وَمَا فِي الاسْتِفْهَامِ إنْ جُرَّتْ حُذِفْ أَلِفُهَا وَأوْلِهَا ألْهَا إنْ تَقِفْ
897- وَلَيْسَ حَتْماً فِي سِوَى مَا انْخَفَضَا بِاسْمٍ كَقَوْلِكَ اقْتِضَاءَ مَ اقْتَضَى
898- وَوَصْلَ ذِيْ الْهَاءِ أَجِزْ بِكُلِّ مَا''',
      ),
      _MotonSection(
        title: 'حُرِّكَ تَحْرِيْك بِنَاءٍ لَزِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''899- وَوَصْلُهَا بِغَيْرِ تَحْرِيكِ بِنَا''',
      ),
      _MotonSection(
        title: 'أُدِيمَ شّذَّ فِي الْمُدَامِ اسْتُحْسِنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''900- ورُبَّمَا أُعْطِيَ لَفْظُ الْوَصْلِ مَا''',
      ),
      _MotonSection(
        title: 'الإمالة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''901- الألِفَ الْمُبْدَلَ مِنْ فِي طَرِفْ''',
      ),
      _MotonSection(
        title: 'أَمِلْ كَذَا الْوَاقِعُ مِنْهُ الْيَا خَلَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''902-دُونَ مَزِيدٍ أَوْ شُذُوذٍ وَلِمَا''',
      ),
      _MotonSection(
        title: 'تَلِيهِ هَا التَّأنِيثِ مَا الْهَا عَدِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''903- وَهَكَذَا بَدَلُ عَيْنِ الْفِعْلِ إنْ''',
      ),
      _MotonSection(
        title: 'يَؤلْ إلَى فِلْتُ كَمَاضِي خَفْ وَدِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''904- كَذَاكَ تَالِي الْيَاْ وَالْفَصْلُ اغْتُفرْ''',
      ),
      _MotonSection(
        title: 'بَحَرْفٍ أوْ مَعْ هَا كَجَيْبَهَا إدِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''905- كَذَاكَ مَا يَلِيهِ كَسْرٌ أوْ يَلي''',
      ),
      _MotonSection(
        title: 'تَالِيَ كَسْرٍ أوْ سُكُونٍ قَدْ وَلِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''906- كَسْراً وَفَصْلُ الْهَا كَلَا فَصْلٍ يُعَدْ''',
      ),
      _MotonSection(
        title: 'فَدِرْهَمَاكَ مَنْ يُمِلْهُ لَمْ يُصَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''907- وَحَرْفُ الاِستِعْلَا يَكُفُّ مُظْهَرَا''',
      ),
      _MotonSection(
        title: 'مِنْ كَسْرٍ أوْ يَا وَكَذاَ تَكُفُّ رَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''908- إنْ كَانَ مَا يَكُفُّ بَعْدُ مَتَّصِلْ''',
      ),
      _MotonSection(
        title: 'أوْ بَعَدَ حَرْفٍ أوْ بَحَرْفَيْنِ فُصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''909- كَذَا إذَا قُدِّمَ مَا لِمْ يَنْكَسْرْ''',
      ),
      _MotonSection(
        title: 'أوْ يَسْكُنِ أثْرَ الْكَسْرِ كَالْمِطْوَاعَ مِرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''910- وَكَفُّ مُسْتَعْلٍ وَرَا يَنْكَفُّ''',
      ),
      _MotonSection(
        title: 'بِكَسْرِ رَا كَغَارِماً لاَ أجْْفُو',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''911- وَلا تُمِلْ لِسَبَبٍ لِمْ يَتَّصِلْ''',
      ),
      _MotonSection(
        title: 'وَالْكَفُّ قَدْ يُوجِبُهُ مَا يَنْفَصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''912- وَقَدْ أَمَالُوا لِتَنَاسِبٍ بِلا''',
      ),
      _MotonSection(
        title: 'داعٍ سِواه كَعِمَادَا وَتَلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''913- وَلَا تُمِلْ مَا لَمْ يَنلْ تَمَكُّنَا''',
      ),
      _MotonSection(
        title: 'دُونَ سَمَاعٍ غَيْرَهَا وَغَيْرَنَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''914- وَالْفَتْحَ قَبْلَ كَسْرِ رَاءٍ فِي طَرَفْ''',
      ),
      _MotonSection(
        title: 'أمِلْ كَللأَيْسَرِ مِلْ تَكُفْ الْكُلَفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''915- كَذَا الَّذِي تَلِيهِ هَا التَّأْنِيثِ في''',
      ),
      _MotonSection(
        title: 'التصريف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''916- حَرْفٌ وَشِبْهُهُ من الصَّرْف بَرِي''',
      ),
      _MotonSection(
        title: 'وَما سِوَاهُمَا بَتَصْرِيفٍ حَري',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''917- وَلِيْس أَدْنَى مِنْ ثُلَاثيٍّ يُرَى''',
      ),
      _MotonSection(
        title: 'قَابِل تصْرِيفٍ سِوَى ما غُيِّرَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''918- وَمُنْتَهَى اسْمٍ خَمْسٌ انْ تَجَرَّدَا''',
      ),
      _MotonSection(
        title: 'وَإنْ يُزَدْ فِيهِ فَمَا سَبْعاً عَداَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''919- وَغَيْرَ آخِرِ الثُّلَاثي وافْتَحْ وَضُمْ''',
      ),
      _MotonSection(
        title: 'وَأكسِرْ وَزِدْ تَسْكِينَ ثَانِيهِ تَعُمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''920- وَفِعُلٌ أُهْمِلَ وَالْعَكْسُ يَقِلْ''',
      ),
      _MotonSection(
        title: 'لِقَصْدِهِم تَخْصِيصَ فِعْلٍ بِفُعِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''921-وَافْتَحْ وَضُمَّ وَاكْسِرِ الثَّانِيَ مِنْ''',
      ),
      _MotonSection(
        title: 'فِعْلٍ ثُلَاثِيٍّ وَزِدْ نَحْوَ ضُمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''922- وَمُنْتَهَاهُ أَرْبَعُ إنْ جُرِّدَا''',
      ),
      _MotonSection(
        title: 'وَإِنْ يُزَدْ فِيهِ فَمَا سِتّاً عَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''923- لاْسْمٍ مُجَرَّدٍ رُبَاعٍ فَعْلَلُ''',
      ),
      _MotonSection(
        title: 'وَفِعْلِلٌ وَفِعْلَلٌ وَفُعْلُلُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''924- وَمَعْ فِعَلٍّ فُعْلَلٌ وَإنْ عَلَا''',
      ),
      _MotonSection(
        title: 'فَمَعْ فَعَلَّلٍ حَوَى فَعْلَلِلا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''925- كَذَا فُعَلِّلٌ وَفِعْلَلٌ وَمَا''',
      ),
      _MotonSection(
        title: 'غَايَرَ لِلزَّيْد أوِالنَّقْصِ انْتَمَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''926- وَالْحَرْفُ إنْ يَلْزَم فَأَصْلٌ وَالَّذي''',
      ),
      _MotonSection(
        title: 'لا يَلْزَمُ الزَّائِدُ مِثْلُ تَا احْتُذِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''927- بضِمْنِ فِعْلٍ قَابِلِ الأصُولِ في''',
      ),
      _MotonSection(
        title: 'وَزْنٍ وَزَائدٌ بِلَفْظِهِ اكْتُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''928- وَضَاعِفِ اللّام إذَاَ أصْلٌ بِقِي''',
      ),
      _MotonSection(
        title: 'كَرَاءِ جَعْفَرٍ وَقَافِ فُسْتُقِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''929- وَإنْ يَكُ الزَّائِدُ ضِعْفَ أَصْلِ''',
      ),
      _MotonSection(
        title: 'فَاجْعَلْ له في الْوَزْنِ مَا لِلأَصْلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''930- وَاحْكُمْ بِتَأصِيلِ حُرُوفِ سِمْسِمِ''',
      ),
      _MotonSection(
        title: 'وَنَحْوِهِ وَالْخُلْفُ في كِلَمْلِمِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''931- فَأَلِفٌ أَكَثَرَ مِنْ أَصْلَينِ''',
      ),
      _MotonSection(
        title: 'صَاحَبَ زَائِدٌ بِغَيْرِ مَيْنِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''932- وَالْيَا كَذَا وَالْوَاوُ إِنْ لِمْ يَقَعَا''',
      ),
      _MotonSection(
        title: 'كَمَا هُمَا فِي يُؤْيُؤٍ وَوَعْوَعَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''933- وَهكَذَا هَمْزٌ وَمِيمٌ سَبَقَا''',
      ),
      _MotonSection(
        title: 'ثَلاثَةً تَأْصِيلُهَا تَحَقَّقَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''934- كَذَاكَ هَمْزٌ آخِرٌ بَعْدَ أَلِفْ''',
      ),
      _MotonSection(
        title: 'أَكْثَرَ مِنْ حَرْفَينِ لَفَظُهَا رَدِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''935- وَالنُّونَ فِي الآخِرِ كَالْهَمْز وَفِي''',
      ),
      _MotonSection(
        title: 'نَحْوِ غَضَنْفَرٍ أَصَالَةً كُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''936- وَالتَّاءُ فِي التَّأْنِيْثِ وَالْمُضَارَعهْ''',
      ),
      _MotonSection(
        title: 'وَنَحْوِ الاسْتِفْعَالِ وَالْمُطَاوَعَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''937- وَالْهَاءُ وَقْفاً كَلِمَهْ وَلَمْ تَرَهْ''',
      ),
      _MotonSection(
        title: 'وَاللامُ في الإشَارَةِ الْمُشْتَهِرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''938-وَامْنَعْ زِيَادَةً بِلَا قَيْدٍ ثَبَتْ''',
      ),
      _MotonSection(
        title: 'فَصْلٌ فِي زِيَادَةِ هَمْزَةِ الْوَصِلِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''939- لِلْوَصْلِ هَمْزٌ سَابِقٌ لَا يَثْبُتُ''',
      ),
      _MotonSection(
        title: 'إلا إذَا ابْتُدِى بِهِ كَاسْتَثْبِتُوا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''940- وَهْوَ لِفِعْلٍ مَاضٍ احْتَوَى عَلَى''',
      ),
      _MotonSection(
        title: 'أَكْثَرَ مِنْ أَرْبَعَةٍ نَحْوُ انْجَلَى',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''941- وَالأَمْرِ وَالْمَصْدَرِ مِنْهُ وكَذَا''',
      ),
      _MotonSection(
        title: 'أَمْرُ الثُّلَاثِي كَاخْشَ وَامْضِ وَانْفُذَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''942-وَفِي اسْمٍ اسْتٍ ابْنٍ ابْنِم سُمِعْ''',
      ),
      _MotonSection(
        title: 'وَاثْنَيْن وَامْرِىءٍ وَتَأْنِيثٍ تَبِعْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''943- وَايْمُنُ هَمْزُ ألْ كَذَا وَيُبْدَلُ''',
      ),
      _MotonSection(
        title: 'الإبْدَالُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''944- أَحْرُفُ الإْبْدَالِ هَدَأْتَ مُوْطِيَا''',
      ),
      _MotonSection(
        title: 'فَأَبْدِلِ الْهَمْزَةَ مِنْ وَاوٍ وَيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''945- آخِراً إِثْرَ أَلِفٍ زِيدَ وَفِي''',
      ),
      _MotonSection(
        title: 'فَاعِلِ مَا أُعِلَّ عَيْناً ذَا اقْتُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''946- وَالْمَدُّ زِيدَ ثَالِثاً فِي الْوَاحِدِ''',
      ),
      _MotonSection(
        title: 'هَمْزاً يُرَى فِي مِثْلِ كَالْقَلَائِدِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''947- كَذَاكَ ثَانِي لَيّنَيْنِ اكْتَنَفَا''',
      ),
      _MotonSection(
        title: 'مَدَّ مَفَاعِلَ كَجَمْعٍ نَيَّفَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''948- وَافْتَحْ وَرُدَّ الْهَمْزَ يَا فِيمَا أعِلْ''',
      ),
      _MotonSection(
        title: 'لاماً وَفِي مِثْلِ هِرَاوَةٍ جُعِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''949- وَاواً وَهَمْزاً أَوَّلَ الْوَاوَيْنِ رُدَّ''',
      ),
      _MotonSection(
        title: 'فِي بَدْءٍ غَيْرِ شِبْهٍ وُوفِيَ الأشَدْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''950- وَمَدّاً ابْدِلْ ثَانِيَ الْهَمْزَيْنِ مِنْ''',
      ),
      _MotonSection(
        title: 'كِلْمَةٍ انْ يَسْكُنْ كَآثِرِْ وائتَمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''951- إنْ يُفْتَح اثْرَ ضَمٍّ اوْ فَتْحٍ قُلِبْ''',
      ),
      _MotonSection(
        title: 'وَاواً وَيَاءً إثْرَ كَسْرٍ يَنْقَلِبْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''952- ذُو الْكَسْرِ مُطْلَقاً كَذَا وَمَا يَضَمّْ''',
      ),
      _MotonSection(
        title: 'وَاواً أَصِرْ مَا لَمْ يَكُنْ لَفْظاً أتَمْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''953- فَذَاكَ يَاءً مُطْلَقاً جَا وَأَؤمّْ''',
      ),
      _MotonSection(
        title: 'وَنَحْوُهُ وَجْهَينِ في ثَانِيهِ أُمّْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''954- وَيَاءً اقْلِبْ أَلِفاً كَسْراً تَلَا''',
      ),
      _MotonSection(
        title: 'أوْ يَاءَ تَصْغِيرٍ بِوَاوٍ ذَا افْعَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''955- في آَخِرٍ أَوْ قَبْلَ تَا التَّأنِيثِ أوْ''',
      ),
      _MotonSection(
        title: 'زِيَادَتَي فَعْلَانَ ذَا أيْضاً رَأَوْا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''956- في مَصْدَرِ الْمُعْتَلِّ عَيْنَاً وَالْفِعَلْ''',
      ),
      _MotonSection(
        title: 'مِنْهُ صَحِيحٌ غَالِباً نَحْوُ الْحِوَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''957- وَجَمْعُ ذِي عَيْنٍ أعِلَّ أَوْ سَكْنْ''',
      ),
      _MotonSection(
        title: 'فَاحْكُمْ بِذَا الإِعْلَالِ فِيهِ حَيْثُ عَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''958- وَصَحَّحُوا فِعَلَةً وَفِيْ فِعَلْ''',
      ),
      _MotonSection(
        title: 'وَجْهَانِ وَالإِعْلَالُ أَوْلَى كَالْحِيَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''959- وَالْوَاوُ لَاماً بَعْدَ فَتْحٍ يَا انْقَلِبْ''',
      ),
      _MotonSection(
        title: 'كَالْمُعْطَيَانِ يُرْضَيَانِ ووجب',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''960- إبدَالُ وَاوٍ بَعْدَ ضَمٍّ مِنْ أَلِفْ''',
      ),
      _MotonSection(
        title: 'وَيَا كَمُوقِنٍ بِذَا لَهَا اعْتُرِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''961- وَيُكْسَرُ الْمَضْمُومُ فِي جَمْعٍ كَمَا''',
      ),
      _MotonSection(
        title: 'يُقَالُ هِيمٌ عِنْدَ جَمْع أهْيَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''962- وَوَاواً اثْرَ الضَّمِّ رُدَّا الْيَا مَتَى''',
      ),
      _MotonSection(
        title: 'أُلْفِي لَامَ فِعْلٍ أوْ مِنْ قَبْلِ تَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''963- كَتَاءِ بَانٍ مِنْ رَمَى كَمَقْدُرَهْ''',
      ),
      _MotonSection(
        title: 'كَذَا إذَا كَسَبُعَانَ صَيَّرَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''964- وإنْ تَكُنْ عَيْناً لِفُعْلَى وَصْفَا''',
      ),
      _MotonSection(
        title: 'فَصْل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''965- مِنْ لامِ فَعْلَى اسْماً أَتَى الْواوُ بَدَلْ''',
      ),
      _MotonSection(
        title: 'يَاءٍ كَتَقْوَى غَالِباً جَا ذَا الْبَدَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''966- بِالْعَكْسِ جَاءَ لَامُ فُعْلَى وَصْفَا''',
      ),
      _MotonSection(
        title: 'فَصْل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''967- إنْ يَسْكُنِ السَّابِقُ مِنْ وَاوٍ وَيَا''',
      ),
      _MotonSection(
        title: 'وَاتَّصَلَا وَمِنْ عُرُوضٍ عَرِيَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''968- فَيَاءً الْوَاوَ اقْلِبَنَّ مُدْغِمَا''',
      ),
      _MotonSection(
        title: 'وَشَذَّ مُعْطىً غَيْرَ مَا قَدْ رُسِمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''969- مِنْ وَاوٍ أوْ يَاءٍ بِتَحْرِيكٍ أُصِلْ''',
      ),
      _MotonSection(
        title: 'أَلِفاً ابْدِلْ بَعْدَ فَتْحٍ مُتَّصِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''970- إنْ حُرِّكَ التَّالِي وَإنْ سُكِّنَ كَفّ''',
      ),
      _MotonSection(
        title: 'إعْلالَ غَيْرِ الَّلامِ وَهْيَ لا يُكَفّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''971- إعْلَالُهَا بِسَاكِنٍ غَيْرِ أَلِفْ''',
      ),
      _MotonSection(
        title: 'أوْ يَاءٍ التَّشْدِيدُ فِيهَا قَدْ أُلِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''972- وَصَحّ عَيْنُ فَعَلٍ وَفَعِلَا''',
      ),
      _MotonSection(
        title: 'ذَا أَفْعَلِ كَأَغْيَدٍ وَأَحْوَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''973- وَإنْ يَبِنْ تَفَاعُلُ مِنِ افْتَعَلْ''',
      ),
      _MotonSection(
        title: 'وَالْعَيْنُ وَاوٌ سَلِمتْ وَلَمْ تُعَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''974- وَإِنْ لِحَرْفَيْنِ ذَا الإِعْلَالُ اسْتُحِقّ''',
      ),
      _MotonSection(
        title: 'صُحِّحَ أَوَّلُ وَعَكْسٌ قَدْ يَحِقّ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''975- وَعَيْنُ مَا آخِرَهُ قَدْ زِيدَ مَا''',
      ),
      _MotonSection(
        title: 'يَخُصُّ الاسْمَ وَاجِبٌ أَنْ يَسْلَمَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''976- وَقَبْلَ بَا اقْلِبْ مِيماً النُّونَ إذا''',
      ),
      _MotonSection(
        title: 'فصْلٌ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''977- لِسَاكِنٍ صَحَّ انْقُلِ التَّحْرِيكَ مِنْ''',
      ),
      _MotonSection(
        title: 'ذِي لِينٍ آتٍ عَيْنَ فِعْلٍ كَأبِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''978- مَا لَمْ يَكُنْ فِعْلَ تَعَجُّبٍ وَلَا''',
      ),
      _MotonSection(
        title: 'كَابْيَضَّ أوْ أهْوَى بِلَامٍ عُلِّلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''979- ومِثْلُ فِعْلٍ فِي ذَا الاعْلَالِ اسمُ''',
      ),
      _MotonSection(
        title: 'ضَاهَى مُضَارِعاً وَفِيهِ وَسْمُ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''980- وَمِفِعَلٌ صُحِّحَ كالْمِفْعَالِ''',
      ),
      _MotonSection(
        title: 'وَأِلِفَ الإفْعَالِ وَاسْتِفْعَالِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''981- أَزِلْ لِذَا الإِعْلَالِ وَالتَّا الْزَمْ عِوَضْ''',
      ),
      _MotonSection(
        title: 'وَحَذْفُهَا بِالنَّقْلِ رُبَّمَا عَرَضْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''982- وَمَا لإفْعَالٍ مِنَ الْحَذْفِ وَمِنْ''',
      ),
      _MotonSection(
        title: 'نَقْلٍ فَمَفْعُولٍ بِه أَيْضاً قَمِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''983-نَحْوُ مَبِيعٍ وَمَصُونٍ وَنَدَرْ تَصْحِيحُ''',
      ),
      _MotonSection(
        title: 'ذِيْ الْوَاوِ وَفي ذِيْ الْيَا اشْتَهَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''984- وَصَحِّحٍ الْمَفْعُولَ مِنْ نَحْوِ عَدَا''',
      ),
      _MotonSection(
        title: 'وَأَعْلِلِ انْ لَمْ تَتَحَرَّ الأَجْوَدَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''985- كَذَاكَ ذًا وَجْهَيْنِ جَا الْفُعُولُ مِنْ''',
      ),
      _MotonSection(
        title: 'ذِي الْوَاوِ لَامَ جَمْعٍ أوْ فَرْدٍ يَعِنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''986- وَشَاعَ نَحْوُ نُيِّمٍ فِي نُوِّم''',
      ),
      _MotonSection(
        title: 'فصْلٌ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''987- ذُو اللِّينِ فَا تَا فِي افْتِعَالٍ أُبْدِلا''',
      ),
      _MotonSection(
        title: 'وَشَذَّ فِي ذِي الْهَمْزِ نَحْوُ ائتكَلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''988- طَا تَا افْتِعَالٍ رُدَّ إثْرَ مُطْبَقِ''',
      ),
      _MotonSection(
        title: 'فصل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''989- فَا أمْرٍ مُضَارِعٍ مِنْ كَوَعَدْ''',
      ),
      _MotonSection(
        title: 'احْذِفْ وَفِي كَعِدَةٍ ذَاك اطَّردَ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''990- وَحَذْفُ هَمْزِ أفْعَلَ اسْتَمَرَّ فِي''',
      ),
      _MotonSection(
        title: 'مُضَارِعٍ وَبِنْيَتَيْ مُتَّصِفْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''991- ظِلْتُ وَظَلْتُ فِي ظَلِلْتُ اسْتُعمِلَا''',
      ),
      _MotonSection(
        title: 'الإدغام',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''992- أَوَّلَ مِثْلَينِ مُحَرَّكَيْنِ فِي''',
      ),
      _MotonSection(
        title: 'كِلْمَةٍ ادْغِمْ لَا كَمِثْلِ صُفَفِ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''993- وَذُلُلِ وَكِلَلٍ وَلَبَبِ''',
      ),
      _MotonSection(
        title: 'وَلَا كَجُسَّسٍ وَلَا كَاْخْصُصَ ابِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''994- وَلَا كَهَيْلَلٍ وَشَذَّ فِي أَلِلْ''',
      ),
      _MotonSection(
        title: 'وَنَحْوِه فَكٌ بِنَقْلٍ فَقُبِلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''995- وَحَيِيَ افْكُكْ وَادّغِمْ دَونَ حَذَرْ''',
      ),
      _MotonSection(
        title: 'كَذَاكَ نَحْوُ تَتَجَلَّى وَاسْتَتَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''996- وَمَا بِتَاءَيْنِ ابْتُدِي قَدْ يُقْتَصَرْ''',
      ),
      _MotonSection(
        title: 'فِيهِ عَلَى تَاكَتَبَيَّنُ الْعِبَرْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''997- وَفُكَّ حَيْثُ مُدْغَمٌ فِيهِ سَكِنْ''',
      ),
      _MotonSection(
        title: 'لِكَوْنِهِ بِمُضْمَرِ الرَّفْعِ اقْتَرَنْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''998- نَحْوُ حَلَلْتُ مَا حَلَلْتَهُ وَفِي''',
      ),
      _MotonSection(
        title: 'جَزْمٍ وَشِبْهِ الْجَزْمِ تَخْيِيرٌ قُفِي',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''999- وَفَكُّ أفْعِلْ فِي التَّعَجبِ الْتُزِمْ''',
      ),
      _MotonSection(
        title: 'خاتمة الألفية',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''1000- وَمَا بِجَمْعِهِ عُنِيتُ قَدْ كَمَلْ''',
      ),
      _MotonSection(
        title: 'نَظْماً عَلَى جُلِّ الْمُهِمَّاتِ اشْتَمَلْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''1001- أَحْصَى مِنَ الْكَافِيَةِ الْخُلَاصَهْ''',
      ),
      _MotonSection(
        title: 'كَمَا اقْتَضَى غِنىً بِلَا خَصَاصَهْ',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''1002- فَأَحْمَدُ اللهَ مُصَلِّياً عَلَى''',
      ),
      _MotonSection(
        title: 'مُحَمَّدٍ خَيْرِ نَبِيٍّ أُرْسِلَا',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''1003- وَآلِه الْغُرِّ الْكِرَامِ الْبَرَرَهْ''',
      ),
    ],
  ),
  _MotonBook(
    title: 'المقدمة الجزرية',
    subtitle: 'متن الجزرية',
    assetPath: 'assets/data/moton/jazariyyah.txt',
    author: 'الإمام محمد بن محمد ابن الجزري',
    science: 'التجويد',
    level: 'أساسي',
    amount: 'نحو ١٠٧ أبيات',
    accent: Color(0xFF9A7A23),
    icon: Icons.record_voice_over_rounded,
    description:
        'أصل مختصر في مخارج الحروف وصفاتها وأحكام التجويد العملية لقارئ القرآن.',
    sections: [
      _MotonSection(
        title: 'المقدمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''يقول راجي عفو رب سامع
محمد بن الجزري الشافعي
الحمد لله وصلى الله
على نبيه ومصطفاه
محمد وآله وصحبه
ومقرئ القرآن مع محبه
وبعد إن هذه مقدمه
فيما على قارئه أن يعلمه
إذ واجب عليهم محتم
قبل الشروع أولا أن يعلموا
مخارج الحروف والصفات
ليلفظوا بأفصح اللغات
محرري التجويد والمواقف
وما الذي رسم في المصاحف
من كل مقطوع وموصول بها
وتاء أنثى لم تكن تكتب بها''',
      ),
      _MotonSection(
        title: 'باب مخارج الحروف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''مخارج الحروف سبعة عشر
على الذي يختاره من اختبر
فألف الجوف وأختاها وهي
حروف مد للهواء تنتهي
ثم لأقصى الحلق همز هاء
ثم لوسطه فعين حاء
أدناه غين خاؤها والقاف
أقصى اللسان فوق ثم الكاف
أسفل والوسط فجيم الشين يا
والضاد من حافته إذ وليا
لاضراس من أيسر أو يمناها
واللام أدناها لمنتهاها
والنون من طرفه تحت اجعلوا
والرا يدانيه لظهر أدخل
والطاء والدال وتا منه ومن
عليا الثنايا والصفير مستكن
من طرفيهما ومن بطن الشفة
فالفا مع اطراف الثنايا المشرفة
للشفتين الواو باء ميم
وغنة مخرجها الخيشوم''',
      ),
      _MotonSection(
        title: 'صفات الحروف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''صفاتها جهر ورخو مستفل
منفتح مصمتة والضد قل
مهموسها فحثه شخص سكت
شديدها لفظ أجد قط بكت
وبين رخو والشديد لن عمر
وسبع علو خص ضغط قظ حصر
وصاد ضاد طاء ظاء مطبقة
وفر من لب الحروف المذلقة
صفيرها صاد وزاي سين
قلقلة قطب جد واللين
واو وياء سكنا وانفتحا
قبلهما والانحراف صححا
في اللام والرا وبتكرير جعل
وللتفشي الشين ضادا استطل''',
      ),
      _MotonSection(
        title: 'باب معرفة التجويد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''والأخذ بالتجويد حتم لازم
من لم يجود القرآن آثم
لأنه به الإله أنزلا
وهكذا منه إلينا وصلا
وهو أيضا حلية التلاوة
وزينة الأداء والقراءة
وهو إعطاء الحروف حقها
من صفة لها ومستحقها
ورد كل واحد لأصله
واللفظ في نظيره كمثله
مكملا من غير ما تكلف
باللطف في النطق بلا تعسف
وليس بينه وبين تركه
سوى رياضة امرئ بفكه''',
      ),
      _MotonSection(
        title: 'باب الترقيق',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''فرققن مستفلا من أحرف
وحاذرن تفخيم لفظ الألف''',
      ),
      _MotonSection(
        title: 'باب استعمال الحروف',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وهمز الحمد أعوذ اهدنا
ألله ثم لام لله لنا
وليتلطف وعلى الله ولا الض
والميم من مخمصة ومن مرض
وباء برق باطل بهم بذي
فاحرص على الشدة والجهر الذي
فيها وفي الجيم كحب الصبر
ربوة اجتثت وحج الفجر
وبينن مقلقلا إن سكنا
وإن يكن في الوقف كان أبينا
وحاء حصحص أحطت الحق
وسين مستقيم يسطوا يسقوا''',
      ),
      _MotonSection(
        title: 'باب الراءات',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ورقق الراء إذا ما كسرت
كذاك بعد الكسر حيث سكنت
إن لم تكن من قبل حرف استعلا
أو كانت الكسرة ليست أصلا
والخلف في فرق لكسر يوجد
وأخف تكريرا إذا تشدد''',
      ),
      _MotonSection(
        title: 'باب اللامات',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وفخم اللام من اسم الله
عن فتح اوضم كعبد الله
وحرف الاستعلاء فخم واخصصا
الاطباق أقوى نحو قال والعصا
وبين الاطباق من أحطت مع
بسطت والخلف بنخلقكم وقع
واحرص على السكون في جعلنا
أنعمت والمغضوب مع ضللنا
وخلص انفتاح محذورا عسى
خوف اشتباهه بمحظورا عصى
وراع شدة بكاف وبتا
كشرككم وتتوفى فتنتا
وأولي مثل وجنس إن سكن
أدغم كقل رب وبل لا وأبن
في يوم مع قالوا وهم وقل نعم
سبحه لا تزغ قلوب فالتقم''',
      ),
      _MotonSection(
        title: 'باب الضاد والظاء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''والضاد باستطالة ومخرج
ميز من الظاء وكلها تجي
في الظعن ظل الظهر عظم الحفظ
أيقظ وانظر عظم ظهر اللفظ
ظاهر لظى شواظ كظم ظلما
أغلظ ظلام ظفر انتظر ظما
أظفر ظنا كيف جا وعظ سوى
عضين ظل النحل زخرف سوا
فظلت ظلتم وبروم ظلوا
كالحجر ظلت شعرا نظل
يظللن محظورا مع المحتظر
وكنت فظا وجميع النظر
إلا بويل وهل وأولى ناضره
والغيظ لا الرعد وهود قاصره
والحظ لا الحض على الطعام
وفي ضنين الخلاف سامي
وإن تلاقيا البيان لازم
أنقض ظهرك يعض الظالم
واضطر مع وعظت مع أفضتم
وصف ها جباههم عليهم
وأظهر الغنة من نون
ومن ميم إذا ما شددا وأخفين
الميم إن تسكن بغنة عند الباء
على المختار من أهل الأداء
وأظهرنها عند باقي الأحرف
واحذر لدى واو وفا أن تختفي''',
      ),
      _MotonSection(
        title: 'باب النون الساكنة والتنوين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وحكم تنوين ونون يلفى
اظهار ادغام وقلب إخفا
فعند حرف الحلق أظهر وادغم
في اللام والرا لا بغنة لزم
وأدغمن بغنة في يومن
إلا بكلمة كدنيا عنونوا
والقلب عند البا بغنة كذا
إخفا لدى باقي الحروف أخذا''',
      ),
      _MotonSection(
        title: 'باب المد والقصر',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''والمد لازم وواجب أتى
وجائز وهو وقصر ثبتا
فلازم إن جاء بعد حرف مد
ساكن حالين وبالطول يمد
وواجب إن جاء قبل همزة
متصلا إن جمعا بكلمة
وجائز إذا أتى منفصلا
أو عرض السكون وقفا مسجلا''',
      ),
      _MotonSection(
        title: 'باب الوقف على أواخر الكلم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وبعد تجويدك للحروف
لا بد من معرفة الوقوف
والابتداء وهي تنقسم إذن
ثلاثة تام وكاف وحسن
وهي لما تم فإن لم يوجد
تعلق أوكان معنى فابتدي
فالتام فالكافي ولفظا فامنعن
إلا رؤوس الآي جوز فالحسن
وغير ما تم قبيح وله
يوقف مضطرا ويبدا قبله
وليس في القرآن من وقف وجب
ولا حرام غير ما له سبب''',
      ),
      _MotonSection(
        title: 'باب المقطوع والموصول والتاء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''واعرف لمقطوع وموصول وتا
في مصحف الإمام فيما قد أتى
فاقطع بعشر كلمات أن لا
مع ملجأ ولا إله إلا
وتعبدوا ياسين ثاني هود لا
يشركن تشرك يدخلن تعلوا على
أن لا يقولوا لا إله إن ما
بالرعد كالمفتوح صل وعن ما
نهوا اقطعوا من ما بروم والنسا
خلف المنافقين أم من أسسا
فصلت النسا وذبح حيث ما
وأن لم المفتوح كسر إن ما
الانعام والمفتوح يدعون معا
وخلف الانفال ونحل وقعا
وكل ما سألتموه واختلف
ردوا كذا قل بئسما والوصل صف
خلفتموني واشتروا في ما
اقطعا أوحي أفضتم اشتهت نبلوا معا
ثاني فعلن وقعت روم كلا
تنزيل شعراء وغيرها صلا
فأينما كالنحل صل ومختلف
في الشعرا الاحزاب والنسا وصف
وصل فإلم هود ألن نجعلا
نجمع كيلا تحزنوا تأسوا على
حج عليك حرج وقطعهم
عن من يشاء من تولى يوم هم
ومال هذا والذين هؤلا
تحين في الإمام وصلا وقيل لا
كالوهم أو وزنوهم صل
كذا من أل ويا وها لا تفصل''',
      ),
      _MotonSection(
        title: 'باب هاء الـتأنيث التي رسمت تاء',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''ورحمتا الزخرف بالتا زبره
الاعراف روم هود كاف البقرة
نعمتها ثلاث نحل ابرهم
معا أخيرات عقود الثان هم
لقمان ثم فاطر كالطور
عمران لعنت بها والنور
وامرأت يوسف عمران القصص
تحريم معصيت بقد سمع يخص
شجرت الدخان سنت فاطر
كلا والانفال وحرف غافر
قرت عين جنت في وقعت
فطرت بقيت وابنت وكلمت
أوسط الأعراف وكل مااختلف
جمعا وفردا فيه بالتاء عرف''',
      ),
      _MotonSection(
        title: 'باب همز الوصل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وابدأ بهمز الوصل من فعل بضم
إن كان ثالث من الفعل يضم
واكسره حال الكسر والفتح وفي
الاسماء غير اللام كسرها وفي
ابن مع ابنة امرئ واثنين
وامرأة واسم مع اثنتين
وحاذر الوقف بكل الحركة
إلا إذا رمت فبعض حركة
إلا بفتح أو بنصب وأشم
إشارة بالضم في رفع وضم''',
      ),
      _MotonSection(
        title: 'خاتمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وقد تقضى نظمي المقدمة
مني لقارئ القرآن تقدمة
والحمد لله لها ختام
ثم الصلاة بعد والسلام
على النبي المصطفى محمدا
وآله وصحبه ذوي الهدى
أبياتها قاف وزاي بالعدد
من يحسن التجويد يظفر بالرشد
روابط خارجية''',
      ),
    ],
  ),
  _MotonBook(
    title: 'تحفة الأطفال والغلمان',
    subtitle: 'تحفة الأطفال',
    assetPath: 'assets/data/moton/tuhfat_al_atfal.txt',
    author: 'الشيخ سليمان الجمزوري',
    science: 'التجويد',
    level: 'مبتدئ',
    amount: '٦١ بيتًا',
    accent: Color(0xFF7A5CC8),
    icon: Icons.child_care_rounded,
    description:
        'نظم لطيف للمبتدئين في أحكام النون الساكنة والتنوين والميم الساكنة والمدود.',
    sections: [
      _MotonSection(
        title: 'المقدمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''يَقُــولُ رَاجِـي رَحمةِ الْغَـفُـورِ
دَوْمَـاً سُلَـيْمَانُ هُـوَ الْجَمـْزُورِى
الْحَمْــدُ لِلَّــهِ مُصَـلّـِياً عَـلـى
مُـحَمَـــدٍ وآلِــهِ وَمَـنْ تَـلاَ
وَبَعْـدُ هـذَا النَّـظْـمُ لِلْـمُرِيــدِ
فــي النُـونِ والتَّـنْوِينِ وَالْمُدُودِ
سَــمَّيتُــهُ بِتُحفَـة الأَطْفَالِ
عَـنْ شَيْـخِنَا الْمِيـهِىِّ ذِي الْكَمالِ
أَرْجُــو بِـه أَنْ يَنْـفَعَ الطُّـلاَّبَـا
وَالأَجْــرَ وَالْقَـبُـولَ وَالثَّـوَابـا''',
      ),
      _MotonSection(
        title: 'النون الساكنة والتنوين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''لِلـنُّــونِ إِنْ تَسْـكُنْ وَلِلتّـَنْوِينِ
أَرْبَـعُ أَحْكَـامٍ فَخُـذْ تَبْـيِـيـنِـي
فَـالأَوَّلُ الإظْـهَارُ قَـبْـلَ أَحْـرُفِ
لِلْحَـلْـقِ سِـتٍ رُتِّبَتْ فَلـتَـعْرِفِ
هَمْـزٌ فَـهَـاءٌ ثُـمَّ عَـيْـنٌ حَـاءُ
مُـهْمَلَـتَانِ ثُــمَّ غَيْـنٌ خَــاءُ
والـثّـَانـي إِدْغَـامٌ بِسـتَّةٍ أَتَـتْ
فِـي يَـرْمَـلُـونَ عِنْدَهُمْ قَدْ ثَبَتَتْ
لَـكِنَّهَا قِسْـمَانِ قِسْــمٌ يُـدْغَـمَا
فِـيهِ بِـغُـنّـَةٍ بِيَـنْـمُو عُلِـمَـا
إِلاَّ إِذَا كَـانَـا بِـكــِلْمَـةٍ فَــلاَ
تُـدْغِـمْ كَدُنْـيَا ثُمَّ صِـنْوَانٍ تَـلاَ
وَالثَّـانـي إِدْغَــامٌ بِغَيْــرِ غُـنَّةْ
فـي الـلاَّمِ وَالـرَّا ثُـمَّ كَـرّرَنَّـهْ
وَّالثَـالـثُ الإِقْـلاَبُ عِنْـدَ الْبَـاءِ
مِيــماً بِغُـنَــةٍ مَـعَ الإِخْـفَـاءِ
وَالرَّابِـعُ الإِخْـفَاءُ عِنْـدَ الْفاضِـلِ
مِـنَ الحُـرُوفِ وَاجِـبٌ لِلْفَاضِـلِ
فـي خَمْسَـةٍ مِنْ بَعْدِ عَشْرٍ رَمْزُهَا
فِـي كِلْمِ هذَا البَيْتِ قَـدْ ضَمَّنـْتُـهَا
صِفْ ذَا ثَـنَا كَمْ جَادَ شَخْصٌ قَدْ سمَا
دُمْ طَيّـَباً زِدْ فِي تُـقَىً ضَعْ ظَالِـمَا''',
      ),
      _MotonSection(
        title: 'الميم والنون المشددتين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وَغُـنَّ مِيـماً ثُـمَّ نُونـاً شُــدِّدَا
وَسَــمِّ كُـلاً حَـرْفَ غُـنَّةٍ بَـدَا''',
      ),
      _MotonSection(
        title: 'الميم الساكنة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وَالِميـمُ إِنْ تَسْـكُنْ تَجِى قَبْلَ الْهِجَا
لاَ أَلــفٍ لَيِّــنَةٍ لِــذِى الْحِـجَا
أَحْـكَامُـهَا ثَـلاَثَـةٌ لِمَـنْ ضَبَـطْ
إِخْـفَاءٌ ادْغَـامٌ وَإِظْـهَـارٌ فَقَــطْ
فَـالأَوَّلُ الإِخْـفَـاءُ عِنْـدَ الْبَــاءِ
وَسَـمِّـهِ الشَّفْــوِىَّ لِلْـقُــرَّاءِ
وَالثّـَانـى إِدْغَـامٌ بِمِـثْلِـهَا أَتَـى
وَسَـمِّ إدغـاماً صَـغـِيراً يَا فَـتَى
وَالثـَّالِـثُ الإِظْـهَارُ فِـى الْبَقِيَّـةْ
مِـنْ أَحْـرُفٍ وَسَـمِّـهَا شَفْوِيَّـهْ
وَاحْـذَرْ لَدَى وَاوٍ وَفَـا أَنْ تَخْتَـفىِ
لِـقُـرْبِــهَا وَلاتحادِ فَاعْـرِفِ''',
      ),
      _MotonSection(
        title: 'لام آل ولام الفعل',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''لِلاَمِ أَلْ حَـالاَنِ قَـبْـلَ الأَحْــرُفِ
أُولاَهُــمَا إِظْـهَـارُهَا فَلْتـَعْـرِفِ
قَبْلَ ارْبَـعٍ مَعْ عَشْرَةٍ خُـذْ عِلْمَـهُ
مِنَ ابْـغِ حَجَّـكَ وَخَـفْ عَقِيـمـهُ
ثَانِيـهِـمَا إِدْغَـامُـهَا فـى أَرْبَـعٍ
وَعَـشْـرَةٍ أَيْـضاً وَرَمْـزَهَا فَـعِ
طِبْ ثُمَّ صِلْ رُحْمَاً تَفُـزْ ضِفْ ذَا نِعَم
دَعْ سُـوءَ ظَنٍ زُرْ شَرِيـفَاً لِلْكَـرَم
وَاللاَّمَ الاُولَـى سَـمِّـهَا قَمْـرِيَّـهْ
وَالـلاَّمَ الاُخْـرىَ سَمِّـهَا شَمْسِـيَّهْ
وأظْـهِـرَنَّ لاَمَ فِـعْــلٍ مُطْلَــقاً
فـى نَحْـوِ قُلْ نَعَمْ وَقُلْـنَا وَالْتَقَـى''',
      ),
      _MotonSection(
        title: 'المثلين والمتقاربين والمتجانسين',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''إِنْ فِي الصِّفَاتِ وَالمَخَـارِجِ اتَّفَـقْ
حَـرْفَانِ فَالْمِثْـلاَنِ فِـيهِـمَا أَحَـقْ
وَإِنْ يَكُـونَا مَخْـرَجـا ًتَـقَـارَبَـا
وَفـي الصِّـفَاتِ اخْتَـلَـفَا يُلَقَّــبَا
مُـتْـقَارِبَـيْنِ أَوْ يَكُــونَا اتَّفَـقَا
فِـي مَـخْرَجٍ دُونَ الصِّفَاتِ حُقِّـقَا
بِالْمُتَجَانِسَــيْنِ ثُــمَّ إِنْ سـَكَـنْ
أَوَّلُ كُـلٍّ فَالصَّـغِـيرَ سَـمِّـيَـنْ
أَوْ حُـرِّكَ الحَـرْفَـانِ فى كُلٍّ فَقُـلْ
كُـلٌّ كَبِــيرُ وافْهَمَـنْـهُ بِالْمُـثُلْ''',
      ),
      _MotonSection(
        title: 'أقسام المد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وَالمـَدُّ أَصْلِـىُّ وَ فَـرْعِــىٌّ لَـهُ
وَسَــمِّ أَوَّلاً طَبِيـعِـيّاً وَهُـــو
مَـالاَ تَوَقُّـفٌ لَـهُ عَـلـى سَـبَبْ
وَلابِـدُونِهِ الحُـرُوفُ تُجْـتَـلَـبْ
بلْ أَىُّ حَرْفٍ غَيْرُ هَمْزٍ أَوْ سُـكُونْ
جَا بَعْـدَ مَـدٍّ فَالطَّبِــيِعىَّ يَكُـونْ
وَالآخَرُ الْفَرْعِـىُّ مَوْقُـوفٌ عَلـي
سَـبَبْ كَهَمْزٍ أَوْ سُكُونٍ مُسْـجَـلاً
حُـرُوفُــهُ ثَـــلاَثَـةٌ فَعِـيـهَا
مِنْ لَفْـظِ وَاىٍ وَهْىَ فى نُوحِـيـهَا
وَالكَسْرُ قَبْـلَ الْيَا وَقَبْلَ الْواوِ ضَـمْ
شَـرْطٌ وَفَـتْحٌ قَبْـلَ أَلفٍ يُلْتَــزَمْ
وَاللِّـينُ مِنْـهَا الْيَا وَوَاوٌ سَـكَـنَا
إِنِ انْفِــتَاحٌ قَبْـلَ كُـلٍّ أُعْـلِـنَا''',
      ),
      _MotonSection(
        title: 'أحكام المد',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''لِلْمَــدِّ أَحْـكَـامٌ ثَـلاَثَـةٌ تَـدُومْ
وَهْـيَ الْوُجُوبُ وَالْجَوَازُ وَاللُّـزُومْ
فَـوَاجِبٌ إِنْ جَـاءَ هَمْـزٌ بَعْدَ مَـدْ
فِـي كِلْمَــةٍ وَذَا بِمُتَّصْــلٍ يُعَـدْ
وَجَـائـزٌ مَـدٌ وَقَصْـرٌ إِنْ فُصِـل
كُـلٌّ بِكِلْمَــةٍ وَهَذَا المُـنْفَصِــلْ
وَمِثـْلُ ذَا إِنْ عَـرَضَ السُّـكُـونُ
وَقْـفَاً كَتَعْـلَـمُـونَ نَسْـتَعِــينُ
أَوْ قُـدِّمَ الْهَمْـزُ عَـلَـي المَـدِّ وَذَا
بَـدَلْ كَـآمَـنُوا وَإِيَـماناً خُــذَا
وَلاَزِمٌ إِنِ السُّـكُـونُ أُصِّــــلاَ
وَصْلاَ وَوَقْـفاً بَعْـدَ مَـدٍّ طُــوّلاَ''',
      ),
      _MotonSection(
        title: 'أقسام المد اللازم',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''أَقْسَــامُ لاَزِمٍ لَـدَيهم أَرْبَـعَـةْ
وَتِـلْكَ كِـلْمِـيُّ وَحَرْفِـيٌّ مَعَــهْ
كِـلاَهُـمَا مُـخَـفَّـفٌ مُـثَـقَّـلُ
فَـهَـــذِهِ أَرْبَـعَـةٌ تُـفَصَّــلُ
فَـإِنْ بِـكِلْمَـةٍ سُـكُونٌ اجْـتَمَـعْ
مَـعْ حَرْفِ مَـدٍّ فَهْوَ كِلْمِـيُّ وَقَـعْ
أَوْ فـي ثُـلاَثِـيِّ الحُرُوفِ وُجِـدَا
وَالمَـدُّ وَسْـطُهُ فَحَـرْفِــيٌّ بَـدَا
كِـلاَهُـمَا مُثَـــقّـلٌ إِنْ أُدْغِـمَا
مَخَفَّـفٌ كُــلُّ إِذَا لَـمْ يُـدْغَـمَا
وَالـلاَّزِمُ الْحَـرفِـيُّ أَوَّلَ السُّــوَرْ
وُجُـودُهُ وَفِـي ثَمَـانٍ انحَصَــرْ
يَـجْمَعُـهَا حُـرُوفُ كَمْ عَسَلْ نَقَصْ
وَعَيْنُ ذُو وَجْهَـيْنِ والطُّولُ أَخَصْ
وَمَا سِوَي الحَرْفِ الثُّلاَثِي لاَ أَلِـفْ
فـَمُـدُّه مَـدّاً طَبِيـعِـيَّا أُلِــفْ
وَذَاكَ أَيْضـاً فِـي فَـوَاتِحِ السُّـوَرْ
فِي لَفْظِ حَيٍّ طَـاهِرٍ قَـدِ انْحَصَـرْ
وَيَجْمَـعُ الْفَوَاتِـحَ الأَرْبَـعْ عَشَـرْ
صِلْهُ سُحَيْراً مَنْ قَطَعْك ذَا اشْـتَهَرْ''',
      ),
      _MotonSection(
        title: 'الخاتمة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''وَتَــمَّ ذَا النَّـظْمُ بِحَـمْدِ اللَّـــهِ
عَـلَـى تَمَامِـهِ بِـلاَ تَــنَاهِـى
أَبْـيَاتُـهُ نَـدٌّ بَـداَ لِـذِى النُّـهَى
تَارِيخُهُ بُشْـرَى لِمَـنْ يُـتْقِـنُـهَا
ثُـمَّ الصَّـلاَةُ وَالسَّــلاَمُ أَبَـــداَ
عِـلـى خِـتَامِ الأَنْبِـيَاءِ أَحْـمَـدَا
وَالآلِ وَالصَّــحْبِ وَكُـلِّ تَـابِـعِ
وَكُــلِّ قَـارِئٍ وكُـلِّ سَــامِـعِ''',
      ),
    ],
  ),

  _MotonBook(
    title: 'الورقات في أصول الفقه',
    subtitle: 'متن الورقات',
    assetPath: 'assets/data/moton/al_waraqat.txt',
    author: 'إمام الحرمين الجويني',
    science: 'أصول الفقه',
    level: 'مبتدئ',
    amount: 'مختصر نثري',
    accent: Color(0xFF2F6EAD),
    icon: Icons.balance_rounded,
    description:
        'مختصر تأسيسي في أصول الفقه، يجمع أهم أبواب الدلالات والأدلة والاجتهاد.',
    sections: [
      _MotonSection(
        title: 'المقدمة وتعريف أصول الفقه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''بِسمِ اللَّه الرَّحمَنِ الرَّحِيم هَذِهِ الوَرَقَاتُ، تَشْتَمِلُ عَلَى معرفة فُصُولٍ مَنْ أُصُولِ الْفِقْهِ، وَذَلِكَ لفظٌ مُؤَلَّف مِنْ جُزْأيْنِ مُفْرَدَيْنِ:
أحدهما: أصول، والآخر: الفقه. فالأَصْلُ: ما يُبنى عَلَيْهِ غَيْرُهُ. وَالْفَرْعُ: مَا يُبنى عَلَى غَيْرِهِ. وَالْفِقْهُ: مَعْرِفَةُ الأحكَامِ الشّرْعِيَّةِ الَّتِي طَرِيقُهَا الاجْتِهَادُ.
وَالأحْكَامُ الشرعية سَبْعَةٌ: الْوَاجِبُ، وَالمَنْدُوبُ، والْمُبَاحُ، والْمَحْظُورُ، وَالمَكْرُوهُ، وَالصَّحِيحُ، والباطل.
فَالْوَاجِبُ: مَا يُثَابُ عَلَى فِعْلِهِ، وَيُعَاقَبُ عَلَى تَرْكِهِ. وَالْمَنْدُوبُ: مَا يُثَاب عَلَى فِعْلِهِ، وَلا يُعَاقَبُ عَلَى تَرْكِهِ. وَالْمُباحُ: مَا لا يُثَابُ عَلَى فِعْلِهِ، وَلا يُعَاقَبُ عَلَى تَرْكِهِ.
وَالْمَحْظُورُ: مَا يثَابُ عَلَى تَرْكِهِ، ويعَاقَبُ عَلَى فِعْلِهِ. وَالْمَكْرُوهُ: مَا يُثَابُ عَلَى تَرْكِهِ، وَلا يُعَاقَبُ عَلَى فِعْلِهِ. وَالصَحِيحُ: مَا يَتَعَلَّقُ بِهِ النُّفُوذُ وَيُعْتَدُّ بِهِ. وَالْبَاطِلُ: مَا لا يَتَعَلَّقُ بِهِ النُّفُوذُ، وَلا يُعْتَدُّ بِهِ.
وَالْفِقْهُ: أَخَصُّ مِنَ العِلْمِ. وَالْعِلْمُ: مَعْرِفَةُ الْمَعْلُومِ عَلَى مَا هُوَ بِهِ. وَالْجَهْلُ: تَصَوُّرُ الشَّيْءِ عَلَى خِلافِ مَا هُوَ به.
وَالْعِلْمُ الضَّرُورِيُّ: مَا لم يَقَعُ عَنْ نَظَرٍ وَاسْتِدْلال؛ كالعلم الواقع بإحدى الحواس الخمس -التي هي: السمع، والبصر، والشم، والذوق واللمس- وبالتواتر.
وَالْعِلْمُ الْمُكْتَسَبُ: ما يقع عن نظر واستدلال. وَالنَّظَرُ: هُوَ الْفِكْرُ فِي حال الْمَنْظُورِ فِيهِ. وَالاسْتِدْلالُ: طَلَبُ الدَلِيلِ. وَالدَّلِيلُ: هُوَ الْمُرْشِدُ إِلَى الْمَطْلُوبِ.
وَالظَّنُّ: تَجْوِيزُ أَمْرَيْنِ، أَحَدُهُمَا أَظْهَرُ مِنَ الآخَرِ. وَالشَّكُّ: تَجْوِيزُ أَمْرَيْنِ لا مَزِيَّةَ لأحدِهِمَا عَلَى الآخَرِ.''',
      ),
      _MotonSection(
        title: 'تعريف أصول الفقه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَأُصُولُ الْفِقْهِ: طُرُقُ الفقهِ عَلَى سَبِيلِ الإِجْمَالِ، وَكَيْفِيَّةُ الاستِدْلالِ بِهَا. ومعنى قولنا: (وَكَيْفِيَّةُ الاستِدْلالِ بِهَا): ترتيب الأدلة في التقديم والتأخير، وما يتبع ذلك من أحكام المجتهدين.''',
      ),
      _MotonSection(
        title: 'أبواب أصول الفقه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل ومِن أَبْوَابُ أُصولِ الْفِقْهِ: أَقْسَامُ الْكَلامِ، وَالأَمْرُ وَالنَّهْيُ، وَالعَامُّ وَالخَاصُّ، وَالمُجْمَلُ وَالْمُبَيَّنُ، وَالأَفْعَالُ، وَالنَّاسِخُ وَالْمَنْسوخُ، والتعارض، وَالإجْمَاعُ، وَالأَخْبَارُ، وَالْقِياسُ، وَالْحَظْرُ وَالإبَاحَةُ، وَتَرْتِيبُ الأدَلَّةِ، وَصِفَةُ الْمُفْتِي وَالْمُسْتَفْتِي، وَأَحْكَامُ الْمُجْتَهِدينَ.''',
      ),
      _MotonSection(
        title: 'أقسام الكلام والحقيقة والمجاز',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل أمَّا أقسام الكلام: فَأَقَلُّ مَا يَتَرَكبُ مِنْهُ الْكَلامُ اسْمَانِ، أَوْ اسْمٌ وَفِعْل. وَالْكَلامُ يَنْقَسِمُ إِلى: أَمْرٍ وَنَهْيٍ، وَخَبَرٍ وَاسْتِخْبَارٍ. وَمِنْ وَجْهٍ آخَرَ يَنْقَسِمُ إِلَى حَقِيقَةٍ وَمَجَازٍ. فَالْحَقِيقَةُ: مَا بَقِيَ عَلَى مَوْضُوعِهِ. وَقِيلَ: مَا اسْتُعْمِيلَ فِيمَا اصْطُلِحَ عَلَيْهِ مِنَ الْمُخَاطِبَةِ. وَالْمَجَازُ: مَا تُجُوِّزَ بهِ عَنْ مَوْضُوعِهِ.
وَالْحَقِيقَةُ إِمَّا أن تكونَ: لُغَوِيَّةً، أو شَرْعِيَّةً، أو عُرْفِيَّةً. وَالْمَجَازُ: إِمَّا أَنْ يَكُونَ بزِيَادَةٍ، أَوْ نُقْصَانٍ، أَوْ نَقْلٍ، أَوْ اسْتِعَارَةٍ. فَالْمَجَازُ بِالزِّيَادَةِ: مِثْلُ قَوْلِهِ تَعَالَى: ﴿لَيۡسَ كَمِثۡلِهِۦ شَيۡءٞۖ﴾. وَالْمَجَازُ بِالنُّقْصَانِ: مِثْلُ قَوْلِهِ تَعَالَى: ﴿وَسۡ‍َٔلِ ٱلۡقَرۡيَةَ﴾. وَالْمَجَازُ بِالنقل: كَالغَائِطِ فِيمَا يَخْرُجُ مِنَ الإِنْسَانِ. وَالْمَجَازُ بِالاستِعَارَة: كَقَوْلِهِ تَعَالَى: ﴿جِدَارٗا يُرِيدُ أَن يَنقَضَّ﴾.''',
      ),
      _MotonSection(
        title: 'الأمر',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالأمرُ: اسْتِدْعَاءُ الْفِعْلِ بِالقَوْلِ، مِمَّنْ هُوَ دُونَهُ، عَلَى سبِيلِ الْوُجُوبِ. وصيغتُهُ: «افْعَلْ»، وَعِنْدَ الإِطْلاقِ وَالتَّجَرُّدِ عَنِ الْقَرِينَةِ يُحْمَلُ عَلَى الوجوبِ، إِلا إذا دَلَّ الدَّلِيلُ عَلَى أَنَّ المُرَادَ مِنْهُ النَّدْبُ أَوْ الإِبَاحَةُ؛ فيحمل عليهِ. وَلا يقْتَضي التَّكْرَارَ عَلَى الصَّحِيحِ، إِلا إذا دَلَّ الدَّلِيلُ عليه. وَلا يقْتَضِي الْفَوْرَ؛ لأن الغرض منه إيجاد الفعل من غير اختصاص بالزمان الأول، دون الزمان الثاني.
وَالأمرُ بِإيجَادِ الْفِعْلِ أَمْرٌ بِهِ، وَبِمَا لا يَتِمُّ الْفِعْلُ إِلا بِهِ، كَالأَمْرِ بِالصلَاة؛ أمْرٌ بِالطَّهَارَةِ الْمُؤَدِّيَةِ إِلْيَهَا. وإذا فُعل خرج المأمور عن العهدة.''',
      ),
      _MotonSection(
        title: 'النهي',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالنهيُ: اسْتِدْعَاءُ التَّرْكِ بِالقَوْلِ، مِمَّنْ هُوَ دُونَهُ، عَلَى سَبِيلِ الْوُجُوبِ. وصيغته: "لا تفعل"، وتدل على فساد المنهي عنه في العبادات وغيرها.''',
      ),
      _MotonSection(
        title: 'العام والخاص',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالعامُّ: مَا عَمَّ شَيْئَيْنِ فَصَاعِدًا. وَالخاصُّ: يُقَابِلُ الْعَامَّ، وَتَخْصِيصُ الْعَامِّ: إِخْرَاجُ بَعْضِ الْجُمْلَةِ، وَهُوَ مُتَّصِلٌ وَمُنْفَصِلٌ. فَالْمُتَّصِلُ: الاسْتِثْنَاءُ، وَالشَّرْطُ، وَالصِّفَةُ. وَالْمُنْفَصِلُ: أَنْ يَسْتَقِلَّ بِنَفْسِهِ.''',
      ),
      _MotonSection(
        title: 'المجمل والمبين والظاهر والمؤول',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالمجْمَلُ: مَا يَفْتَقِرُ إِلَى الْبَيَانِ. وَالْبيَانُ: إِخْرَاجُ الشَّيْءِ مِنْ حَيِّزِ الإِشْكَالِ إِلَى حَيِّزِ التَّجَلِّي. وَالظاهِرُ: مَا احْتَمَلَ أَمْرَيْنِ هُوَ فِي أَحَدِهِمَا أَظْهَرُ، وَيُؤَوَّلُ الظَّاهِرُ بِالدَّلِيلِ.''',
      ),
      _MotonSection(
        title: 'الأفعال',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالأفْعَالُ: فِعْلُ الرَّسُولِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ لَا يَخْلُو: إِمَّا أَنْ يَكُونَ عَلَى وَجْهِ الْقُرْبَةِ وَالطَّاعَةِ، أَوْ غَيْرِ ذَلِكَ. فَإِنْ دَلَّ دَلِيلٌ عَلَى الْخُصُوصِيَّةِ فَخَاصٌّ بِهِ، وَإِلَّا فَيُشْرَعُ التَّأَسِّي بِهِ.''',
      ),
      _MotonSection(
        title: 'النسخ',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالنسْخُ: هُوَ الْخِطَابُ الدَّالُّ عَلَى رَفْعِ الْحُكْمِ الثَّابِتِ بِالْخِطَابِ الْمُتَقَدِّمِ عَلَى وَجْهٍ لَوْلَاهُ لَكَانَ ثَابِتًا مَعَ تَرَاخِيهِ عَنْهُ. وَيَجُوزُ نَسْخُ الرَّسْمِ وَبَقَاءِ الْحُكْمِ، وَنَسْخُ الْحُكْمِ وَبَقَاءِ الرَّسْمِ.''',
      ),
      _MotonSection(
        title: 'الإجماع',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالإجْمَاعُ: هُوَ اتِّفَاقُ عُلَمَاءِ أَهْلِ الْعَصْرِ عَلَى حُكْمِ الْحَادِثَةِ، وَنَعْنِي بِالْعُلَمَاءِ الْفُقَهَاءَ. وَأُمَّةُ مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ مَعْصُومَةٌ مِنَ الْخَطَأِ لقوله عليه الصلاة والسلام: "لا تجتمع أمتي على ضلالة".''',
      ),
      _MotonSection(
        title: 'الأخبار',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالخَبرُ: مَا يَدْخُلُهُ الصِّدْقُ وَالْكَذِبُ. وَيَنْقَسِمُ إِلَى: مُتَوَاتِرٍ وَآحَادٍ. فَالْمُتَوَاتِرُ: مَا يُوجِبُ الْعِلْمَ، وهو أن يروي جماعة لا يقع التواطؤ على الكذب من مثلهم. وَالآحَادُ: هُوَ الَّذِي يُوجِبُ الْعَمَلَ وَلَا يُوجِبُ الْعِلْمَ.''',
      ),
      _MotonSection(
        title: 'القياس',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالقيَاسُ: هُوَ رَدُّ الْفَرَعِ إِلَى الأَصْلِ بِعِلَّةٍ تَجْمَعُهُمَا فِي الْحُكْمِ. وَهُوَ يَنْقَسِمُ إِلَى: قِيَاسِ عِلَّةٍ، وَقِيَاسِ دَلَالَةٍ، وَقِيَاسِ شَبَهٍ.''',
      ),
      _MotonSection(
        title: 'الحظر والإباحة وترتيب الأدلة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَالْحظْرُ: هُوَ الْمَمْنُوعُ. وَالإِبَاحَةُ: هِيَ الْمَأْذُونُ فِيهِ. وَيُقَدَّمُ فِي الأَدِلَّةِ الْكِتَابُ، ثُمَّ السُّنَّةُ، ثُمَّ الإِجْمَاعُ، ثُمَّ الْقِياسُ.''',
      ),
      _MotonSection(
        title: 'شروط المفتي والاجتهاد',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فصل وَشروطُ الْمُفْتِي: أَنْ يَكُونَ عَالِمًا بِأُصُولِ الْفِقْهِ، وَالنَّحْوِ، وَاللُّغَةِ، وَتَفْسِيرِ الآيَاتِ الْوَارِدَةِ فِي الأَحْكَامِ، وَالأَخْبَارِ الْوَارِدَةِ فِيهَا، وَالنَّاسِخِ وَالْمَنْسُوخِ، وَمَا يَحْتَاجُ إِلَيْهِ مِنْ عِلْمِ الْحَدِيثِ. وَالاجْتِهَادُ: هُوَ بَذْلُ الْوُسْعِ فِي بُلُوغِ الْغَرَضِ.''',
      ),
    ],
  ),
  _MotonBook(
    title: 'المنظومة البيقونية',
    subtitle: 'متن البيقونية',
    assetPath: 'assets/data/moton/al_bayquniyyah.txt',
    author: 'الشيخ عمر البيقوني',
    science: 'مصطلح الحديث',
    level: 'مبتدئ',
    amount: '٣٤ بيتًا',
    accent: Color(0xFF8E239A),
    icon: Icons.article_rounded,
    description:
        'منظومة موجزة في أنواع الحديث ومصطلحاته، مناسبة كبداية في علم الحديث.',
    sections: [
      _MotonSection(
        title: 'المنظومة كاملة',
        icon: Icons.format_quote_rounded,
        kind: _MotonSectionKind.verse,
        text: '''أَبْدَأُ بِالْحَمْدِ مُصَلِّياً عَلَى
مُحَمَّدٍ خَيْرِ نَبِيٍّ أُرْسِلَا
وَذِي مِنْ أَقْسَامِ الْحَدِيثِ عِدَّهْ
وَكُلُّ وَاحِدٍ أَتَى وَحَدَّهْ
أَوَّلُهَا الصَّحِيحُ وَهْوَ مَا اتَّصَلْ
إِسْنَادُهُ وَلَمْ يَشُذَّ أَوْ يُعَلّ
يَرْوِيهِ عَدْلٌ ضَابِطٌ عَنْ مِثْلِهِ
مُعْتَمَدٌ فِي ضَبْطِهِ وَنَقْلِهِ
وَالْحَسَنُ الْمَعْرُوفُ طُرْقاً وَغَدَتْ
رِجَالُهُ لَا كَالصَّحِيحِ اشْتَهَرَتْ
وَكُلُّ مَا عَنْ رُتْبَةِ الْحُسْنِ قَصُرْ
فَهْوَ الضَّعِيفُ وَهْوَ أَقْسَاماً كَثُرْ
وَمَا أُضِيفَ لِلنَّبِيِّ الْمَرْفُوعُ
وَمَا لِتَابِعٍ هُوَ الْمَقْطُوعُ
وَالْمُسْنَدُ الْمُتَّصِلُ الْإِسْنَادِ مِنْ
رَاوِيهِ حَتَّى الْمُصْطَفَى وَلَمْ يَبِنْ
وَمَا بِسَمْعِ كُلِّ رَاوٍ يَتَّصِلْ
إِسْنَادُهُ لِلْمُصْطَفَى فَالْمُتَّصِلْ
مُسَلْسَلٌ قُلْ مَا عَلَى وَصْفٍ أَتَى
مِثْلُ أَمَا وَاللَّهِ أَنْبَأَنِي الْفَتَى
كَذَاكَ قَدْ حَدَّثَنِيهِ قَائِماً
أَوْ بَعْدَ أَنْ حَدَّثَنِي تَبَسَّمَا
عَزِيزٌ مَرْوِيُّ اثْنَيْنِ أَوْ ثَلَاثَهْ
مَشْهُورٌ مَرْوِيُّ فَوْقَ مَا ثَلَاثَهْ
مُعَنْعَنٌ كَعَنْ سَعِيدٍ عَنْ كَرَمْ
وَمُبْهَمٌ مَا فِيهِ رَاوٍ لَمْ يُسَمْ
وَكُلُّ مَا قَلَّتْ رِجَالُهُ عَلَا
وَضِدُّهُ ذَاكَ الَّذِي قَدْ نَزَلَا
وَمَا أَضَفْتَهُ إِلَى الْأَصْحَابِ مِنْ
قَوْلٍ وَفِعْلٍ فَهْوَ مَوْقُوفٌ زُكِنْ
وَمُرْسَلٌ مِنْهُ الصَّحَابِيُّ سَقَطْ
وَقُلْ غَرِيبٌ مَا رَوَى رَاوٍ فَقَطْ
وَكُلُّ مَا لَمْ يَتَّصِلْ بِحَالٍ
إِسْنَادُهُ مُنْقَطِعُ الْأَوْصَالِ
وَالْمُعْضَلُ السَّاقِطُ مِنْهُ اثْنَانِ
وَمَا أَتَى مُدَلَّساً نَوْعَانِ
الْأَوَّلُ الْإِسْقَاطُ لِلشَّيْخِ وَأَنْ
يَنْقُلَ عَمَّنْ فَوْقَهُ بِعَنْ وَأَنْ
وَالثَّانِي لَا يُسْقِطُهُ لَكِنْ يَصِفْ
أَوْصَافَهُ بِمَا بِهِ لَا يَنْعَرِفْ
وَمَا يُخَالِفْ ثِقَةٌ فِيهِ الْمَلَا
فَالشَّاذُّ وَالْمَقْلُوبُ قِسْمَانِ تَلَا
إِبْدَالُ رَاوٍ مَا بِرَاوٍ قِسْمُ
وَقَلْبُ إِسْنَادٍ لِمَتْنٍ قِسْمُ
وَالْفَرْدُ مَا قَيَّدْتَهُ بِثِقَةِ
أَوْ جَمْعٍ أَوْ قَصْرٍ عَلَى رِوَايَةِ
وَمَا بِعِلَّةٍ غُمُوضٍ أَوْ خَفَا
مُعَلَّلٌ عِنْدَهُمُ قَدْ عُرِفَا
وَذُو اخْتِلَافٍ سَنَدٍ أَوْ مَتْنٍ
مُضْطَرِبٌ عِنْدَ أُهَيْلِ الْفَنِّ
وَالْمُدْرَجَاتُ فِي الْحَدِيثِ مَا أَتَتْ
مِنْ بَعْضِ أَلْفَاظِ الرُّوَاةِ اتَّصَلَتْ
وَمَا رَوَى كُلُّ قَرِينٍ عَنْ أَخِهْ
مُدَبَّجٌ فَاعْرِفْهُ حَقًّا وَانْتَخِهْ
مُتَّفِقٌ لَفْظاً وَخَطًّا مُتَّفِقْ
وَضِدُّهُ فِيمَا ذَكَرْنَا الْمُفْتَرِقْ
مُؤْتَلِفٌ مُتَّفِقُ الْخَطِّ فَقَطْ
وَضِدُّهُ مُخْتَلِفٌ فَاخْشَ الْغَلَطْ
وَالْمُنْكَرُ الْفَرْدُ بِهِ رَاوٍ غَدَا
تَعْدِيلُهُ لَا يَحْمِلُ التَّفَرُّدَا
مَتْرُوكُهُ مَا وَاحِدٌ بِهِ انْفَرَدْ
وَأَجْمَعُوا لِضَعْفِهِ فَهُوَ كَرَدّ
وَالْكَذِبُ الْمُخْتَلَقُ الْمَصْنُوعُ
عَلَى النَّبِيِّ فَذَلِكَ الْمَوْضُوعُ
وَقَدْ أَتَتْ كَالْجَوْهَرِ الْمَكْنُونِ
سَمَّيْتُهَا مَنْظُومَةَ الْبَيْقُونِي
فَوْقَ الثَّلَاثِينَ بِأَرْبَعٍ أَتَتْ
أَقْسَامُهَا تَمَّتْ بِخَيْرٍ خُتِمَتْ''',
      ),
    ],
  ),
  _MotonBook(
    title: 'العقيدة الطحاوية',
    subtitle: 'متن الطحاوية',
    assetPath: 'assets/data/moton/al_tahawiyyah.txt',
    author: 'الإمام أبو جعفر الطحاوي',
    science: 'العقيدة',
    level: 'متوسط',
    amount: 'مختصر عقدي',
    accent: Color(0xFF5C6B38),
    icon: Icons.verified_user_rounded,
    description:
        'متن جامع في تقرير أصول الاعتقاد عند أهل السنة والجماعة بأسلوب موجز.',
    sections: [
      _MotonSection(
        title: 'المقدمة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''بسم الله الرحمن الرحيم وبه نستعين، الحمد لله رب العالمين.
قال العلامة حجة الإسلام أبو جعفر الوراق الطحاوي بمصر رحمه الله: هذا ذكر بيان عقيدة أهل السنة والجماعة، على مذهب فقهاء الملة: أبي حنيفة النعمان بن ثابت الكوفي، وأبي يوسف يعقوب بن إبراهيم الأنصاري، وأبي عبدالله محمد بن الحسن الشيباني رضوان الله عليهم أجمعين؛ وما يعتقدون من أصول الدين، ويدينون به رب العالمين.''',
      ),
      _MotonSection(
        title: 'الإيمان بالله تعالى',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''نقول في توحيد الله معتقدين بتوفيق الله: إن الله واحد لا شريك له، ولا شيء مثله، ولا شيء يعجزه، ولا إله غيره.
قديم بلا ابتداء، دائم بلا انتهاء، لا يفنى ولا يبيد، ولا يكون إلا ما يريد.
لا تبلغه الأوهام، ولا تدركه الأفهام، ولا يشبه الأنام، حي لا يموت، قيوم لا ينام.
خالق بلا حاجة، رازق بلا مؤنة، مميت بلا مخافة، باعث بلا مشقة.
ما زال بصفاته قديما قبل خلقه، لم يزدد بكونهم شيئا لم يكن قبلهم من صفاته، وكما كان بصفاته أزليا كذلك لا يزال عليها أبديا
ليس بعد خلق الخلق استفاد اسم الخالق، ولا بإحداث البرية استفاد اسم الباري.
له معنى الربوبية ولا مربوب، ومعنى الخالقية ولا مخلوق.
وكما أنه محيي الموتى بعدما أحياهم استحق هذا الاسم قبل إحيائهم، كذلك استحق اسم الخالق قبل إنشائهم.
ذلك بأنه على كل شيء قدير، وكل شيء إليه فقير، وكل أمر عليه يسير، لا يحتاج إلى شيء، (ليس كمثله شيء، وهو السميع البصير
خلق الخلق بعلمه، وقدر لهم أقدارا، وضرب لهم آجالا.
لم يخفَ عليه شيء قبل أن يخلقهم، وعلم ما هم عاملون قبل أن يخلقهم، وأمرهم بطاعته، ونهاهم عن معصيته.
وكل شيء يجري بتقديره ومشيئته، ومشيئته تنفذ لا مشيئة للعباد إلا ما شاء لهم، فما شاء لهم كان، وما لم يشأ لم يكن.
يهدي من يشاء، ويعصم ويعافي فضلا، ويضل من يشاء، ويخذل ويبتلي عدلا، وكلهم يتقلبون في مشيئته بين فضله وعدله.
وهو متعال عن الأضداد والأنداد، لا رادَّ لقضائه، ولا معقب لحكمه، ولا غالب لأمره.
آمنا بذلك كله، وأيقنا أن كلا من عنده.
الإيمان بنبوة النبي محمد ﷺ
وأن محمدا عبده المصطفى، ونبيه المجتبى، ورسوله المرتضى، وأنه خاتم الأنبياء، وإمام الأتقياء، وسيد المرسلين، وحبيب رب العالمين، وكل دعوى النبوة بعده فغَيٌّ وهوى، وهو المبعوث إلى عامة الجن، وكافة الورى، بالحق والهدى، وبالنور والضياء.''',
      ),
      _MotonSection(
        title: 'الإيمان بالقرآن الكريم',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''وإن القرآن كلام الله، منه بدا بلا كيفية قولا، وأنزله على رسوله وحيا، وصدقه المؤمنون على ذلك حقا، وأيقنوا أنه كلام الله تعالى بالحقيقة، ليس بمخلوق ككلام البرية، فمن سمعه فزعم أنه كلام البشر فقد كفر، وقد ذمه الله وعابه، وأوعده بسقر، حيث قال تعالى: (سأصليه سقر)، فلما أوعد الله بسقر لمن قال: (إن هذا إلا قول البشر) علمنا وأيقنا أنه قول خالق البشر، ولا يشبه قول البشر.''',
      ),
      _MotonSection(
        title: 'كفر من قال بالتشبيه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ومن وصف الله بمعنى من معاني البشر فقد كفر، فمن أبصر هذا اعتبر، وعن مثل قول الكفار انزجر، وعلم أنه بصفاته ليس كالبشر.
رؤية الله حق
والرؤية حق لأهل الجنة بغير إحاطة ولا كيفية، كما نطق به كتاب ربنا: ( وجوه يومئذ ناضرة إلى ربها ناظرة )، وتفسيره على ما أراده الله تعالى وعَلِمَه، وكل ما جاء في ذلك من الحديث الصحيح عن الرسول ﷺ فهو كما قال، ومعناه على ما أراد لا ندخل في ذلك متأولين بآرائنا، ولا متوهمين بأهوائنا، فإنه ما سلم في دينه إلا من سلَّم لله عز وجل ولرسوله ﷺ، ورَدَّ عِلْم ما اشتبه عليه إلى عالمه.
ولا يثبت قدم الإسلام إلا على ظهر التسليم والاستسلام، فمن رام عِلْمَ ما حُظِر عنه علمه، ولم يقنع بالتسليم فهمه، حجبه مرامه عن خالص التوحيد، وصافي المعرفة، وصحيح الإيمان، فيتذبذب بين الكفر والإيمان، والتصديق والتكذيب، والإقرار والإنكار، موسوسا تائها، زائغا شاكا، لا مؤمنا مصدقا، ولا جاحدا مكذبا.
ولا يصح الإيمان بالرؤية لأهل دار السلام لمن اعتبرها منهم بوهم، أو تأولها بفهم، إذا كان تأويل الرؤية وتأويل كل معنى يضاف إلى الربوبية بترك التأويل ولزوم التسليم، وعليه دين المسلمين.
ومن لم يتوَقَّ النفي والتشبيه زل ولم يصب التنزيه، فإن ربنا جل وعلا موصوف بصفات الوحدانية، منعوت بنعوت الفردانية، ليس في معناه أحد من البرية.
وتعالى عن الحدود والغايات، والأركان والأعضاء والأدوات، لا تحويه الجهات الست كسائر المبتدعات.''',
      ),
      _MotonSection(
        title: 'الإيمان بالإسراء والمعراج',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''والمعراج حق، وقد أسرى بالنبي ﷺ، وعرج بشخصه في اليقظة إلى السماء، ثم إلى حيث شاء الله من العلا، وأكرمه الله بما شاء، وأوحى إليه ما أوحى، (ما كذب الفؤاد ما رأى ) فﷺ في الآخرة والأولى.''',
      ),
      _MotonSection(
        title: 'الإيمان بالحوض والشفاعة والميثاق',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''والحوض الذي أكرمه الله تعالى به غياثا لأمته حق.
والشفاعة التي ادخرها لهم حق، كما روي في الأخبار.
والميثاق الذي أخذه الله تعالى من آدم وذريته حق.''',
      ),
      _MotonSection(
        title: 'الإيمان بعلم الله',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''وقد علم الله تعالى فيما لم يزل عدد من يدخل الجنة، وعدد من يدخل النار جملة واحدة، فلا يزاد في ذلك العدد ولا ينقص منه، وكذلك أفعالهم فيما علم منهم أن يفعلوه، وكلٌّ ميسر لما خلق له.''',
      ),
      _MotonSection(
        title: 'الأعمال بالخواتيم',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''والأعمال بالخواتيم، والسعيد من سعد بقضاء الله، والشقي من شقي بقضاء الله.''',
      ),
      _MotonSection(
        title: 'الإيمان بالقضاء والقدر',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''وأصل القدر سر الله تعالى في خلقه، لم يطلع على ذلك ملك مقرب ولا نبي مرسل، والتعمق والنظر في ذلك ذريعة الخذلان، وسلم الحرمان، ودرجة الطغيان، فالحذر كل الحذر من ذلك نظرا وفكرا ووسوسة، فإن الله تعالى طوى علم القدر عن أنامه، ونهاهم عن مرامه، كما قال الله تعالى في كتابه: ( لا يسأل عما يفعل وهم يسألون ) فمن سأل: لِمَ فعل؟ فقد رد حكم الكتاب، ومن رد حكم الكتاب كان من الكافرين.
فهذا جملة ما يحتاج إليه من هو منور قلبه من أولياء الله تعالى، وهي درجة الراسخين في العلم؛ لأن العلم علمان: علم في الخلق موجود، وعلم في الخلق مفقود، فإنكار العلم الموجود كفر، وادعاء العلم المفقود كفر، ولا يثبت الإيمان إلا بقبول العلم الموجود وترك طلب العلم المفقود.
ونؤمن باللوح والقلم، وبجميع ما فيه قد رقم، فلو اجتمع الخلق كلهم على شيء كتبه الله تعالى فيه أنه كائن ليجعلوه غير كائن لم يقدروا عليه، ولو اجتمعوا كلهم على شيء لم يكتبه الله تعالى فيه ليجعلوه كائنا لم يقدروا عليه، جف القلم بما هو كائن إلى يوم القيامة، وما أخطأ العبد لم يكن ليصيبه، وما أصابه لم يكن ليخطئه.
وعلى العبد أن يعلم أن الله قد سبق علمه في كل كائن من خلقه، فقدر ذلك تقديرا محكما مبرما، ليس فيه ناقض ولا معقب، ولا مزيل ولا مغير، ولا ناقص ولا زائد من خلقه في سماواته وأرضه، وذلك من عقد الإيمان وأصول المعرفة، والاعتراف بتوحيد الله تعالى وربوبيته، كما قال تعالى في كتابه: ( وخلق كل شيء فقدره تقديرا )، وقال تعالى: (وكان أمر الله قدرا مقدورا ) فويل لمن صار لله تعالى في القدر خصيما، وأحضر للنظر فيه قلبا سقيما، لقد التمس بوهمه في محض الغيب سرا كتيما، وعاد بما قال فيه أفاكا أثيما.''',
      ),
      _MotonSection(
        title: 'الإيمان بالعرش والكرسي',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''والعرش والكرسي حق، وهو مستغن عن العرش وما دونه، محيط بكل شيء وفوقه، وقد أعجز عن الإحاطة خلقه.''',
      ),
      _MotonSection(
        title: 'الإيمان بالملائكة والنبيين والكتب السماوية',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ونقول إن الله اتخذ إبراهيم خليلا، وكلم الله موسى تكليما، إيمانا وتصديقا وتسليما.
ونؤمن بالملائكة والنبيين والكتب المنزلة على المرسلين، ونشهد أنهم كانوا على الحق المبين.
ونسمي أهل قبلتنا مسلمين مؤمنين، ما داموا بما جاء به النبي ﷺ معترفين، وله بكل ما قاله وأخبر مصدقين.''',
      ),
      _MotonSection(
        title: 'حرمة الخوض في ذات الله والجدال في دين الله وقرآنه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ولا نخوض في الله، ولا نماري في دين الله، ولا نجادل في القرآن، ونشهد أنه كلام رب العالمين، نزل به الروح الأمين، فعلمه سيد المرسلين، محمدا ﷺ، وهو كلام الله تعالى لا يساويه شيء من كلام المخلوقين، ولا نقول بخلقه، ولا نخالف جماعة المسلمين.''',
      ),
      _MotonSection(
        title: 'الرد على المرجئة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''وَلاَ نُكَفِّرُ أَحَدًا مِنْ أَهْلِ القِبْلَةِ بِذَنْبٍ مَا لَمْ يَسْتَحِلَّهُ، ولا نقول: لا يضر مع الإيمان ذنب لمن عمله، نرجو للمحسنين من المؤمنين أن يعفو عنهم، ويدخلهم الجنة برحمته، ولا نأمن عليهم، ولا نشهد لهم بالجنة، ونستغفر لمسيئهم، ونخاف عليهم ولا نقنِّطهم.
والأمن والإياس ينقلان عن ملة الإسلام، وسبيل الحق بينهما لأهل القبلة.
ولا يخرج العبد من الإيمان إلا بجحود ما أدخله فيه.''',
      ),
      _MotonSection(
        title: 'تعريف الإيمان',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''والإيمان: هو الإقرار باللسان، والتصديق بالجنان.
وجميع ما صح عن رسول الله ﷺ من الشرع والبيان كله. حق
والإيمان واحد، وأهله في أصله سواء، والتفاضل بينهم بالخشية والتقى، ومخالفة الهوى، وملازمة الأولى.
والمؤمنون كلهم أولياء الرحمن، وأكرمهم عند الله أطوعهم وأتبعهم للقرآن.
والإيمان: هو الإيمان بالله، وملائكته، وكتبه، ورسله، واليوم الآخر، والقدر خيره وشره، وحلوه ومره من الله تعالى.
ونحن مؤمنون بذلك كله، لا نفرق بين أحد من رسله، ونصدقهم كلهم على ما جاؤوا به.''',
      ),
      _MotonSection(
        title: 'أهل الكبائر من المؤمنين لا يخلدون في النار',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''وأهل الكبائر من أمة محمد ﷺ في النارلا يخلدون، إذا ماتوا وهم موحدون، وإن لم يكونوا تائبين، بعد أن لقوا الله عارفين مؤمنين.
وهم في مشيئته وحكمه: إن شاء غفر لهم وعفا عنهم بفضله، كما ذكر عز وجل في كتابه: (ويغفر ما دون ذلك لمن يشاء ).
وإن شاء عذبهم في النار بعدله، ثم يخرجهم منها برحمته، وشفاعة الشافعين من أهل طاعته، ثم يبعثهم إلى جنته، وذلك بأن الله تعالى تولى أهل معرفته، ولم يجعلهم في الدارين كأهل نكرته ؛ الذين خابوا من هدايته، ولم ينالوا من ولايته، اللهم يا ولي الإسلام وأهله ثبتنا على الإسلام حتى نلقاك به.
ونرى الصلاة خلف كل بر وفاجر من أهل القبلة، ونصلي على من مات منهم.
ولا ننزل أحدا منهم جنة ولا نارا، ولا نشهد عليهم بكفر ولا بشرك ولا بنفاق، ما لم يظهر منهم شيء من ذلك، ونذر سرائرهم إلى الله تعالى.
ولا نرى السيف على أحد من أمة محمد ﷺ إلا من وجب عليه السيف.''',
      ),
      _MotonSection(
        title: 'وجوب طاعة الأئمة والولاة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ولا نرى الخروج على أئمتنا وولاة أمورنا وإن جاروا، ولا ندعوا عليهم ولا ننزع يدا من طاعتهم، ونرى طاعتهم من طاعة الله عز وجل فريضة، ما لم يأمروا بمعصية، وندعوا لهم بالصلاح والمعافاة.''',
      ),
      _MotonSection(
        title: 'اتباع أهل السنة والجماعة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''ونتبع السنة والجماعة، ونجتنب الشذوذ والخلاف والفرقة.
ونحب أهل العدل والأمانة، ونبغض أهل الجور والخيانة.
ونقول: الله أعلم فيما اشتبه علينا علمه.
ونرى المسح على الخفين في السفر والحضر، كما جاء في الأثر.''',
      ),
      _MotonSection(
        title: 'وجوب الحج والجهاد إلى يوم القيامة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''والحج والجهاد ماضيان مع أولي الأمر من المسلمين، برهم وفاجرهم إلى قيام الساعة، لا يبطلهما شيء ولا ينقضهما.''',
      ),
      _MotonSection(
        title: 'الإيمان بالملائكة والبرزخ',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''ونؤمن بالكرام الكاتبين، فإن الله قد جعلهم علينا حافظين.
ونؤمن بملك الموت الموكل بقبض أرواح العالمين، وبعذاب القبر لمن كان له أهلا، وسؤال منكر ونكير في قبره عن ربه ودينه ونبيه، على ما جاءت به الأخبار عن رسول الله ﷺ، وعن الصحابة رضوان الله عليهم.
والقبر روضة من رياض الجنة، أو حفرة من حفر النيران.''',
      ),
      _MotonSection(
        title: 'الإيمان بيوم القيامة وما فيه من المشاهد',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ونؤمن بالبعث وجزاء الأعمال يوم القيامة، والعرض والحساب، وقراءة الكتاب، والثواب والعقاب، والصراط والميزان.''',
      ),
      _MotonSection(
        title: 'الإيمان بالجنة والنار',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''والجنة والنار مخلوقتان، لا تفنيان أبدا ولا تبيدان، وإن الله تعالى خلق الجنة والنار قبل الخلق، وخلق لهما أهلا، فمن شاء منهم إلى الجنة فضلا منه، ومن شاء منهم إلى النار عدلا منه، وكل يعمل لما قد فرغ له، وصائر إلى ما خلق له.''',
      ),
      _MotonSection(
        title: 'أفعال العباد خلق الله وكسب من العباد',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text: '''والخير والشر مقدران على العباد.
والاستطاعة التي يجب بها الفعل من نحو التوفيق الذي لا يجوز أن يوصف المخلوق به، فهي مع الفعل، وأما الاستطاعة من جهة الصحة والوسع والتمكن وسلامة الآلات فهي قبل الفعل، وبها يتعلق الخطاب، وهو كما قال تعالى: ( لا يكلف الله نفسا إلا وسعها ).
وأفعال العباد خلق الله، وكسب من العباد.''',
      ),
      _MotonSection(
        title: 'التكليف بما يطاق',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ولم يكلفهم الله تعالى إلا ما يطيقون، ولا يطيقون إلا ما كلفهم، وهو تفسير لا حول ولا قوة إلا بالله، نقول: لا حيلة لأحد، ولا حركة لأحد، ولا تحول لأحد عن معصية الله إلا بمعونة الله، ولا قوة لأحد على إقامة طاعة الله والثبات عليها إلا بتوفيق الله.
وكل شيء يجري بمشيئة الله تعالى وعلمه وقضائه وقدره، غلبت مشيئة المشيئات كلها، وغلب قضاؤه الحيل كلها، يفعل ما يشاء وهو غير ظالم أبدا، تقدس عن كل سوء وحين، وتنزه عن كل عيب وشين، لا يسأل عما يفعل وهم يسألون.
وفي دعاء الأحياء وصدقاتهم منفعة للأموات، والله تعالى يستجيب الدعوات ويقضي الحاجات.''',
      ),
      _MotonSection(
        title: 'الله هو الغني ونحن الفقراء إليه',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ويملك كل شيء ولا يملكه شيء، ولا غنى عن الله تعالى طرفة عين، ومن استغنى عن الله طرفة عين فقد كفر، وصار من أهل الحين.
والله يغضب ويرضى لا كأحد من الورى.
حب أصحاب النبي ﷺ
ونحب أصحاب رسول الله ﷺ، ولا نفرط في حب أحد منهم، ولا نتبرأ من أحد منهم، ونبغض من يبغضهم، وبغير الخير يذكرهم، ولا نذكرهم إلا بخير، وحبهم دين وإيمان وإحسان، وبغضهم كفر ونفاق وطغيان.
ونثبت الخلافة بعد رسول الله ﷺ أولا لأبي بكر الصديق رضي الله عنه تفضيلا له وتقديما على جميع الأمة، ثم لعمر بن الخطاب رضي الله عنه، ثم لعثمان رضي الله عنه، ثم لعلي بن أبي طالب رضي الله عنه، وهم الخلفاء الراشدون والأئمة المهتدون.
وأن العشرة الذين سماهم رسول الله ﷺ وبشرهم بالجنة نشهد لهم بالجنة، على ما شهد لهم رسول الله ﷺ، وقوله الحق، وهم: أبو بكر، وعمر، وعثمان، وعلي، وطلحة، والزبير، وسعد، وسعيد، وعبد الرحمن بن عوف، وأبو عبيدة بن الجراح ؛ وهو أمين هذه الأمة رضي الله عنهم أجمعين.
ومن أحسن القول في أصحاب رسول الله ﷺ وأزواجه الطاهرات من كل دنس وذرياته المقدسين من كل رجس ؛ فقد برئ من النفاق
وعلماء السلف من السابقين، ومن بعدهم من التابعين أهل الخير والأثر، وأهل الفقه والنظر، لا يذكرون إلا بالجميل، ومن ذكرهم بسوء فهو على غير السبيل.''',
      ),
      _MotonSection(
        title: 'الأنبياء أفضل من الأولياء',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ولا نفضل أحدا من الأولياء على أحد من الأنبياء عليهم السلام، ونقول: نبي واحد أفضل من جميع الأولياء.
ونؤمن بما جاء من كراماتهم، وصح عن الثقات من رواياتهم.''',
      ),
      _MotonSection(
        title: 'الإيمان بأشراط الساعة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ونؤمن بأشراط الساعة منها: خروج الدجال، ونزول عيسى ابن مريم عليه السلام من السماء، ونؤمن بطلوع الشمس من مغربها، وخروج دابة الأرض من موضعها.''',
      ),
      _MotonSection(
        title: 'لا يجوز تصديق الكهنة والعرافين',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ولا نصدق كاهنا ولا عرافا، ولا من يدعي شيئا يخالف الكتاب والسنة وإجماع الأمة.
ونرى الجماعة حقا وصوابا، والفرقة زيغا وعذابا.''',
      ),
      _MotonSection(
        title: 'إن الدين عند الله الإسلام',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''ودين الله في الأرض والسماء واحد، وهو دين الإسلام، قال الله تعالى: ( إن الدين عند الله الإسلام )، وقال تعالى: (ورضيت لكم الإسلام دينا ).
وهو بين الغلو والتقصير، وبين التشبيه والتعطيل، وبين الجبر والقدر، وبين الأمن والإياس.''',
      ),
      _MotonSection(
        title: 'الخاتمة',
        icon: Icons.article_rounded,
        kind: _MotonSectionKind.prose,
        text:
            '''فهذا ديننا واعتقادنا ظاهرا وباطنا، ونحن براء إلى الله من كل من خالف الذي ذكرناه وبيناه، ونسأل الله تعالى أن يثبتنا على الإيمان، ويختم لنا به، ويعصمنا من الأهواء المختلفة، والآراء المتفرقة، والمذاهب الردية، مثل المشبهة والمعتزلة والجهمية والجبرية والقدرية وغيرهم؛ من الذين خالفوا السنة والجماعة، وحالفوا الضلالة، ونحن منهم براء، وهم عندنا ضلال وأردياء، وبالله العصمة.''',
      ),
    ],
  ),
];
