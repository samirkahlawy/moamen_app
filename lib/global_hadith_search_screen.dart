// =============================================================================
// global_hadith_search_screen.dart — شاشة البحث الشامل (مع تمييز كلمات البحث)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';

import 'hadith_book_screen.dart';
import 'hadith_repository.dart';

class GlobalHadithSearchScreen extends StatefulWidget {
  final List<Map<String, String>> allBooks;

  const GlobalHadithSearchScreen({super.key, required this.allBooks});

  @override
  State<GlobalHadithSearchScreen> createState() =>
      _GlobalHadithSearchScreenState();
}

class _GlobalHadithSearchScreenState extends State<GlobalHadithSearchScreen> {
  List<SearchableHadith> _allHadithsDatabase = [];
  List<SearchableHadith> _searchResults = [];

  bool _isLoadingDatabase = true;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  final RegExp _tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670]');
  bool _searchIndexReady = false;

  @override
  void initState() {
    super.initState();
    _ensureSearchIndex();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _removeTashkeel(String text) {
    return text.replaceAll(_tashkeelRegex, '');
  }

  Future<void> _ensureSearchIndex() async {
    if (_searchIndexReady) return;

    try {
      final database = await HadithRepository.instance.loadSearchIndex(
        widget.allBooks,
      );
      if (!mounted) return;
      setState(() {
        _allHadithsDatabase = database;
        _isLoadingDatabase = false;
        _searchIndexReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingDatabase = false);
      debugPrint('خطأ في تهيئة فهرس البحث: $e');
    }
  }

  Future<void> _triggerSearch() async {
    FocusScope.of(context).unfocus();

    final trimmed = _searchController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    if (trimmed.length < 3) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يرجى كتابة ٣ أحرف على الأقل للبحث',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w600,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      setState(() => _searchResults = []);
      return;
    }

    if (_isLoadingDatabase) return;

    final query = _searchController.text;
    setState(() => _isSearching = true);

    try {
      final results = await HadithRepository.instance.search(
        _allHadithsDatabase,
        query,
      );
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSearching = false);
      debugPrint('خطأ في البحث: $e');
    }
  }

  List<TextSpan> _buildHighlightedText(
    BuildContext context,
    String text,
    String query,
  ) {
    if (query.trim().isEmpty) return [TextSpan(text: text)];

    String cleanQuery = _removeTashkeel(query.trim());

    String tashkeelPattern = r'[\u064B-\u065F\u0670]*';
    String regexStr = cleanQuery
        .split('')
        .map((char) => RegExp.escape(char))
        .join(tashkeelPattern);

    RegExp regex = RegExp(regexStr);
    Iterable<RegExpMatch> matches = regex.allMatches(text);

    if (matches.isEmpty) return [TextSpan(text: text)];

    List<TextSpan> spans = [];
    int currentIndex = 0;

    for (RegExpMatch match in matches) {
      if (match.start > currentIndex) {
        spans.add(TextSpan(text: text.substring(currentIndex, match.start)));
      }

      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style: TextStyle(
            color: _SearchColors.ink(context),
            fontWeight: FontWeight.w600,
            backgroundColor: _SearchColors.highlight,
          ),
        ),
      );
      currentIndex = match.end;
    }

    if (currentIndex < text.length) {
      spans.add(TextSpan(text: text.substring(currentIndex)));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _SearchColors.paper(context),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              _buildSearchBox(context),
              if (_isSearching)
                LinearProgressIndicator(
                  minHeight: 2,
                  color: const Color.fromARGB(255, 255, 255, 255),
                  backgroundColor: _SearchColors.line(context),
                ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              splashRadius: 22,
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _SearchColors.ink(context),
                size: 24,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 58),
            child: Text(
              'البحث الشامل',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _SearchColors.ink(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 13.5,
                fontWeight: FontWeight.w100,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: _SearchColors.field(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _SearchColors.line(context)),
        ),
        child: TextField(
          controller: _searchController,
          enabled: !_isLoadingDatabase,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _triggerSearch(),
          onChanged: (value) => setState(() {}),
          cursorColor: _SearchColors.gold,
          style: TextStyle(
            color: _SearchColors.ink(context),
            fontFamily: 'NotoSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: _isLoadingDatabase
                ? 'جاري التجهيز...'
                : 'ابحث عن حديث (٣ أحرف على الأقل)...',
            hintStyle: TextStyle(
              color: _SearchColors.muted(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: _SearchColors.muted(context),
              size: 21,
            ),
            suffixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      splashRadius: 19,
                      icon: Icon(
                        Icons.close_rounded,
                        color: _SearchColors.muted(context),
                        size: 20,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchResults = [];
                        });
                      },
                    ),
                  InkWell(
                    onTap: _isLoadingDatabase ? null : _triggerSearch,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _isLoadingDatabase
                            ? _SearchColors.line(context)
                            : _SearchColors.fab,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoadingDatabase) {
      return _LoadingDatabaseState(bookCount: widget.allBooks.length);
    }

    if (_isSearching) {
      return const _SearchingState();
    }

    if (_searchResults.isEmpty && _searchController.text.trim().isEmpty) {
      return const _IdleState();
    }

    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return const _NoResultsState();
    }

    final cappedResults =
        _searchResults.length >= HadithRepository.maxSearchResults;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 22),
      physics: const BouncingScrollPhysics(),
      itemCount: _searchResults.length + 1 + (cappedResults ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _ResultsHeader(
            count: _searchResults.length,
            capped: cappedResults,
          );
        }

        if (cappedResults && index == _searchResults.length + 1) {
          return const _CappedResultsNote();
        }

        final result = _searchResults[index - 1];
        return _buildResultCard(context, result, _searchController.text);
      },
    );
  }

  Widget _buildResultCard(
    BuildContext context,
    SearchableHadith result,
    String searchQuery,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: _SearchColors.card(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _SearchColors.line(context)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            splashColor: _SearchColors.gold.withValues(alpha: 0.08),
            highlightColor: _SearchColors.gold.withValues(alpha: 0.04),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => HadithBookScreen(
                    bookName: result.bookName,
                    authorName: result.authorName,
                    jsonPath: result.jsonPath,
                    initialHadithNumber: result.number,
                    initialHadithIndex: result.index,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result.bookName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _SearchColors.ink(context),
                                fontFamily: 'NotoSansArabic',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              result.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _SearchColors.muted(context),
                                fontFamily: 'NotoSansArabic',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _SearchColors.note(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'حديث ${_ArabicDigits.convert(result.number)}',
                          style: const TextStyle(
                            color: _SearchColors.fab,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      height: 1,
                      color: _SearchColors.line(context),
                    ),
                  ),
                  RichText(
                    textAlign: TextAlign.justify,
                    textDirection: TextDirection.rtl,
                    text: TextSpan(
                      style: TextStyle(
                        color: _SearchColors.ink(context),
                        fontSize: 18,
                        height: 1.75,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'hadis',
                      ),
                      children: _buildHighlightedText(
                        context,
                        result.arab,
                        searchQuery,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  final int count;
  final bool capped;

  const _ResultsHeader({required this.count, this.capped = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            capped ? 'أول النتائج' : 'نتائج البحث',
            style: TextStyle(
              color: _SearchColors.ink(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _SearchColors.note(context),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _ArabicDigits.convert(count),
              style: const TextStyle(
                color: _SearchColors.fab,
                fontFamily: 'NotoSansArabic',
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CappedResultsNote extends StatelessWidget {
  const _CappedResultsNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      child: Text(
        'يُعرض أول ${_ArabicDigits.convert(HadithRepository.maxSearchResults)} نتيجة. حدّد البحث لمزيد من الدقة.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _SearchColors.muted(context),
          fontFamily: 'NotoSansArabic',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
    );
  }
}

class _LoadingDatabaseState extends StatelessWidget {
  final int bookCount;

  const _LoadingDatabaseState({required this.bookCount});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              color: _SearchColors.gold,
              strokeWidth: 2.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'جاري تهيئة ${_ArabicDigits.convert(bookCount)} كتب للبحث...',
            style: TextStyle(
              color: _SearchColors.muted(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchingState extends StatelessWidget {
  const _SearchingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'جاري البحث...',
        style: TextStyle(
          color: _SearchColors.muted(context),
          fontFamily: 'NotoSansArabic',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _IdleState extends StatelessWidget {
  const _IdleState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded, color: _SearchColors.gold, size: 34),
            const SizedBox(height: 12),
            Text(
              'اكتب كلمة أو عبارة للبحث في كتب الحديث',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _SearchColors.muted(context),
                fontFamily: 'NotoSansArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  const _NoResultsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'لا توجد نتائج مطابقة',
        style: TextStyle(
          color: _SearchColors.muted(context),
          fontFamily: 'NotoSansArabic',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SearchColors {
  _SearchColors._();

  static const Color gold = Color.fromARGB(255, 90, 197, 117);
  static const Color fab = Color.fromARGB(255, 74, 91, 56);
  static const Color highlight = Color.fromARGB(255, 167, 242, 196);

  static Color paper(BuildContext context) => AppScreenColors.surface(context);

  static Color field(BuildContext context) =>
      AppScreenColors.surfaceAlt(context);

  static Color card(BuildContext context) =>
      AppScreenColors.surfaceAlt(context);

  static Color note(BuildContext context) => AppScreenColors.isDark(context)
      ? AppThemeColors.emerald.withValues(alpha: 0.14)
      : const Color.fromARGB(255, 228, 240, 226);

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
