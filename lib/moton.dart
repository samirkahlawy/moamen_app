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
