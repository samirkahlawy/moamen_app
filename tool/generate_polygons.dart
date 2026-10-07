// ignore_for_file: avoid_print
/// This script generates polygon JSON files for each of the 604 Mushaf pages.
/// It uses the `quran` package to determine which ayahs are on each page,
/// and computes line-based polygons based on the standard Madani Mushaf layout
/// (15 lines per page).
///
/// Run with: dart run tool/generate_polygons.dart
library;

import 'dart:convert';
import 'dart:io';
import 'package:quran/quran.dart' as quran;

// ─── Image Constants ─────────────────────────────────────────────────────────
const int imgWidth = 1024;
const int imgHeight = 1656;
const int totalPages = 604;

// ─── Layout Constants (measured from standard Madani Mushaf images 1024x1656) ──
// These define the text area on a "normal" page (pages 3-604).
// Pages 1 & 2 have special centered layouts.

const double normalMarginTop = 116.0; // top of first text line
const double normalMarginBottom = 1560.0; // bottom of last text line
const double normalMarginLeft = 70.0; // left edge of text
const double normalMarginRight = 954.0; // right edge of text

const int linesPerPage = 15;

// Computed line height for normal pages
double get normalLineHeight =>
    (normalMarginBottom - normalMarginTop) / linesPerPage;

// ─── Special page layouts (pages 1 & 2 have centered ornamental frames) ─────
// Page 1 = Al-Fatiha (7 ayahs)
const double page1Top = 400.0;
const double page1Bottom = 1350.0;
const double page1Left = 200.0;
const double page1Right = 824.0;

// Page 2 = beginning of Al-Baqarah (first 5 ayahs typically)
const double page2Top = 400.0;
const double page2Bottom = 1350.0;
const double page2Left = 200.0;
const double page2Right = 824.0;

void main() {
  final outputDir = Directory('assets/data/ayah_polygons');
  if (!outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }

  print('Generating polygon data for $totalPages pages...');
  print('Image dimensions: ${imgWidth}x$imgHeight');
  print('');

  for (int page = 1; page <= totalPages; page++) {
    final pageData = _generatePagePolygons(page);
    final jsonString = const JsonEncoder.withIndent('  ').convert(pageData);
    final file = File('${outputDir.path}/page_$page.json');
    file.writeAsStringSync(jsonString);

    if (page % 50 == 0 || page <= 3 || page == totalPages) {
      final ayahCount = (pageData['ayahs'] as List).length;
      print('  Page $page: $ayahCount ayahs');
    }
  }

  print('');
  print('Done! Generated $totalPages polygon files in ${outputDir.path}/');
}

Map<String, dynamic> _generatePagePolygons(int page) {
  // Get ayah data for this page from the quran package
  final pageDataList = quran.getPageData(page);

  // Collect all (surah, ayah) pairs on this page
  final ayahEntries = <_AyahEntry>[];
  for (final item in pageDataList) {
    final data = item as Map;
    final surahNum = _readInt(data['surah']);
    final startVerse = _readInt(data['start']);
    final endVerse = _readInt(data['end']);

    for (int v = startVerse; v <= endVerse; v++) {
      ayahEntries.add(_AyahEntry(surah: surahNum, ayah: v));
    }
  }

  // Generate polygons based on page type
  List<Map<String, dynamic>> ayahPolygons;

  if (page == 1) {
    ayahPolygons = _generatePage1Polygons(ayahEntries);
  } else if (page == 2) {
    ayahPolygons = _generatePage2Polygons(ayahEntries);
  } else {
    ayahPolygons = _generateNormalPagePolygons(page, ayahEntries);
  }

  return {
    'page': page,
    'width': imgWidth,
    'height': imgHeight,
    'ayahs': ayahPolygons,
  };
}

// ─── Page 1 (Al-Fatiha) - Special centered layout ──────────────────────────
List<Map<String, dynamic>> _generatePage1Polygons(List<_AyahEntry> entries) {
  if (entries.isEmpty) return [];

  // Al-Fatiha has 7 ayahs in a centered ornamental frame
  final lineCount = entries.length;
  final lineH = (page1Bottom - page1Top) / lineCount;

  return entries.asMap().entries.map((e) {
    final idx = e.key;
    final entry = e.value;
    final top = page1Top + idx * lineH;
    final bottom = top + lineH;

    return {
      'surah': entry.surah,
      'ayah': entry.ayah,
      'polygons': [
        [
          {'x': page1Left.round(), 'y': top.round()},
          {'x': page1Right.round(), 'y': top.round()},
          {'x': page1Right.round(), 'y': bottom.round()},
          {'x': page1Left.round(), 'y': bottom.round()},
        ]
      ],
    };
  }).toList();
}

// ─── Page 2 (Beginning of Al-Baqarah) - Special centered layout ────────────
List<Map<String, dynamic>> _generatePage2Polygons(List<_AyahEntry> entries) {
  if (entries.isEmpty) return [];

  final lineCount = entries.length;
  final lineH = (page2Bottom - page2Top) / lineCount;

  return entries.asMap().entries.map((e) {
    final idx = e.key;
    final entry = e.value;
    final top = page2Top + idx * lineH;
    final bottom = top + lineH;

    return {
      'surah': entry.surah,
      'ayah': entry.ayah,
      'polygons': [
        [
          {'x': page2Left.round(), 'y': top.round()},
          {'x': page2Right.round(), 'y': top.round()},
          {'x': page2Right.round(), 'y': bottom.round()},
          {'x': page2Left.round(), 'y': bottom.round()},
        ]
      ],
    };
  }).toList();
}

// ─── Normal Pages (3-604) ──────────────────────────────────────────────────
List<Map<String, dynamic>> _generateNormalPagePolygons(
  int page,
  List<_AyahEntry> entries,
) {
  if (entries.isEmpty) return [];

  // ──────────────────────────────────────────────────────────────────────────
  // Strategy: Distribute the 15 available text lines among the ayahs.
  //
  // We estimate each ayah's text length (using quran.getVerse) and allocate
  // lines proportionally. Short ayahs get at least 1 line. Surah headers
  // (when ayah 1 of a surah appears) consume an extra line for the banner.
  // ──────────────────────────────────────────────────────────────────────────

  // Count how many lines are consumed by surah headers on this page
  int headerLines = 0;
  for (final entry in entries) {
    if (entry.ayah == 1 && entry.surah != 1) {
      // Surah header takes ~1 line (banner) + basmala may share with text
      headerLines += 1;
      // Basmala for surahs other than 1 and 9
      if (entry.surah != 9) {
        headerLines += 1;
      }
    }
  }

  final availableLines = linesPerPage - headerLines;
  if (availableLines <= 0) {
    // Fallback: just evenly divide
    return _evenlyDistribute(entries, linesPerPage);
  }

  // Get text lengths for proportional allocation
  final textLengths = <int>[];
  for (final entry in entries) {
    try {
      final text = quran.getVerse(entry.surah, entry.ayah);
      textLengths.add(text.length);
    } catch (_) {
      textLengths.add(40); // default estimate
    }
  }

  final totalChars = textLengths.fold<int>(0, (sum, len) => sum + len);
  if (totalChars == 0) {
    return _evenlyDistribute(entries, linesPerPage);
  }

  // Allocate lines proportionally (minimum 1 line per ayah)
  final allocatedLines = List<int>.filled(entries.length, 1);
  var remainingLines = availableLines - entries.length; // after giving 1 to each

  if (remainingLines > 0) {
    // Distribute remaining lines proportionally by text length
    final proportions = textLengths.map((len) => len / totalChars).toList();

    for (int i = 0; i < entries.length && remainingLines > 0; i++) {
      final extra = (proportions[i] * (availableLines - entries.length)).round();
      final clampedExtra = extra.clamp(0, remainingLines);
      allocatedLines[i] += clampedExtra;
      remainingLines -= clampedExtra;
    }

    // If there are still remaining lines, distribute from the longest ayahs
    while (remainingLines > 0) {
      int maxIdx = 0;
      double maxRatio = 0;
      for (int i = 0; i < entries.length; i++) {
        final ratio = textLengths[i] / allocatedLines[i];
        if (ratio > maxRatio) {
          maxRatio = ratio;
          maxIdx = i;
        }
      }
      allocatedLines[maxIdx]++;
      remainingLines--;
    }
  }

  // Build polygons line by line
  final result = <Map<String, dynamic>>[];
  double currentY = normalMarginTop;
  final lineH = normalLineHeight;

  for (int i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final polygons = <List<Map<String, int>>>[];

    // If this is the first ayah of a surah (not surah 1), add header space
    if (entry.ayah == 1 && entry.surah != 1) {
      // Surah header banner line
      currentY += lineH;
      // Basmala line (except surah 9)
      if (entry.surah != 9) {
        currentY += lineH;
      }
    }

    // The ayah occupies 'allocatedLines[i]' lines
    final ayahTop = currentY;
    final ayahLines = allocatedLines[i];

    // Create one polygon per line for this ayah (for better hit precision)
    for (int lineIdx = 0; lineIdx < ayahLines; lineIdx++) {
      final lineTop = (ayahTop + lineIdx * lineH).round();
      final lineBottom = (ayahTop + (lineIdx + 1) * lineH).round();

      polygons.add([
        {'x': normalMarginLeft.round(), 'y': lineTop},
        {'x': normalMarginRight.round(), 'y': lineTop},
        {'x': normalMarginRight.round(), 'y': lineBottom},
        {'x': normalMarginLeft.round(), 'y': lineBottom},
      ]);
    }

    currentY = ayahTop + ayahLines * lineH;

    result.add({
      'surah': entry.surah,
      'ayah': entry.ayah,
      'polygons': polygons,
    });
  }

  return result;
}

List<Map<String, dynamic>> _evenlyDistribute(
  List<_AyahEntry> entries,
  int totalLines,
) {
  if (entries.isEmpty) return [];

  final linesPerAyah = totalLines / entries.length;
  final result = <Map<String, dynamic>>[];

  for (int i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final top = normalMarginTop + i * linesPerAyah * normalLineHeight;
    final bottom = normalMarginTop + (i + 1) * linesPerAyah * normalLineHeight;

    result.add({
      'surah': entry.surah,
      'ayah': entry.ayah,
      'polygons': [
        [
          {'x': normalMarginLeft.round(), 'y': top.round()},
          {'x': normalMarginRight.round(), 'y': top.round()},
          {'x': normalMarginRight.round(), 'y': bottom.round()},
          {'x': normalMarginLeft.round(), 'y': bottom.round()},
        ]
      ],
    });
  }

  return result;
}

int _readInt(Object? value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class _AyahEntry {
  final int surah;
  final int ayah;
  const _AyahEntry({required this.surah, required this.ayah});
}
