import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qvp_flutter/qvp_flutter.dart';

/// Shared source of [QvpPage] objects for mushaf passages drawn outside the
/// reader (search results, cards).
///
/// The reader owns its own private store; this one is small, pinned by live
/// users, and never evicts a page that is currently being painted.
class MushafPassageSource {
  MushafPassageSource._();

  static final MushafPassageSource instance = MushafPassageSource._();

  static const String _assetsDir = 'assets/qvp/pages';
  static const int _maxPages = 6;

  QvpEngine? _engine;
  Future<QvpEngine>? _engineFuture;

  final Map<int, QvpPage> _pages = <int, QvpPage>{};
  final Map<int, int> _pins = <int, int>{};
  final List<int> _order = <int>[];
  final Map<int, Future<QvpPage>> _inFlight = <int, Future<QvpPage>>{};
  bool _disposed = false;

  Future<QvpEngine> _ensureEngine() {
    if (_engine != null) return Future<QvpEngine>.value(_engine!);
    return _engineFuture ??= () async {
      final engine = QvpEngine.open();
      try {
        final data = await rootBundle.load('$_assetsDir/atlas.qva');
        engine.loadAtlas(data.buffer.asUint8List());
      } catch (_) {
        // The atlas is only used to locate pages; a missing one is not fatal
        // because callers pass the page number explicitly.
      }
      _engine = engine;
      return engine;
    }();
  }

  static String _padded(int pageNumber) =>
      pageNumber.toString().padLeft(3, '0');

  /// Loads [pageNumber] and pins it until [unpin] is called for the same page.
  Future<QvpPage> pin(int pageNumber) async {
    if (_disposed) throw StateError('MushafPassageSource was disposed');
    _pins[pageNumber] = (_pins[pageNumber] ?? 0) + 1;

    final cached = _pages[pageNumber];
    if (cached != null) {
      _touch(pageNumber);
      return cached;
    }

    final pending = _inFlight[pageNumber];
    if (pending != null) return pending;

    final future = () async {
      final engine = await _ensureEngine();
      final data = await rootBundle.load(
        '$_assetsDir/${_padded(pageNumber)}.qvp',
      );
      final page = engine.loadPage(data.buffer.asUint8List());
      try {
        final words = await rootBundle.load(
          '$_assetsDir/${_padded(pageNumber)}.words.json',
        );
        page.attachWords(words.buffer.asUint8List());
      } catch (_) {
        // The words sidecar is optional; geometry works without it.
      }
      _pages[pageNumber] = page;
      _touch(pageNumber);
      _evict();
      return page;
    }();

    _inFlight[pageNumber] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(pageNumber);
    }
  }

  /// Releases one pin taken by [pin].
  void unpin(int pageNumber) {
    final count = (_pins[pageNumber] ?? 1) - 1;
    if (count <= 0) {
      _pins.remove(pageNumber);
    } else {
      _pins[pageNumber] = count;
    }
    // بعد ما الصفحة تتحرر، الكاش يقدر يصغّر نفسه بدل ما يفضل متضخّم.
    _evict();
  }

  void _touch(int pageNumber) {
    _order.remove(pageNumber);
    _order.add(pageNumber);
  }

  void _evict() {
    while (_order.length > _maxPages) {
      final candidate = _order.firstWhere(
        (p) => (_pins[p] ?? 0) == 0,
        orElse: () => -1,
      );
      if (candidate == -1) return;
      _order.remove(candidate);
      _pages.remove(candidate)?.dispose();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final page in _pages.values) {
      page.dispose();
    }
    _pages.clear();
    _engine?.dispose();
    _engine = null;
  }
}

/// Draws one ayah as mushaf artwork (vector passage) instead of plain text.
///
/// Falls back to [fallback] while loading and if anything fails, so a search
/// result is never empty.
class MushafPassageCard extends StatefulWidget {
  const MushafPassageCard({
    super.key,
    required this.page,
    required this.surah,
    required this.ayah,
    required this.ink,
    required this.highlight,
    this.query,
    this.scale = 1.0,
    this.lineSpacing = 1.35,
    this.maxRows = 0,
    this.fallback,
  });

  /// Page number (1..604) that prints this ayah.
  final int page;
  final int surah;
  final int ayah;

  /// Ink colour for the passage.
  final Color ink;

  /// Band colour drawn behind the matched words.
  final Color highlight;

  /// Raw search query; matching words are highlighted with [highlight].
  final String? query;

  /// Layout scale in pixels per page unit. Tune to match the surrounding text.
  final double scale;
  final double lineSpacing;
  final int maxRows;
  final Widget? fallback;

  @override
  State<MushafPassageCard> createState() => _MushafPassageCardState();
}

class _MushafPassageCardState extends State<MushafPassageCard> {
  final MushafPassageSource _source = MushafPassageSource.instance;

  QvpPage? _page;
  QvpPassage? _passage;
  Object? _error;
  bool _loading = true;

  /// الصفحة اللي إحنا حاجزينها فعلاً (مش بالضرورة widget.page بعد تحديث الودجت).
  int? _pinnedPage;

  /// تخطيط المقطع والهايلايت محسوبين مرة واحدة لكل عرض.
  QvpPassageLayout? _layout;
  double? _layoutWidth;
  List<Rect> _bands = const <Rect>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MushafPassageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page ||
        oldWidget.surah != widget.surah ||
        oldWidget.ayah != widget.ayah) {
      _release();
      _load();
      return;
    }
    // نفس الآية بس الاستعلام أو المقاس اتغير: التخطيط والهايلايت لازم يتعادوا.
    if (oldWidget.query != widget.query ||
        oldWidget.scale != widget.scale ||
        oldWidget.lineSpacing != widget.lineSpacing ||
        oldWidget.maxRows != widget.maxRows) {
      _layoutWidth = null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _layout = null;
      _layoutWidth = null;
      _bands = const <Rect>[];
    });

    final pageNumber = widget.page;
    // صفحة غير صالحة: منعرضش الـ fallback ونحجز pin على صفحة مش موجودة.
    if (pageNumber < 1) {
      setState(() => _loading = false);
      return;
    }

    var pinTaken = false;
    try {
      // pin() بيزوّد العدّاد بشكل متزامن قبل أول await، فلو اللي بعده فشل
      // لازم نرجّعه — وإلا الصفحة تفضل محجوزة وما تتطردش من الكاش.
      final pending = _source.pin(pageNumber);
      pinTaken = true;
      final page = await pending;
      final passage = QvpPassage.load(
        <QvpPage>[page],
        widget.surah,
        widget.ayah,
        to: widget.ayah,
      );
      if (!mounted) {
        passage.dispose();
        _source.unpin(pageNumber);
        return;
      }
      setState(() {
        _page = page;
        _passage = passage;
        _pinnedPage = pageNumber;
        _loading = false;
      });
    } catch (error) {
      if (pinTaken) _source.unpin(pageNumber);
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _release() {
    _passage?.dispose();
    _passage = null;
    _page = null;
    _layout = null;
    _layoutWidth = null;
    _bands = const <Rect>[];

    // بنفكّ الصفحة اللي حجزناها فعلاً. استخدام widget.page هنا كان بيفكّ
    // صفحة غلط لما نفس الكارت يتبدّل بآية على صفحة تانية.
    final pinned = _pinnedPage;
    if (pinned != null) {
      _pinnedPage = null;
      _source.unpin(pinned);
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.fallback;
    if (_loading || _error != null || _passage == null || _page == null) {
      return fallback ?? const SizedBox(height: 48);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        _ensureLayout(width);

        final layout = _layout;
        if (layout == null) return fallback ?? const SizedBox(height: 48);

        return SizedBox(
          width: width,
          height: layout.height + 4,
          child: CustomPaint(
            painter: _MushafPassagePainter(
              layout: layout,
              pages: <int, QvpPage>{_pinnedPage ?? widget.page: _page!},
              ink: widget.ink,
              bands: _bands,
              bandColor: widget.highlight,
            ),
          ),
        );
      },
    );
  }

  /// يحسب تخطيط المقطع مرة واحدة لكل عرض، بدل ما يعيد تشكيل الآية
  /// في كل layout pass (وده اللي كان بيعمل تقطيع في السكرول).
  void _ensureLayout(double width) {
    final passage = _passage;
    if (passage == null) return;
    if (_layout != null && _layoutWidth == width) return;

    final next = passage.layout(
      QvpPassageSpec(
        width: width,
        scale: widget.scale,
        lineSpacing: widget.lineSpacing,
        padding: 2,
        align: QvpPassageAlign.right,
        maxRows: widget.maxRows,
        keepAyahMark: true,
      ),
    );

    _layout = next;
    _layoutWidth = width;
    _bands = next == null ? const <Rect>[] : _highlightBands(next);
  }

  /// Rects behind the words whose text contains the query.
  List<Rect> _highlightBands(QvpPassageLayout layout) {
    final raw = widget.query?.trim();
    if (raw == null || raw.isEmpty) return const <Rect>[];
    final query = _normalizeArabic(raw);
    if (query.isEmpty) return const <Rect>[];

    final page = _page;
    if (page == null) return const <Rect>[];

    final rects = <Rect>[];
    for (final word in layout.words) {
      String text;
      try {
        final index = page.findWord(word.surah, word.ayah, word.word);
        if (index < 0) continue;
        text = page.wordForm(index, 'search');
      } catch (_) {
        continue;
      }
      if (_normalizeArabic(text).contains(query)) {
        rects.add(
          Rect.fromLTRB(word.wordX0, word.wordY0, word.wordX1, word.wordY1),
        );
      }
    }
    return rects;
  }
}

/// Strips diacritics and unifies alef/ya/ta-marbuta forms so a query typed
/// without them still matches the mushaf text.
String _normalizeArabic(String input) {
  const diacritics = 'ًٌٍَُِّْـ';
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    if (diacritics.contains(ch)) continue;
    switch (ch) {
      case 'أ':
      case 'إ':
      case 'آ':
      case 'ٱ':
        buffer.write('ا');
        break;
      case 'ى':
        buffer.write('ي');
        break;
      case 'ة':
        buffer.write('ه');
        break;
      case 'ؤ':
        buffer.write('و');
        break;
      case 'ئ':
        buffer.write('ي');
        break;
      default:
        buffer.write(ch);
    }
  }
  return buffer.toString();
}

class _MushafPassagePainter extends CustomPainter {
  _MushafPassagePainter({
    required this.layout,
    required this.pages,
    required this.ink,
    required this.bands,
    required this.bandColor,
  });

  final QvpPassageLayout layout;
  final Map<int, QvpPage> pages;
  final Color ink;
  final List<Rect> bands;
  final Color bandColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (bands.isNotEmpty) {
      final paint = Paint()..color = bandColor;
      for (final rect in bands) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1.5), const Radius.circular(3)),
          paint,
        );
      }
    }
    paintPassage(canvas, layout, pages, ink);
  }

  @override
  bool shouldRepaint(covariant _MushafPassagePainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.ink != ink ||
        oldDelegate.bandColor != bandColor ||
        oldDelegate.bands.length != bands.length;
  }
}

