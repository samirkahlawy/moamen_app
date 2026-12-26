import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Colors.dart' as app_colors;
import 'hadith_ai_chat_screen.dart';
import 'hadith_repository.dart';
import 'book_downloads_screen.dart';

class HadithBookScreen extends StatefulWidget {
  final String bookName;
  final String authorName;
  final String jsonPath;
  final int? initialHadithNumber;
  final int? initialHadithIndex;

  const HadithBookScreen({
    super.key,
    required this.bookName,
    required this.authorName,
    required this.jsonPath,
    this.initialHadithNumber,
    this.initialHadithIndex,
  });

  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  final PageController _pageController = PageController();

  List<Hadith> _hadiths = [];
  List<HadithChapter> _chapters = [];
  bool _isLoading = true;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadHadiths();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadHadiths() async {
    try {
      final bookData = await HadithRepository.instance.loadBook(
        widget.jsonPath,
      );
      if (!mounted) return;

      var targetIndex = widget.initialHadithIndex;
      if (targetIndex == null && widget.initialHadithNumber != null) {
        targetIndex = bookData.hadiths.indexWhere(
          (h) => h.number == widget.initialHadithNumber,
        );
        if (targetIndex == -1) targetIndex = null;
      }

      if (targetIndex == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final savedIndex = prefs.getInt(
            'last_hadith_index_${widget.jsonPath}',
          );
          if (savedIndex != null &&
              savedIndex >= 0 &&
              savedIndex < bookData.hadiths.length) {
            targetIndex = savedIndex;
          }
        } catch (e) {
          debugPrint('Error loading last viewed hadith index: $e');
        }
      }

      setState(() {
        _hadiths = bookData.hadiths;
        _chapters = bookData.chapters;
        _isLoading = false;
        if (targetIndex != null) {
          _currentPage = targetIndex;
        }
      });

      if (targetIndex != null && _hadiths.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_pageController.hasClients) return;
          _pageController.jumpToPage(targetIndex!);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      debugPrint('خطأ في قراءة ملف ${widget.bookName}: $e');
    }
  }

  Future<void> _saveLastIndex(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('last_hadith_index_${widget.jsonPath}', index);
    } catch (e) {
      debugPrint('Error saving last viewed hadith index: $e');
    }
  }

  void _openAiChat(Hadith hadith) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HadithAiChatScreen(
          hadith: hadith,
          bookName: widget.bookName,
          authorName: widget.authorName,
        ),
      ),
    );
  }

  void _openChaptersSheet() {
    if (_chapters.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final activeChapterIndex = _activeChapterIndex();

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
            ),
            decoration: BoxDecoration(
              color: _HadithColors.paper(sheetContext),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _HadithColors.line(sheetContext),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _HadithColors.primary.withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: _HadithColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'أبواب ${widget.bookName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _HadithColors.ink(sheetContext),
                                    fontFamily: 'NotoSansArabic',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (widget.authorName.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _HadithColors.muted(sheetContext),
                                      fontFamily: 'NotoSansArabic',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: _HadithColors.line(sheetContext)),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
                    itemCount: _chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = _chapters[index];
                      final isActive = index == activeChapterIndex;

                      return _ChapterRow(
                        chapter: chapter,
                        index: index,
                        isActive: isActive,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _pageController.jumpToPage(chapter.startIndex);
                          setState(() => _currentPage = chapter.startIndex);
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

  int? _activeChapterIndex() {
    if (_chapters.isEmpty) return null;

    for (var i = _chapters.length - 1; i >= 0; i--) {
      if (_currentPage >= _chapters[i].startIndex) return i;
    }
    return 0;
  }

  Future<void> _copyHadith(Hadith hadith) async {
    await Clipboard.setData(ClipboardData(text: hadith.arab));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'تم نسخ الحديث',
          style: TextStyle(fontFamily: 'NotoSansArabic'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _HadithColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _HadithColors.paper(context),
        floatingActionButton: _isLoading || _hadiths.isEmpty
            ? null
            : FloatingActionButton(
                heroTag: 'hadithAiExplain',
                elevation: 0,
                backgroundColor: _HadithColors.fab,
                foregroundColor: Colors.white,
                onPressed: () => _openAiChat(_hadiths[_currentPage]),
                child: const Icon(Icons.auto_awesome_rounded, size: 22),
              ),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              Expanded(child: _buildBody(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Row(
        children: [
          IconButton(
            splashRadius: 22,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _HadithColors.ink(context),
              size: 22,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  widget.bookName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _HadithColors.ink(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (widget.authorName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    widget.authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _HadithColors.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            splashRadius: 22,
            icon: Icon(
              Icons.format_list_bulleted_rounded,
              color: _HadithColors.ink(context),
              size: 24,
            ),
            onPressed: _chapters.isEmpty ? null : _openChaptersSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: _HadithColors.primary),
      );
    }

    if (_hadiths.isEmpty) {
      return _EmptyBookState(bookName: widget.bookName);
    }

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _hadiths.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              _saveLastIndex(index);
            },
            itemBuilder: (context, index) {
              final hadith = _hadiths[index];
              return _HadithPageCard(
                hadith: hadith,
                pageLabel:
                    '${_ArabicDigits.convert(index + 1)} / ${_ArabicDigits.convert(_hadiths.length)}',
                onCopy: () => _copyHadith(hadith),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _HadithPageCard extends StatelessWidget {
  final Hadith hadith;
  final String pageLabel;
  final VoidCallback onCopy;

  const _HadithPageCard({
    required this.hadith,
    required this.pageLabel,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: BoxDecoration(
          color: _HadithColors.soft(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _HadithColors.line(context)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _HadithColors.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'حديث ${_ArabicDigits.convert(hadith.number)}',
                      style: TextStyle(
                        color: const Color.fromARGB(255, 31, 121, 123),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    splashRadius: 20,
                    tooltip: 'نسخ',
                    icon: Icon(
                      Icons.copy_rounded,
                      size: 20,
                      color: _HadithColors.muted(context),
                    ),
                    onPressed: onCopy,
                  ),
                ],
              ),
              if (hadith.bookAr != null && hadith.bookAr!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  hadith.bookAr!,
                  style: TextStyle(
                    color: _HadithColors.muted(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SelectableText(
                hadith.arab,
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  color: _HadithColors.ink(context),
                  fontFamily: 'normal',
                  fontSize: 20,
                  height: 1.85,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                pageLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _HadithColors.muted(context),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  final HadithChapter chapter;
  final int index;
  final bool isActive;
  final VoidCallback onTap;

  const _ChapterRow({
    required this.chapter,
    required this.index,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isActive
            ? _HadithColors.primary.withValues(alpha: 0.08)
            : _HadithColors.soft(context),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive
                    ? _HadithColors.primary
                    : _HadithColors.line(context),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isActive ? _HadithColors.primary : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: _HadithColors.line(context)),
                  ),
                  child: Text(
                    _ArabicDigits.convert(index + 1),
                    style: TextStyle(
                      color: isActive ? Colors.white : _HadithColors.primary,
                      fontFamily: 'NotoSansArabic',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chapter.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _HadithColors.ink(context),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'حديث ${_ArabicDigits.convert(chapter.hadithNumber)}',
                        style: TextStyle(
                          color: _HadithColors.muted(context),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 14,
                  color: isActive
                      ? _HadithColors.primary
                      : _HadithColors.muted(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBookState extends StatelessWidget {
  final String bookName;

  const _EmptyBookState({required this.bookName});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 42, color: _HadithColors.gold),
            const SizedBox(height: 14),
            Text(
              'تعذر تحميل $bookName',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _HadithColors.ink(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'هذا الكتاب اختياري. نزّله أولاً من قائمة تنزيلات الكتب.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _HadithColors.muted(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookDownloadsScreen()),
              ),
              icon: const Icon(Icons.download_rounded),
              label: const Text('فتح تنزيلات الكتب'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HadithColors {
  _HadithColors._();

  static const Color primary = app_colors.primaryColor;
  static const Color gold = app_colors.primaryColor;
  static const Color fab = app_colors.primaryColor;

  static Color paper(BuildContext context) => AppScreenColors.surface(context);

  static Color soft(BuildContext context) =>
      AppScreenColors.surfaceAlt(context);

  static Color ink(BuildContext context) => AppScreenColors.text(context);

  static Color muted(BuildContext context) => AppScreenColors.muted(context);

  static Color line(BuildContext context) => AppScreenColors.border(context);
}

class _ArabicDigits {
  static String convert(Object value) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return value.toString().replaceAllMapped(
      RegExp(r'\d'),
      (match) => digits[int.parse(match.group(0)!)],
    );
  }
}
