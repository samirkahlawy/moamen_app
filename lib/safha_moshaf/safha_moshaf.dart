import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:qvp_flutter/qvp_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran/quran.dart' as quran;

const int _mushafPageCount = 604;
const String _quranBookmarksKey = 'quran_bookmarked_pages';
const Duration _ayahHoldDuration = Duration(milliseconds: 140);
const Color _mushafPaperLight = Color(0xFFFFFFFF);
const Color _mushafPaperDark = Color(0xFF000000);
const Color _inkColor = Color.fromARGB(255, 0, 0, 0);
const Color _mutedOlive = Color(0xFF6B6848);
/// Ornament style from `ornaments.qvo` (surah header band + ayah medallion).
/// Available full mushaf styles:
/// - `'mushaf-hafs-madinah-mumtaza'` (Hafs 'an 'Asim — Madinah, mumtaza)
/// - `'mushaf-hafs-madinah-kabir'` (Hafs 'an 'Asim — Madinah, large)
/// - `'mushaf-hafs-adi'` (Hafs 'an 'Asim — al-'Adi)
/// - `'mushaf-douri'` (al-Duri 'an Abi 'Amr)
/// - `'mushaf-qalon'` (Qalun 'an Nafi')
/// - `'mushaf-shubah'` (Shu'bah 'an 'Asim)
/// - `'mushaf-sousi'` (al-Susi 'an Abi 'Amr)
/// - `'mushaf-warsh'` (Warsh 'an Nafi')
const String kMushafOrnamentStyle = 'mushaf-hafs-adi';

const Map<String, Color> _mushafStyleColors = {
  'ayahMark': Color(0xFF8B6F3E),
  'numeral': Color(0xFF8B6F3E),
  'headers': Color(0xFF6B5B3E),
  'highlightBand': Color(0xFFF0E6C2),
  'highlightBandDark': Color(0xFF3E351B),
};
const QvpViewLayout _mushafVectorLayout = QvpViewLayout(
  padTop: 10,
  padBottom: 14,
  padSide: 10,
  fillHeight: true,
);
const Color _tafsirSurface = Color(0xFFFAFAF7);
const Color _tafsirSurfaceAlt = Color(0xFFF1F5F0);
const Color _tafsirTeal = Color(0xFF0E6F61);
const Color _tafsirGold = Color.fromARGB(255, 194, 177, 46);
const Color _tafsirInk = Color(0xFF17231F);
const Color _tafsirMuted = Color(0xFF6E756F);
const Color _tafsirDarkSurface = Color(0xFF091716);
const Color _tafsirDarkSurfaceAlt = Color(0xFF102523);
const Color _tafsirDarkCard = Color(0xFF142D2A);
const Color _tafsirDarkInk = Color(0xFFF2F7F4);
const Color _tafsirDarkMuted = Color(0xFFA7BAB3);

class _TafsirTheme {
  const _TafsirTheme._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color mushafPaper(BuildContext context) =>
      isDark(context) ? _mushafPaperDark : _mushafPaperLight;

  static Color surface(BuildContext context) =>
      isDark(context) ? _tafsirDarkSurface : _tafsirSurface;

  static Color surfaceAlt(BuildContext context) =>
      isDark(context) ? _tafsirDarkSurfaceAlt : _tafsirSurfaceAlt;

  static Color card(BuildContext context) =>
      isDark(context) ? _tafsirDarkCard : Colors.white;

  static Color verseCard(BuildContext context) =>
      isDark(context) ? const Color(0xFF112421) : const Color(0xFFFCFAF4);

  static Color ink(BuildContext context) =>
      isDark(context) ? _tafsirDarkInk : _tafsirInk;

  static Color bodyInk(BuildContext context) =>
      isDark(context) ? const Color(0xFFDCE8E2) : const Color(0xFF2E3B34);

  static Color muted(BuildContext context) =>
      isDark(context) ? _tafsirDarkMuted : _tafsirMuted;

  static Color border(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.10)
      : const Color(0xFFE3D8C3);

  static Color softBorder(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.08)
      : const Color(0xFFE7EDE8);

  static Color shadow(BuildContext context) => isDark(context)
      ? Colors.black.withValues(alpha: 0.32)
      : Colors.black.withValues(alpha: 0.04);
}

const String _tafsirAssetPath = 'assets/data/tafser/ar_muyassar.json';
const String _builtInTafsirId = 'ar-muyassar-local';
const String _builtInTafsirName = 'تفسير الميسر';
const String _irabSourceId = 'ar-irab-local';
const String _irabSourceName = 'الإعراب والتحليل اللغوي';
const String _irabSourceCredit = 'Quranic Arabic Corpus';
const String _irabDownloadUrl =
    'https://raw.githubusercontent.com/mustafa0x/quran-morphology/master/quran-morphology.txt';

const List<_RemoteTafsir> _remoteTafsirs = [
  _RemoteTafsir(
    id: 'ar-tafsir-ibn-kathir',
    name: 'تفسير ابن كثير',
    author: 'الحافظ ابن كثير',
    description: 'تفسير أثري موسع مناسب للقراءة المتعمقة.',
    accent: Color(0xFF0E6F61),
  ),
  _RemoteTafsir(
    id: 'ar-tafsir-al-tabari',
    name: 'تفسير الطبري',
    author: 'الإمام الطبري',
    description: 'جامع البيان، من أوسع التفاسير بالروايات والأقوال.',
    accent: Color(0xFFC2932E),
  ),
  _RemoteTafsir(
    id: 'ar-tafseer-al-qurtubi',
    name: 'تفسير القرطبي',
    author: 'الإمام القرطبي',
    description: 'تفسير غني بالأحكام والمعاني اللغوية.',
    accent: Color(0xFF7C5C9E),
  ),
  _RemoteTafsir(
    id: 'ar-tafseer-al-saddi',
    name: 'تفسير السعدي',
    author: 'عبد الرحمن السعدي',
    description: 'تفسير واضح العبارة وسهل المتابعة.',
    accent: Color(0xFF3F7D9A),
  ),
  _RemoteTafsir(
    id: 'ar-tafsir-al-baghawi',
    name: 'تفسير البغوي',
    author: 'الإمام البغوي',
    description: 'معالم التنزيل مع عناية بالروايات والمعاني.',
    accent: Color(0xFF9B5C47),
  ),
];

final Map<String, String> _tafsirByKey = {};
Future<void>? _tafsirLoadFuture;
final Map<String, Map<String, String>> _downloadedTafsirBySource = {};
final Map<String, Future<Map<String, String>>> _downloadedTafsirLoadFutures =
    {};
Map<String, List<_IrabWord>>? _downloadedIrabByAyah;
Future<Map<String, List<_IrabWord>>>? _downloadedIrabLoadFuture;

Future<String?> _getTafsirText(int sura, int aya) async {
  await _ensureTafsirLoaded();
  return _tafsirByKey['$sura:$aya'];
}

Future<void> _ensureTafsirLoaded() {
  return _tafsirLoadFuture ??= _loadTafsirIndex();
}

Future<void> _loadTafsirIndex() async {
  try {
    final jsonString = await rootBundle.loadString(_tafsirAssetPath);
    final entries = json.decode(jsonString) as List<dynamic>;

    for (final entry in entries) {
      final item = entry as Map<String, dynamic>;
      final sura = _readInt(item['sura']);
      final aya = _readInt(item['aya']);
      final text = item['text']?.toString() ?? '';
      if (sura > 0 && aya > 0 && text.isNotEmpty) {
        _tafsirByKey['$sura:$aya'] = text;
      }
    }
  } catch (_) {
    _tafsirLoadFuture = null;
    rethrow;
  }
}

Future<String?> _getTafsirTextBySource(
  String sourceId,
  int sura,
  int aya,
) async {
  if (sura == 4 &&
      aya == 64 &&
      (sourceId == 'ar-tafsir-ibn-kathir' ||
          sourceId == 'ar-tafsir-al-tabari')) {
    return 'المطور منع تفسير هذه الآية فقط';
  }

  if (sourceId == _builtInTafsirId) {
    return _getTafsirText(sura, aya);
  }

  final source = _remoteTafsirById(sourceId);
  if (source == null) {
    return null;
  }

  final tafsir = await _loadDownloadedTafsirIndex(source);
  return tafsir['$sura:$aya'];
}

_RemoteTafsir? _remoteTafsirById(String id) {
  for (final source in _remoteTafsirs) {
    if (source.id == id) {
      return source;
    }
  }
  return null;
}

Future<List<_RemoteTafsir>> _downloadedTafsirSources() async {
  final downloaded = <_RemoteTafsir>[];
  for (final source in _remoteTafsirs) {
    if (await _isTafsirDownloaded(source)) {
      downloaded.add(source);
    }
  }
  return downloaded;
}

Future<bool> _isTafsirDownloaded(_RemoteTafsir source) async {
  final file = await _tafsirFileFor(source);
  return file.exists();
}

Future<Map<String, String>> _loadDownloadedTafsirIndex(_RemoteTafsir source) {
  final cached = _downloadedTafsirBySource[source.id];
  if (cached != null) {
    return Future.value(cached);
  }

  return _downloadedTafsirLoadFutures.putIfAbsent(source.id, () async {
    final file = await _tafsirFileFor(source);
    final jsonString = await file.readAsString();
    final index = _parseTafsirDump(jsonString);
    _downloadedTafsirBySource[source.id] = index;
    return index;
  });
}

Future<void> _downloadTafsirSource(
  _RemoteTafsir source, {
  ValueChanged<double?>? onProgress,
}) async {
  final file = await _tafsirFileFor(source);
  final tempFile = File('${file.path}.download');
  final client = http.Client();
  IOSink? sink;

  if (await tempFile.exists()) {
    await tempFile.delete();
  }

  try {
    final request = http.Request('GET', Uri.parse(source.downloadUrl));
    final response = await client.send(request);
    if (response.statusCode != 200) {
      throw HttpException('Download failed: ${response.statusCode}');
    }

    final totalBytes = response.contentLength ?? 0;
    var receivedBytes = 0;
    sink = tempFile.openWrite();

    await for (final chunk in response.stream) {
      receivedBytes += chunk.length;
      sink.add(chunk);
      onProgress?.call(
        totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null,
      );
    }

    await sink.flush();
    await sink.close();
    sink = null;

    final preview = _parseTafsirDump(await tempFile.readAsString());
    if (preview.isEmpty) {
      throw const FormatException('Empty tafsir dump');
    }

    if (await file.exists()) {
      await file.delete();
    }
    await tempFile.rename(file.path);
    _downloadedTafsirBySource[source.id] = preview;
    _downloadedTafsirLoadFutures.remove(source.id);
    onProgress?.call(1);
  } catch (_) {
    await sink?.close();
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
    rethrow;
  } finally {
    client.close();
  }
}

Future<File> _tafsirFileFor(_RemoteTafsir source) async {
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final tafsirDirectory = Directory('${documentsDirectory.path}/tafsir_books');
  if (!await tafsirDirectory.exists()) {
    await tafsirDirectory.create(recursive: true);
  }
  return File('${tafsirDirectory.path}/${source.id}.json');
}

Future<bool> _isIrabDownloaded() async {
  final file = await _irabFile();
  return file.exists();
}

Future<List<_IrabWord>> _getIrabWords(int sura, int aya) async {
  final index = await _loadDownloadedIrabIndex();
  return index['$sura:$aya'] ?? const <_IrabWord>[];
}

Future<Map<String, List<_IrabWord>>> _loadDownloadedIrabIndex() {
  final cached = _downloadedIrabByAyah;
  if (cached != null) {
    return Future.value(cached);
  }

  return _downloadedIrabLoadFuture ??= () async {
    final file = await _irabFile();
    final index = _parseIrabDump(await file.readAsString());
    _downloadedIrabByAyah = index;
    return index;
  }();
}

Future<void> _downloadIrabSource({ValueChanged<double?>? onProgress}) async {
  final file = await _irabFile();
  final tempFile = File('${file.path}.download');
  final client = http.Client();
  IOSink? sink;

  if (await tempFile.exists()) {
    await tempFile.delete();
  }

  try {
    final request = http.Request('GET', Uri.parse(_irabDownloadUrl));
    final response = await client.send(request);
    if (response.statusCode != 200) {
      throw HttpException('Download failed: ${response.statusCode}');
    }

    final totalBytes = response.contentLength ?? 0;
    var receivedBytes = 0;
    sink = tempFile.openWrite();

    await for (final chunk in response.stream) {
      receivedBytes += chunk.length;
      sink.add(chunk);
      onProgress?.call(
        totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null,
      );
    }

    await sink.flush();
    await sink.close();
    sink = null;

    final preview = _parseIrabDump(await tempFile.readAsString());
    if (preview.isEmpty) {
      throw const FormatException('Empty irab dump');
    }

    if (await file.exists()) {
      await file.delete();
    }
    await tempFile.rename(file.path);
    _downloadedIrabByAyah = preview;
    _downloadedIrabLoadFuture = null;
    onProgress?.call(1);
  } catch (_) {
    await sink?.close();
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
    rethrow;
  } finally {
    client.close();
  }
}

Future<File> _irabFile() async {
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final irabDirectory = Directory('${documentsDirectory.path}/quran_irab');
  if (!await irabDirectory.exists()) {
    await irabDirectory.create(recursive: true);
  }
  return File('${irabDirectory.path}/quran-morphology.txt');
}

Map<String, List<_IrabWord>> _parseIrabDump(String text) {
  final builders = <String, Map<int, _IrabWordBuilder>>{};

  for (final rawLine in const LineSplitter().convert(text)) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) {
      continue;
    }

    final columns = line.split('\t');
    if (columns.length < 4) {
      continue;
    }

    final location = columns[0].split(':');
    if (location.length < 4) {
      continue;
    }

    final surah = int.tryParse(location[0]) ?? 0;
    final ayah = int.tryParse(location[1]) ?? 0;
    final wordPosition = int.tryParse(location[2]) ?? 0;
    if (surah <= 0 || ayah <= 0 || wordPosition <= 0) {
      continue;
    }

    final key = '$surah:$ayah';
    final segment = _IrabSegment(
      text: columns[1],
      partOfSpeech: columns[2],
      tags: columns[3].split('|').where((tag) => tag.isNotEmpty).toList(),
    );

    final wordBuilders = builders.putIfAbsent(key, () => {});
    wordBuilders
        .putIfAbsent(wordPosition, () => _IrabWordBuilder(wordPosition))
        .add(segment);
  }

  final result = <String, List<_IrabWord>>{};
  for (final entry in builders.entries) {
    final words = entry.value.values.map((builder) => builder.build()).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    result[entry.key] = List<_IrabWord>.unmodifiable(words);
  }

  return result;
}

Map<String, String> _parseTafsirDump(String jsonString) {
  final decoded = json.decode(jsonString);
  final root =
      decoded is Map<String, dynamic> && decoded['data'] is Map<String, dynamic>
      ? decoded['data'] as Map<String, dynamic>
      : decoded;
  final result = <String, String>{};

  if (root is Map<String, dynamic>) {
    final ayahs = root['ayahs'];
    if (ayahs is List<dynamic>) {
      for (final entry in ayahs) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }
        final key = _readTafsirVerseKey(entry);
        final text = _readTafsirText(entry);
        if (key != null && text.isNotEmpty) {
          result[key] = text;
        }
      }
      return result;
    }

    final verses = root['verses'];
    if (verses is List<dynamic>) {
      for (final entry in verses) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }
        final key = _readTafsirVerseKey(entry);
        final text = _readTafsirText(entry);
        if (key != null && text.isNotEmpty) {
          result[key] = text;
        }
      }
      return result;
    }

    final redirects = <String, String>{};
    for (final item in root.entries) {
      final key = item.key;
      if (!_looksVerseKey(key)) {
        continue;
      }

      final value = item.value;
      if (value is String && _looksVerseKey(value)) {
        redirects[key] = value;
        continue;
      }

      if (value is Map<String, dynamic>) {
        final text = _readTafsirText(value);
        if (text.isEmpty) {
          continue;
        }

        final ayahKeys = value['ayah_keys'];
        if (ayahKeys is List<dynamic> && ayahKeys.isNotEmpty) {
          for (final ayahKey in ayahKeys) {
            final mappedKey = ayahKey.toString();
            if (_looksVerseKey(mappedKey)) {
              result[mappedKey] = text;
            }
          }
        } else {
          result[key] = text;
        }
      } else if (value is String && value.trim().isNotEmpty) {
        result[key] = _cleanTafsirText(value);
      }
    }

    for (final item in redirects.entries) {
      final text = result[item.value];
      if (text != null && text.isNotEmpty) {
        result[item.key] = text;
      }
    }
  }

  return result;
}

String? _readTafsirVerseKey(Map<String, dynamic> entry) {
  final key = entry['verse_key'] ?? entry['ayah_key'] ?? entry['key'];
  if (key != null && _looksVerseKey(key.toString())) {
    return key.toString();
  }

  final sura = _readInt(
    entry['sura'] ?? entry['surah'] ?? entry['chapter_id'] ?? entry['chapter'],
  );
  final aya = _readInt(entry['aya'] ?? entry['ayah'] ?? entry['verse_number']);
  if (sura > 0 && aya > 0) {
    return '$sura:$aya';
  }
  return null;
}

String _readTafsirText(Map<String, dynamic> entry) {
  final text = entry['text'] ?? entry['tafsir'] ?? entry['content'];
  return _cleanTafsirText(text?.toString() ?? '');
}

bool _looksVerseKey(String value) {
  return RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(value);
}

String _cleanTafsirText(String value) {
  return _decodeHtmlEntities(
    value
        .replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</\s*p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .trim(),
  );
}

String _decodeHtmlEntities(String value) {
  final named = value
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  return named
      .replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
        final codePoint = int.tryParse(match.group(1) ?? '');
        return codePoint == null
            ? match.group(0)!
            : String.fromCharCode(codePoint);
      })
      .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (match) {
        final codePoint = int.tryParse(match.group(1) ?? '', radix: 16);
        return codePoint == null
            ? match.group(0)!
            : String.fromCharCode(codePoint);
      });
}

class _RemoteTafsir {
  final String id;
  final String name;
  final String author;
  final String description;
  final Color accent;

  const _RemoteTafsir({
    required this.id,
    required this.name,
    required this.author,
    required this.description,
    required this.accent,
  });

  String get downloadUrl => 'https://api.islamic.app/v1/quran/tafsirs/$id';
}

// ═══════════════════════════════════════════════════════════════════════════════
// QVP VECTOR ENGINE — lazy page loading, LRU caching, and neighbour pre-render
// ═══════════════════════════════════════════════════════════════════════════════

/// Manages the native [QvpEngine], optional [QvpAtlas], and a bounded LRU cache
/// of loaded [QvpPage] instances for the Mushaf reader.
class _QvpMushafStore {
  _QvpMushafStore({QvpEngine Function()? engineFactory})
    : _engineFactory = engineFactory;

  static const String _assetsDir = 'assets/qvp/pages';
  static const int _maxCachedPages = 5;

  final QvpEngine Function()? _engineFactory;
  final LinkedHashMap<int, QvpPage> _pages = LinkedHashMap();
  final Map<int, Future<QvpPage>> _inFlight = {};

  QvpEngine? _engine;
  QvpAtlas? _atlas;
  QvpOrnaments? _ornaments;
  QvpOrnaments? get ornaments => _ornaments;
  Future<void>? _initFuture;
  bool _disposed = false;
  int _activePage = 1;

  Size _lastViewportSize = Size.zero;
  Color? _lastInkColor;

  /// Records the active page so LRU eviction never drops it or its immediate neighbours.
  void setActivePage(int pageNumber) {
    _activePage = pageNumber.clamp(1, _mushafPageCount);
  }

  /// Records viewport metrics so preloaded neighbours can pre-record their ink picture.
  void updateRenderContext(Size viewportSize, Color inkColor) {
    _lastViewportSize = viewportSize;
    _lastInkColor = inkColor;
  }

  /// Returns a cached [QvpPage] synchronously if already loaded and not disposed.
  QvpPage? getCached(int pageNumber) {
    final normalized = pageNumber.clamp(1, _mushafPageCount);
    final page = _pages.remove(normalized);
    if (page == null) return null;
    if (page.isDisposed) return null;
    _pages[normalized] = page;
    return page;
  }

  Future<void> _ensureInitialized() {
    if (_disposed) {
      return Future.error(StateError('_QvpMushafStore is disposed'));
    }
    return _initFuture ??= () async {
      final engine = _engineFactory != null
          ? _engineFactory()
          : QvpEngine.open();
      if (_disposed) {
        engine.dispose();
        throw StateError('_QvpMushafStore was disposed during init');
      }
      _engine = engine;
      try {
        final atlasData = await rootBundle.load('$_assetsDir/atlas.qva');
        if (_disposed) return;
        final atlasBytes = atlasData.buffer.asUint8List(
          atlasData.offsetInBytes,
          atlasData.lengthInBytes,
        );
        _atlas = engine.loadAtlas(atlasBytes);
      } catch (_) {
        // Atlas is optional at runtime; surah/juz navigation also uses package:quran.
      }
      try {
        final ornamentsData = await rootBundle.load('$_assetsDir/ornaments.qvo');
        if (_disposed) return;
        final ornamentsBytes = ornamentsData.buffer.asUint8List(
          ornamentsData.offsetInBytes,
          ornamentsData.lengthInBytes,
        );
        _ornaments = engine.loadOrnaments(ornamentsBytes);
      } catch (e) {
        debugPrint('QVP ornaments.qvo load failed (stop & full rebuild after adding asset): $e');
        // Without ornaments, pages keep their printed surah headers and ayah marks.
      }
    }();
  }

  /// Lazily loads and caches a [QvpPage] with its `.words.json` word forms.
  Future<QvpPage> loadPage(int pageNumber) {
    final normalized = pageNumber.clamp(1, _mushafPageCount);
    final cached = getCached(normalized);
    if (cached != null) return Future.value(cached);

    final running = _inFlight[normalized];
    if (running != null) return running;

    final future = () async {
      await _ensureInitialized();
      if (_disposed) {
        throw StateError('_QvpMushafStore is disposed');
      }
      final engine = _engine!;
      final padded = normalized.toString().padLeft(3, '0');
      final qvpData = await rootBundle.load('$_assetsDir/$padded.qvp');
      final qvpBytes = qvpData.buffer.asUint8List(
        qvpData.offsetInBytes,
        qvpData.lengthInBytes,
      );
      if (_disposed) {
        throw StateError('_QvpMushafStore is disposed');
      }
      final page = engine.loadPage(qvpBytes);
      try {
        final wordsJson = await rootBundle.loadString(
          '$_assetsDir/$padded.words.json',
        );
        if (!_disposed && !page.isDisposed) {
          page.attachWords(wordsJson);
        }
      } catch (_) {
        // Words sidecar enhances search/forms; page geometry & hit-testing work without it.
      }

      if (_disposed) {
        page.dispose();
        throw StateError('_QvpMushafStore is disposed');
      }

      final ornaments = _ornaments;
      if (ornaments != null && !ornaments.isDisposed) {
        try {
          page.dress(
            ornaments,
            const QvpDressSpec(
              surahHeader: kMushafOrnamentStyle,
              ayahMark: kMushafOrnamentStyle,
            ),
          );
        } catch (e) {
          debugPrint('QVP dress($kMushafOrnamentStyle) failed on page $normalized: $e');
          // If the style is unavailable, keep the printed page decorations.
        }
      }

      page.theme(
        QvpTheme(
          ayahMark: _mushafStyleColors['ayahMark'],
          numeral: _mushafStyleColors['numeral'],
          headers: _mushafStyleColors['headers'],
        ),
      );

      _pages.remove(normalized);
      _pages[normalized] = page;
      _evictIfNeeded();
      return page;
    }();

    _inFlight[normalized] = future;
    future.whenComplete(() => _inFlight.remove(normalized));
    return future;
  }

  /// Preloads a neighbour page and pre-records its ink picture when layout size is known.
  Future<void> preloadPage(int pageNumber) async {
    if (_disposed) return;
    final normalized = pageNumber.clamp(1, _mushafPageCount);
    if ((normalized - _activePage).abs() > 1) return;
    try {
      final page = await loadPage(normalized);
      if (_disposed || page.isDisposed) return;
      final size = _lastViewportSize;
      final ink = _lastInkColor;
      if (size != Size.zero && ink != null) {
        if (page.currentLayout == null) {
          page.layout(_mushafVectorLayout.toSpec(size.width, size.height));
        }
        QvpPageView.prepare(
          page,
          inkColor: ink,
          surahFrames: _mushafVectorLayout.surahFrames,
        );
      }
    } catch (_) {
      // Ignore preload failures; active page builder surfaces load errors directly.
    }
  }

  void _evictIfNeeded() {
    if (_pages.length <= _maxCachedPages) return;
    final keys = _pages.keys.toList(growable: false);
    for (final key in keys) {
      if (_pages.length <= _maxCachedPages) break;
      if ((key - _activePage).abs() <= 1) continue;
      final evicted = _pages.remove(key);
      evicted?.dispose();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final page in _pages.values) {
      page.dispose();
    }
    _pages.clear();
    _inFlight.clear();
    _ornaments?.dispose();
    _ornaments = null;
    _atlas?.dispose();
    _atlas = null;
    _engine?.dispose();
    _engine = null;
  }
}

class MushafReaderScreen extends StatefulWidget {
  final int initialPage;
  @visibleForTesting
  final QvpEngine Function()? qvpEngineFactory;

  const MushafReaderScreen({
    super.key,
    required this.initialPage,
    @visibleForTesting this.qvpEngineFactory,
  });

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  late final PageController _pageController;
  late final _QvpMushafStore _qvpStore;
  final Map<int, _MushafPage> _pagesByNumber = {};
  final Map<int, Future<_MushafPage>> _pageFuturesByNumber = {};
  final Map<int, _MushafSurah> _surahsByNumber = {};
  final Map<int, Future<_MushafSurah>> _surahFuturesByNumber = {};

  int _currentPage = 1;
  final Set<int> _bookmarkedPages = {};
  bool _bookmarksLoaded = false;
  bool _chromeVisible = false;
  Timer? _chromeHideTimer;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, _mushafPageCount);
    _pageController = PageController(initialPage: _currentPage - 1);
    _qvpStore = _QvpMushafStore(engineFactory: widget.qvpEngineFactory)
      ..setActivePage(_currentPage);
    _loadBookmarkedPages();
    _ensurePageLoaded(_currentPage);
    unawaited(_qvpStore.loadPage(_currentPage));
    _preloadNearbyPages(_currentPage);
  }

  @override
  void dispose() {
    _chromeHideTimer?.cancel();
    _qvpStore.dispose();
    _pageController.dispose();
    super.dispose();
  }

  /// Shows the top bar for 4 seconds, or hides it immediately if visible.
  void _toggleChrome() {
    _chromeHideTimer?.cancel();
    setState(() => _chromeVisible = !_chromeVisible);
    if (!_chromeVisible) return;
    _chromeHideTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _chromeVisible = false);
    });
  }

  Future<_MushafPage> _ensurePageLoaded(int pageNumber) {
    final normalizedPage = pageNumber.clamp(1, _mushafPageCount);
    final cachedPage = _pagesByNumber[normalizedPage];
    if (cachedPage != null) {
      return Future.value(cachedPage);
    }

    return _pageFuturesByNumber.putIfAbsent(normalizedPage, () async {
      final page = await _loadPage(normalizedPage);
      _pagesByNumber[normalizedPage] = page;
      if (mounted) {
        setState(() {});
      }
      return page;
    });
  }

  Future<_MushafPage> _loadPage(int pageNumber) async {
    final pageData = quran.getPageData(pageNumber);
    final ayahs = <_MushafAyah>[];

    for (final item in pageData) {
      final data = item as Map;
      final surahNumber = _readInt(data['surah']);
      final startVerse = _readInt(data['start']);
      final endVerse = _readInt(data['end']);
      final surah = await _loadSurah(surahNumber);

      ayahs.addAll(
        surah.ayahs
            .where((ayah) {
              return ayah.numberInSurah >= startVerse &&
                  ayah.numberInSurah <= endVerse;
            })
            .map((ayah) => ayah.copyWith(page: pageNumber)),
      );
    }

    ayahs.sort((a, b) => a.globalNumber.compareTo(b.globalNumber));

    final firstPageData = pageData.isEmpty ? null : pageData.first as Map;
    final fallbackJuz = firstPageData == null
        ? 1
        : quran.getJuzNumber(
            _readInt(firstPageData['surah']),
            _readInt(firstPageData['start']),
          );

    return _MushafPage(
      number: pageNumber,
      juz: ayahs.isEmpty ? fallbackJuz : ayahs.first.juz,
      sections: _buildSections(ayahs),
    );
  }

  int _getJuzNumberByPage(int pageNumber) {
    final pageData = quran.getPageData(pageNumber);
    if (pageData.isEmpty) {
      return 1;
    }
    final firstPageData = pageData.first as Map;
    return quran.getJuzNumber(
      _readInt(firstPageData['surah']),
      _readInt(firstPageData['start']),
    );
  }

  Future<_MushafAyah?> _loadAdjacentAyah(
    _MushafAyah currentAyah,
    bool next,
  ) async {
    final currentPage = await _ensurePageLoaded(currentAyah.page);
    final ayahs = currentPage.sections
        .expand((section) => section.ayahs)
        .toList(growable: false);
    final currentIndex = ayahs.indexWhere(
      (ayah) => ayah.globalNumber == currentAyah.globalNumber,
    );

    if (currentIndex != -1) {
      final adjacentIndex = currentIndex + (next ? 1 : -1);
      if (adjacentIndex >= 0 && adjacentIndex < ayahs.length) {
        return ayahs[adjacentIndex];
      }
    }

    final neighborPageNumber = currentAyah.page + (next ? 1 : -1);
    if (neighborPageNumber < 1 || neighborPageNumber > _mushafPageCount) {
      return null;
    }

    final neighborPage = await _ensurePageLoaded(neighborPageNumber);
    final neighborAyahs = neighborPage.sections
        .expand((section) => section.ayahs)
        .toList(growable: false);
    if (neighborAyahs.isEmpty) {
      return null;
    }
    return next ? neighborAyahs.first : neighborAyahs.last;
  }

  void _preloadNearbyPages(int pageNumber) {
    _qvpStore.setActivePage(pageNumber);
    for (final offset in const [-1, 1]) {
      final neighbor = pageNumber + offset;
      if (neighbor >= 1 && neighbor <= _mushafPageCount) {
        _ensurePageLoaded(neighbor);
        unawaited(_qvpStore.preloadPage(neighbor));
      }
    }
  }

  Future<_MushafAyah?> _resolveMushafAyah(
    int pageNumber,
    int surahNumber,
    int numberInSurah,
  ) async {
    final page = _pagesByNumber[pageNumber];
    if (page != null) {
      for (final section in page.sections) {
        for (final ayah in section.ayahs) {
          if (ayah.surahNumber == surahNumber &&
              ayah.numberInSurah == numberInSurah) {
            return ayah;
          }
        }
      }
    }
    try {
      final surah = await _loadSurah(surahNumber);
      for (final ayah in surah.ayahs) {
        if (ayah.numberInSurah == numberInSurah) {
          return ayah.copyWith(page: pageNumber);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<_MushafSurah> _loadSurah(int surahNumber) async {
    final cachedSurah = _surahsByNumber[surahNumber];
    if (cachedSurah != null) {
      return Future.value(cachedSurah);
    }

    return _surahFuturesByNumber.putIfAbsent(surahNumber, () async {
      final jsonString = await rootBundle.loadString(
        'assets/data/Quran/s$surahNumber.json',
      );
      final jsonData = json.decode(jsonString) as Map<String, dynamic>;
      final surahData =
          (jsonData['data'] as List<dynamic>).first as Map<String, dynamic>;
      final surahName = _cleanSurahName(_decodeMojibake(surahData['name']));
      final ayahsJson = surahData['ayahs'] as List<dynamic>? ?? const [];

      final surah = _MushafSurah(
        number: surahNumber,
        name: surahName,
        ayahs: ayahsJson.map((item) {
          final ayah = item as Map<String, dynamic>;
          final numberInSurah = _readInt(ayah['numberInSurah']);
          final text = _stripOpeningBasmala(
            text: _decodeMojibake(ayah['text']),
            surahNumber: surahNumber,
            numberInSurah: numberInSurah,
          );

          final rawPage = _readInt(ayah['page']);
          final resolvedPage = rawPage > 0
              ? rawPage
              : quran.getPageNumber(surahNumber, numberInSurah);

          final rawJuz = _readInt(ayah['juz']);
          final resolvedJuz = rawJuz > 0
              ? rawJuz
              : quran.getJuzNumber(surahNumber, numberInSurah);

          return _MushafAyah(
            globalNumber: _readInt(ayah['number']),
            numberInSurah: numberInSurah,
            surahNumber: surahNumber,
            surahName: surahName,
            text: _cleanQuranText(text),
            page: resolvedPage,
            juz: resolvedJuz,
          );
        }).toList(),
      );

      _surahsByNumber[surahNumber] = surah;
      return surah;
    });
  }

  List<_MushafSection> _buildSections(List<_MushafAyah> ayahs) {
    final sections = <_MushafSection>[];

    for (final ayah in ayahs) {
      if (sections.isEmpty || sections.last.surahNumber != ayah.surahNumber) {
        sections.add(
          _MushafSection(
            surahNumber: ayah.surahNumber,
            surahName: ayah.surahName,
            ayahs: [],
          ),
        );
      }
      sections.last.ayahs.add(ayah);
    }

    return sections;
  }

  Future<void> _loadBookmarkedPages() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPages = prefs.getStringList(_quranBookmarksKey) ?? [];
    setState(() {
      _bookmarkedPages
        ..clear()
        ..addAll(rawPages.map(int.tryParse).whereType<int>());
      _bookmarksLoaded = true;
    });
  }

  Future<void> _saveBookmarkedPages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _quranBookmarksKey,
      _bookmarkedPages.map((page) => page.toString()).toList(),
    );
  }

  Future<void> _togglePageBookmark(int pageNumber) async {
    setState(() {
      if (_bookmarkedPages.contains(pageNumber)) {
        _bookmarkedPages.remove(pageNumber);
      } else {
        _bookmarkedPages.add(pageNumber);
      }
    });
    await _saveBookmarkedPages();
    final added = _bookmarkedPages.contains(pageNumber);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'تمت إضافة الصفحة ${_toArabicDigits(pageNumber)} إلى الإشارات المرجعية'
              : 'تمت إزالة الصفحة ${_toArabicDigits(pageNumber)} من الإشارات المرجعية',
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _openBookmarksSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: _BookmarksSheet(
            bookmarkedPages: _bookmarkedPages.toList()..sort(),
            onNavigateToPage: (page) {
              Navigator.pop(sheetContext);
              _pageController.jumpToPage(page - 1);
              setState(() => _currentPage = page);
              _ensurePageLoaded(page);
              _preloadNearbyPages(page);
            },
            onDeleteBookmark: (page) async {
              await _togglePageBookmark(page);
            },
            getJuzForPage: _getJuzNumberByPage,
          ),
        );
      },
    );
  }

  int _getJuzStartPage(int juzNumber) {
    const juzPages = {
      1: 1,
      2: 22,
      3: 42,
      4: 62,
      5: 82,
      6: 102,
      7: 121,
      8: 142,
      9: 162,
      10: 182,
      11: 201,
      12: 222,
      13: 242,
      14: 262,
      15: 282,
      16: 302,
      17: 322,
      18: 342,
      19: 362,
      20: 382,
      21: 402,
      22: 422,
      23: 442,
      24: 462,
      25: 482,
      26: 502,
      27: 522,
      28: 542,
      29: 562,
      30: 582,
    };
    return juzPages[juzNumber] ?? 1;
  }

  void _showPageSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return _PageSelectionDialog(
          initialPage: _currentPage,
          onPageSelected: (page) {
            _pageController.jumpToPage(page - 1);
            setState(() => _currentPage = page);
            _ensurePageLoaded(page);
            _preloadNearbyPages(page);
          },
        );
      },
    );
  }

  void _showJuzSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return _JuzSelectionDialog(
          currentJuz: _pagesByNumber[_currentPage]?.juz ?? 1,
          onJuzSelected: (juz) {
            final page = _getJuzStartPage(juz);
            _pageController.jumpToPage(page - 1);
            setState(() => _currentPage = page);
            _ensurePageLoaded(page);
            _preloadNearbyPages(page);
          },
        );
      },
    );
  }

  void _showSurahSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return _SurahSelectionDialog(
          onSurahSelected: (surahNumber) {
            final page = quran.getPageNumber(surahNumber, 1);
            _pageController.jumpToPage(page - 1);
            setState(() => _currentPage = page);
            _ensurePageLoaded(page);
            _preloadNearbyPages(page);
          },
        );
      },
    );
  }

  Future<void> _onAyahLongPress(_MushafAyah ayah) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: _TafsirSheet(ayah: ayah, loadAdjacentAyah: _loadAdjacentAyah),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final paper = _TafsirTheme.mushafPaper(context);
    final isDark = _TafsirTheme.isDark(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(backgroundColor: paper, body: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    return Stack(
      children: [
        Positioned.fill(
          child: SafeArea(
            top: true,
            bottom: false,
            child: PageView.builder(
              controller: _pageController,
              physics: const _SmoothMushafPagePhysics(
                parent: BouncingScrollPhysics(),
              ),
              allowImplicitScrolling: true,
              itemCount: _mushafPageCount,
              onPageChanged: (index) {
                final pageNumber = index + 1;
                setState(() => _currentPage = pageNumber);
                _ensurePageLoaded(pageNumber);
                _preloadNearbyPages(pageNumber);
              },
              itemBuilder: (context, index) {
                final pageNumber = index + 1;
                final page = _pagesByNumber[pageNumber];
                if (page != null) {
                  return _MushafPageView(
                    page: page,
                    qvpStore: _qvpStore,
                    resolveAyah: (surah, ayah) =>
                        _resolveMushafAyah(pageNumber, surah, ayah),
                    onAyahLongPress: _onAyahLongPress,
                    isBookmarked: _bookmarkedPages.contains(pageNumber),
                    onBookmarkToggle: () => _togglePageBookmark(pageNumber),
                    onPageNumberTap: _showPageSelectionDialog,
                    onEmptyTap: _toggleChrome,
                  );
                }

                return FutureBuilder<_MushafPage>(
                  future: _ensurePageLoaded(pageNumber),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _ErrorState(
                        message:
                            'تعذر تحميل صفحة ${_toArabicDigits(pageNumber)} من المصحف',
                      );
                    }

                    final loadedPage = snapshot.data;
                    if (loadedPage != null) {
                      return _MushafPageView(
                        page: loadedPage,
                        qvpStore: _qvpStore,
                        resolveAyah: (surah, ayah) =>
                            _resolveMushafAyah(pageNumber, surah, ayah),
                        onAyahLongPress: _onAyahLongPress,
                        isBookmarked: _bookmarkedPages.contains(pageNumber),
                        onBookmarkToggle: () => _togglePageBookmark(pageNumber),
                        onPageNumberTap: _showPageSelectionDialog,
                        onEmptyTap: _toggleChrome,
                      );
                    }

                    return const Center(
                      child: CircularProgressIndicator(color: _mutedOlive),
                    );
                  },
                );
              },
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !_chromeVisible,
            child: AnimatedSlide(
              offset: _chromeVisible ? Offset.zero : const Offset(0, -1),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: _chromeVisible ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: _MushafTopBar(
                  onBack: () => Navigator.pop(context),
                  title: _pagesByNumber[_currentPage]?.displayTitle ?? 'المصحف',
                  juz: _pagesByNumber[_currentPage]?.juz ?? 1,
                  isBookmarked: _bookmarkedPages.contains(_currentPage),
                  isBookmarksReady: _bookmarksLoaded,
                  onBookmarkToggle: () => _togglePageBookmark(_currentPage),
                  onOpenBookmarks: _bookmarksLoaded ? _openBookmarksSheet : null,
                  onTitleTap: _showSurahSelectionDialog,
                  onJuzTap: _showJuzSelectionDialog,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SmoothMushafPagePhysics extends PageScrollPhysics {
  const _SmoothMushafPagePhysics({super.parent});

  @override
  _SmoothMushafPagePhysics applyTo(ScrollPhysics? ancestor) {
    return _SmoothMushafPagePhysics(parent: buildParent(ancestor));
  }

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
    mass: 0.86,
    stiffness: 170,
    ratio: 1.08,
  );
}

class _MushafTopBar extends StatelessWidget {
  final VoidCallback onBack;
  final String title;
  final int juz;
  final bool isBookmarked;
  final bool isBookmarksReady;
  final VoidCallback onBookmarkToggle;
  final VoidCallback? onOpenBookmarks;
  final VoidCallback? onTitleTap;
  final VoidCallback? onJuzTap;

  const _MushafTopBar({
    required this.onBack,
    required this.title,
    required this.juz,
    required this.isBookmarked,
    required this.isBookmarksReady,
    required this.onBookmarkToggle,
    this.onOpenBookmarks,
    this.onTitleTap,
    this.onJuzTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final isDark = _TafsirTheme.isDark(context);
    final paper = _TafsirTheme.mushafPaper(context);

    return Container(
      color: paper,
      padding: EdgeInsets.only(
        top: topPadding + 6,
        left: 12,
        right: 12,
        bottom: 8,
      ),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF142D2A), Color(0xFF102523)]
                : const [Color(0xFFFFFEFA), Color(0xFFFAF8F1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : const Color(0xFFE6E0CE),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.35)
                  : const Color(0xFF3A3520).withValues(alpha: 0.06),
              blurRadius: 16,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            // Back button
            _TopBarCircleBtn(
              onPressed: onBack,
              icon: Icons.arrow_back_ios_rounded,
              iconSize: 16,
              bgColor: const Color.fromARGB(219, 14, 111, 96),
              iconColor: Colors.white,
            ),
            const SizedBox(width: 6),
            // Bookmark toggle
            _TopBarCircleBtn(
              onPressed: isBookmarksReady ? onBookmarkToggle : null,
              icon: isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              iconSize: 19,
              bgColor: isBookmarked
                  ? (isDark ? const Color(0xFF3A3218) : const Color(0xFFFFF3D0))
                  : (isDark
                        ? const Color(0xFF1C3330)
                        : const Color(0xFFF0EDE3)),
              iconColor: isBookmarked
                  ? const Color(0xFFC59F2D)
                  : (isDark
                        ? const Color(0xFFA7BAB3)
                        : const Color(0xFF8A8670)),
            ),
            const SizedBox(width: 6),
            // Bookmarks list
            _TopBarCircleBtn(
              onPressed: isBookmarksReady ? onOpenBookmarks : null,
              icon: Icons.bookmarks_outlined,
              iconSize: 17,
              bgColor: isDark
                  ? const Color(0xFF1C3330)
                  : const Color(0xFFF0EDE3),
              iconColor: isDark
                  ? const Color(0xFFA7BAB3)
                  : const Color(0xFF8A8670),
            ),
            // Surah title center
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: onTitleTap,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFFF2F7F4)
                            : const Color(0xFF2E2B1E),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Juz badge
            GestureDetector(
              onTap: onJuzTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0E6F61), Color(0xFF14897A)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'جزء ${_toArabicDigits(juz)}',
                  maxLines: 1,
                  style: const TextStyle(
                    color: Color(0xFFFFF8DC),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBarCircleBtn extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final double iconSize;
  final Color bgColor;
  final Color iconColor;

  const _TopBarCircleBtn({
    required this.onPressed,
    required this.icon,
    required this.iconSize,
    required this.bgColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: bgColor,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Icon(icon, color: iconColor, size: iconSize),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookmarksSheet extends StatefulWidget {
  final List<int> bookmarkedPages;
  final void Function(int page) onNavigateToPage;
  final Future<void> Function(int page) onDeleteBookmark;
  final int Function(int page) getJuzForPage;

  const _BookmarksSheet({
    required this.bookmarkedPages,
    required this.onNavigateToPage,
    required this.onDeleteBookmark,
    required this.getJuzForPage,
  });

  @override
  State<_BookmarksSheet> createState() => _BookmarksSheetState();
}

class _BookmarksSheetState extends State<_BookmarksSheet> {
  late List<int> _pages;

  @override
  void initState() {
    super.initState();
    _pages = List<int>.from(widget.bookmarkedPages);
  }

  void _deleteBookmark(int page, int index) async {
    setState(() => _pages.removeAt(index));
    await widget.onDeleteBookmark(page);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.3,
      maxChildSize: 0.88,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: _TafsirTheme.card(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _TafsirTheme.border(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E6F61),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.bookmark_rounded,
                        color: Color(0xFFFFF8DC),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الإشارات المرجعية',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _TafsirTheme.ink(context),
                            ),
                          ),
                          Text(
                            '${_toArabicDigits(_pages.length)} صفحة محفوظة',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 13,
                              color: _TafsirTheme.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            Icons.close_rounded,
                            color: _TafsirTheme.muted(context),
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Divider
              Container(
                height: 0.8,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                color: _TafsirTheme.softBorder(context),
              ),
              // Content
              Expanded(
                child: _pages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmark_border_rounded,
                                size: 56,
                                color: _TafsirTheme.muted(
                                  context,
                                ).withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'لا توجد إشارات مرجعية',
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: _TafsirTheme.muted(context),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'اضغط مرتين على أي صفحة لحفظها',
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontSize: 13,
                                  color: _TafsirTheme.muted(
                                    context,
                                  ).withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: _pages.length,
                        itemBuilder: (context, index) {
                          final page = _pages[index];
                          return _BookmarkCard(
                            page: page,
                            getJuzForPage: widget.getJuzForPage,
                            onTap: () => widget.onNavigateToPage(page),
                            onDelete: () => _deleteBookmark(page, index),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  final int page;
  final int Function(int) getJuzForPage;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _BookmarkCard({
    required this.page,
    required this.getJuzForPage,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pageData = quran.getPageData(page);
    String surahName = '';
    int surahNum = 0;
    if (pageData.isNotEmpty) {
      final first = pageData.first as Map;
      surahNum = _readInt(first['surah']);
      if (surahNum > 0) {
        surahName = quran.getSurahNameArabic(surahNum);
      }
    }

    final startVerse = pageData.isNotEmpty
        ? _readInt((pageData.first as Map)['start'])
        : 0;
    String snippet = '';
    if (surahNum > 0 && startVerse > 0) {
      try {
        snippet = _cleanQuranText(quran.getVerse(surahNum, startVerse));
      } catch (_) {}
    }
    if (snippet.length > 60) snippet = '${snippet.substring(0, 60).trim()}…';

    final juz = getJuzForPage(page);

    return Dismissible(
      key: ValueKey(page),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerLeft,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: const Color(0xFFE74C3C),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _TafsirTheme.card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _TafsirTheme.softBorder(context),
            width: 0.8,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Page number circle
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E6F61),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Center(
                      child: Text(
                        _toArabicDigits(page),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surahName.isNotEmpty
                              ? 'سورة $surahName'
                              : 'صفحة ${_toArabicDigits(page)}',
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _TafsirTheme.ink(context),
                            height: 1.3,
                          ),
                        ),
                        if (snippet.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            snippet,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _TafsirTheme.muted(context),
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _BookmarkChip(label: 'جزء ${_toArabicDigits(juz)}'),
                            const SizedBox(width: 6),
                            _BookmarkChip(
                              label: 'صفحة ${_toArabicDigits(page)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Delete button
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onDelete,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFCB3F3F),
                          size: 20,
                        ),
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

class _BookmarkChip extends StatelessWidget {
  final String label;

  const _BookmarkChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _TafsirTheme.surfaceAlt(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 11,
          color: _TafsirTheme.muted(context),
          fontWeight: FontWeight.w500,
          height: 1.2,
        ),
      ),
    );
  }
}

class _BookmarkRibbonPainter extends CustomPainter {
  final Color color;

  const _BookmarkRibbonPainter({this.color = const Color(0xFFB83232)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(size.width / 2, size.height - 7);
    path.lineTo(0, size.height);
    path.close();

    canvas.save();
    canvas.translate(1, 2);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    canvas.drawPath(path, paint);

    final linePaint = Paint()
      ..color = const Color(0xFFFFF4D0).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final linePath = Path();
    linePath.moveTo(2.5, 0);
    linePath.lineTo(2.5, size.height - 6);
    linePath.lineTo(size.width / 2, size.height - 10);
    linePath.lineTo(size.width - 2.5, size.height - 6);
    linePath.lineTo(size.width - 2.5, 0);
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MushafPageView extends StatefulWidget {
  final _MushafPage page;
  final _QvpMushafStore qvpStore;
  final Future<_MushafAyah?> Function(int surah, int ayah) resolveAyah;
  final Future<void> Function(_MushafAyah ayah) onAyahLongPress;
  final bool isBookmarked;
  final VoidCallback onBookmarkToggle;
  final VoidCallback? onPageNumberTap;
  final VoidCallback? onEmptyTap;

  const _MushafPageView({
    required this.page,
    required this.qvpStore,
    required this.resolveAyah,
    required this.onAyahLongPress,
    required this.isBookmarked,
    required this.onBookmarkToggle,
    this.onPageNumberTap,
    this.onEmptyTap,
  });

  @override
  State<_MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<_MushafPageView> {
  final QvpViewController _viewController = QvpViewController();
  late Future<QvpPage> _qvpPageFuture;
  QvpPage? _qvpPage;
  int? _highlightHandle;
  bool _openingTafsir = false;

  @override
  void initState() {
    super.initState();
    _loadQvpPage();
  }

  @override
  void dispose() {
    _clearActiveHighlight();
    _viewController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _MushafPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page.number != widget.page.number ||
        oldWidget.qvpStore != widget.qvpStore) {
      _clearActiveHighlight();
      _qvpPage = null;
      _loadQvpPage();
    }
  }

  void _clearActiveHighlight() {
    final handle = _highlightHandle;
    _highlightHandle = null;
    final qvpPage = _qvpPage;
    if (handle != null && qvpPage != null && !qvpPage.isDisposed) {
      qvpPage.removeHighlight(handle);
    }
  }

  void _loadQvpPage() {
    final cached = widget.qvpStore.getCached(widget.page.number);
    if (cached != null) {
      _qvpPage = cached;
      _qvpPageFuture = Future.value(cached);
      return;
    }
    _qvpPageFuture = widget.qvpStore.loadPage(widget.page.number).then((page) {
      if (mounted) {
        setState(() => _qvpPage = page);
      }
      return page;
    });
  }

  /// Finds the _MushafAyah object on this page, falling back to surah data if needed.
  Future<_MushafAyah?> _findMushafAyah(int surah, int ayah) async {
    for (final section in widget.page.sections) {
      for (final a in section.ayahs) {
        if (a.surahNumber == surah && a.numberInSurah == ayah) {
          return a;
        }
      }
    }
    return widget.resolveAyah(surah, ayah);
  }

  void _onWordTap(QvpWordInfo word, QvpHit _) {
    _triggerAyah(word.surah, word.ayah);
  }

  void _onDecorationTap(QvpDecorationInfo decoration, QvpHit _) {
    if (decoration.surah > 0 && decoration.ayah > 0) {
      _triggerAyah(decoration.surah, decoration.ayah);
    }
  }

  void _onEmptyTap() {
    if (!mounted) return;
    final handler = widget.onEmptyTap;
    if (handler != null) {
      handler();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('اضغط مباشرة على إحدى كلمات الآية'),
        duration: Duration(milliseconds: 750),
      ),
    );
  }

  void _onLongPressAt(Offset localPosition) {
    final qvpPage = _qvpPage;
    if (qvpPage == null || qvpPage.isDisposed || qvpPage.currentLayout == null) {
      return;
    }
    try {
      final layoutPoint = _viewController.toView(localPosition);
      final hit = qvpPage.hitTestView(
        layoutPoint.dx,
        layoutPoint.dy,
        const QvpHitOptions(maxDistance: QvpDefaults.tapDistance),
      );
      if (hit == null) return;
      if (hit.word >= 0 && hit.word < qvpPage.words.length) {
        final word = qvpPage.words[hit.word];
        _triggerAyah(word.surah, word.ayah);
        return;
      }
      if (hit.decoration >= 0 && hit.decoration < qvpPage.decorations.length) {
        final dec = qvpPage.decorations[hit.decoration];
        if (dec.surah > 0 && dec.ayah > 0) {
          _triggerAyah(dec.surah, dec.ayah);
        }
      }
    } catch (_) {
      // Controller may not be attached if page just disposed.
    }
  }

  Future<void> _triggerAyah(int surah, int ayah) async {
    if (_openingTafsir || surah <= 0 || ayah <= 0) return;
    _openingTafsir = true;

    try {
      final mushafAyah = await _findMushafAyah(surah, ayah);
      if (!mounted) return;
      if (mushafAyah == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر تحديد الآية بدقة في هذه الصفحة'),
            duration: Duration(milliseconds: 850),
          ),
        );
        return;
      }

      final target = '$surah:$ayah';
      final bandColor = _TafsirTheme.isDark(context)
          ? _mushafStyleColors['highlightBandDark']!
          : _mushafStyleColors['highlightBand']!;
      final style = QvpHighlightStyle(
        mode: 'band',
        band: bandColor,
        radius: 2,
        ms: 160,
      );
      final qvpPage = _qvpPage;
      if (qvpPage != null && !qvpPage.isDisposed) {
        final handle = _highlightHandle;
        if (handle != null && qvpPage.highlightHandles().contains(handle)) {
          qvpPage.moveHighlight(handle, target);
        } else {
          _highlightHandle = qvpPage.highlight(target, style);
        }
      }
      HapticFeedback.lightImpact();

      await Future<void>.delayed(const Duration(milliseconds: 90));
      if (!mounted) return;

      await widget.onAyahLongPress(mushafAyah);
      if (!mounted) return;
      _clearActiveHighlight();
    } finally {
      Future<void>.delayed(const Duration(milliseconds: 250), () {
        if (mounted) _openingTafsir = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final paperColor = _TafsirTheme.mushafPaper(context);
    final isDark = _TafsirTheme.isDark(context);
    final inkColor = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 1, 0, 8),
        child: Column(
          children: [
            _MushafRunningHeader(
              juz: widget.page.juz,
              surahTitle: widget.page.displayTitle,
              onTap: widget.onEmptyTap,
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, viewportConstraints) {
                        final size = Size(
                          viewportConstraints.maxWidth,
                          viewportConstraints.maxHeight,
                        );
                        widget.qvpStore.updateRenderContext(size, inkColor);

                        return _MushafVectorPageSurface(
                          pageNumber: widget.page.number,
                          qvpPage: _qvpPage,
                          qvpPageFuture: _qvpPageFuture,
                          controller: _viewController,
                          paperColor: paperColor,
                          inkColor: inkColor,
                          onDoubleTap: widget.onBookmarkToggle,
                          onLongPressAt: _onLongPressAt,
                          onWordTap: _onWordTap,
                          onDecorationTap: _onDecorationTap,
                          onEmptyTap: _onEmptyTap,
                        );
                      },
                    ),
                  ),
                  if (widget.isBookmarked)
                    Positioned(
                      top: 0,
                      right: 16,
                      child: GestureDetector(
                        onTap: widget.onBookmarkToggle,
                        child: SizedBox(
                          width: 18,
                          height: 42,
                          child: CustomPaint(
                            painter: const _BookmarkRibbonPainter(
                              color: Color(0xFFB83232),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            _MushafPageFooter(
              pageNumber: widget.page.number,
              onTap: widget.onPageNumberTap,
            ),
          ],
        ),
      ),
    );
  }
}

/// Abstracts the Mushaf page artwork surface inside [_MushafPageView] so
/// chrome (highlight overlay, bookmark ribbon, footer) lives in one place.
class _MushafVectorPageSurface extends StatelessWidget {
  final int pageNumber;
  final QvpPage? qvpPage;
  final Future<QvpPage> qvpPageFuture;
  final QvpViewController controller;
  final Color paperColor;
  final Color inkColor;
  final VoidCallback onDoubleTap;
  final ValueChanged<Offset> onLongPressAt;
  final QvpWordTapCallback onWordTap;
  final QvpDecorationTapCallback onDecorationTap;
  final VoidCallback onEmptyTap;

  const _MushafVectorPageSurface({
    required this.pageNumber,
    required this.qvpPage,
    required this.qvpPageFuture,
    required this.controller,
    required this.paperColor,
    required this.inkColor,
    required this.onDoubleTap,
    required this.onLongPressAt,
    required this.onWordTap,
    required this.onDecorationTap,
    required this.onEmptyTap,
  });

  Widget _buildVectorView(QvpPage page) {
    return Container(
      color: paperColor,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onDoubleTap: onDoubleTap,
        onLongPressStart: (details) => onLongPressAt(details.localPosition),
        child: QvpPageView(
          page: page,
          layout: _mushafVectorLayout,
          paper: paperColor,
          defaultInk: inkColor,
          controller: controller,
          paperShadow: false,
          panZoomEnabled: false,
          selectionEnabled: false,
          onWordTap: onWordTap,
          onDecorationTap: onDecorationTap,
          onEmptyTap: onEmptyTap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loaded = qvpPage;
    if (loaded != null && !loaded.isDisposed) {
      return _buildVectorView(loaded);
    }

    return FutureBuilder<QvpPage>(
      future: qvpPageFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            color: paperColor,
            child: _ErrorState(
              message:
                  'تعذر عرض صفحة ${_toArabicDigits(pageNumber)} من المصحف',
            ),
          );
        }

        final page = snapshot.data;
        if (page != null && !page.isDisposed) {
          return _buildVectorView(page);
        }

        return Container(
          color: paperColor,
          child: const Center(
            child: CircularProgressIndicator(color: _mutedOlive),
          ),
        );
      },
    );
  }
}

class _MushafRunningHeader extends StatelessWidget {
  final int juz;
  final String surahTitle;
  final VoidCallback? onTap;

  const _MushafRunningHeader({
    required this.juz,
    required this.surahTitle,
    this.onTap,
  });

  static const List<String> _juzOrdinals = [
    '',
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
    'الحادي عشر',
    'الثاني عشر',
    'الثالث عشر',
    'الرابع عشر',
    'الخامس عشر',
    'السادس عشر',
    'السابع عشر',
    'الثامن عشر',
    'التاسع عشر',
    'العشرون',
    'الحادي والعشرون',
    'الثاني والعشرون',
    'الثالث والعشرون',
    'الرابع والعشرون',
    'الخامس والعشرون',
    'السادس والعشرون',
    'السابع والعشرون',
    'الثامن والعشرون',
    'التاسع والعشرون',
    'الثلاثون',
  ];

  String get _juzLabel {
    if (juz >= 1 && juz < _juzOrdinals.length) {
      return 'الجزء ${_juzOrdinals[juz]}';
    }
    return 'الجزء ${_toArabicDigits(juz)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _TafsirTheme.isDark(context);
    final textColor = isDark
        ? const Color(0xFFB7B9B2)
        : const Color(0xFF7D7E79);
    final style = TextStyle(
      color: textColor,
      fontFamily: 'NotoSansArabic',
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      height: 1.2,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _juzLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                surahTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.left,
                style: style,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MushafPageFooter extends StatelessWidget {
  final int pageNumber;
  final VoidCallback? onTap;

  const _MushafPageFooter({required this.pageNumber, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = _TafsirTheme.isDark(context);
    return Transform.translate(
      offset: const Offset(0, -14), // ارفع رقم الصفحة لفوق شوية
      child: Padding(
        padding: const EdgeInsets.only(top: 0, bottom: 8),
        child: Center(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF1A3330), Color(0xFF142D2A)]
                      : const [Color(0xFFFFFEFA), Color(0xFFF1EBD9)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFC59F2D).withValues(alpha: 0.55)
                      : const Color(0xFFD1B462),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDark ? 0.28 : 0.055,
                    ),
                    blurRadius: 12,
                    spreadRadius: -4,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _toArabicDigits(pageNumber),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFE8E2CF)
                          : const Color(0xFF4F4A35),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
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

class _MushafFittedContent extends StatefulWidget {
  final _MushafPage page;
  final void Function(_MushafAyah ayah) onAyahLongPress;
  final double maxWidth;
  final double maxHeight;

  const _MushafFittedContent({
    required this.page,
    required this.onAyahLongPress,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  State<_MushafFittedContent> createState() => _MushafFittedContentState();
}

class _MushafFittedContentState extends State<_MushafFittedContent> {
  late double _fontSize;
  static final Map<String, double> _resolvedFontSizeCache = {};

  @override
  void initState() {
    super.initState();
    _fontSize = _resolveFontSize();
  }

  @override
  void didUpdateWidget(covariant _MushafFittedContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page.number != widget.page.number ||
        oldWidget.maxWidth != widget.maxWidth ||
        oldWidget.maxHeight != widget.maxHeight) {
      _fontSize = _resolveFontSize();
    }
  }

  double _resolveFontSize() {
    final cacheKey =
        '${widget.page.number}:${widget.maxWidth.toStringAsFixed(1)}:${widget.maxHeight.toStringAsFixed(1)}';
    final cached = _resolvedFontSizeCache[cacheKey];
    if (cached != null) {
      return cached;
    }

    double low = 34.0;
    double high = 76.0;
    double optimal = 34.0;

    while (low <= high) {
      final steps = ((high - low) / 0.5).floor();
      if (steps == 0) {
        if (_estimateContentHeight(high) <= widget.maxHeight) {
          optimal = high;
        } else if (_estimateContentHeight(low) <= widget.maxHeight) {
          optimal = low;
        }
        break;
      }
      final mid = low + (steps ~/ 2) * 0.5;
      final height = _estimateContentHeight(mid);

      if (height <= widget.maxHeight) {
        optimal = mid;
        low = mid + 0.5; // Try to search for a larger font size
      } else {
        high = mid - 0.5; // mid is too large, search smaller font size
      }
    }

    _resolvedFontSizeCache[cacheKey] = optimal;
    return optimal;
  }

  double _estimateContentHeight(double fontSize) {
    var total = 0.0;
    final lineHeight = 2.4;

    for (final section in widget.page.sections) {
      if (section.startsFromBeginning) {
        total +=
            64.0; // Fixed actual height of Surah Title Banner (48 height + 16 margins)
        if (section.needsBasmala) {
          total += fontSize * 1.35; // Actual height of Basmala
        }
      }

      final buffer = StringBuffer();
      for (final ayah in section.ayahs) {
        buffer.write(ayah.text);
        buffer.write(' ﴿${_toArabicDigits(ayah.numberInSurah)}﴾ ');
      }

      final painter = TextPainter(
        text: TextSpan(
          text: buffer.toString(),
          style: TextStyle(
            fontFamily: 'Uthmani',
            fontSize: fontSize,
            height: lineHeight,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        maxLines: null,
      )..layout(maxWidth: widget.maxWidth);

      total += painter.height * 1.15 + 4;
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: widget.maxWidth,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < widget.page.sections.length; i++) ...[
                _MushafSectionView(
                  section: widget.page.sections[i],
                  fontSize: _fontSize,
                  onAyahLongPress: widget.onAyahLongPress,
                ),
                if (i != widget.page.sections.length - 1)
                  const SizedBox(height: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MushafSectionView extends StatelessWidget {
  final _MushafSection section;
  final double fontSize;
  final void Function(_MushafAyah ayah) onAyahLongPress;

  const _MushafSectionView({
    required this.section,
    required this.fontSize,
    required this.onAyahLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.startsFromBeginning) ...[
          _SurahTitleBanner(surahNumber: section.surahNumber),
          SizedBox(height: section.surahNumber == 1 ? 10 : 6),
          if (section.needsBasmala) ...[
            _Basmala(fontSize: fontSize),
            const SizedBox(height: 4),
          ],
        ],
        _JustifiedAyahBlock(
          ayahs: section.ayahs,
          fontSize: fontSize,
          onAyahLongPress: onAyahLongPress,
        ),
      ],
    );
  }
}

class _SurahBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintGold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE2C974), Color(0xFFC59F2D), Color(0xFFE2C974)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final paintThinGold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE2C974), Color(0xFFC59F2D), Color(0xFFE2C974)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFDF5), Color(0xFFFFF9E6), Color(0xFFFFFDF5)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    const step = 8.0;

    path.moveTo(0, step);
    path.lineTo(step, step);
    path.lineTo(step, 0);

    path.lineTo(size.width - step, 0);

    path.lineTo(size.width - step, step);
    path.lineTo(size.width, step);

    path.lineTo(size.width, size.height - step);

    path.lineTo(size.width - step, size.height - step);
    path.lineTo(size.width - step, size.height);

    path.lineTo(step, size.height);

    path.lineTo(step, size.height - step);
    path.lineTo(0, size.height - step);

    path.close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paintGold);

    final innerPath = Path();
    const inset = 4.0;
    const innerStep = step + inset;

    innerPath.moveTo(inset, innerStep);
    innerPath.lineTo(innerStep, innerStep);
    innerPath.lineTo(innerStep, inset);

    innerPath.lineTo(size.width - innerStep, inset);
    innerPath.lineTo(size.width - innerStep, innerStep);
    innerPath.lineTo(size.width - inset, innerStep);

    innerPath.lineTo(size.width - inset, size.height - innerStep);
    innerPath.lineTo(size.width - innerStep, size.height - innerStep);
    innerPath.lineTo(size.width - innerStep, size.height - inset);

    innerPath.lineTo(innerStep, size.height - inset);
    innerPath.lineTo(innerStep, size.height - innerStep);
    innerPath.lineTo(inset, size.height - innerStep);

    innerPath.close();
    canvas.drawPath(innerPath, paintThinGold);

    _drawCornerStar(canvas, Offset(step + 12, size.height / 2), 6);
    _drawCornerStar(canvas, Offset(size.width - step - 12, size.height / 2), 6);
  }

  void _drawCornerStar(Canvas canvas, Offset center, double radius) {
    final goldPaint = Paint()
      ..color = const Color(0xFFC59F2D)
      ..style = PaintingStyle.fill;

    final starPath = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i;
      final r = i % 2 == 0 ? radius : radius * 0.5;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();
    canvas.drawPath(starPath, goldPaint);

    final tealPaint = Paint()
      ..color = const Color(0xFF0E6F61)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.25, tealPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SurahTitleBanner extends StatelessWidget {
  final int surahNumber;

  const _SurahTitleBanner({required this.surahNumber});

  String get _title => 'سُورَةُ ${quran.getSurahNameArabic(surahNumber)}';

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      height: 48,
      child: CustomPaint(
        painter: _SurahBannerPainter(),
        child: Center(
          child: Text(
            _title,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Uthmani',
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF50410D),
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _Basmala extends StatelessWidget {
  final double fontSize;

  const _Basmala({required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Text(
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        color: _inkColor,
        fontFamily: 'Uthmani',
        fontSize: fontSize * 0.95,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
    );
  }
}

class _JustifiedAyahBlock extends StatefulWidget {
  final List<_MushafAyah> ayahs;
  final double fontSize;
  final void Function(_MushafAyah ayah) onAyahLongPress;

  const _JustifiedAyahBlock({
    required this.ayahs,
    required this.fontSize,
    required this.onAyahLongPress,
  });

  @override
  State<_JustifiedAyahBlock> createState() => _JustifiedAyahBlockState();
}

class _JustifiedAyahBlockState extends State<_JustifiedAyahBlock> {
  final Map<int, LongPressGestureRecognizer> _longPressRecognizers = {};

  @override
  void dispose() {
    for (final recognizer in _longPressRecognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];

    for (final ayah in widget.ayahs) {
      final recognizer = _longPressRecognizers.putIfAbsent(
        ayah.globalNumber,
        () =>
            LongPressGestureRecognizer(duration: _ayahHoldDuration)
              ..onLongPressStart = (_) => widget.onAyahLongPress(ayah),
      );

      spans.add(
        TextSpan(
          text: ayah.text,
          recognizer: recognizer,
          style: TextStyle(
            color: _inkColor,
            fontFamily: 'Uthmani',
            fontSize: widget.fontSize,
            height: 2.4,
            fontWeight: FontWeight.w500,
          ),
        ),
      );

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _LongPressVerseMarker(
            ayah: ayah,
            onAyahLongPress: widget.onAyahLongPress,
          ),
        ),
      );

      spans.add(const TextSpan(text: ' '));
    }

    return RichText(
      text: TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
    );
  }
}

class _IrabSegment {
  final String text;
  final String partOfSpeech;
  final List<String> tags;

  const _IrabSegment({
    required this.text,
    required this.partOfSpeech,
    required this.tags,
  });
}

class _IrabWord {
  final int position;
  final String text;
  final String type;
  final String analysis;
  final String? caseLabel;
  final String? root;
  final String? lemma;
  final List<String> features;
  final List<String> segmentAnalyses;

  const _IrabWord({
    required this.position,
    required this.text,
    required this.type,
    required this.analysis,
    required this.caseLabel,
    required this.root,
    required this.lemma,
    required this.features,
    required this.segmentAnalyses,
  });
}

class _IrabWordBuilder {
  final int position;
  final List<_IrabSegment> _segments = [];

  _IrabWordBuilder(this.position);

  void add(_IrabSegment segment) {
    _segments.add(segment);
  }

  _IrabWord build() {
    final tags = _segments.expand((segment) => segment.tags).toList();
    final partOfSpeech = _mainPartOfSpeech();
    final mainTags = _mainTags();
    final text = _segments.map((segment) => segment.text).join();
    final root = _tagValue(tags, 'ROOT:');
    final lemma = _tagValue(tags, 'LEM:');
    final caseLabel = _caseLabel(mainTags, partOfSpeech);
    final features = <String>[
      for (final segment in _segments)
        for (final tag in segment.tags)
          if (!_isHiddenIrabTag(tag)) _irabTagLabel(tag),
    ];
    final segmentAnalyses = <String>[
      for (final segment in _segments) _segmentAnalysis(segment),
    ];

    return _IrabWord(
      position: position,
      text: text,
      type: _partOfSpeechLabel(partOfSpeech),
      analysis: _irabAnalysisText(
        wordText: text,
        partOfSpeech: partOfSpeech,
        tags: mainTags,
        hasAttachedPronoun: _hasAttachedPronoun(),
      ),
      caseLabel: caseLabel,
      root: root,
      lemma: lemma,
      features: List<String>.unmodifiable(features.toSet()),
      segmentAnalyses: List<String>.unmodifiable(segmentAnalyses.toSet()),
    );
  }

  String _mainPartOfSpeech() {
    for (final segment in _segments.reversed) {
      if (!segment.tags.contains('PREF') && !segment.tags.contains('SUFF')) {
        return segment.partOfSpeech;
      }
    }
    return _segments.isEmpty ? '' : _segments.last.partOfSpeech;
  }

  List<String> _mainTags() {
    for (final segment in _segments.reversed) {
      if (!segment.tags.contains('PREF') && !segment.tags.contains('SUFF')) {
        return segment.tags;
      }
    }
    return _segments.isEmpty ? const <String>[] : _segments.last.tags;
  }

  bool _hasAttachedPronoun() {
    return _segments.any(
      (segment) =>
          segment.tags.contains('SUFF') && segment.tags.contains('PRON'),
    );
  }
}

String _segmentAnalysis(_IrabSegment segment) {
  final tags = segment.tags;
  final details = <String>[
    for (final tag in tags)
      if (!_isHiddenIrabTag(tag) && tag != 'PREF' && tag != 'SUFF')
        _irabTagLabel(tag),
  ].where((item) => item.isNotEmpty).toSet().toList();

  final String analysis;
  if (segment.partOfSpeech == 'V') {
    analysis = _verbAnalysisText(segment.text, tags);
  } else if (segment.partOfSpeech == 'P') {
    analysis = _particleAnalysisText(tags);
  } else if (tags.contains('PRON')) {
    analysis = _pronounAnalysis(tags, segment.tags.contains('SUFF'));
  } else {
    analysis = _nominalAnalysisText(segment.text, segment.partOfSpeech, tags);
  }

  final position = tags.contains('PREF')
      ? 'جزء سابق متصل بالكلمة'
      : tags.contains('SUFF')
      ? 'جزء لاحق متصل بالكلمة'
      : 'أصل الكلمة';
  return '${segment.text}: $analysis، $position'
      '${details.isEmpty ? '' : '، ${details.join('، ')}'}';
}

String _pronounAnalysis(List<String> tags, bool attached) {
  final description = <String>[
    if (tags.contains('1')) 'للمتكلم',
    if (tags.contains('2')) 'للمخاطب',
    if (tags.contains('3')) 'للغائب',
    if (tags.contains('M')) 'مذكر',
    if (tags.contains('F')) 'مؤنث',
    if (tags.contains('S')) 'مفرد',
    if (tags.contains('D')) 'مثنى',
    if (tags.contains('P')) 'جمع',
  ];
  for (final tag in tags) {
    final match = RegExp(r'^([123])([MFD]?)([SDP])$').firstMatch(tag);
    if (match != null) {
      final person = switch (match.group(1)) {
        '1' => 'متكلم',
        '2' => 'مخاطب',
        _ => 'غائب',
      };
      final gender = switch (match.group(2)) {
        'M' => 'مذكر',
        'F' => 'مؤنث',
        _ => '',
      };
      final number = switch (match.group(3)) {
        'S' => 'مفرد',
        'D' => 'مثنى',
        _ => 'جمع',
      };
      description
        ..clear()
        ..addAll([person, if (gender.isNotEmpty) gender, number]);
      break;
    }
  }
  final role = tags.contains('OBJ')
      ? 'في محل نصب مفعول به'
      : tags.contains('SUBJ')
      ? 'في محل رفع فاعل'
      : attached
      ? 'ويُحدَّد محله من السياق النحوي'
      : 'ويُحدَّد محله من السياق النحوي';
  return 'ضمير ${attached ? 'متصل' : 'منفصل'} مبني'
      '${description.isEmpty ? '' : ' ${description.join(' ')}'} $role';
}

String? _tagValue(List<String> tags, String prefix) {
  for (final tag in tags) {
    if (tag.startsWith(prefix)) {
      return tag.substring(prefix.length);
    }
  }
  return null;
}

String? _caseLabel(List<String> tags, String partOfSpeech) {
  if (partOfSpeech == 'P') return null;
  if (partOfSpeech == 'V') {
    if (tags.contains('MOOD:JUS')) return 'مجزوم';
    if (tags.contains('MOOD:SUBJ')) return 'منصوب';
    if (tags.contains('MOOD:IND')) return 'مرفوع';
    return null;
  }

  if (tags.contains('NOM')) return 'مرفوع';
  if (tags.contains('ACC')) return 'منصوب';
  if (tags.contains('GEN')) return 'مجرور';
  return null;
}

String _irabAnalysisText({
  required String wordText,
  required String partOfSpeech,
  required List<String> tags,
  required bool hasAttachedPronoun,
}) {
  final mainAnalysis = switch (partOfSpeech) {
    'V' => _verbAnalysisText(wordText, tags),
    'P' => _particleAnalysisText(tags),
    _ => _nominalAnalysisText(wordText, partOfSpeech, tags),
  };
  return hasAttachedPronoun
      ? '$mainAnalysis، ومعها ضمير متصل موضح تفصيله أدناه'
      : mainAnalysis;
}

String _verbAnalysisText(String wordText, List<String> tags) {
  final voice = tags.contains('PASS') ? ' مبني للمجهول' : '';
  if (tags.contains('PERF')) return 'فعل ماض$voice';
  if (tags.contains('IMPV')) return 'فعل أمر$voice';
  final mood = _verbMoodTag(tags);
  if (mood != null) return 'فعل مضارع$voice ${_verbMoodLabel(mood)}';
  if (tags.contains('IMPF')) {
    return 'فعل مضارع$voice، ولم يحدد المصدر حالته الإعرابية';
  }
  return 'فعل$voice بحسب تصنيف المصدر';
}

String _nominalAnalysisText(
  String wordText,
  String partOfSpeech,
  List<String> tags,
) {
  final label = _nominalRoleLabel(partOfSpeech, tags);
  final caseTag = _nounCaseTag(tags);
  if (caseTag == null) return '$label، ولم يحدد المصدر حالته الإعرابية';
  return '$label ${_nounCaseLabel(caseTag)} بحسب وسم المصدر';
}

String _particleAnalysisText(List<String> tags) {
  return '${_particleLabel(tags)} مبني لا محل له من الإعراب';
}

String? _nounCaseTag(List<String> tags) {
  if (tags.contains('NOM')) return 'NOM';
  if (tags.contains('ACC')) return 'ACC';
  if (tags.contains('GEN')) return 'GEN';
  return null;
}

String? _verbMoodTag(List<String> tags) {
  if (tags.contains('MOOD:IND')) return 'NOM';
  if (tags.contains('MOOD:SUBJ')) return 'ACC';
  if (tags.contains('MOOD:JUS')) return 'JUS';
  return null;
}

String _nounCaseLabel(String caseTag) {
  return switch (caseTag) {
    'NOM' => 'مرفوع',
    'ACC' => 'منصوب',
    'GEN' => 'مجرور',
    _ => 'معرب',
  };
}

String _verbMoodLabel(String moodTag) {
  return switch (moodTag) {
    'NOM' => 'مرفوع',
    'ACC' => 'منصوب',
    'JUS' => 'مجزوم',
    _ => 'معرب',
  };
}

String _nominalRoleLabel(String partOfSpeech, List<String> tags) {
  if (tags.contains('ADJ')) return 'صفة';
  if (tags.contains('ACT_PCPL')) return 'اسم فاعل';
  if (tags.contains('PASS_PCPL')) return 'اسم مفعول';
  if (tags.contains('VN')) return 'مصدر';
  if (tags.contains('DEM')) return 'اسم إشارة';
  if (tags.contains('REL')) return 'اسم موصول';
  if (tags.contains('PRON')) return 'ضمير';
  if (tags.contains('T')) return 'ظرف زمان';
  if (tags.contains('LOC')) return 'ظرف مكان';
  if (tags.contains('COND')) return 'اسم شرط';
  if (tags.contains('INTG')) return 'اسم استفهام';
  if (partOfSpeech == 'PN') return 'اسم علم';
  if (partOfSpeech == 'NV') return 'اسم فعل';
  return _partOfSpeechLabel(partOfSpeech);
}

String _particleLabel(List<String> tags) {
  const priorityTags = [
    'P',
    'CONJ',
    'COND',
    'INTG',
    'ACC',
    'SUB',
    'EMPH',
    'PRP',
    'NEG',
    'PRO',
    'VOC',
    'FUT',
    'CERT',
    'REM',
    'RES',
    'RET',
    'RSLT',
    'AMD',
    'ANS',
    'CAUS',
    'CIRC',
    'COM',
    'EQ',
    'EXH',
    'EXL',
    'EXP',
    'INC',
    'INT',
    'PREV',
    'SUP',
    'SUR',
    'ATT',
    'DIST',
    'ADDR',
    'INL',
  ];

  for (final tag in priorityTags) {
    if (tags.contains(tag)) {
      return _irabTagLabel(tag);
    }
  }
  return 'حرف';
}

bool _isHiddenIrabTag(String tag) {
  return tag.startsWith('ROOT:') ||
      tag.startsWith('LEM:') ||
      tag == 'NOM' ||
      tag == 'ACC' ||
      tag == 'GEN' ||
      tag.startsWith('MOOD:');
}

String _partOfSpeechLabel(String value) {
  return switch (value) {
    'N' => 'اسم',
    'PN' => 'اسم علم',
    'V' => 'فعل',
    'P' => 'حرف',
    'PRON' => 'ضمير',
    'ADJ' => 'صفة',
    'ADV' => 'حال أو ظرف',
    'CONJ' => 'حرف عطف',
    'SUB' => 'حرف مصدري',
    'T' => 'ظرف زمان',
    'LOC' => 'ظرف مكان',
    'DEM' => 'اسم إشارة',
    'REL' => 'اسم موصول',
    'NV' => 'اسم فعل',
    'INTG' => 'أداة استفهام',
    'COND' => 'أداة شرط',
    'NEG' => 'أداة نفي',
    'ACC' => 'حرف نصب',
    _ => 'كلمة قرآنية',
  };
}

String _irabTagLabel(String tag) {
  if (tag.startsWith('VF:')) {
    return 'الباب الصرفي: ${_toArabicDigits(tag.substring(3))}';
  }
  if (tag.startsWith('ROOT:')) return 'الجذر';
  if (tag.startsWith('LEM:')) return 'الصيغة المعجمية';
  if (tag.startsWith('MOOD:')) {
    return switch (tag.substring(5)) {
      'IND' => 'مرفوع',
      'SUBJ' => 'منصوب',
      'JUS' => 'مجزوم',
      _ => 'حالة إعرابية',
    };
  }
  return switch (tag) {
    'PREF' => 'جزء سابق',
    'SUFF' => 'جزء لاحق',
    'DET' => 'معرّف بأل',
    'PRON' => 'ضمير',
    'PN' => 'اسم علم',
    'N' => 'اسم',
    'V' => 'فعل',
    'PERF' => 'ماض',
    'IMPF' => 'مضارع',
    'IMPV' => 'أمر',
    'ACT' => 'مبني للمعلوم',
    'PASS' => 'مبني للمجهول',
    'ACT_PCPL' => 'اسم فاعل',
    'PASS_PCPL' => 'اسم مفعول',
    'VN' => 'مصدر',
    'ADJ' => 'صفة',
    'ADV' => 'حال أو ظرف',
    'CONJ' => 'عطف',
    'COND' => 'شرط',
    'INTG' => 'استفهام',
    'DEM' => 'اسم إشارة',
    'REL' => 'اسم موصول',
    'VOC' => 'نداء',
    'LOC' => 'ظرف مكان',
    'T' => 'ظرف زمان',
    'M' => 'مذكر',
    'F' => 'مؤنث',
    'S' => 'مفرد',
    'D' => 'مثنى',
    'MS' => 'مفرد مذكر',
    'FS' => 'مفرد مؤنث',
    'MP' => 'جمع مذكر',
    'FP' => 'جمع مؤنث',
    'MD' => 'مثنى مذكر',
    'FD' => 'مثنى مؤنث',
    '1' => 'متكلم',
    '2' => 'مخاطب',
    '3' => 'غائب',
    'OBJ' => 'مفعول به',
    'SUBJ' => 'فاعل',
    'NOM' => 'مرفوع',
    'ACC' => 'منصوب أو ناسخ',
    'GEN' => 'مجرور',
    'P' => 'حرف جر',
    'AMD' => 'حرف استدراك',
    'ANS' => 'حرف جواب',
    'AVR' => 'حرف ردع',
    'CAUS' => 'حرف تعليل',
    'CERT' => 'حرف تحقيق',
    'CIRC' => 'حرف حال',
    'COM' => 'واو المعية',
    'EQ' => 'حرف تسوية',
    'EXH' => 'حرف تحضيض',
    'EXL' => 'حرف تفسير',
    'EXP' => 'حرف استثناء',
    'FUT' => 'حرف استقبال',
    'INC' => 'حرف ابتداء',
    'INT' => 'حرف تفسير',
    'PREV' => 'حرف كف',
    'PRP' => 'حرف تعليل',
    'REM' => 'استئناف',
    'RES' => 'استئنافية',
    'RET' => 'حرف إضراب',
    'RSLT' => 'حرف جواب',
    'SUB' => 'حرف مصدري',
    'SUP' => 'حرف زائد',
    'SUR' => 'حرف مفاجأة',
    'EMPH' => 'توكيد',
    'NEG' => 'نفي',
    'PRO' => 'نهي',
    'INL' => 'حروف مقطعة',
    'ATT' => 'تنبيه',
    'DIST' => 'دلالة على البعد',
    'ADDR' => 'خطاب',
    _ => 'خاصية صرفية',
  };
}

class _TafsirSheet extends StatefulWidget {
  final _MushafAyah ayah;
  final Future<_MushafAyah?> Function(_MushafAyah currentAyah, bool next)
  loadAdjacentAyah;

  const _TafsirSheet({required this.ayah, required this.loadAdjacentAyah});

  @override
  State<_TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends State<_TafsirSheet> {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  late _MushafAyah _currentAyah;
  late Future<List<_RemoteTafsir>> _downloadedSourcesFuture;
  late Future<String?> _tafsirFuture;
  Future<List<_IrabWord>>? _irabWordsFuture;
  final Map<String, double?> _downloadProgressById = {};
  final Set<String> _downloadingSourceIds = {};
  String _selectedTafsirId = _builtInTafsirId;
  bool _isLoading = false;
  bool _showMoreTafsirs = false;
  final bool _sheetExpanded = false;
  bool _irabStateLoaded = false;
  bool _irabDownloaded = false;
  bool _isDownloadingIrab = false;
  double? _irabDownloadProgress;

  @override
  void initState() {
    super.initState();
    _currentAyah = widget.ayah;
    _downloadedSourcesFuture = _downloadedTafsirSources();
    _tafsirFuture = _loadSelectedTafsir();
    _refreshIrabState();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  Future<void> _refreshIrabState() async {
    final downloaded = await _isIrabDownloaded();
    if (!mounted) return;
    setState(() {
      _irabDownloaded = downloaded;
      _irabStateLoaded = true;
      _refreshIrabFuture();
    });
  }

  Future<String?> _loadSelectedTafsir() {
    return _getTafsirTextBySource(
      _selectedTafsirId,
      _currentAyah.surahNumber,
      _currentAyah.numberInSurah,
    );
  }

  Future<List<_IrabWord>> _loadCurrentIrab() {
    return _getIrabWords(_currentAyah.surahNumber, _currentAyah.numberInSurah);
  }

  void _refreshTafsirFuture() {
    _tafsirFuture = _loadSelectedTafsir();
  }

  void _refreshIrabFuture() {
    _irabWordsFuture = _irabDownloaded ? _loadCurrentIrab() : null;
  }

  Future<List<_IrabWord>>? _currentIrabFuture() {
    if (!_irabDownloaded) {
      return null;
    }
    return _irabWordsFuture ??= _loadCurrentIrab();
  }

  List<_TafsirDisplaySource> _displaySources(List<_RemoteTafsir> downloaded) {
    return [
      const _TafsirDisplaySource(
        id: _builtInTafsirId,
        name: _builtInTafsirName,
        subtitle: 'مرفق داخل التطبيق',
        accent: _tafsirTeal,
        icon: Icons.menu_book_rounded,
      ),
      _TafsirDisplaySource(
        id: _irabSourceId,
        name: 'إعراب القرآن',
        subtitle: _irabDownloaded ? 'متاح بدون إنترنت' : 'يحتاج تحميل',
        accent: _tafsirGold,
        icon: Icons.fact_check_rounded,
      ),
      for (final source in downloaded)
        _TafsirDisplaySource(
          id: source.id,
          name: source.name,
          subtitle: source.author,
          accent: source.accent,
          icon: Icons.menu_book_rounded,
        ),
    ];
  }

  Future<void> _changeAyah(bool next) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    final adjacentAyah = await widget.loadAdjacentAyah(_currentAyah, next);
    if (!mounted) return;

    if (adjacentAyah == null) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next ? 'لا توجد آية تالية' : 'لا توجد آية سابقة'),
          duration: const Duration(milliseconds: 900),
        ),
      );
      return;
    }

    setState(() {
      _currentAyah = adjacentAyah;
      _isLoading = false;
      _refreshTafsirFuture();
      _refreshIrabFuture();
    });
  }

  Future<void> _downloadSource(_RemoteTafsir source) async {
    if (_downloadingSourceIds.contains(source.id)) {
      return;
    }

    setState(() {
      _downloadingSourceIds.add(source.id);
      _downloadProgressById[source.id] = 0;
      _showMoreTafsirs = true;
    });

    try {
      await _downloadTafsirSource(
        source,
        onProgress: (progress) {
          if (!mounted) {
            return;
          }
          setState(() => _downloadProgressById[source.id] = progress);
        },
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _downloadingSourceIds.remove(source.id);
        _downloadProgressById.remove(source.id);
        _downloadedSourcesFuture = _downloadedTafsirSources();
        _selectedTafsirId = source.id;
        _showMoreTafsirs = false;
        _refreshTafsirFuture();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحميل ${source.name} وإضافته للنافذة'),
          duration: const Duration(milliseconds: 1200),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _downloadingSourceIds.remove(source.id);
        _downloadProgressById.remove(source.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تحميل ${source.name}. تأكد من اتصال الإنترنت.'),
          duration: const Duration(milliseconds: 1500),
        ),
      );
    }
  }

  Future<void> _downloadIrab() async {
    if (_isDownloadingIrab) return;

    setState(() {
      _isDownloadingIrab = true;
      _irabDownloadProgress = 0;
      _selectedTafsirId = _irabSourceId;
      _showMoreTafsirs = false;
    });

    try {
      await _downloadIrabSource(
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _irabDownloadProgress = progress);
        },
      );

      if (!mounted) return;
      setState(() {
        _isDownloadingIrab = false;
        _irabDownloadProgress = null;
        _irabDownloaded = true;
        _irabStateLoaded = true;
        _refreshIrabFuture();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحميل إعراب كلمات القرآن وإضافته للنافذة'),
          duration: Duration(milliseconds: 1300),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDownloadingIrab = false;
        _irabDownloadProgress = null;
        _irabStateLoaded = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تحميل الإعراب. تأكد من اتصال الإنترنت.'),
          duration: Duration(milliseconds: 1500),
        ),
      );
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (details.velocity.pixelsPerSecond.dx < -200) {
      _changeAyah(false);
    } else if (details.velocity.pixelsPerSecond.dx > 200) {
      _changeAyah(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isDark = _TafsirTheme.isDark(context);

    return FutureBuilder<List<_RemoteTafsir>>(
      future: _downloadedSourcesFuture,
      builder: (context, snapshot) {
        final downloaded = snapshot.data ?? const <_RemoteTafsir>[];
        final displaySources = _displaySources(downloaded);
        final downloadedIds = downloaded.map((source) => source.id).toSet();

        return GestureDetector(
          onHorizontalDragEnd: _onDragEnd,
          behavior: HitTestBehavior.opaque,
          child: DraggableScrollableSheet(
            controller: _sheetController,
            expand: false,
            initialChildSize: 0.88,
            minChildSize: 0.54,
            maxChildSize: 1,
            snap: true,
            snapSizes: const [0.64, 0.88, 1],
            builder: (context, scrollController) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  // DraggableScrollableSheet يعطي ارتفاعاً محدداً دائماً
                  // لكن كإجراء احتياطي نستخدم ارتفاع الشاشة
                  final sheetHeight = constraints.maxHeight.isFinite
                      ? constraints.maxHeight
                      : MediaQuery.sizeOf(context).height;
                  return Material(
                    color: Colors.transparent,
                    child: _CrystalGlassBox(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(_sheetExpanded ? 22 : 34),
                      ),
                      blur: 8,
                      opacity: 0.985,
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : const Color(0xFFE8DDC2),
                      gradientColors: isDark
                          ? const [
                              _tafsirDarkSurface,
                              _tafsirDarkSurfaceAlt,
                              Color(0xFF071211),
                            ]
                          : const [
                              Color(0xFFFFFEFA),
                              Color(0xFFFFFBF0),
                              Color(0xFFF7F1E4),
                            ],
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.42 : 0.20,
                          ),
                          blurRadius: 38,
                          spreadRadius: -8,
                          offset: const Offset(0, -12),
                        ),
                        BoxShadow(
                          color: _tafsirGold.withValues(
                            alpha: isDark ? 0.08 : 0.12,
                          ),
                          blurRadius: 24,
                          spreadRadius: -10,
                          offset: const Offset(0, -2),
                        ),
                      ],
                      padding: EdgeInsets.zero,
                      tint: isDark
                          ? _tafsirDarkSurface
                          : const Color(0xFFFFFEFA),
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(_sheetExpanded ? 22 : 34),
                        ),
                        child: SizedBox(
                          height: sheetHeight,
                          child: Column(
                            children: [
                              const _TafsirHandle(),
                              _TafsirHeader(
                                ayah: _currentAyah,
                                onClose: () => Navigator.pop(context),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(0, 8, 0, 14),
                                child: _TafsirSourceSelector(
                                  sources: displaySources,
                                  selectedId: _selectedTafsirId,
                                  onSelected: (sourceId) {
                                    setState(() {
                                      _selectedTafsirId = sourceId;
                                      if (sourceId != _irabSourceId) {
                                        _refreshTafsirFuture();
                                      }
                                    });
                                  },
                                ),
                              ),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  child: _selectedTafsirId == _irabSourceId
                                      ? _IrabContent(
                                          key: ValueKey(
                                            '${_currentAyah.globalNumber}:irab:$_irabDownloaded',
                                          ),
                                          ayah: _currentAyah,
                                          downloaded: _irabDownloaded,
                                          stateLoaded: _irabStateLoaded,
                                          downloading: _isDownloadingIrab,
                                          progress: _irabDownloadProgress,
                                          wordsFuture: _currentIrabFuture(),
                                          scrollController: scrollController,
                                          bottomPadding:
                                              (_showMoreTafsirs ? 18 : 22) +
                                              bottomInset,
                                          onDownload: _downloadIrab,
                                        )
                                      : FutureBuilder<String?>(
                                          key: ValueKey(
                                            '${_currentAyah.globalNumber}:$_selectedTafsirId',
                                          ),
                                          future: _tafsirFuture,
                                          builder: (context, tafsirSnapshot) {
                                            return _TafsirContent(
                                              ayah: _currentAyah,
                                              snapshot: tafsirSnapshot,
                                              scrollController:
                                                  scrollController,
                                              bottomPadding:
                                                  (_showMoreTafsirs ? 18 : 22) +
                                                  bottomInset,
                                            );
                                          },
                                        ),
                                ),
                              ),
                              _MoreTafsirsPanel(
                                expanded: _showMoreTafsirs,
                                sources: _remoteTafsirs,
                                downloadedIds: downloadedIds,
                                downloadingIds: _downloadingSourceIds,
                                progressById: _downloadProgressById,
                                irabDownloaded: _irabDownloaded,
                                irabDownloading: _isDownloadingIrab,
                                irabProgress: _irabDownloadProgress,
                                bottomInset: bottomInset,
                                onToggle: () {
                                  setState(
                                    () => _showMoreTafsirs = !_showMoreTafsirs,
                                  );
                                },
                                onDownload: _downloadSource,
                                onSelect: (source) {
                                  setState(() {
                                    _selectedTafsirId = source.id;
                                    _showMoreTafsirs = false;
                                    _refreshTafsirFuture();
                                  });
                                },
                                onDownloadIrab: _downloadIrab,
                                onSelectIrab: () {
                                  setState(() {
                                    _selectedTafsirId = _irabSourceId;
                                    _showMoreTafsirs = false;
                                  });
                                },
                              ),
                            ],
                          ), // Column
                        ), // SizedBox
                      ), // ClipRRect
                    ), // DecoratedBox
                  ); // Material
                }, // LayoutBuilder builder
              ); // LayoutBuilder
            }, // DraggableScrollableSheet builder
          ),
        );
      },
    );
  }
}

class _TafsirHandle extends StatelessWidget {
  const _TafsirHandle();

  @override
  Widget build(BuildContext context) {
    final isDark = _TafsirTheme.isDark(context);

    return Padding(
      padding: const EdgeInsets.only(top: 11, bottom: 7),
      child: Center(
        child: Container(
          width: 48,
          height: 5,
          decoration: BoxDecoration(
            color: isDark
                ? AppThemeColors.goldSoft.withValues(alpha: 0.58)
                : const Color(0xFFD4C39B),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

class _TafsirHeader extends StatelessWidget {
  final _MushafAyah ayah;
  final VoidCallback onClose;

  const _TafsirHeader({required this.ayah, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [Color(0xFF062B25), Color(0xFF0D433A), Color(0xFF09362E)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          border: Border.all(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF062B25).withValues(alpha: 0.28),
              blurRadius: 16,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            children: [
              Positioned(
                top: -30,
                left: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFD700).withValues(alpha: 0.001),
                  ),
                ),
              ),
              Positioned(
                bottom: -25,
                right: -15,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFD700).withValues(alpha: 0.001),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    _TafsirRoundButton(
                      icon: Icons.close_rounded,
                      tooltip: 'إغلاق',
                      onDark: true,
                      onPressed: onClose,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFFFD700,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(
                                  0xFFFFD700,
                                ).withValues(alpha: 0.02),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(width: 4),
                                Text(
                                  'الآية ${_toArabicDigits(ayah.numberInSurah)}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFFAEA),
                                    fontFamily: 'NotoSansArabic',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.normal,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'سورة ${ayah.surahName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'NotoSansArabic',
                                fontSize: 16,
                                fontWeight: FontWeight.normal,
                                height: 1.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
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

class _TafsirDisplaySource {
  final String id;
  final String name;
  final String subtitle;
  final Color accent;
  final IconData? icon;

  const _TafsirDisplaySource({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.accent,
    this.icon,
  });
}

class _TafsirRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool onDark;

  const _TafsirRoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Ink(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: onDark
                  ? Colors.white.withValues(alpha: 0.11)
                  : Colors.white,
              border: Border.all(
                color: onDark
                    ? Colors.white.withValues(alpha: 0.20)
                    : const Color(0xFFE6DCC6),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: onDark ? Colors.white : _tafsirTeal,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}

class _TafsirSourceSelector extends StatelessWidget {
  final List<_TafsirDisplaySource> sources;
  final String selectedId;
  final ValueChanged<String> onSelected;

  const _TafsirSourceSelector({
    required this.sources,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = _TafsirTheme.isDark(context);

    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: sources.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final source = sources[index];
          final selected = source.id == selectedId;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSelected(source.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: selected ? source.accent : _TafsirTheme.card(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? source.accent
                        : _TafsirTheme.border(context),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (selected ? source.accent : Colors.black)
                          .withValues(
                            alpha: selected ? 0.16 : (isDark ? 0.18 : 0.035),
                          ),
                      blurRadius: selected ? 14 : 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : (source.icon ?? Icons.menu_book_rounded),
                      color: selected ? Colors.white : source.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 9),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          source.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : _TafsirTheme.ink(context),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.normal,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          source.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.9)
                                : _TafsirTheme.muted(context),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                            fontWeight: FontWeight.normal,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TafsirContent extends StatelessWidget {
  final _MushafAyah ayah;
  final AsyncSnapshot<String?> snapshot;
  final ScrollController scrollController;
  final double bottomPadding;

  const _TafsirContent({
    required this.ayah,
    required this.snapshot,
    required this.scrollController,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    // Verse card — always visible regardless of tafsir state
    final verseCard = Container(
      decoration: BoxDecoration(
        color: _TafsirTheme.verseCard(context),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          topRight: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),
        border: Border.all(
          color: _TafsirTheme.softBorder(context).withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: _TafsirTheme.shadow(context),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _tafsirGold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.bookmarks_rounded,
                    color: _tafsirGold,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'نص الآية الكريمة',
                  style: TextStyle(
                    color: _TafsirTheme.ink(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13.5,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SelectableText(
              ayah.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: _TafsirTheme.ink(context),
                fontFamily: 'amiri',
                fontSize: 23,
                fontWeight: FontWeight.normal,
                height: 2.2,
              ),
            ),
          ],
        ),
      ),
    );

    // Tafsir section — depends on async state
    Widget tafsirSection;
    if (snapshot.connectionState == ConnectionState.waiting) {
      tafsirSection = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: _TafsirStateMessage(
          icon: Icons.hourglass_top_rounded,
          message: 'جاري تجهيز التفسير',
          loading: true,
        ),
      );
    } else if (snapshot.hasError) {
      tafsirSection = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: _TafsirStateMessage(
          icon: Icons.cloud_off_rounded,
          message: 'تعذر تحميل التفسير',
        ),
      );
    } else {
      final tafsir = snapshot.data;
      if (tafsir == null || tafsir.trim().isEmpty) {
        tafsirSection = const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: _TafsirStateMessage(
            icon: Icons.info_outline_rounded,
            message: 'لا يوجد تفسير لهذه الآية في المصدر الحالي',
          ),
        );
      } else {
        tafsirSection = Container(
          decoration: BoxDecoration(
            color: _TafsirTheme.card(context),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              topRight: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
            border: Border.all(
              color: _TafsirTheme.softBorder(context).withValues(alpha: 0.02),
            ),
            boxShadow: [
              BoxShadow(
                color: _tafsirTeal.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                SelectableText(
                  tafsir,
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: _TafsirTheme.bodyInk(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 16.5,
                    fontWeight: FontWeight.normal,
                    height: 1.85,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return SingleChildScrollView(
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(12, 10, 12, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [verseCard, const SizedBox(height: 14), tafsirSection],
      ),
    );
  }
}

class _IrabContent extends StatelessWidget {
  final _MushafAyah ayah;
  final bool downloaded;
  final bool stateLoaded;
  final bool downloading;
  final double? progress;
  final Future<List<_IrabWord>>? wordsFuture;
  final ScrollController scrollController;
  final double bottomPadding;
  final VoidCallback onDownload;

  const _IrabContent({
    super.key,
    required this.ayah,
    required this.downloaded,
    required this.stateLoaded,
    required this.downloading,
    required this.progress,
    required this.wordsFuture,
    required this.scrollController,
    required this.bottomPadding,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    if (!stateLoaded) {
      return const _TafsirStateMessage(
        icon: Icons.hourglass_top_rounded,
        message: 'جاري فحص ملف الإعراب',
        loading: true,
      );
    }

    if (!downloaded) {
      return _IrabDownloadPrompt(
        downloading: downloading,
        progress: progress,
        onDownload: onDownload,
      );
    }

    final future = wordsFuture;
    if (future == null) {
      return const _TafsirStateMessage(
        icon: Icons.hourglass_top_rounded,
        message: 'جاري تجهيز الإعراب',
        loading: true,
      );
    }

    return FutureBuilder<List<_IrabWord>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _TafsirStateMessage(
            icon: Icons.hourglass_top_rounded,
            message: 'جاري تجهيز الإعراب',
            loading: true,
          );
        }

        if (snapshot.hasError) {
          return const _TafsirStateMessage(
            icon: Icons.error_outline_rounded,
            message: 'تعذر قراءة ملف الإعراب',
          );
        }

        final words = snapshot.data ?? const <_IrabWord>[];
        if (words.isEmpty) {
          return const _TafsirStateMessage(
            icon: Icons.info_outline_rounded,
            message: 'لا يوجد إعراب لهذه الآية في المصدر الحالي',
          );
        }

        return SingleChildScrollView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, 14, 18, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: _TafsirTheme.card(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _TafsirTheme.softBorder(context)),
                  boxShadow: [
                    BoxShadow(
                      color: _TafsirTheme.shadow(context),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _tafsirGold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.text_snippet_rounded,
                              color: _tafsirGold,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'الآية المختارة',
                              style: TextStyle(
                                color: _TafsirTheme.ink(context),
                                fontFamily: 'NotoSansArabic',
                                fontSize: 15,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        ayah.text,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          color: _TafsirTheme.ink(context),
                          fontFamily: 'amiri',
                          fontSize: 24,
                          fontWeight: FontWeight.normal,
                          height: 2.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const _IrabSourceNote(),
              const SizedBox(height: 12),
              for (final word in words) ...[
                _IrabWordCard(word: word),
                const SizedBox(height: 12),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _IrabDownloadPrompt extends StatelessWidget {
  final bool downloading;
  final double? progress;
  final VoidCallback onDownload;

  const _IrabDownloadPrompt({
    required this.downloading,
    required this.progress,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final progressText = progress == null
        ? 'جاري التحميل'
        : '${_toArabicDigits((progress! * 100).clamp(0, 100).round())}%';

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 28),
            ),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _TafsirTheme.card(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _TafsirTheme.softBorder(context)),
                  boxShadow: [
                    BoxShadow(
                      color: _TafsirTheme.shadow(context),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_tafsirTeal, Color(0xFF0A4B40)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: _tafsirTeal.withOpacity(0.18),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_fix_high_rounded,
                          color: _tafsirGold,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'حمّل إعراب كلمات القرآن',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _TafsirTheme.ink(context),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'سيظهر الإعراب كلمة كلمة داخل نفس النافذة، ويُتاح للاستخدام دون اتصال بعد التحميل.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _TafsirTheme.muted(context),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                          fontWeight: FontWeight.normal,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (downloading) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            color: _tafsirTeal,
                            backgroundColor: _tafsirTeal.withValues(
                              alpha: 0.14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          progressText,
                          style: TextStyle(
                            color: _TafsirTheme.muted(context),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ] else
                        SizedBox(
                          height: 46,
                          child: FilledButton.icon(
                            onPressed: onDownload,
                            icon: const Icon(Icons.download_rounded),
                            label: const Text('تحميل الإعراب'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _tafsirTeal,
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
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
      },
    );
  }
}

class _IrabSourceNote extends StatelessWidget {
  const _IrabSourceNote();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _tafsirGold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _tafsirGold.withValues(alpha: 0.22)),
      ),
    );
  }
}

class _IrabWordCard extends StatelessWidget {
  final _IrabWord word;

  const _IrabWordCard({required this.word});

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      word.type,
      if (word.caseLabel != null) word.caseLabel!,
      if (word.root != null) 'الجذر: ${word.root}',
      if (word.lemma != null) 'أصل الكلمة: ${word.lemma}',
      ...word.features.where((item) => item != 'خاصية صرفية'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _TafsirTheme.card(context),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          topRight: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),
        border: Border.all(
          color: _TafsirTheme.softBorder(context).withValues(alpha: 0.01),
        ),
        boxShadow: [
          BoxShadow(
            color: _TafsirTheme.shadow(context),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _tafsirTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      _toArabicDigits(word.position),
                      style: const TextStyle(
                        color: _tafsirTeal,
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SelectableText(
                    word.text,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: _TafsirTheme.ink(context),
                      fontFamily: 'amiri',
                      fontSize: 23,
                      fontWeight: FontWeight.normal,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: _tafsirTeal.withValues(
                  alpha: _TafsirTheme.isDark(context) ? 0.12 : 0.05,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _tafsirTeal.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: SelectableText(
                  word.analysis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: _TafsirTheme.bodyInk(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14.5,
                    fontWeight: FontWeight.normal,
                    height: 1.55,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (word.segmentAnalyses.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final segment in word.segmentAnalyses)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: SelectableText(
                    '• $segment',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: _TafsirTheme.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 14.5,
                      fontWeight: FontWeight.normal,
                      height: 1.5,
                    ),
                  ),
                ),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final chip in chips)
                  _IrabChip(label: chip, highlighted: chip == word.caseLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IrabChip extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _IrabChip({required this.label, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlighted
            ? _tafsirTeal.withValues(alpha: 0.14)
            : _TafsirTheme.surfaceAlt(context),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted
              ? _tafsirTeal.withValues(alpha: 0.3)
              : _tafsirMuted.withValues(alpha: 0.14),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            color: highlighted
                ? (_TafsirTheme.isDark(context)
                      ? AppThemeColors.emeraldBright
                      : _tafsirTeal)
                : _TafsirTheme.ink(context),
            fontFamily: 'NotoSansArabic',
            fontSize: 12,
            fontWeight: FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _TafsirStateMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool loading;

  const _TafsirStateMessage({
    required this.icon,
    required this.message,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = _TafsirTheme.muted(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: _tafsirTeal,
                ),
              )
            else
              Icon(icon, color: muted, size: 34),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontFamily: 'NotoSansArabic',
                fontSize: 15.5,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTafsirsPanel extends StatelessWidget {
  final bool expanded;
  final List<_RemoteTafsir> sources;
  final Set<String> downloadedIds;
  final Set<String> downloadingIds;
  final Map<String, double?> progressById;
  final bool irabDownloaded;
  final bool irabDownloading;
  final double? irabProgress;
  final double bottomInset;
  final VoidCallback onToggle;
  final ValueChanged<_RemoteTafsir> onDownload;
  final ValueChanged<_RemoteTafsir> onSelect;
  final VoidCallback onDownloadIrab;
  final VoidCallback onSelectIrab;

  const _MoreTafsirsPanel({
    required this.expanded,
    required this.sources,
    required this.downloadedIds,
    required this.downloadingIds,
    required this.progressById,
    required this.irabDownloaded,
    required this.irabDownloading,
    required this.irabProgress,
    required this.bottomInset,
    required this.onToggle,
    required this.onDownload,
    required this.onSelect,
    required this.onDownloadIrab,
    required this.onSelectIrab,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = _TafsirTheme.isDark(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: _TafsirTheme.card(context),
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFE3E9E2),
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 10, 18, 10 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _tafsirTeal.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.library_add_rounded,
                          color: _tafsirTeal,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'مصادر التفسير والإعراب',
                          style: TextStyle(
                            color: _TafsirTheme.ink(context),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 14.5,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_up_rounded,
                        color: _TafsirTheme.muted(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _IrabDownloadTile(
                        downloaded: irabDownloaded,
                        downloading: irabDownloading,
                        progress: irabProgress,
                        onDownload: onDownloadIrab,
                        onSelect: onSelectIrab,
                      ),
                      const SizedBox(height: 8),
                      for (final source in sources) ...[
                        _MoreTafsirTile(
                          source: source,
                          downloaded: downloadedIds.contains(source.id),
                          downloading: downloadingIds.contains(source.id),
                          progress: progressById[source.id],
                          onDownload: () => onDownload(source),
                          onSelect: () => onSelect(source),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IrabDownloadTile extends StatelessWidget {
  final bool downloaded;
  final bool downloading;
  final double? progress;
  final VoidCallback onDownload;
  final VoidCallback onSelect;

  const _IrabDownloadTile({
    required this.downloaded,
    required this.downloading,
    required this.progress,
    required this.onDownload,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final progressText = progress == null
        ? 'جاري التحميل'
        : '${_toArabicDigits((progress! * 100).clamp(0, 100).round())}%';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _TafsirTheme.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _tafsirGold.withValues(alpha: 0.24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _tafsirGold.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                downloaded
                    ? Icons.download_done_rounded
                    : Icons.auto_fix_high_rounded,
                color: _tafsirGold,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _irabSourceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _TafsirTheme.ink(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    downloading
                        ? progressText
                        : 'إعراب الآية كلمة كلمة من $_irabSourceCredit',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _TafsirTheme.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 14.5,
                      fontWeight: FontWeight.normal,
                      height: 1.38,
                    ),
                  ),
                  if (downloading) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        color: _tafsirGold,
                        backgroundColor: _tafsirGold.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: downloading
                  ? null
                  : downloaded
                  ? onSelect
                  : onDownload,
              icon: Icon(
                downloaded
                    ? Icons.visibility_rounded
                    : downloading
                    ? Icons.downloading_rounded
                    : Icons.download_rounded,
                size: 18,
              ),
              label: Text(
                downloaded
                    ? 'عرض'
                    : downloading
                    ? 'تحميل'
                    : 'تحميل',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _tafsirTeal,
                disabledBackgroundColor: _tafsirTeal.withValues(alpha: 0.24),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreTafsirTile extends StatelessWidget {
  final _RemoteTafsir source;
  final bool downloaded;
  final bool downloading;
  final double? progress;
  final VoidCallback onDownload;
  final VoidCallback onSelect;

  const _MoreTafsirTile({
    required this.source,
    required this.downloaded,
    required this.downloading,
    required this.progress,
    required this.onDownload,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final progressText = progress == null
        ? 'جاري التحميل'
        : '${_toArabicDigits((progress! * 100).clamp(0, 100).round())}%';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: _TafsirTheme.card(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: source.accent.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: source.accent.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: source.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                downloaded
                    ? Icons.download_done_rounded
                    : Icons.auto_stories_rounded,
                color: source.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    source.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _TafsirTheme.ink(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    downloading ? progressText : source.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _TafsirTheme.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  if (downloading) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        color: source.accent,
                        backgroundColor: source.accent.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: downloading
                  ? null
                  : downloaded
                  ? onSelect
                  : onDownload,
              icon: Icon(
                downloaded
                    ? Icons.visibility_rounded
                    : downloading
                    ? Icons.downloading_rounded
                    : Icons.download_rounded,
                size: 18,
              ),
              label: Text(
                downloaded
                    ? 'قراءة'
                    : downloading
                    ? 'تحميل'
                    : 'تحميل',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: source.accent,
                disabledBackgroundColor: source.accent.withValues(alpha: 0.24),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseMarker extends StatelessWidget {
  final int number;

  const _VerseMarker({required this.number});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      height: 26,
      child: CustomPaint(
        painter: _VerseMarkerPainter(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 1.0),
            child: Text(
              _toArabicDigits(number),
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Color(0xFF1E1E1E),
                fontFamily: 'NotoSansArabic',
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LongPressVerseMarker extends StatelessWidget {
  final _MushafAyah ayah;
  final void Function(_MushafAyah ayah) onAyahLongPress;

  const _LongPressVerseMarker({
    required this.ayah,
    required this.onAyahLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      gestures: {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: _ayahHoldDuration),
              (recognizer) {
                recognizer.onLongPressStart = (_) => onAyahLongPress(ayah);
              },
            ),
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: _VerseMarker(number: ayah.numberInSurah),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;

  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF555555),
              fontFamily: 'NotoSansArabic',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseMarkerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 1.0;

    final goldFill = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE2C974), Color(0xFFC59F2D), Color(0xFFE2C974)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldStroke = Paint()
      ..color = const Color(0xFFC59F2D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final tealFill = Paint()
      ..color = const Color(0xFF0E6F61)
      ..style = PaintingStyle.fill;

    final creamFill = Paint()
      ..color = const Color(0xFFFCF9EE)
      ..style = PaintingStyle.fill;

    final path1 = Path();
    final path2 = Path();
    final r1 = outerRadius;
    final r2 = outerRadius * 0.85;

    path1.moveTo(center.dx + r1, center.dy);
    path1.lineTo(center.dx, center.dy - r1);
    path1.lineTo(center.dx - r1, center.dy);
    path1.lineTo(center.dx, center.dy + r1);
    path1.close();

    final cos45 = math.cos(math.pi / 4);
    final sin45 = math.sin(math.pi / 4);
    path2.moveTo(center.dx + r1 * cos45, center.dy + r1 * sin45);
    path2.lineTo(center.dx - r1 * sin45, center.dy + r1 * cos45);
    path2.lineTo(center.dx - r1 * cos45, center.dy - r1 * sin45);
    path2.lineTo(center.dx + r1 * sin45, center.dy - r1 * cos45);
    path2.close();

    canvas.drawPath(path1, goldFill);
    canvas.drawPath(path2, goldFill);
    canvas.drawPath(path1, goldStroke);
    canvas.drawPath(path2, goldStroke);

    canvas.drawCircle(center, r2, goldFill);
    canvas.drawCircle(center, r2, goldStroke);

    canvas.drawCircle(center, r2 * 0.85, tealFill);

    canvas.drawCircle(center, r2 * 0.70, creamFill);

    final dotPaint = Paint()
      ..color = const Color(0xFFC59F2D)
      ..style = PaintingStyle.fill;

    final dotOffset = r2 * 0.78;
    canvas.drawCircle(Offset(center.dx + dotOffset, center.dy), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx - dotOffset, center.dy), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx, center.dy + dotOffset), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx, center.dy - dotOffset), 1.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MushafPage {
  final int number;
  final int juz;
  final List<_MushafSection> sections;

  const _MushafPage({
    required this.number,
    required this.juz,
    required this.sections,
  });

  String get displayTitle {
    final names = <String>[];
    for (final section in sections) {
      if (!names.contains(section.surahName)) {
        names.add(section.surahName);
      }
    }
    return names.join('، ');
  }
}

class _MushafSection {
  final int surahNumber;
  final String surahName;
  final List<_MushafAyah> ayahs;

  const _MushafSection({
    required this.surahNumber,
    required this.surahName,
    required this.ayahs,
  });

  bool get startsFromBeginning =>
      ayahs.isNotEmpty && ayahs.first.numberInSurah == 1;

  bool get needsBasmala =>
      startsFromBeginning && surahNumber != 1 && surahNumber != 9;
}

class _MushafSurah {
  final int number;
  final String name;
  final List<_MushafAyah> ayahs;

  const _MushafSurah({
    required this.number,
    required this.name,
    required this.ayahs,
  });
}

class _MushafAyah {
  final int globalNumber;
  final int numberInSurah;
  final int surahNumber;
  final String surahName;
  final String text;
  final int page;
  final int juz;

  const _MushafAyah({
    required this.globalNumber,
    required this.numberInSurah,
    required this.surahNumber,
    required this.surahName,
    required this.text,
    required this.page,
    required this.juz,
  });

  _MushafAyah copyWith({int? page}) {
    return _MushafAyah(
      globalNumber: globalNumber,
      numberInSurah: numberInSurah,
      surahNumber: surahNumber,
      surahName: surahName,
      text: text,
      page: page ?? this.page,
      juz: juz,
    );
  }
}

int _readInt(Object? value) {
  if (value is int) {
    return value;
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _decodeMojibake(Object? value) {
  final text = value?.toString() ?? '';
  if (text.isEmpty) {
    return text;
  }

  if (!_looksMojibake(text)) {
    return text.replaceAll('\ufeff', '').trim();
  }

  try {
    return utf8
        .decode(_windows1252Bytes(text), allowMalformed: true)
        .replaceAll('\ufeff', '')
        .trim();
  } catch (_) {
    return text.replaceAll('\ufeff', '').trim();
  }
}

bool _looksMojibake(String text) {
  return text.contains('Ø') ||
      text.contains('Ù') ||
      text.contains('Û') ||
      text.contains('Ú') ||
      text.contains('ï»¿');
}

List<int> _windows1252Bytes(String text) {
  final bytes = <int>[];
  for (final rune in text.runes) {
    final mapped = _windows1252ReverseMap[rune];
    if (mapped != null) {
      bytes.add(mapped);
    } else if (rune <= 0xFF) {
      bytes.add(rune);
    } else {
      throw const FormatException('Unsupported mojibake character');
    }
  }
  return bytes;
}

String _cleanSurahName(String value) {
  final normalized = value
      .replaceAll(_arabicMarks, '')
      .replaceAll('ٱ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('آ', 'ا')
      .trim();

  return normalized.replaceFirst(RegExp(r'^سور[ةه]\s*'), '').trim();
}

String _stripOpeningBasmala({
  required String text,
  required int surahNumber,
  required int numberInSurah,
}) {
  if (numberInSurah != 1 || surahNumber == 1 || surahNumber == 9) {
    return text;
  }

  const basmalaVariants = [
    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
  ];

  for (final basmala in basmalaVariants) {
    if (text.startsWith(basmala)) {
      return text.substring(basmala.length).trim();
    }
  }

  return text;
}

String _cleanQuranText(String text) {
  return text
      .replaceAll(_unsupportedQuranMarks, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _toArabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value.toString().replaceAllMapped(
    RegExp(r'\d'),
    (match) => digits[int.parse(match.group(0)!)],
  );
}

final RegExp _arabicMarks = RegExp(
  r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
);

final RegExp _unsupportedQuranMarks = RegExp(r'[\u06DD-\u06ED]');

const Map<int, int> _windows1252ReverseMap = {
  0x20AC: 0x80,
  0x201A: 0x82,
  0x0192: 0x83,
  0x201E: 0x84,
  0x2026: 0x85,
  0x2020: 0x86,
  0x2021: 0x87,
  0x02C6: 0x88,
  0x2030: 0x89,
  0x0160: 0x8A,
  0x2039: 0x8B,
  0x0152: 0x8C,
  0x017D: 0x8E,
  0x2018: 0x91,
  0x2019: 0x92,
  0x201C: 0x93,
  0x201D: 0x94,
  0x2022: 0x95,
  0x2013: 0x96,
  0x2014: 0x97,
  0x02DC: 0x98,
  0x2122: 0x99,
  0x0161: 0x9A,
  0x203A: 0x9B,
  0x0153: 0x9C,
  0x017E: 0x9E,
  0x0178: 0x9F,
};

class _CrystalGlassBox extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final List<Color>? gradientColors;
  final Color borderColor;
  final double blur;
  final double opacity;
  final List<BoxShadow>? boxShadow;

  const _CrystalGlassBox({
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.gradientColors,
    this.borderColor = const Color(0xFFE8DDC2),
    this.blur = 8,
    this.opacity = 0.98,
    this.boxShadow,
    required this.padding,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: opacity),
            borderRadius: borderRadius,
            border: Border.all(color: borderColor, width: 1.05),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors:
                  gradientColors ??
                  const [
                    Color(0xFFFFFEFA),
                    Color(0xFFFFFBF0),
                    Color(0xFFF7F1E4),
                  ],
            ),
            boxShadow:
                boxShadow ??
                [
                  BoxShadow(
                    color: Color(0x33031310),
                    blurRadius: 34,
                    spreadRadius: -8,
                    offset: Offset(0, -10),
                  ),
                  BoxShadow(
                    color: Color(0x22C2A544),
                    blurRadius: 22,
                    spreadRadius: -12,
                    offset: Offset(0, -2),
                  ),
                ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PageSelectionDialog extends StatefulWidget {
  final int initialPage;
  final ValueChanged<int> onPageSelected;

  const _PageSelectionDialog({
    required this.initialPage,
    required this.onPageSelected,
  });

  @override
  State<_PageSelectionDialog> createState() => _PageSelectionDialogState();
}

class _PageSelectionDialogState extends State<_PageSelectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<int> _filteredPages = List.generate(604, (index) => index + 1);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _filteredPages = List.generate(604, (index) => index + 1);
      });
      return;
    }

    final queryInt = int.tryParse(query) ?? _parseArabicDigits(query);
    if (queryInt != null) {
      setState(() {
        _filteredPages = List.generate(604, (index) => index + 1)
            .where((page) => page.toString().contains(queryInt.toString()))
            .toList();
      });
    } else {
      setState(() {
        _filteredPages = [];
      });
    }
  }

  int? _parseArabicDigits(String input) {
    const arabicDigits = {
      '٠': 0,
      '١': 1,
      '٢': 2,
      '٣': 3,
      '٤': 4,
      '٥': 5,
      '٦': 6,
      '٧': 7,
      '٨': 8,
      '٩': 9,
    };
    String english = '';
    for (int i = 0; i < input.length; i++) {
      final char = input[i];
      if (arabicDigits.containsKey(char)) {
        english += arabicDigits[char].toString();
      } else {
        return null;
      }
    }
    return int.tryParse(english);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: _TafsirTheme.card(context),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 480),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.find_in_page_rounded,
                  color: Color(0xFF0E6F61),
                ),
                const SizedBox(width: 10),
                Text(
                  'الانتقال إلى صفحة',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _TafsirTheme.ink(context),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  color: _TafsirTheme.muted(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: 'اكتب رقم الصفحة...',
                hintStyle: TextStyle(color: _TafsirTheme.muted(context)),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF0E6F61),
                ),
                fillColor: _TafsirTheme.surfaceAlt(context),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 14,
                color: _TafsirTheme.ink(context),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _filteredPages.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد صفحة مطابقة',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          color: _TafsirTheme.muted(context),
                        ),
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 1.1,
                          ),
                      itemCount: _filteredPages.length,
                      itemBuilder: (context, index) {
                        final page = _filteredPages[index];
                        final isCurrent = page == widget.initialPage;
                        return Material(
                          color: isCurrent
                              ? const Color(0xFF0E6F61)
                              : _TafsirTheme.surfaceAlt(context),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onPageSelected(page);
                            },
                            child: Center(
                              child: Text(
                                _toArabicDigits(page),
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isCurrent
                                      ? Colors.white
                                      : _TafsirTheme.ink(context),
                                ),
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

class _JuzSelectionDialog extends StatelessWidget {
  final int currentJuz;
  final ValueChanged<int> onJuzSelected;

  const _JuzSelectionDialog({
    required this.currentJuz,
    required this.onJuzSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: _TafsirTheme.card(context),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 450),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.grid_view_rounded, color: Color(0xFF0E6F61)),
                const SizedBox(width: 10),
                Text(
                  'الانتقال إلى جزء',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _TafsirTheme.ink(context),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  color: _TafsirTheme.muted(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.3,
                ),
                itemCount: 30,
                itemBuilder: (context, index) {
                  final juz = index + 1;
                  final isCurrent = juz == currentJuz;
                  return Material(
                    color: isCurrent
                        ? const Color(0xFF0E6F61)
                        : _TafsirTheme.surfaceAlt(context),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(context);
                        onJuzSelected(juz);
                      },
                      child: Center(
                        child: Text(
                          'الجزء ${_toArabicDigits(juz)}',
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isCurrent
                                ? Colors.white
                                : _TafsirTheme.ink(context),
                          ),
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

class _SurahSelectionDialog extends StatefulWidget {
  final ValueChanged<int> onSurahSelected;

  const _SurahSelectionDialog({required this.onSurahSelected});

  @override
  State<_SurahSelectionDialog> createState() => _SurahSelectionDialogState();
}

class _SurahSelectionDialogState extends State<_SurahSelectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<int> _filteredSurahIndexes = List.generate(114, (index) => index + 1);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _filteredSurahIndexes = List.generate(114, (index) => index + 1);
      });
      return;
    }

    setState(() {
      _filteredSurahIndexes = List.generate(114, (index) => index + 1).where((
        index,
      ) {
        final name = quran.getSurahNameArabic(index);
        final englishName = quran.getSurahName(index);
        return name.contains(query) ||
            englishName.toLowerCase().contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: _TafsirTheme.card(context),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 500),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.book_rounded, color: Color(0xFF0E6F61)),
                const SizedBox(width: 10),
                Text(
                  'الانتقال إلى سورة',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _TafsirTheme.ink(context),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  color: _TafsirTheme.muted(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: 'ابحث عن سورة...',
                hintStyle: TextStyle(color: _TafsirTheme.muted(context)),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF0E6F61),
                ),
                fillColor: _TafsirTheme.surfaceAlt(context),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 14,
                color: _TafsirTheme.ink(context),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _filteredSurahIndexes.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد سورة مطابقة',
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          color: _TafsirTheme.muted(context),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredSurahIndexes.length,
                      itemBuilder: (context, index) {
                        final surahNum = _filteredSurahIndexes[index];
                        final name = quran.getSurahNameArabic(surahNum);
                        final page = quran.getPageNumber(surahNum, 1);
                        final verseCount = quran.getVerseCount(surahNum);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: _TafsirTheme.surfaceAlt(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            onTap: () {
                              Navigator.pop(context);
                              widget.onSurahSelected(surahNum);
                            },
                            title: Text(
                              name,
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: _TafsirTheme.ink(context),
                              ),
                            ),
                            subtitle: Text(
                              'عدد الآيات: ${_toArabicDigits(verseCount)} • صفحة: ${_toArabicDigits(page)}',
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 12,
                                color: _TafsirTheme.muted(context),
                              ),
                            ),
                            trailing: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: Color(0xFF0E6F61),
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

