import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'book_content_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Models
// ─────────────────────────────────────────────────────────────────────────────

class Hadith {
  final int number;
  final String arab;
  final String? bookAr;
  final String? bookEn;
  final int? bookStart;
  final int? bookEnd;

  const Hadith({
    required this.number,
    required this.arab,
    this.bookAr,
    this.bookEn,
    this.bookStart,
    this.bookEnd,
  });

  factory Hadith.fromJson(Map<String, dynamic> json) {
    return Hadith(
      number: json['idInBook'] as int? ?? json['number'] as int? ?? 0,
      arab: json['arabic'] as String? ?? json['arab'] as String? ?? '',
      bookAr: json['book_ar'] as String? ?? json['chapter_ar'] as String?,
      bookEn: json['book_en'] as String? ?? json['chapter_en'] as String?,
      bookStart: json['book_start'] as int?,
      bookEnd: json['book_end'] as int?,
    );
  }
}

class HadithChapter {
  final String name;
  final int startIndex;
  final int hadithNumber;
  final int? endHadithNumber;

  const HadithChapter({
    required this.name,
    required this.startIndex,
    required this.hadithNumber,
    this.endHadithNumber,
  });
}

class HadithBookData {
  final List<Hadith> hadiths;
  final List<HadithChapter> chapters;

  const HadithBookData({required this.hadiths, required this.chapters});
}

class SearchableHadith {
  final String bookName;
  final String authorName;
  final String jsonPath;
  final int number;
  final int index;
  final String arab;
  final String cleanArab;

  const SearchableHadith({
    required this.bookName,
    required this.authorName,
    required this.jsonPath,
    required this.number,
    required this.index,
    required this.arab,
    required this.cleanArab,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Isolate helpers (top-level for compute)
// ─────────────────────────────────────────────────────────────────────────────

final RegExp _tashkeelRegex = RegExp(r'[\u064B-\u065F\u0670]');

String _removeTashkeel(String text) => text.replaceAll(_tashkeelRegex, '');

String _normalizeChapterName(String text) {
  return _removeTashkeel(text).replaceAll(RegExp(r'\s+'), ' ').trim();
}

int _readInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String _chapterIdKey(dynamic value) {
  if (value == null) return '0';
  if (value is int) return value.toString();
  if (value is double) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }
  return value.toString();
}

HadithBookData _parseHadithBookIsolate(String jsonString) {
  final decoded = json.decode(jsonString);
  if (decoded is Map<String, dynamic>) {
    return _parseStructuredHadithBook(decoded);
  }
  return _parseFlatHadithBook(decoded as List<dynamic>);
}

HadithBookData _parseStructuredHadithBook(Map<String, dynamic> root) {
  final chaptersJson = root['chapters'] as List<dynamic>? ?? const [];
  final hadithsJson = root['hadiths'] as List<dynamic>? ?? const [];

  final chapterNames = <String, String>{};
  final chapterEnglish = <String, String>{};
  for (final chapter in chaptersJson) {
    final map = chapter as Map<String, dynamic>;
    final idKey = _chapterIdKey(map['id']);
    chapterNames[idKey] = map['arabic'] as String? ?? '';
    chapterEnglish[idKey] = map['english'] as String? ?? '';
  }

  final hadiths = <Hadith>[];
  final chapterFirstIndex = <String, int>{};
  final chapterLastIndex = <String, int>{};

  for (var i = 0; i < hadithsJson.length; i++) {
    final map = hadithsJson[i] as Map<String, dynamic>;
    final chapterIdKey = _chapterIdKey(map['chapterId']);

    hadiths.add(
      Hadith(
        number: _readInt(map['idInBook'], fallback: _readInt(map['id'])),
        arab: map['arabic'] as String? ?? '',
        bookAr: chapterNames[chapterIdKey],
        bookEn: chapterEnglish[chapterIdKey],
      ),
    );

    chapterFirstIndex.putIfAbsent(chapterIdKey, () => i);
    chapterLastIndex[chapterIdKey] = i;
  }

  final chapters = <HadithChapter>[];
  for (final chapter in chaptersJson) {
    final map = chapter as Map<String, dynamic>;
    final chapterIdKey = _chapterIdKey(map['id']);
    final startIndex = chapterFirstIndex[chapterIdKey];
    if (startIndex == null) continue;

    final lastIndex = chapterLastIndex[chapterIdKey]!;
    chapters.add(
      HadithChapter(
        name: map['arabic'] as String? ?? '',
        startIndex: startIndex,
        hadithNumber: hadiths[startIndex].number,
        endHadithNumber: hadiths[lastIndex].number,
      ),
    );
  }

  return HadithBookData(hadiths: hadiths, chapters: chapters);
}

HadithBookData _parseFlatHadithBook(List<dynamic> data) {
  final hadiths = data
      .map((item) => Hadith.fromJson(item as Map<String, dynamic>))
      .toList(growable: false);

  final chaptersMap = <String, HadithChapter>{};
  for (var i = 0; i < hadiths.length; i++) {
    final hadith = hadiths[i];
    final bookAr = hadith.bookAr?.trim();
    if (bookAr == null || bookAr.isEmpty) continue;

    final key = _normalizeChapterName(bookAr);
    chaptersMap.putIfAbsent(
      key,
      () => HadithChapter(
        name: bookAr,
        startIndex: i,
        hadithNumber: hadith.bookStart ?? hadith.number,
        endHadithNumber: hadith.bookEnd,
      ),
    );
  }

  final chapters = chaptersMap.values.toList(growable: false)
    ..sort((a, b) {
      final byNumber = a.hadithNumber.compareTo(b.hadithNumber);
      if (byNumber != 0) return byNumber;
      return a.startIndex.compareTo(b.startIndex);
    });

  return HadithBookData(hadiths: hadiths, chapters: chapters);
}

List<SearchableHadith> _buildSearchIndexIsolate(
  List<Map<String, String>> booksPayload,
) {
  final entries = <SearchableHadith>[];

  for (final book in booksPayload) {
    final decoded = json.decode(book['json']!);
    final List<dynamic> data;
    if (decoded is Map<String, dynamic>) {
      data = decoded['hadiths'] as List<dynamic>? ?? const [];
    } else {
      data = decoded as List<dynamic>;
    }

    for (var i = 0; i < data.length; i++) {
      final map = data[i] as Map<String, dynamic>;
      final originalArab =
          map['arabic'] as String? ?? map['arab'] as String? ?? '';
      entries.add(
        SearchableHadith(
          bookName: book['title']!,
          authorName: book['author']!,
          jsonPath: book['jsonPath']!,
          number: _readInt(map['idInBook'], fallback: _readInt(map['number'])),
          index: i,
          arab: originalArab,
          cleanArab: _removeTashkeel(originalArab),
        ),
      );
    }
  }

  return entries;
}

class _SearchRequest {
  final List<SearchableHadith> database;
  final String query;
  final int maxResults;

  const _SearchRequest({
    required this.database,
    required this.query,
    required this.maxResults,
  });
}

List<SearchableHadith> _searchHadithsIsolate(_SearchRequest request) {
  final cleanQuery = _removeTashkeel(request.query.trim());
  if (cleanQuery.isEmpty) return const [];

  final results = <SearchableHadith>[];
  for (final hadith in request.database) {
    if (hadith.cleanArab.contains(cleanQuery)) {
      results.add(hadith);
      if (results.length >= request.maxResults) break;
    }
  }
  return results;
}

// ─────────────────────────────────────────────────────────────────────────────
// Repository
// ─────────────────────────────────────────────────────────────────────────────

class HadithRepository {
  HadithRepository._();
  static final HadithRepository instance = HadithRepository._();

  static const int maxSearchResults = 200000;

  void clearCaches() {
    _bookFutures.clear();
    _searchIndexFutures.clear();
  }

  final Map<String, Future<HadithBookData>> _bookFutures = {};
  final Map<String, Future<List<SearchableHadith>>> _searchIndexFutures = {};

  Future<HadithBookData> loadBook(String jsonPath) {
    return _bookFutures.putIfAbsent(jsonPath, () async {
      final jsonString = await BookContentService.instance.readHadithJson(jsonPath);
      return compute(_parseHadithBookIsolate, jsonString);
    });
  }

  void warmBook(String jsonPath) {
    loadBook(jsonPath);
  }

  String _getBooksKey(List<Map<String, String>> books) {
    return books.map((b) => b['jsonPath'] ?? b['title'] ?? '').join('|');
  }

  Future<List<SearchableHadith>> loadSearchIndex(
    List<Map<String, String>> books,
  ) {
    final key = _getBooksKey(books);
    return _searchIndexFutures.putIfAbsent(
      key,
      () => _buildSearchIndex(books),
    );
  }

  void warmSearchIndex(List<Map<String, String>> books) {
    loadSearchIndex(books);
  }

  Future<List<SearchableHadith>> search(
    List<SearchableHadith> database,
    String query,
  ) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return Future.value(const []);

    return compute(
      _searchHadithsIsolate,
      _SearchRequest(
        database: database,
        query: trimmed,
        maxResults: maxSearchResults,
      ),
    );
  }

  Future<List<SearchableHadith>> _buildSearchIndex(
    List<Map<String, String>> books,
  ) async {
    final payloads = <Map<String, String>>[];

    for (final book in books) {
      try {
        final json = await BookContentService.instance.readHadithJson(book['jsonPath']!);
        payloads.add({
          'title': book['title']!,
          'author': book['author']!,
          'jsonPath': book['jsonPath']!,
          'json': json,
        });
      } on StateError {
        // الكتب الاختيارية غير المحمّلة لا تدخل فهرس البحث.
        continue;
      }
    }

    return compute(_buildSearchIndexIsolate, payloads);
  }
}
