import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'package:moamen_app/app_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;

const List<QuranReciter> _quranReciters = [
  QuranReciter(
    id: 'yasser',
    name: 'ياسر الدوسري',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server11.mp3quran.net/yasser/',
    color: Color(0xFF0E8063),
  ),
  QuranReciter(
    id: 'afs',
    name: 'مشاري راشد العفاسي',
    title: 'حفص عن عاصم - ترتيل هادئ ومميز',
    serverUrl: 'https://server8.mp3quran.net/afs/',
    color: Color(0xFF9A6A12),
  ),
  QuranReciter(
    id: 'basit',
    name: 'عبدالباسط عبد الصمد',
    title: 'حفص عن عاصم - صوت مصري أصيل',
    serverUrl: 'https://server7.mp3quran.net/basit/',
    color: Color(0xFF7B3F3A),
  ),
  QuranReciter(
    id: 'minsh',
    name: 'محمد صديق المنشاوي',
    title: 'حفص عن عاصم - ترتيل خاشع',
    serverUrl: 'https://server10.mp3quran.net/minsh/',
    color: Color(0xFF356A8A),
  ),
  QuranReciter(
    id: 'maher',
    name: 'ماهر المعيقلي',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server12.mp3quran.net/maher/',
    color: Color(0xFF4F6F35),
  ),
  QuranReciter(
    id: 'sds',
    name: 'عبد الرحمن السديس',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server11.mp3quran.net/sds/',
    color: Color(0xFF474F7A),
  ),
  QuranReciter(
    id: 's_gmd',
    name: 'سعد الغامدي',
    title: 'حفص عن عاصم - ترتيل واضح',
    serverUrl: 'https://server7.mp3quran.net/s_gmd/',
    color: Color(0xFF8A5A44),
  ),
  QuranReciter(
    id: 'shatri',
    name: 'أبو بكر الشاطري',
    title: 'حفص عن عاصم - تلاوة نقية',
    serverUrl: 'https://server11.mp3quran.net/shatri/',
    color: Color(0xFF1B6F83),
  ),
  QuranReciter(
    id: 'warsh_husr',
    name: 'محمود خليل الحصري',
    title: 'ورش عن نافع',
    serverUrl: 'https://server13.mp3quran.net/husr/Rewayat-Warsh-A-n-Nafi/',
    color: Color(0xFF0F766E),
  ),
  QuranReciter(
    id: 'qaloon_husr',
    name: 'محمود خليل الحصري',
    title: 'قالون عن نافع',
    serverUrl: 'https://server13.mp3quran.net/husr/Rewayat-Qalon-A-n-Nafi/',
    color: Color(0xFF7C3AED),
  ),
  QuranReciter(
    id: 'qaloon_abi_nashit_waleed',
    name: 'وليد النائحي',
    title: 'قالون عن نافع من طريق أبي نشيط',
    serverUrl: 'https://server9.mp3quran.net/waleed/',
    color: Color(0xFF6D28D9),
  ),
  QuranReciter(
    id: 'bazzi_deban',
    name: 'أحمد ديبان',
    title: 'البزي عن ابن كثير',
    serverUrl:
        'https://server16.mp3quran.net/deban/Rewayat-Albizi-A-n-Ibn-Katheer/',
    color: Color(0xFFB45309),
  ),
  QuranReciter(
    id: 'qunbol_deban',
    name: 'أحمد ديبان',
    title: 'قنبل عن ابن كثير',
    serverUrl:
        'https://server16.mp3quran.net/deban/Rewayat-Qunbol-A-n-Ibn-Katheer/',
    color: Color(0xFF047857),
  ),
  QuranReciter(
    id: 'duri_abi_amr_husr',
    name: 'محمود خليل الحصري',
    title: 'الدوري عن أبي عمرو',
    serverUrl: 'https://server13.mp3quran.net/husr/Rewayat-Aldori-A-n-Abi-Amr/',
    color: Color(0xFF2563EB),
  ),
  QuranReciter(
    id: 'susi_soufi',
    name: 'عبدالرشيد صوفي',
    title: 'السوسي عن أبي عمرو',
    serverUrl:
        'https://server16.mp3quran.net/soufi/Rewayat-Assosi-A-n-Abi-Amr/',
    color: Color(0xFF9333EA),
  ),
  QuranReciter(
    id: 'ibn_thakwan_sultany',
    name: 'مفتاح السلطني',
    title: 'ابن ذكوان عن ابن عامر',
    serverUrl:
        'https://server14.mp3quran.net/muftah_sultany/Rewayat_Ibn-Thakwan-A-n-Ibn-Amer/',
    color: Color(0xFFC2410C),
  ),
  QuranReciter(
    id: 'hisham_deban',
    name: 'أحمد ديبان',
    title: 'هشام عن ابن عامر - سور مختارة',
    serverUrl:
        'https://server16.mp3quran.net/deban/Rewayat-Hesham-A-n-Abi-A-mer/',
    color: Color(0xFFBE123C),
    surahNumbers: [
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      13,
      85,
      90,
      92,
      93,
      94,
      95,
      99,
      100,
      101,
      103,
      105,
      107,
      108,
      110,
      112,
      113,
      114,
    ],
  ),
  QuranReciter(
    id: 'shubah_deban',
    name: 'أحمد ديبان',
    title: 'شعبة عن عاصم',
    serverUrl: 'https://server16.mp3quran.net/deban/Rewayat-Sho-bah-A-n-Asim/',
    color: Color(0xFF0F766E),
  ),
  QuranReciter(
    id: 'khalaf_hamzah_soufi',
    name: 'عبدالرشيد صوفي',
    title: 'خلف عن حمزة',
    serverUrl: 'https://server16.mp3quran.net/soufi/Rewayat-Khalaf-A-n-Hamzah/',
    color: Color(0xFF4F46E5),
  ),
  QuranReciter(
    id: 'duri_kisai_abdullah',
    name: 'محمد عبدالحكيم سعيد العبدالله',
    title: 'الدوري عن الكسائي',
    serverUrl:
        'https://server9.mp3quran.net/abdullah/Rewayat-AlDorai-A-n-Al-Kisa-ai/',
    color: Color(0xFF0369A1),
  ),
  QuranReciter(
    id: 'yaqub_mzroyee',
    name: 'ياسر المزروعي',
    title: 'قراءة يعقوب الحضرمي بروايتي رويس وروح',
    serverUrl: 'https://server9.mp3quran.net/mzroyee/',
    color: Color(0xFF15803D),
  ),
  QuranReciter(
    id: 'ibn_jammaz_deban',
    name: 'أحمد ديبان',
    title: 'ابن جماز عن أبي جعفر - سور مختارة',
    serverUrl:
        'https://server16.mp3quran.net/deban/Rewayat-Ibn-Jammaz-A-n-Abi-Ja-far/',
    color: Color(0xFFB91C1C),
    surahNumbers: [1, 93, 100, 102, 103, 109, 110, 111, 112, 113, 114],
  ),
  QuranReciter(
    id: 'warsh_asbahani_krm',
    name: 'محمد عبدالكريم',
    title: 'ورش عن نافع من طريق أبي بكر الأصبهاني',
    serverUrl:
        'https://server12.mp3quran.net/m_krm/Rewayat-Warsh-A-n-Nafi-Men-Tariq-Abi-Baker-Alasbahani/',
    color: Color(0xFF7C2D12),
  ),
  QuranReciter(
    id: 'warsh_azraq_deban',
    name: 'أحمد ديبان',
    title: 'ورش عن نافع من طريق الأزرق',
    serverUrl:
        'https://server16.mp3quran.net/deban/Rewayat-Warsh-A-n-Nafi-Men-Tariq-Alazraq/',
    color: Color(0xFF0891B2),
  ),
];

final List<int> _allSurahNumbers = List<int>.unmodifiable(
  List<int>.generate(114, (index) => index + 1),
);

abstract final class _ReciterColors {
  static Color background(BuildContext context) =>
      AppScreenColors.background(context);
  static Color surface(BuildContext context) =>
      AppScreenColors.surface(context);
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color muted(BuildContext context) => AppScreenColors.muted(context);
  static Color border(BuildContext context) => AppScreenColors.border(context);
  static const emerald = Color(0xFF176247);
  static const emeraldDark = Color(0xFF062B24);
  static const gold = Color(0xFFD4AF37);
}

class RecitersScreen extends StatelessWidget {
  const RecitersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ReciterColors.background(context),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      AppThemeColors.darkBackground,
                      AppThemeColors.darkSurface,
                      const Color(0xFF06100F),
                    ]
                  : const [
                      Color(0xFFFFFCF4),
                      Color(0xFFF8F5EE),
                      Color(0xFFF0EBE0),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const _RecitersHeader(),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 30 + bottomInset),
                sliver: SliverList.builder(
                  itemCount: _quranReciters.length,
                  itemBuilder: (context, index) {
                    final reciter = _quranReciters[index];
                    return _ReciterCard(
                          reciter: reciter,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ReciterSurahsScreen(reciter: reciter),
                              ),
                            );
                          },
                        )
                        .animate()
                        .fadeIn(
                          duration: 320.ms,
                          delay: (45 * index).ms,
                          curve: Curves.easeOut,
                        )
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          duration: 320.ms,
                          delay: (45 * index).ms,
                          curve: Curves.easeOutCubic,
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

class ReciterSurahsScreen extends StatefulWidget {
  const ReciterSurahsScreen({super.key, required this.reciter});

  final QuranReciter reciter;

  @override
  State<ReciterSurahsScreen> createState() => _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends State<ReciterSurahsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final http.Client _httpClient = http.Client();
  final Map<int, bool> _downloadedSurahs = {};
  String _query = '';
  bool _isDownloadingFullQuran = false;
  double? _fullQuranDownloadProgress;
  int? _currentFullDownloadSurah;
  String? _fullQuranDownloadError;

  @override
  void initState() {
    super.initState();
    _loadDownloadedSurahs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _httpClient.close();
    super.dispose();
  }

  Future<void> _loadDownloadedSurahs() async {
    final states = <int, bool>{};
    for (final number in widget.reciter.availableSurahs) {
      final file = await _audioFileFor(widget.reciter, number);
      states[number] = await file.exists();
    }
    if (!mounted) return;
    setState(
      () => _downloadedSurahs
        ..clear()
        ..addAll(states),
    );
  }

  List<int> get _filteredSurahs {
    final cleanQuery = _normalizeArabic(_query.trim());
    if (cleanQuery.isEmpty) {
      return widget.reciter.availableSurahs;
    }

    return widget.reciter.availableSurahs.where((number) {
      final arabicName = _normalizeArabic(quran.getSurahNameArabic(number));
      final englishName = quran.getSurahName(number).toLowerCase();
      return arabicName.contains(cleanQuery) ||
          englishName.contains(cleanQuery.toLowerCase()) ||
          number.toString() == cleanQuery;
    }).toList();
  }

  int get _downloadedCount =>
      _downloadedSurahs.values.where((downloaded) => downloaded).length;

  Future<void> _openPlayer(int surahNumber) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuranAudioPlayerScreen(
          reciter: widget.reciter,
          initialSurahNumber: surahNumber,
        ),
      ),
    );
    _loadDownloadedSurahs();
  }

  Future<void> _downloadFullQuran() async {
    if (_isDownloadingFullQuran) return;

    final currentStates = <int, bool>{};
    final pendingSurahs = <int>[];
    for (final number in widget.reciter.availableSurahs) {
      final file = await _audioFileFor(widget.reciter, number);
      final isDownloaded = await file.exists();
      currentStates[number] = isDownloaded;
      if (!isDownloaded) {
        pendingSurahs.add(number);
      }
    }

    if (!mounted) return;
    setState(
      () => _downloadedSurahs
        ..clear()
        ..addAll(currentStates),
    );

    if (pendingSurahs.isEmpty) {
      _showMessage(
        widget.reciter.isFullMushaf
            ? 'المصحف كامل محفوظ بالفعل بدون إنترنت'
            : 'كل السور المتاحة محفوظة بالفعل بدون إنترنت',
      );
      return;
    }

    final shouldDownload = await _confirmFullQuranDownload(
      pendingSurahs.length,
    );
    if (shouldDownload != true || !mounted) return;

    setState(() {
      _isDownloadingFullQuran = true;
      _fullQuranDownloadProgress = _downloadedCount / widget.reciter.surahCount;
      _currentFullDownloadSurah = pendingSurahs.first;
      _fullQuranDownloadError = null;
    });

    try {
      for (final surahNumber in pendingSurahs) {
        if (!mounted) return;
        setState(() => _currentFullDownloadSurah = surahNumber);

        await _downloadAudioFile(
          reciter: widget.reciter,
          surahNumber: surahNumber,
          client: _httpClient,
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              final currentProgress = progress ?? 0;
              _fullQuranDownloadProgress =
                  ((_downloadedCount + currentProgress) /
                          widget.reciter.surahCount)
                      .clamp(0.0, 1.0);
            });
          },
        );

        if (!mounted) return;
        setState(() {
          _downloadedSurahs[surahNumber] = true;
          _fullQuranDownloadProgress =
              (_downloadedCount / widget.reciter.surahCount).clamp(0.0, 1.0);
        });
      }

      if (!mounted) return;
      setState(() {
        _isDownloadingFullQuran = false;
        _fullQuranDownloadProgress = null;
        _currentFullDownloadSurah = null;
      });
      final collectionName = widget.reciter.isFullMushaf
          ? 'المصحف كاملًا'
          : 'كل السور المتاحة';
      _showMessage('تم تحميل $collectionName بصوت ${widget.reciter.name}');
    } catch (_) {
      if (!mounted) return;
      final collectionName = widget.reciter.isFullMushaf
          ? 'المصحف كاملًا'
          : 'السور المتاحة';
      setState(() {
        _isDownloadingFullQuran = false;
        _fullQuranDownloadProgress = null;
        _currentFullDownloadSurah = null;
        _fullQuranDownloadError =
            'تعذر تحميل $collectionName. تحقق من اتصال الإنترنت ثم حاول مرة أخرى.';
      });
    }
  }

  Future<bool?> _confirmFullQuranDownload(int pendingCount) {
    final title = widget.reciter.isFullMushaf
        ? 'تحميل المصحف كاملًا'
        : 'تحميل السور المتاحة';
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _ReciterColors.surface(context),
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: const Color.fromARGB(255, 24, 157, 133),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'سيتم تحميل ${_toArabicDigits(pendingCount)} سورة بصوت ${widget.reciter.name}.',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _ReciterColors.muted(context),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _ReciterColors.emeraldDark,
                            side: BorderSide(
                              color: _ReciterColors.border(context),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'إلغاء',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context).pop(true),
                          icon: const Icon(Icons.download_rounded),
                          label: const Text(
                            'تحميل',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.reciter.color,
                            foregroundColor: Color(0xFFF0EBE0),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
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
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textDirection: TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final filteredSurahs = _filteredSurahs;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ReciterColors.background(context),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _ReciterSurahsHeader(
              reciter: widget.reciter,
              onBack: () => Navigator.of(context).pop(),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: _SearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _FullQuranDownloadCard(
                  reciter: widget.reciter,
                  downloadedCount: _downloadedCount,
                  downloading: _isDownloadingFullQuran,
                  progress: _fullQuranDownloadProgress,
                  currentSurahNumber: _currentFullDownloadSurah,
                  errorMessage: _fullQuranDownloadError,
                  onPressed: _downloadFullQuran,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList.builder(
                itemCount: filteredSurahs.length,
                itemBuilder: (context, index) {
                  final surahNumber = filteredSurahs[index];
                  return _SurahAudioCard(
                    surahNumber: surahNumber,
                    downloaded: _downloadedSurahs[surahNumber] ?? false,
                    onTap: () => _openPlayer(surahNumber),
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

class QuranAudioPlayerScreen extends StatefulWidget {
  const QuranAudioPlayerScreen({
    super.key,
    required this.reciter,
    required this.initialSurahNumber,
  });

  final QuranReciter reciter;
  final int initialSurahNumber;

  @override
  State<QuranAudioPlayerScreen> createState() => _QuranAudioPlayerScreenState();
}

class _QuranAudioPlayerScreenState extends State<QuranAudioPlayerScreen> {
  final AudioPlayer _player = AudioPlayer();
  final http.Client _httpClient = http.Client();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  late int _surahNumber;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  PlayerState _playerState = PlayerState.stopped;
  bool _isPreparing = false;
  bool _isDownloaded = false;
  bool _isDownloading = false;
  double? _downloadProgress;
  String? _errorMessage;

  bool get _isPlaying => _playerState == PlayerState.playing;
  bool get _canGoPrevious => widget.reciter.previousSurah(_surahNumber) != null;
  bool get _canGoNext => widget.reciter.nextSurah(_surahNumber) != null;

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.reciter.hasSurah(widget.initialSurahNumber)
        ? widget.initialSurahNumber
        : widget.reciter.firstSurah;
    _bindPlayer();
    _refreshDownloadedState();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    _httpClient.close();
    super.dispose();
  }

  void _bindPlayer() {
    _subscriptions
      ..add(
        _player.onPlayerStateChanged.listen((state) {
          if (mounted) setState(() => _playerState = state);
        }),
      )
      ..add(
        _player.onDurationChanged.listen((duration) {
          if (mounted) setState(() => _duration = duration);
        }),
      )
      ..add(
        _player.onPositionChanged.listen((position) {
          if (mounted) setState(() => _position = position);
        }),
      )
      ..add(
        _player.onPlayerComplete.listen((_) {
          if (_canGoNext) {
            _changeSurah(1, autoPlay: true);
          }
        }),
      );
  }

  Future<void> _refreshDownloadedState() async {
    final file = await _audioFileFor(widget.reciter, _surahNumber);
    if (!mounted) return;
    setState(() => _isDownloaded = file.existsSync());
  }

  Future<void> _playOrPause() async {
    if (_isPreparing) return;

    if (_isPlaying) {
      await _player.pause();
      return;
    }

    if (_playerState == PlayerState.paused) {
      await _player.resume();
      return;
    }

    await _playCurrentSurah();
  }

  Future<void> _playCurrentSurah() async {
    setState(() {
      _isPreparing = true;
      _errorMessage = null;
    });

    try {
      final file = await _audioFileFor(widget.reciter, _surahNumber);
      final source = await file.exists()
          ? DeviceFileSource(file.path)
          : UrlSource(widget.reciter.audioUrl(_surahNumber));
      await _player.play(source);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'تعذر تشغيل السورة الآن. تأكد من اتصال الإنترنت أو حمّلها أولًا.';
      });
    } finally {
      if (mounted) setState(() => _isPreparing = false);
    }
  }

  Future<void> _changeSurah(int offset, {bool autoPlay = false}) async {
    final wasPlaying = _isPlaying || autoPlay;
    final nextNumber = offset > 0
        ? widget.reciter.nextSurah(_surahNumber)
        : widget.reciter.previousSurah(_surahNumber);
    if (nextNumber == null || nextNumber == _surahNumber) return;

    await _player.stop();
    if (!mounted) return;
    setState(() {
      _surahNumber = nextNumber;
      _duration = Duration.zero;
      _position = Duration.zero;
      _errorMessage = null;
    });
    await _refreshDownloadedState();
    if (wasPlaying) {
      await _playCurrentSurah();
    }
  }

  Future<void> _seek(double value) async {
    if (_duration == Duration.zero) return;
    await _player.seek(Duration(seconds: value.round()));
  }

  Future<void> _downloadCurrentSurah() async {
    if (_isDownloading || _isDownloaded) return;

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
      _errorMessage = null;
    });

    try {
      await _downloadAudioFile(
        reciter: widget.reciter,
        surahNumber: _surahNumber,
        client: _httpClient,
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _downloadProgress = progress);
        },
      );

      if (!mounted) return;
      setState(() {
        _isDownloaded = true;
        _isDownloading = false;
        _downloadProgress = null;
      });
      _showMessage('تم تحميل السورة للتشغيل بدون إنترنت');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _downloadProgress = null;
        _errorMessage = 'تعذر تحميل السورة. جرّب مرة أخرى عند توفر الإنترنت.';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textDirection: TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final surahName = quran.getSurahNameArabic(_surahNumber);
    final verseCount = quran.getVerseCount(_surahNumber);
    final revelation = _revelationType(_surahNumber);
    final progressMax = _duration.inSeconds <= 0
        ? 1.0
        : _duration.inSeconds.toDouble();
    final progressValue = _position.inSeconds.clamp(0, progressMax).toDouble();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ReciterColors.background(context),
        body: SafeArea(
          child: Column(
            children: [
              _PlayerTopBar(onBack: () => Navigator.of(context).pop()),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PlayerHero(
                        reciter: widget.reciter,
                        surahNumber: _surahNumber,
                        surahName: surahName,
                        verseCount: verseCount,
                        revelation: revelation,
                        downloaded: _isDownloaded,
                      ),
                      const SizedBox(height: 24),
                      _ProgressPanel(
                        value: progressValue,
                        max: progressMax,
                        position: _position,
                        duration: _duration,
                        onChanged: _duration == Duration.zero ? null : _seek,
                      ),
                      const SizedBox(height: 18),
                      if (_errorMessage != null) ...[
                        _ErrorBanner(message: _errorMessage!),
                        const SizedBox(height: 14),
                      ],
                      _PlayerControls(
                        isPlaying: _isPlaying,
                        isPreparing: _isPreparing,
                        canGoPrevious: _canGoPrevious,
                        canGoNext: _canGoNext,
                        onPrevious: () => _changeSurah(-1),
                        onPlayPause: _playOrPause,
                        onNext: () => _changeSurah(1),
                      ),
                      const SizedBox(height: 18),
                      _DownloadButton(
                        downloaded: _isDownloaded,
                        downloading: _isDownloading,
                        progress: _downloadProgress,
                        onPressed: _downloadCurrentSurah,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecitersHeader extends StatelessWidget {
  const _RecitersHeader();

  @override
  Widget build(BuildContext context) {
    final reciterCount = _toArabicDigits(_quranReciters.length);

    return SliverAppBar(
      expandedHeight: 286,
      pinned: true,
      stretch: true,
      elevation: 0,
      backgroundColor: _ReciterColors.emeraldDark,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'القراء',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Color(0xFFF0EBE0),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF062B24),
                    Color(0xFF176247),
                    Color(0xFF9A6A12),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
            ),
            Positioned(
              left: -36,
              bottom: -44,
              child: Icon(
                Icons.graphic_eq_rounded,
                size: 210,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Positioned(
              right: 22,
              bottom: 34,
              left: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'استمع للقرآن الكريم',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Amiri',
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'اختر قارئك والرواية، شغّل السور، وحمّل ما تحب للاستماع بدون إنترنت.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _HeaderChip(
                        icon: Icons.person_rounded,
                        label: '$reciterCount قارئ',
                      ),
                      const SizedBox(width: 8),
                      const _HeaderChip(
                        icon: Icons.menu_book_rounded,
                        label: 'القراءات',
                      ),
                      const SizedBox(width: 8),
                      const _HeaderChip(
                        icon: Icons.download_done_rounded,
                        label: 'حمل السور',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterCard extends StatelessWidget {
  const _ReciterCard({required this.reciter, required this.onTap});

  final QuranReciter reciter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: _ReciterColors.surface(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _ReciterColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: AppScreenColors.shadow(context),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _ReciterAvatar(reciter: reciter, size: 62),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reciter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _ReciterColors.ink(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reciter.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _ReciterColors.muted(context),
                          ),
                        ),
                        const SizedBox(height: 9),
                        _MiniPill(
                          icon: Icons.library_music_rounded,
                          text: reciter.isFullMushaf
                              ? 'المصحف كامل'
                              : '${_toArabicDigits(reciter.surahCount)} سورة متاحة',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _RoundIconButton(
                    icon: Icons.chevron_right_rounded,
                    color: reciter.color,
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

class _ReciterSurahsHeader extends StatelessWidget {
  const _ReciterSurahsHeader({required this.reciter, required this.onBack});

  final QuranReciter reciter;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      elevation: 0,
      backgroundColor: reciter.color,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_ios_rounded),
        color: Colors.white,
        tooltip: 'رجوع',
      ),
      title: Text(
        reciter.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [reciter.color, _ReciterColors.emeraldDark],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
            ),
            Positioned(
              left: -30,
              top: 56,
              child: Icon(
                Icons.auto_stories_rounded,
                size: 170,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
            Positioned(
              right: 20,
              left: 20,
              bottom: 24,
              child: Row(
                children: [
                  _ReciterAvatar(reciter: reciter, size: 74, onDark: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reciter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cairo',
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          reciter.isFullMushaf
                              ? 'اختر سورة للاستماع أو التحميل'
                              : '${_toArabicDigits(reciter.surahCount)} سورة متاحة للاستماع أو التحميل',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontFamily: 'Cairo',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _ReciterColors.ink(context),
      ),
      decoration: InputDecoration(
        hintText: 'ابحث باسم السورة أو رقمها',
        hintStyle: TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w600,
          color: _ReciterColors.muted(context),
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: _ReciterColors.muted(context),
        ),
        filled: true,
        fillColor: _ReciterColors.surface(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _ReciterColors.border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _ReciterColors.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: _ReciterColors.emerald,
            width: 1.2,
          ),
        ),
      ),
    );
  }
}

class _FullQuranDownloadCard extends StatelessWidget {
  const _FullQuranDownloadCard({
    required this.reciter,
    required this.downloadedCount,
    required this.downloading,
    required this.progress,
    required this.currentSurahNumber,
    required this.errorMessage,
    required this.onPressed,
  });

  final QuranReciter reciter;
  final int downloadedCount;
  final bool downloading;
  final double? progress;
  final int? currentSurahNumber;
  final String? errorMessage;
  final VoidCallback onPressed;

  bool get _completed => downloadedCount >= reciter.surahCount;

  @override
  Widget build(BuildContext context) {
    final currentSurah = currentSurahNumber == null
        ? null
        : quran.getSurahNameArabic(currentSurahNumber!);
    final cardTitle = reciter.isFullMushaf
        ? 'تحميل المصحف كاملًا'
        : 'تحميل السور المتاحة';
    final statusText = downloading
        ? currentSurah == null
              ? 'جاري التحميل'
              : 'جاري تحميل سورة $currentSurah'
        : _completed
        ? reciter.isFullMushaf
              ? 'كل السور متاحة بدون إنترنت'
              : 'كل السور المتاحة محفوظة بدون إنترنت'
        : '${_toArabicDigits(downloadedCount)} من ${_toArabicDigits(reciter.surahCount)} سورة محفوظة';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ReciterColors.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _ReciterColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: reciter.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  _completed
                      ? Icons.download_done_rounded
                      : Icons.cloud_download_rounded,
                  color: reciter.color,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _ReciterColors.ink(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ReciterColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: FilledButton.icon(
                  onPressed: _completed || downloading ? null : onPressed,
                  icon: downloading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 2.3,
                            color: Color(0xFFF0EBE0),
                          ),
                        )
                      : Icon(
                          _completed
                              ? Icons.check_rounded
                              : Icons.download_rounded,
                          size: 20,
                        ),
                  label: Text(
                    _completed
                        ? 'محفوظ'
                        : downloading
                        ? 'تحميل'
                        : 'تحميل',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: reciter.color,
                    disabledBackgroundColor: _completed
                        ? _ReciterColors.emerald.withValues(alpha: 0.65)
                        : reciter.color.withValues(alpha: 0.45),
                    foregroundColor: Color(0xFFF0EBE0),
                    disabledForegroundColor: Color(0xFFF0EBE0),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (downloading) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: reciter.color.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(reciter.color),
              ),
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              errorMessage!,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFFB76E00),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SurahAudioCard extends StatelessWidget {
  const _SurahAudioCard({
    required this.surahNumber,
    required this.downloaded,
    required this.onTap,
  });

  final int surahNumber;
  final bool downloaded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surahName = quran.getSurahNameArabic(surahNumber);
    final englishName = quran.getSurahName(surahNumber);
    final verseCount = quran.getVerseCount(surahNumber);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: _ReciterColors.surface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _ReciterColors.border(context)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  _SurahNumberBadge(number: surahNumber),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surahName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Uthmani',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: _ReciterColors.ink(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$englishName • ${_toArabicDigits(verseCount)} آية',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _ReciterColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    downloaded
                        ? Icons.download_done_rounded
                        : Icons.play_circle_fill_rounded,
                    color: downloaded
                        ? _ReciterColors.emerald
                        : _ReciterColors.gold,
                    size: 28,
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

class _PlayerTopBar extends StatelessWidget {
  const _PlayerTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_rounded),
            color: const Color.fromARGB(255, 17, 109, 92),
            tooltip: 'رجوع',
          ),
          const Expanded(
            child: Text(
              'مشغل القرآن',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: Color.fromARGB(255, 19, 131, 111),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _PlayerHero extends StatelessWidget {
  const _PlayerHero({
    required this.reciter,
    required this.surahNumber,
    required this.surahName,
    required this.verseCount,
    required this.revelation,
    required this.downloaded,
  });

  final QuranReciter reciter;
  final int surahNumber;
  final String surahName;
  final int verseCount;
  final String revelation;
  final bool downloaded;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [reciter.color, _ReciterColors.emeraldDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: reciter.color.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _ReciterAvatar(reciter: reciter, size: 64, onDark: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reciter.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFF0EBE0),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      downloaded
                          ? 'متاحة بدون إنترنت'
                          : 'تشغيل مباشر من الإنترنت',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.76),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                downloaded
                    ? Icons.download_done_rounded
                    : Icons.cloud_queue_rounded,
                color: Colors.white.withValues(alpha: 0.8),
                size: 26,
              ),
            ],
          ),
          const SizedBox(height: 30),
          Text(
            'سورة $surahName',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Uthmani',
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _HeroPill(text: _toArabicDigits(surahNumber)),
              const SizedBox(width: 8),
              _HeroPill(text: revelation),
              const SizedBox(width: 8),
              _HeroPill(text: '${_toArabicDigits(verseCount)} آية'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({
    required this.value,
    required this.max,
    required this.position,
    required this.duration,
    required this.onChanged,
  });

  final double value;
  final double max;
  final Duration position;
  final Duration duration;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: _ReciterColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _ReciterColors.border(context)),
      ),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
              activeTrackColor: _ReciterColors.emerald,
              inactiveTrackColor: _ReciterColors.emerald.withValues(
                alpha: 0.12,
              ),
              thumbColor: _ReciterColors.gold,
              overlayColor: _ReciterColors.gold.withValues(alpha: 0.14),
            ),
            child: Slider(
              value: value.clamp(0, max),
              max: max,
              onChanged: onChanged,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Text(_formatDuration(position), style: _timeStyle(context)),
                const Spacer(),
                Text(_formatDuration(duration), style: _timeStyle(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle _timeStyle(BuildContext context) => TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12,
    fontWeight: FontWeight.w800,
    color: _ReciterColors.muted(context),
  );
}

class _PlayerControls extends StatelessWidget {
  const _PlayerControls({
    required this.isPlaying,
    required this.isPreparing,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
  });

  final bool isPlaying;
  final bool isPreparing;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ControlButton(
          icon: Icons.skip_next_rounded,
          enabled: canGoPrevious,
          onTap: onPrevious,
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: isPreparing ? null : onPlayPause,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_ReciterColors.gold, Color(0xFFE9C968)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: _ReciterColors.gold.withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: isPreparing
                ? const Padding(
                    padding: EdgeInsets.all(23),
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _ReciterColors.emeraldDark,
                    ),
                  )
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: _ReciterColors.emeraldDark,
                    size: 40,
                  ),
          ),
        ),
        const SizedBox(width: 16),
        _ControlButton(
          icon: Icons.skip_previous_rounded,
          enabled: canGoNext,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Color(0xFFF0EBE0),
            shape: BoxShape.circle,
            border: Border.all(color: _ReciterColors.border(context)),
          ),
          child: Icon(icon, color: _ReciterColors.emeraldDark, size: 30),
        ),
      ),
    );
  }
}

class _DownloadButton extends StatelessWidget {
  const _DownloadButton({
    required this.downloaded,
    required this.downloading,
    required this.progress,
    required this.onPressed,
  });

  final bool downloaded;
  final bool downloading;
  final double? progress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = downloaded
        ? 'السورة محفوظة بدون إنترنت'
        : downloading
        ? 'جاري التحميل'
        : 'تحميل السورة';

    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: downloaded || downloading ? null : onPressed,
        icon: downloading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2.4,
                  color: Color(0xFFF0EBE0),
                ),
              )
            : Icon(
                downloaded
                    ? Icons.download_done_rounded
                    : Icons.download_rounded,
              ),
        label: Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _ReciterColors.emerald,
          disabledBackgroundColor: downloaded
              ? _ReciterColors.emerald.withValues(alpha: 0.66)
              : _ReciterColors.emerald.withValues(alpha: 0.45),
          foregroundColor: Color(0xFFF0EBE0),
          disabledForegroundColor: Color(0xFFF0EBE0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Color(0xFFF0EBE0).withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFFF0EBE0).withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _ReciterColors.gold, size: 17),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFFF0EBE0),
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _ReciterColors.emerald.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _ReciterColors.emerald),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppScreenColors.isDark(context)
                  ? AppThemeColors.emeraldBright
                  : _ReciterColors.emeraldDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Color(0xFFF0EBE0).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Color(0xFFF0EBE0).withValues(alpha: 0.16)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: Color(0xFFF0EBE0),
        ),
      ),
    );
  }
}

class _ReciterAvatar extends StatelessWidget {
  const _ReciterAvatar({
    required this.reciter,
    required this.size,
    this.onDark = false,
  });

  final QuranReciter reciter;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onDark
            ? Color(0xFFF0EBE0).withValues(alpha: 0.14)
            : reciter.color.withValues(alpha: 0.1),
        border: Border.all(
          color: onDark
              ? Color(0xFFF0EBE0).withValues(alpha: 0.22)
              : reciter.color.withValues(alpha: 0.18),
        ),
      ),
      child: Center(
        child: Text(
          reciter.initials,
          style: TextStyle(
            color: onDark ? Color(0xFFF0EBE0) : reciter.color,
            fontFamily: 'Cairo',
            fontSize: size * 0.28,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color, size: 26),
    );
  }
}

class _SurahNumberBadge extends StatelessWidget {
  const _SurahNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFF8E1),
              border: Border.all(color: _ReciterColors.gold, width: 1.2),
            ),
          ),
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: _ReciterColors.gold.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          Text(
            _toArabicDigits(number),
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: _ReciterColors.emeraldDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCC80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFFB76E00)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B4300),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.name,
    required this.title,
    required this.serverUrl,
    required this.color,
    this.surahNumbers,
  });

  final String id;
  final String name;
  final String title;
  final String serverUrl;
  final Color color;
  final List<int>? surahNumbers;

  List<int> get availableSurahs => surahNumbers ?? _allSurahNumbers;

  int get surahCount => availableSurahs.length;

  int get firstSurah => availableSurahs.first;

  bool get isFullMushaf => surahCount == _allSurahNumbers.length;

  bool hasSurah(int surahNumber) => availableSurahs.contains(surahNumber);

  int? nextSurah(int currentSurah) {
    for (final surahNumber in availableSurahs) {
      if (surahNumber > currentSurah) return surahNumber;
    }
    return null;
  }

  int? previousSurah(int currentSurah) {
    final surahs = availableSurahs;
    for (var index = surahs.length - 1; index >= 0; index--) {
      final surahNumber = surahs[index];
      if (surahNumber < currentSurah) return surahNumber;
    }
    return null;
  }

  String audioUrl(int surahNumber) =>
      '$serverUrl${_threeDigits(surahNumber)}.mp3';

  String get initials {
    final parts = name
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'ق';
    if (parts.length == 1) return String.fromCharCode(parts.first.runes.first);
    return '${String.fromCharCode(parts.first.runes.first)}${String.fromCharCode(parts.last.runes.first)}';
  }
}

Future<void> _downloadAudioFile({
  required QuranReciter reciter,
  required int surahNumber,
  required http.Client client,
  ValueChanged<double?>? onProgress,
}) async {
  final file = await _audioFileFor(reciter, surahNumber);
  final tempFile = File('${file.path}.download');
  IOSink? sink;

  if (await tempFile.exists()) {
    await tempFile.delete();
  }

  try {
    final request = http.Request(
      'GET',
      Uri.parse(reciter.audioUrl(surahNumber)),
    );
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

    if (await file.exists()) {
      await file.delete();
    }
    await tempFile.rename(file.path);
  } catch (_) {
    await sink?.close();
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
    rethrow;
  }
}

Future<File> _audioFileFor(QuranReciter reciter, int surahNumber) async {
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final audioDirectory = Directory(
    '${documentsDirectory.path}/quran_audio/${reciter.id}',
  );
  if (!await audioDirectory.exists()) {
    await audioDirectory.create(recursive: true);
  }
  return File('${audioDirectory.path}/${_threeDigits(surahNumber)}.mp3');
}

String _threeDigits(int value) => value.toString().padLeft(3, '0');

String _revelationType(int surahNumber) {
  return quran.getPlaceOfRevelation(surahNumber) == 'Makkah' ? 'مكية' : 'مدنية';
}

String _formatDuration(Duration duration) {
  final safeDuration = duration.isNegative ? Duration.zero : duration;
  final hours = safeDuration.inHours;
  final minutes = (safeDuration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (safeDuration.inSeconds % 60).toString().padLeft(2, '0');
  if (hours > 0) {
    return _toArabicDigits('$hours:$minutes:$seconds');
  }
  return _toArabicDigits('$minutes:$seconds');
}

String _toArabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value.toString().replaceAllMapped(
    RegExp(r'\d'),
    (match) => digits[int.parse(match.group(0)!)],
  );
}

String _normalizeArabic(String value) {
  return value
      .replaceAll(
        RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
        '',
      )
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim();
}
