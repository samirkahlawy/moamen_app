import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moamen_app/safha_moshaf/safha_moshaf.dart';
import 'package:qvp_flutter/qvp_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

String? _resolveQvpLibraryPath() {
  final env = Platform.environment['QVP_LIB'];
  if (env != null && File(env).existsSync()) return env;

  const candidates = [
    'build/windows/x64/runner/Debug/qvp_ffi.dll',
    'build/windows/x64/runner/Release/qvp_ffi.dll',
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) return candidate;
  }

  final pubCache = Platform.environment['LOCALAPPDATA'];
  if (pubCache != null) {
    final hosted = Directory('$pubCache/Pub/Cache/hosted/pub.dev');
    if (hosted.existsSync()) {
      for (final entry in hosted.listSync()) {
        if (entry is Directory && entry.path.contains('qvp_flutter')) {
          final dll = File('${entry.path}/windows/qvp_ffi.dll');
          if (dll.existsSync()) return dll.path;
        }
      }
    }
  }
  return null;
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxTries = 60,
}) async {
  for (var i = 0; i < maxTries; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
}

Offset _wordCenterInWidget(
  WidgetTester tester,
  QvpPageViewState state,
  int surah,
  int ayah,
  int wordNum,
) {
  final qvpPage = state.page;
  final word = qvpPage.words.firstWhere(
    (w) => w.surah == surah && w.ayah == ayah && w.word == wordNum,
  );
  final boxes = qvpPage.wordBandsView([word.index]);
  expect(boxes, isNotEmpty);
  final box = boxes.first;
  final ctl = state.controller;
  final localX = ctl.offsetX + ((box.x0 + box.x1) / 2) * ctl.scale;
  final localY = ctl.offsetY + ((box.y0 + box.y1) / 2) * ctl.scale;
  final origin = tester.getTopLeft(find.byType(QvpPageView));
  return origin + Offset(localX, localY);
}

void main() {
  final libPath = _resolveQvpLibraryPath();

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
  });

  test('all 604 QVP pages and atlas load cleanly', () {
    if (libPath == null) return;
    final engine = QvpEngine.open(path: libPath);
    try {
      final atlas = engine.loadAtlas(
        File('assets/qvp/pages/atlas.qva').readAsBytesSync(),
      );
      expect(atlas.pages, 604);
      expect(atlas.pagesOfJuz(1), [1, 21]);
      expect(atlas.pagesOfJuz(2), [22, 41]);
      atlas.dispose();

      for (var p = 1; p <= 604; p++) {
        final padded = p.toString().padLeft(3, '0');
        final qvpFile = File('assets/qvp/pages/$padded.qvp');
        final wordsFile = File('assets/qvp/pages/$padded.words.json');
        expect(qvpFile.existsSync(), isTrue, reason: 'Missing $padded.qvp');
        expect(wordsFile.existsSync(), isTrue, reason: 'Missing $padded.words.json');

        final page = engine.loadPage(qvpFile.readAsBytesSync());
        try {
          page.attachWords(wordsFile.readAsStringSync());
          expect(page.page, p);
          expect(page.words, isNotEmpty, reason: 'No words on page $p');
        } finally {
          page.dispose();
        }
      }
    } finally {
      engine.dispose();
    }
  });

  testWidgets('tap and long-press on ayah open tafsir sheet in light and dark mode', (tester) async {
    if (libPath == null) return;
    SharedPreferences.setMockInitialValues({});

    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.light,
        home: MushafReaderScreen(
          initialPage: 2,
          qvpEngineFactory: () => QvpEngine.open(path: libPath),
        ),
      ),
    );

    await _pumpUntilFound(tester, find.byType(QvpPageView));
    expect(find.byType(QvpPageView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));

    final state = tester.state<QvpPageViewState>(find.byType(QvpPageView));
    final dressInfo = state.page.dressInfo();
    expect(dressInfo, isNotNull);
    expect(dressInfo!.surahHeader, isNotNull);
    expect(dressInfo.ayahMark, isNotNull);
    expect(dressInfo.pageFrame, isNull);
    final tapPoint = _wordCenterInWidget(tester, state, 2, 2, 1);

    // Tap word -> engine highlight + tafsir sheet opens
    await tester.tapAt(tapPoint);
    await tester.pump(const Duration(milliseconds: 350));
    await _pumpUntilFound(tester, find.text('تفسير الميسر'));
    await tester.pump(const Duration(milliseconds: 200));

    final activeHandles = state.page.highlightHandles();
    expect(activeHandles, hasLength(1));
    expect(state.page.highlightBoxesView(), isNotEmpty);

    expect(find.text('تفسير الميسر'), findsOneWidget);
    expect(find.textContaining('البقرة'), findsWidgets);

    // Dismiss tafsir sheet -> highlight removed
    Navigator.of(tester.element(find.text('تفسير الميسر'))).pop();
    await tester.pumpAndSettle();
    expect(state.page.highlightHandles(), isEmpty);

    // Long-press word -> tafsir sheet opens
    await tester.longPressAt(tapPoint);
    await tester.pump(const Duration(milliseconds: 250));
    await _pumpUntilFound(tester, find.text('تفسير الميسر'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('تفسير الميسر'), findsOneWidget);
    expect(state.page.highlightHandles(), hasLength(1));
    Navigator.of(tester.element(find.text('تفسير الميسر'))).pop();
    await tester.pumpAndSettle();
    expect(state.page.highlightHandles(), isEmpty);

    // Landscape + dark mode + bookmark persistence + juz boundary swipe
    await tester.binding.setSurfaceSize(const Size(915, 412));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: ThemeMode.dark,
        home: MushafReaderScreen(
          key: const ValueKey('page21'),
          initialPage: 21,
          qvpEngineFactory: () => QvpEngine.open(path: libPath),
        ),
      ),
    );
    await _pumpUntilFound(tester, find.byType(QvpPageView));
    await tester.pump(const Duration(milliseconds: 100));

    // Top bar starts hidden on open
    double barOpacity() => tester
        .widget<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .opacity;
    expect(barOpacity(), 0);

    // Tap empty corner of the QvpPageView to reveal the top bar
    // (wait past kDoubleTapTimeout so the GestureDetector resolves single tap)
    final viewRect = tester.getRect(find.byType(QvpPageView));
    await tester.tapAt(viewRect.topLeft + const Offset(12, 12));
    await tester.pump(const Duration(milliseconds: 450)); // resolve tap arena
    await tester.pump(const Duration(milliseconds: 300)); // finish slide/fade
    expect(barOpacity(), 1);

    expect(find.text('جزء ١'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('quran_bookmarked_pages'), contains('21'));

    // Swipe across Juz 1 -> Juz 2 boundary (page 21 -> page 22 in RTL)
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await _pumpUntilFound(tester, find.text('جزء ٢'));
    expect(find.text('جزء ٢'), findsOneWidget);
    // Bar stays visible until its 4s auto-hide timer fires
    expect(barOpacity(), 1);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 250));
    expect(barOpacity(), 0);
  });
}
