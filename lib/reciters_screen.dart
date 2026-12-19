import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/quran_widget_bridge.dart';
import 'package:moamen_app/navigation_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

// ════════════════════════════════════════════════════
//  بيانات القراء
// ════════════════════════════════════════════════════

const List<QuranReciter> _quranReciters = [
  QuranReciter(
    id: 'yasser',
    name: 'ياسر الدوسري',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server11.mp3quran.net/yasser/',
    color: Color(0xFF0E8063),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/20/yasser-profile.png?v=1',
  ),
  QuranReciter(
    id: 'afs',
    name: 'مشاري راشد العفاسي',
    title: 'حفص عن عاصم - ترتيل هادئ ومميز',
    serverUrl: 'https://server8.mp3quran.net/afs/',
    color: Color(0xFF9A6A12),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/6/mishary-rashid-alafasy-profile.jpeg?v=1',
  ),
  QuranReciter(
    id: 'basit',
    name: 'عبدالباسط عبد الصمد',
    title: 'حفص عن عاصم - صوت مصري أصيل',
    serverUrl: 'https://server7.mp3quran.net/basit/',
    color: Color(0xFF7B3F3A),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/1/abdelbasset-profile.jpeg?v=1',
  ),
  QuranReciter(
    id: 'mahmoud_banna',
    name: 'محمود علي البنا',
    title: 'حفص عن عاصم - من أعلام المدرسة المصرية',
    serverUrl: 'https://cdn.mp3quran.net/audio/mahmoud-banna/r1/',
    color: Color(0xFF6A4B2A),
    photoUrl:
        'https://img.youm7.com/ArticleImgs/2021/12/17/43717-%D8%A7%D9%84%D8%B4%D9%8A%D8%AE--%D9%85%D8%AD%D9%85%D9%88%D8%AF-%D8%B9%D9%84%D9%89-%D8%A7%D9%84%D8%A8%D9%86%D8%A7.jpg',
  ),
  QuranReciter(
    id: 'minsh',
    name: 'محمد صديق المنشاوي',
    title: 'حفص عن عاصم - ترتيل خاشع',
    serverUrl: 'https://server10.mp3quran.net/minsh/',
    color: Color(0xFF356A8A),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/7/mohamed-siddiq-el-minshawi-profile.jpeg?v=1',
  ),
  QuranReciter(
    id: 'maher',
    name: 'ماهر المعيقلي',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server12.mp3quran.net/maher/',
    color: Color(0xFF4F6F35),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/25/Maher-al-Muaiqly-profile.png?v=1',
  ),
  QuranReciter(
    id: 'sds',
    name: 'عبد الرحمن السديس',
    title: 'حفص عن عاصم - إمام الحرم المكي',
    serverUrl: 'https://server11.mp3quran.net/sds/',
    color: Color(0xFF474F7A),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/2/abdul-rahman-al-sudais-profile.jpeg?v=1',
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
    photoUrl:
        'https://static.qurancdn.com/images/reciters/3/abu-bakr-al-shatri-pofile.jpeg?v=1',
  ),
  QuranReciter(
    id: 'warsh_husr',
    name: 'محمود خليل الحصري',
    title: 'ورش عن نافع',
    serverUrl: 'https://server13.mp3quran.net/husr/Rewayat-Warsh-A-n-Nafi/',
    color: Color(0xFF0F766E),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/5/mahmoud-khalil-al-hussary-profile.png?v=1',
  ),
  QuranReciter(
    id: 'qaloon_husr',
    name: 'محمود خليل الحصري',
    title: 'قالون عن نافع',
    serverUrl: 'https://server13.mp3quran.net/husr/Rewayat-Qalon-A-n-Nafi/',
    color: Color(0xFF7C3AED),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/5/mahmoud-khalil-al-hussary-profile.png?v=1',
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
    photoUrl:
        'https://static.qurancdn.com/images/reciters/5/mahmoud-khalil-al-hussary-profile.png?v=1',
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
  QuranReciter(
    id: 'ahmed_abdelrazek',
    name: 'أحمد عبدالرازق',
    title: 'حفص عن عاصم - مصحف مرتل كامل',
    serverUrl:
        'https://archive.org/download/002_201911zxxxxxxxxxxxxxxxxxxxxxx/',
    color: Color(0xFF5B4A8A),
  ),
  QuranReciter(
    id: 'mohammed_abada',
    name: 'محمد عبادة',
    title: 'حفص عن عاصم - مصحف مرتل كامل',
    serverUrl: 'https://archive.org/download/mohammed-abada/',
    color: Color(0xFF1A6B45),
  ),
  QuranReciter(
    id: 'ajm',
    name: 'أحمد العجمي',
    title: 'حفص عن عاصم - تلاوة خاشعة ومؤثرة',
    serverUrl: 'https://server10.mp3quran.net/ajm/',
    color: Color(0xFF0B6B58),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/22/Ahmed-ibn-Ali-al-Ajmy-profile.png?v=1',
  ),
  QuranReciter(
    id: 'balilah',
    name: 'بندر بليلة',
    title: 'حفص عن عاصم - إمام المسجد الحرام',
    serverUrl: 'https://server8.mp3quran.net/balilah/',
    color: Color(0xFF6B4E12),
    photoUrl:
        'https://static.qurancdn.com/images/reciters/24/Bandar-Baleela-profile.png?v=1',
  ),
  QuranReciter(
    id: 'frs_a',
    name: 'فارس عباد',
    title: 'حفص عن عاصم - صوت يمني عذب',
    serverUrl: 'https://server8.mp3quran.net/frs_a/',
    color: Color(0xFF3D5A80),
    photoUrl: 'https://quranmedia.online/images/reciters/fares-abbad/image.jpg',
  ),
];

final List<int> _allSurahNumbers = List<int>.unmodifiable(
  List<int>.generate(114, (index) => index + 1),
);

// ════════════════════════════════════════════════════
//  ألوان وثيمات إسلامية
// ════════════════════════════════════════════════════

abstract final class _IslamicColors {
  // الألوان الأساسية الإسلامية
  static const emeraldDeep = Color(0xFF0A4A3A);
  static const emeraldMid = Color(0xFF176247);
  static const emeraldBright = Color(0xFF22A87A);
  static const goldDeep = Color(0xFF8B6914);
  static const gold = Color(0xFFD4AF37);
  static const goldLight = Color(0xFFF0D060);
  static const cream = Color(0xFFFAF6ED);
  static const parchment = Color(0xFFF0EBE0);
  // ignore: unused_field
  static const ink = Color(0xFF1A1A2E);

  // Dark mode
  static const darkBg = Color(0xFF0D1A14);
  static const darkSurface = Color(0xFF142218);
  static const darkSurface2 = Color(0xFF1A2E22);

  // helpers
  static Color bg(BuildContext ctx) => AppScreenColors.background(ctx);
  static Color surface(BuildContext ctx) => AppScreenColors.surface(ctx);
  static Color text(BuildContext ctx) => AppScreenColors.text(ctx);
  static Color muted(BuildContext ctx) => AppScreenColors.muted(ctx);
  static Color border(BuildContext ctx) => AppScreenColors.border(ctx);
  static bool isDark(BuildContext ctx) => AppScreenColors.isDark(ctx);
}

// ════════════════════════════════════════════════════
//  خدمة تتبع استخدام القراء
// ════════════════════════════════════════════════════

class ReciterUsageService {
  static const _prefsPrefix = 'reciter_play_count_';

  static Future<Map<String, int>> loadAllCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final counts = <String, int>{};
    for (final reciter in _quranReciters) {
      counts[reciter.id] = prefs.getInt('$_prefsPrefix${reciter.id}') ?? 0;
    }
    return counts;
  }

  static Future<void> increment(String reciterId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefsPrefix$reciterId';
    final current = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, current + 1);
  }
}

// ════════════════════════════════════════════════════
//  شاشة القراء
// ════════════════════════════════════════════════════

class RecitersScreen extends StatefulWidget {
  const RecitersScreen({super.key});

  @override
  State<RecitersScreen> createState() => _RecitersScreenState();
}

class _RecitersScreenState extends State<RecitersScreen> {
  Map<String, int> _playCounts = {};
  List<QuranReciter> _sortedReciters = List.from(_quranReciters);
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _query = '';
  bool _isSearchOpen = false;

  List<QuranReciter> get _visibleReciters {
    final query = _query.trim();
    if (query.isEmpty) return _sortedReciters;
    return _sortedReciters
        .where(
          (reciter) =>
              reciter.name.contains(query) || reciter.title.contains(query),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadAndSort();
  }

  Future<void> _loadAndSort() async {
    final counts = await ReciterUsageService.loadAllCounts();
    if (!mounted) return;
    setState(() {
      _playCounts = counts;
      _sortedReciters = List.from(_quranReciters)
        ..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
    });
  }

  void _toggleSearch() {
    setState(() => _isSearchOpen = !_isSearchOpen);
    if (_isSearchOpen) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _searchFocusNode.requestFocus(),
      );
    } else {
      _searchController.clear();
      _query = '';
      _searchFocusNode.unfocus();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _IslamicColors.isDark(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final visibleReciters = _visibleReciters;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _IslamicColors.bg(context),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      _IslamicColors.darkBg,
                      _IslamicColors.darkSurface,
                      const Color(0xFF050F09),
                    ]
                  : [
                      _IslamicColors.cream,
                      const Color(0xFFF5F0E8),
                      const Color(0xFFEDE7D9),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _IslamicRecitersHeader(
                recitersCount: visibleReciters.length,
                searchController: _searchController,
                searchFocusNode: _searchFocusNode,
                onSearchChanged: (value) => setState(() => _query = value),
                isSearchOpen: _isSearchOpen,
                onSearchToggle: _toggleSearch,
                onClearSearch: () => setState(() {
                  _searchController.clear();
                  _query = '';
                }),
              ),
              // أعلى القراء استماعًا (إذا وجد)
              if (_query.isEmpty && _playCounts.values.any((c) => c > 0))
                _MostListenedSection(
                  sortedReciters: _sortedReciters,
                  playCounts: _playCounts,
                  onTap: (reciter) => _openReciter(reciter),
                ),
              // قائمة كل القراء
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + bottomInset),
                sliver: SliverList.builder(
                  itemCount: visibleReciters.length,
                  itemBuilder: (context, index) {
                    final reciter = visibleReciters[index];
                    final count = _playCounts[reciter.id] ?? 0;
                    return _IslamicReciterCard(
                      reciter: reciter,
                      playCount: count,
                      rank: index,
                      onTap: () => _openReciter(reciter),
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

  Future<void> _openReciter(QuranReciter reciter) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReciterSurahsScreen(reciter: reciter),
      ),
    );
    // أعد التحميل بعد الرجوع لتحديث الترتيب
    _loadAndSort();
  }
}

// ════════════════════════════════════════════════════
//  هيدر إسلامي جميل
// ════════════════════════════════════════════════════

class _IslamicRecitersHeader extends StatelessWidget {
  const _IslamicRecitersHeader({
    required this.recitersCount,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.isSearchOpen,
    required this.onSearchToggle,
  });
  final int recitersCount;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final bool isSearchOpen;
  final VoidCallback onSearchToggle;

  @override
  Widget build(BuildContext context) {
    final reciterCount = _toArabicDigits(recitersCount);

    return SliverAppBar(
      expandedHeight: 270,
      pinned: true,
      stretch: true,
      elevation: 0,
      backgroundColor: _IslamicColors.emeraldDeep,
      surfaceTintColor: Colors.transparent,
      title: isSearchOpen
          ? _ReciterSearchField(
              controller: searchController,
              focusNode: searchFocusNode,
              onChanged: onSearchChanged,
              onClear: onClearSearch,
              compact: true,
            )
          : const Text(
              'القراء',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: Color(0xFFF0EBE0),
              ),
            ),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: IconButton(
            onPressed: onSearchToggle,
            tooltip: isSearchOpen ? 'إغلاق البحث' : 'بحث عن قارئ',
            icon: Icon(
              isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
              color: const Color(0xFFF0EBE0),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: Stack(
          fit: StackFit.expand,
          children: [
            // خلفية متدرجة إسلامية
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF062B24),
                    Color(0xFF0D4035),
                    Color(0xFF176247),
                    Color(0xFF1A5C3A),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
            ),
            // زخرفة إسلامية هندسية

            // هلال ونجمة زخرفية
            Positioned(
              left: -20,
              top: 40,
              child: Opacity(
                opacity: 0.07,
                child: Transform.rotate(
                  angle: -0.3,
                  child: const Icon(
                    Icons.mosque_rounded,
                    size: 200,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            // المحتوى النصي
            Positioned(
              right: 22,
              left: 22,
              bottom: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  const Text(
                    'استمع للقرآن الكريم',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Amiri',
                      fontSize: 32,
                      fontWeight: FontWeight.w300,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'اختر قارئك والرواية، شغّل السور، وحمّل ما تحب للاستماع بدون إنترنت.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.80),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _IslamicChip(
                        icon: Icons.person_rounded,
                        label: '$reciterCount قارئ',
                      ),
                      const SizedBox(width: 8),
                      const _IslamicChip(
                        icon: Icons.menu_book_rounded,
                        label: 'القراءات العشر',
                      ),
                      const SizedBox(width: 8),
                      const _IslamicChip(
                        icon: Icons.wifi_off_rounded,
                        label: 'بدون إنترنت',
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

// ════════════════════════════════════════════════════
//  قسم أكثر القراء استماعًا
// ════════════════════════════════════════════════════

class _ReciterSearchField extends StatelessWidget {
  const _ReciterSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    this.compact = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        color: Colors.white,
        fontFamily: 'NotoSansArabic',
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: compact ? 'ابحث عن قارئ' : 'ابحث عن قارئ...',
        hintStyle: TextStyle(
          color: Colors.white.withValues(alpha: .65),
          fontFamily: 'NotoSansArabic',
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: Colors.white.withValues(alpha: .86),
          size: compact ? 20 : 24,
        ),

        filled: true,
        fillColor: Colors.white.withValues(alpha: .12),
        isDense: compact,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: compact ? 8 : 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .22)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .22)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          borderSide: const BorderSide(
            color: _IslamicColors.goldLight,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _MostListenedSection extends StatelessWidget {
  const _MostListenedSection({
    required this.sortedReciters,
    required this.playCounts,
    required this.onTap,
  });

  final List<QuranReciter> sortedReciters;
  final Map<String, int> playCounts;
  final void Function(QuranReciter) onTap;

  @override
  Widget build(BuildContext context) {
    final topReciters = sortedReciters
        .where((r) => (playCounts[r.id] ?? 0) > 0)
        .take(3)
        .toList();
    if (topReciters.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(
              'جميع القراء',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: _IslamicColors.text(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  بطاقة القارئ الإسلامية
// ════════════════════════════════════════════════════

class _IslamicReciterCard extends StatelessWidget {
  const _IslamicReciterCard({
    required this.reciter,
    required this.playCount,
    required this.rank,
    required this.onTap,
  });

  final QuranReciter reciter;
  final int playCount;
  final int rank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = _IslamicColors.isDark(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color.fromARGB(0, 0, 0, 0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: _IslamicColors.surface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _IslamicColors.border(context), width: 1),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            splashColor: reciter.color.withValues(alpha: 0.08),
            highlightColor: reciter.color.withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // الأفاتار الإسلامي
                  _IslamicAvatar(reciter: reciter, size: 60),
                  const SizedBox(width: 14),
                  // معلومات القارئ
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                reciter.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'NotoSansArabic',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _IslamicColors.text(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          reciter.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _IslamicColors.muted(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _IslamicPill(
                          icon: Icons.library_music_rounded,
                          text: reciter.isFullMushaf
                              ? 'المصحف كامل'
                              : '${_toArabicDigits(reciter.surahCount)} سورة',
                          color: reciter.color.withValues(alpha: 0.9),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // زر السهم
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          reciter.color,
                          reciter.color.withValues(alpha: 0.7),
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: reciter.color.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 22,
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

// ════════════════════════════════════════════════════
//  شاشة سور القارئ
// ════════════════════════════════════════════════════

class ReciterSurahsScreen extends StatefulWidget {
  const ReciterSurahsScreen({super.key, required this.reciter});
  final QuranReciter reciter;

  @override
  State<ReciterSurahsScreen> createState() => _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends State<ReciterSurahsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<int, bool> _downloadedSurahs = {};
  String _query = '';

  QuranAudioDownloadService get _downloads =>
      QuranAudioDownloadService.instance;

  bool get _isDownloadingFullQuran =>
      _downloads.isDownloadingFull(widget.reciter.id);

  double? get _fullQuranDownloadProgress =>
      _downloads.fullProgress(widget.reciter.id);

  int? get _currentFullDownloadSurah =>
      _downloads.fullCurrentSurah(widget.reciter.id);

  String? get _fullQuranDownloadError =>
      _downloads.fullError(widget.reciter.id);

  @override
  void initState() {
    super.initState();
    _downloads.addListener(_onDownloadServiceChanged);
    _loadDownloadedSurahs();
  }

  @override
  void dispose() {
    _downloads.removeListener(_onDownloadServiceChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onDownloadServiceChanged() {
    if (!mounted) return;
    setState(() {
      for (final number in widget.reciter.availableSurahs) {
        if (_downloads.isSurahMarkedDownloaded(widget.reciter.id, number)) {
          _downloadedSurahs[number] = true;
        }
      }
    });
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
    if (cleanQuery.isEmpty) return widget.reciter.availableSurahs;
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
    // تسجيل الاستخدام
    await ReciterUsageService.increment(widget.reciter.id);
    if (!mounted) return;
    // ignore: use_build_context_synchronously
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

  void _cancelFullQuranDownload() {
    if (!_isDownloadingFullQuran) return;
    _downloads.cancelFullQuran(widget.reciter.id);
    _showMessage('تم إلغاء التحميل');
  }

  Future<void> _downloadFullQuran() async {
    if (_isDownloadingFullQuran) return;

    final currentStates = <int, bool>{};
    final pendingSurahs = <int>[];
    for (final number in widget.reciter.availableSurahs) {
      final file = await _audioFileFor(widget.reciter, number);
      final isDownloaded = await file.exists();
      currentStates[number] = isDownloaded;
      if (!isDownloaded) pendingSurahs.add(number);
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

    try {
      await _downloads.downloadFullQuran(widget.reciter);
      if (mounted) await _loadDownloadedSurahs();
    } on DownloadCancelledException {
      // رسالة الإلغاء تظهر من زر الإلغاء
    } catch (_) {
      // رسالة الخطأ تظهر عبر البطاقة من الخدمة
    }
  }

  Future<void> _deleteSurah(int surahNumber) async {
    final surahName = quran.getSurahNameArabic(surahNumber);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _IslamicAlertDialog(
        title: 'حذف من التحميلات',
        content:
            'هل تريد حذف سورة $surahName بصوت ${widget.reciter.name} من التحميلات؟',
        confirmLabel: 'حذف',
        confirmColor: Colors.redAccent,
      ),
    );

    if (confirmed != true || !mounted) return;
    await _deleteAudioFile(widget.reciter, surahNumber);
    if (!mounted) return;
    _downloads.markSurahDeleted(widget.reciter.id, surahNumber);
    setState(() => _downloadedSurahs[surahNumber] = false);
    _showMessage('تم حذف سورة $surahName من التحميلات');
  }

  Future<void> _deleteAllSurahs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _IslamicAlertDialog(
        title: 'حذف جميع السور المحفوظة',
        content:
            'هل تريد حذف جميع السور المحفوظة بصوت ${widget.reciter.name} (${_toArabicDigits(_downloadedCount)} سورة) لتوفير مساحة في الذاكرة؟',
        confirmLabel: 'حذف الكل',
        confirmColor: Colors.redAccent,
      ),
    );

    if (confirmed != true || !mounted) return;
    await _deleteAllDownloadedSurahs(widget.reciter);
    _downloads.markAllDeleted(widget.reciter.id);
    await _loadDownloadedSurahs();
    _showMessage('تم حذف جميع السور المحفوظة');
  }

  Future<bool?> _confirmFullQuranDownload(int pendingCount) {
    final title = widget.reciter.isFullMushaf
        ? 'تحميل المصحف كاملًا'
        : 'تحميل السور المتاحة';
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _IslamicColors.surface(context),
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
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: widget.reciter.color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.cloud_download_rounded,
                          color: widget.reciter.color,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: _IslamicColors.text(context),
                              ),
                            ),
                            Text(
                              'سيتم تحميل ${_toArabicDigits(pendingCount)} سورة',
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 12,
                                color: _IslamicColors.muted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _IslamicColors.muted(context),
                            side: BorderSide(
                              color: _IslamicColors.border(context),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            'إلغاء',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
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
                              fontFamily: 'NotoSansArabic',
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.reciter.color,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final filteredSurahs = _filteredSurahs;
    final isDark = _IslamicColors.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _IslamicColors.bg(context),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [_IslamicColors.darkBg, _IslamicColors.darkSurface]
                  : [_IslamicColors.cream, const Color(0xFFF0EBE0)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _IslamicReciterSurahsHeader(
                reciter: widget.reciter,
                onBack: () => Navigator.of(context).pop(),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: _IslamicSearchField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _FullQuranDownloadCard(
                    reciter: widget.reciter,
                    downloadedCount: _downloadedCount,
                    downloading: _isDownloadingFullQuran,
                    progress: _fullQuranDownloadProgress,
                    currentSurahNumber: _currentFullDownloadSurah,
                    errorMessage: _fullQuranDownloadError,
                    onPressed: _downloadFullQuran,
                    onCancel: _cancelFullQuranDownload,
                    onDeleteAll: _downloadedCount > 0 ? _deleteAllSurahs : null,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList.builder(
                  itemCount: filteredSurahs.length,
                  itemBuilder: (context, index) {
                    final surahNumber = filteredSurahs[index];
                    final isDownloaded =
                        _downloadedSurahs[surahNumber] ?? false;
                    return _IslamicSurahCard(
                      surahNumber: surahNumber,
                      downloaded: isDownloaded,
                      reciterColor: widget.reciter.color,
                      onTap: () => _openPlayer(surahNumber),
                      onDelete: isDownloaded
                          ? () => _deleteSurah(surahNumber)
                          : null,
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

// ════════════════════════════════════════════════════
//  هيدر شاشة سور القارئ
// ════════════════════════════════════════════════════

class _IslamicReciterSurahsHeader extends StatelessWidget {
  const _IslamicReciterSurahsHeader({
    required this.reciter,
    required this.onBack,
  });
  final QuranReciter reciter;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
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
        style: const TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 18,
          fontWeight: FontWeight.w600,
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
                  colors: [reciter.color, _IslamicColors.emeraldDeep],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
            ),

            Positioned(
              left: -20,
              bottom: -30,
              child: Opacity(
                opacity: 0.08,
                child: const Icon(
                  Icons.auto_stories_rounded,
                  size: 180,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              right: 20,
              left: 20,
              bottom: 24,
              child: Row(
                children: [
                  _IslamicAvatar(reciter: reciter, size: 70, onDark: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reciter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reciter.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            reciter.isFullMushaf
                                ? '١١٤ سورة'
                                : '${_toArabicDigits(reciter.surahCount)} سورة متاحة',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'NotoSansArabic',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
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

// ════════════════════════════════════════════════════
//  شاشة المشغل
// ════════════════════════════════════════════════════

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

class _QuranAudioPlayerScreenState extends State<QuranAudioPlayerScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  late AnimationController _pulseController;
  late int _surahNumber;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  PlayerState _playerState = PlayerState.stopped;
  bool _isPreparing = false;
  bool _isDownloaded = false;
  bool _isLooping = false;
  double _playbackRate = 1.0;
  String? _errorMessage;

  QuranAudioDownloadService get _downloads =>
      QuranAudioDownloadService.instance;

  bool get _isDownloading =>
      _downloads.isDownloadingSurah(widget.reciter.id, _surahNumber);

  double? get _downloadProgress =>
      _downloads.surahProgress(widget.reciter.id, _surahNumber);

  bool get _isPlaying => _playerState == PlayerState.playing;
  bool get _canGoPrevious => widget.reciter.previousSurah(_surahNumber) != null;
  bool get _canGoNext => widget.reciter.nextSurah(_surahNumber) != null;

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.reciter.hasSurah(widget.initialSurahNumber)
        ? widget.initialSurahNumber
        : widget.reciter.firstSurah;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _player.setReleaseMode(ReleaseMode.release);
    _downloads.addListener(_onDownloadServiceChanged);
    _bindPlayer();
    QuranWidgetBridge.listen(_onWidgetCommand);
    _syncWidget();
    _refreshDownloadedState();
  }

  @override
  void dispose() {
    // لا نلغي التحميل هنا — يكمل في الخلفية عبر الخدمة
    _downloads.removeListener(_onDownloadServiceChanged);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _pulseController.dispose();
    _player.dispose();
    QuranWidgetBridge.unlisten();
    super.dispose();
  }

  void _onDownloadServiceChanged() {
    if (!mounted) return;
    final error = _downloads.surahError(widget.reciter.id, _surahNumber);
    setState(() {
      if (error != null) _errorMessage = error;
    });
    _refreshDownloadedState();
  }

  void _bindPlayer() {
    _subscriptions
      ..add(
        _player.onPlayerStateChanged.listen((state) {
          if (mounted) setState(() => _playerState = state);
          _syncWidget();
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
          if (_isLooping) {
            _player.seek(Duration.zero);
            _player.resume();
          } else if (_canGoNext) {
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

  /// أمر جاي من أزرار الويدجت.
  Future<void> _onWidgetCommand(String command) async {
    switch (command) {
      case 'toggle':
        await _playOrPause();
        break;
      case 'next':
        await _changeSurah(1, autoPlay: _isPlaying);
        break;
      case 'previous':
        await _changeSurah(-1, autoPlay: _isPlaying);
        break;
    }
    _syncWidget();
  }

  /// بيبعت الحالة الحالية لويدجت الشاشة الرئيسية.
  void _syncWidget() {
    QuranWidgetBridge.sync(
      reciter: widget.reciter.name,
      surah: quran.getSurahNameArabic(_surahNumber),
      playing: _isPlaying,
    );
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
      await _player.setPlaybackRate(_playbackRate);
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

    // التحميل الجاري يبقى في الخلفية ولا يُلغى عند الانتقال لسورة أخرى
    await _player.stop();
    if (!mounted) return;
    setState(() {
      _surahNumber = nextNumber;
      _duration = Duration.zero;
      _position = Duration.zero;
      _errorMessage = null;
    });
    await _refreshDownloadedState();
    if (wasPlaying) await _playCurrentSurah();
    _syncWidget();
  }

  Future<void> _seek(double value) async {
    if (_duration == Duration.zero) return;
    await _player.seek(Duration(seconds: value.round()));
  }

  Future<void> _setLooping(bool value) async {
    setState(() => _isLooping = value);
    await _player.setReleaseMode(
      value ? ReleaseMode.loop : ReleaseMode.release,
    );
  }

  Future<void> _setPlaybackRate(double value) async {
    setState(() => _playbackRate = value);
    await _player.setPlaybackRate(value);
  }

  void _showPlayerOptions() {
    final isDark = _IslamicColors.isDark(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          decoration: BoxDecoration(
            color: isDark ? _IslamicColors.darkSurface : _IslamicColors.cream,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _IslamicColors.border(context)),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: widget.reciter.color.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.multitrack_audio_sharp,
                        color: widget.reciter.color,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'خيارات التشغيل',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: _IslamicColors.text(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _PlayerOptionTile(
                  icon: Icons.repeat_rounded,
                  title: 'تكرار السورة',
                  subtitle: _isLooping
                      ? 'سيُعاد التشغيل تلقائيًا باستمرار'
                      : 'إيقاف التكرار التلقائي',
                  color: widget.reciter.color,
                  trailing: Switch.adaptive(
                    value: _isLooping,
                    activeTrackColor: widget.reciter.color.withOpacity(0.5),
                    onChanged: (value) async {
                      await _setLooping(value);
                      setSheetState(() {});
                    },
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'سرعة التشغيل  ${_playbackRate.toStringAsFixed(2)}×',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontWeight: FontWeight.w500,
                    color: _IslamicColors.text(context),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 5,
                    activeTrackColor: widget.reciter.color,
                    inactiveTrackColor: widget.reciter.color.withValues(
                      alpha: .16,
                    ),
                    thumbColor: _IslamicColors.gold,
                    overlayColor: _IslamicColors.gold.withValues(alpha: .14),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 9,
                    ),
                  ),
                  child: Slider(
                    value: _playbackRate,
                    min: .5,
                    max: 2,
                    divisions: 6,
                    label: '${_playbackRate.toStringAsFixed(2)}×',
                    onChanged: (value) async {
                      await _setPlaybackRate(value);
                      setSheetState(() {});
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: ['٠٫٥×', '١×', '١٫٥×', '٢×']
                      .map(
                        (speed) => Text(
                          speed,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                            color: _IslamicColors.muted(context),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _cancelDownload() {
    if (!_isDownloading) return;
    _downloads.cancelSurah(widget.reciter.id, _surahNumber);
    _showMessage('تم إلغاء التحميل');
  }

  Future<void> _downloadCurrentSurah() async {
    if (_isDownloading || _isDownloaded) return;
    setState(() => _errorMessage = null);
    try {
      await _downloads.downloadSurah(
        reciter: widget.reciter,
        surahNumber: _surahNumber,
      );
      if (!mounted) return;
      await _refreshDownloadedState();
    } on DownloadCancelledException {
      // الإلغاء صريح من المستخدم
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            _downloads.surahError(widget.reciter.id, _surahNumber) ??
            'تعذر تحميل السورة. جرّب مرة أخرى عند توفر الإنترنت.';
      });
    }
  }

  Future<void> _deleteCurrentSurah() async {
    if (!_isDownloaded) return;
    final surahName = quran.getSurahNameArabic(_surahNumber);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _IslamicAlertDialog(
        title: 'حذف من التحميلات',
        content:
            'هل تريد حذف سورة $surahName بصوت ${widget.reciter.name} من التحميلات؟\nيمكنك إعادة تحميلها في أي وقت.',
        confirmLabel: 'حذف',
        confirmColor: Colors.redAccent,
      ),
    );

    if (confirmed != true || !mounted) return;
    final wasPlaying = _isPlaying;
    final currentPos = _position;
    if (wasPlaying) await _player.stop();
    await _deleteAudioFile(widget.reciter, _surahNumber);
    _downloads.markSurahDeleted(widget.reciter.id, _surahNumber);
    if (!mounted) return;
    setState(() => _isDownloaded = false);
    if (wasPlaying) {
      await _player.play(
        UrlSource(widget.reciter.audioUrl(_surahNumber)),
        position: currentPos,
      );
    }
    _showMessage('تم حذف سورة $surahName من التحميلات');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textDirection: TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
    final isDark = _IslamicColors.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _IslamicColors.bg(context),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      _IslamicColors.darkBg,
                      _IslamicColors.darkSurface,
                      _IslamicColors.darkSurface2,
                    ]
                  : [
                      _IslamicColors.cream,
                      const Color(0xFFF0EBE0),
                      const Color(0xFFE8E0D0),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // شريط علوي
                _IslamicPlayerTopBar(
                  onBack: () => Navigator.of(context).pop(),
                  reciter: widget.reciter,
                  onOptions: _showPlayerOptions,
                  isLooping: _isLooping,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // بطاقة المشغل الرئيسية
                        _IslamicPlayerHero(
                          reciter: widget.reciter,
                          surahNumber: _surahNumber,
                          surahName: surahName,
                          verseCount: verseCount,
                          revelation: revelation,
                          downloaded: _isDownloaded,
                          isPlaying: _isPlaying,
                          pulseController: _pulseController,
                          playbackPosition: _position,
                        ),
                        const SizedBox(height: 20),
                        // شريط التقدم
                        _IslamicProgressPanel(
                          value: progressValue,
                          max: progressMax,
                          position: _position,
                          duration: _duration,
                          onChanged: _duration == Duration.zero ? null : _seek,
                          accentColor: widget.reciter.color,
                        ),
                        const SizedBox(height: 18),
                        // رسالة خطأ
                        if (_errorMessage != null) ...[
                          _IslamicErrorBanner(message: _errorMessage!),
                          const SizedBox(height: 14),
                        ],
                        // أزرار التحكم
                        _IslamicPlayerControls(
                          isPlaying: _isPlaying,
                          isPreparing: _isPreparing,
                          canGoPrevious: _canGoPrevious,
                          canGoNext: _canGoNext,
                          reciterColor: widget.reciter.color,
                          onPrevious: () => _changeSurah(-1),
                          onPlayPause: _playOrPause,
                          onNext: () => _changeSurah(1),
                        ),
                        const SizedBox(height: 18),
                        // زر التحميل
                        _DownloadButton(
                          downloaded: _isDownloaded,
                          downloading: _isDownloading,
                          progress: _downloadProgress,
                          onDownload: _downloadCurrentSurah,
                          onCancel: _cancelDownload,
                          onDelete: _deleteCurrentSurah,
                        ),
                      ],
                    ),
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

// ════════════════════════════════════════════════════
//  شريط المشغل العلوي
// ════════════════════════════════════════════════════

class _IslamicPlayerTopBar extends StatelessWidget {
  const _IslamicPlayerTopBar({
    required this.onBack,
    required this.reciter,
    required this.onOptions,
    required this.isLooping,
  });
  final VoidCallback onBack;
  final QuranReciter reciter;
  final VoidCallback onOptions;
  final bool isLooping;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 2),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_rounded),
            color: _IslamicColors.emeraldMid,
            tooltip: 'رجوع',
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'مشغل القرآن',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 17.6,
                    fontWeight: FontWeight.w500,
                    color: _IslamicColors.text(context),
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'خيارات التشغيل',
            child: IconButton(
              onPressed: onOptions,
              icon: Badge(
                isLabelVisible: isLooping,
                smallSize: 7,
                backgroundColor: _IslamicColors.gold,
                child: const Icon(Icons.more_vert_rounded, size: 22),
              ),
              color: _IslamicColors.emeraldMid,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  بطاقة المشغل الرئيسية (Hero)
// ════════════════════════════════════════════════════

class _IslamicPlayerHero extends StatelessWidget {
  const _IslamicPlayerHero({
    required this.reciter,
    required this.surahNumber,
    required this.surahName,
    required this.verseCount,
    required this.revelation,
    required this.downloaded,
    required this.isPlaying,
    required this.pulseController,
    required this.playbackPosition,
  });

  final QuranReciter reciter;
  final int surahNumber;
  final String surahName;
  final int verseCount;
  final String revelation;
  final bool downloaded;
  final bool isPlaying;
  final AnimationController pulseController;
  final Duration playbackPosition;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            reciter.color,
            _IslamicColors.emeraldDeep,
            const Color(0xFF041C15),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: reciter.color.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Stack(
        children: [
          // زخرفة خلفية
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // معلومات القارئ
              Row(
                children: [
                  _IslamicAvatar(reciter: reciter, size: 54, onDark: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reciter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 15,
                            fontWeight: FontWeight.w200,
                            color: Color(0xFFF0EBE0),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reciter.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    downloaded
                        ? Icons.download_done_rounded
                        : Icons.cloud_queue_rounded,
                    color: downloaded
                        ? _IslamicColors.goldLight
                        : Colors.white.withValues(alpha: 0.6),
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              // مؤشر إشارة حي متزامن مع تقدم التلاوة.
              _RecitationSignal(
                isPlaying: isPlaying,
                position: playbackPosition,
                controller: pulseController,
                color: _IslamicColors.goldLight,
              ),
              const SizedBox(height: 14),
              // اسم السورة
              Text(
                'سورة $surahName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Uthmani',
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w200,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              // بادجات المعلومات
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _IslamicHeroPill(
                    text: _toArabicDigits(surahNumber),
                    icon: Icons.tag_rounded,
                  ),
                  const SizedBox(width: 8),
                  _IslamicHeroPill(
                    text: revelation,
                    icon: Icons.location_on_rounded,
                  ),
                  const SizedBox(width: 8),
                  _IslamicHeroPill(
                    text: '${_toArabicDigits(verseCount)} آية',
                    icon: Icons.format_list_numbered_rounded,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  إشارة التلاوة الحية
// ════════════════════════════════════════════════════

class _RecitationSignal extends StatelessWidget {
  const _RecitationSignal({
    required this.isPlaying,
    required this.position,
    required this.controller,
    required this.color,
  });

  final bool isPlaying;
  final Duration position;
  final AnimationController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: isPlaying ? 'إشارة التلاوة تعمل' : 'إشارة التلاوة متوقفة',
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final time = position.inMilliseconds / 1000 + controller.value;
          return Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: .16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(25, (index) {
                final wave = math.sin(time * 5.2 + index * .76).abs();
                final detail = math.sin(time * 2.1 + index * 1.7).abs();
                final height = isPlaying ? 5 + (wave * 17) + (detail * 5) : 5.0;
                return Container(
                  width: 2.3,
                  height: height,
                  margin: const EdgeInsets.symmetric(horizontal: 1.35),
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: isPlaying ? .52 + wave * .48 : .3,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: isPlaying
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: .22),
                              blurRadius: 4,
                            ),
                          ]
                        : null,
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}

class _PlayerOptionTile extends StatelessWidget {
  const _PlayerOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontWeight: FontWeight.w500,
                    color: _IslamicColors.text(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 10.5,
                    color: _IslamicColors.muted(context),
                  ),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  شريط التقدم الإسلامي
// ════════════════════════════════════════════════════

class _IslamicProgressPanel extends StatelessWidget {
  const _IslamicProgressPanel({
    required this.value,
    required this.max,
    required this.position,
    required this.duration,
    required this.onChanged,
    required this.accentColor,
  });

  final double value;
  final double max;
  final Duration position;
  final Duration duration;
  final ValueChanged<double>? onChanged;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: _IslamicColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _IslamicColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              activeTrackColor: accentColor,
              inactiveTrackColor: accentColor.withValues(alpha: 0.14),
              thumbColor: _IslamicColors.gold,
              overlayColor: _IslamicColors.gold.withValues(alpha: 0.14),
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
    fontFamily: 'NotoSansArabic',
    fontSize: 12,
    fontWeight: FontWeight.w800,
    color: _IslamicColors.muted(context),
  );
}

// ════════════════════════════════════════════════════
//  أزرار التحكم الإسلامية
// ════════════════════════════════════════════════════

class _IslamicPlayerControls extends StatelessWidget {
  const _IslamicPlayerControls({
    required this.isPlaying,
    required this.isPreparing,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.reciterColor,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
  });

  final bool isPlaying;
  final bool isPreparing;
  final bool canGoPrevious;
  final bool canGoNext;
  final Color reciterColor;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // السورة السابقة
        _IslamicControlBtn(
          icon: Icons.skip_next_rounded,
          enabled: canGoPrevious,
          onTap: onPrevious,
          tooltip: 'السورة السابقة',
          size: 52,
          iconSize: 28,
        ),
        const SizedBox(width: 16),
        // زر التشغيل
        GestureDetector(
          onTap: isPreparing ? null : onPlayPause,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [
                  _IslamicColors.goldLight,
                  _IslamicColors.gold,
                  Color(0xFFC9A227),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: _IslamicColors.gold.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: isPreparing
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _IslamicColors.emeraldDeep,
                    ),
                  )
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: _IslamicColors.emeraldDeep,
                    size: 42,
                  ),
          ),
        ),
        const SizedBox(width: 16),
        // السورة التالية
        _IslamicControlBtn(
          icon: Icons.skip_previous_rounded,
          enabled: canGoNext,
          onTap: onNext,
          tooltip: 'السورة التالية',
          size: 52,
          iconSize: 28,
        ),
      ],
    );
  }
}

class _IslamicControlBtn extends StatelessWidget {
  const _IslamicControlBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.tooltip,
    this.size = 52,
    this.iconSize = 28,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final isDark = _IslamicColors.isDark(context);
    Widget button = GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.3,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? _IslamicColors.darkSurface2
                : _IslamicColors.parchment,
            border: Border.all(
              color: _IslamicColors.border(context),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: _IslamicColors.emeraldMid, size: iconSize),
        ),
      ),
    );
    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

// ════════════════════════════════════════════════════
//  بطاقة تحميل المصحف
// ════════════════════════════════════════════════════

class _FullQuranDownloadCard extends StatelessWidget {
  const _FullQuranDownloadCard({
    required this.reciter,
    required this.downloadedCount,
    required this.downloading,
    required this.progress,
    required this.currentSurahNumber,
    required this.errorMessage,
    required this.onPressed,
    this.onCancel,
    this.onDeleteAll,
  });

  final QuranReciter reciter;
  final int downloadedCount;
  final bool downloading;
  final double? progress;
  final int? currentSurahNumber;
  final String? errorMessage;
  final VoidCallback onPressed;
  final VoidCallback? onCancel;
  final VoidCallback? onDeleteAll;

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
        color: _IslamicColors.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _IslamicColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: reciter.color.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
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
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _completed
                      ? Icons.download_done_rounded
                      : Icons.cloud_download_rounded,
                  color: reciter.color,
                  size: 26,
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
                        fontFamily: 'NotoSansArabic',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _IslamicColors.text(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _IslamicColors.muted(context),
                            ),
                          ),
                        ),
                        if (onDeleteAll != null &&
                            downloadedCount > 0 &&
                            !downloading) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onDeleteAll,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: FilledButton.icon(
                  onPressed: downloading
                      ? onCancel
                      : (_completed ? null : onPressed),
                  icon: downloading
                      ? const Icon(Icons.close_rounded, size: 20)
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
                        ? 'إلغاء'
                        : 'تحميل',
                    style: const TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: downloading
                        ? Colors.redAccent
                        : reciter.color,
                    disabledBackgroundColor: _completed
                        ? _IslamicColors.emeraldMid.withValues(alpha: 0.6)
                        : reciter.color.withValues(alpha: 0.45),
                    foregroundColor: const Color(0xFFF0EBE0),
                    disabledForegroundColor: const Color(0xFFF0EBE0),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (downloading) ...[
            const SizedBox(height: 10),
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
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB76E00),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  بطاقة السورة الإسلامية
// ════════════════════════════════════════════════════

class _IslamicSurahCard extends StatelessWidget {
  const _IslamicSurahCard({
    required this.surahNumber,
    required this.downloaded,
    required this.reciterColor,
    required this.onTap,
    this.onDelete,
  });

  final int surahNumber;
  final bool downloaded;
  final Color reciterColor;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final surahName = quran.getSurahNameArabic(surahNumber);
    final englishName = quran.getSurahName(surahNumber);
    final verseCount = quran.getVerseCount(surahNumber);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: _IslamicColors.surface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _IslamicColors.border(context)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            splashColor: reciterColor.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  _IslamicSurahBadge(number: surahNumber),
                  const SizedBox(width: 12),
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
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _IslamicColors.text(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$englishName • ${_toArabicDigits(verseCount)} آية',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _IslamicColors.muted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (downloaded && onDelete != null) ...[
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      color: Colors.redAccent.withValues(alpha: 0.80),
                      tooltip: 'حذف من التحميلات',
                      onPressed: onDelete,
                    ),
                  ],
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: downloaded
                          ? _IslamicColors.emeraldMid.withValues(alpha: 0.1)
                          : _IslamicColors.gold.withValues(alpha: 0.12),
                      border: Border.all(
                        color: downloaded
                            ? _IslamicColors.emeraldMid.withValues(alpha: 0.3)
                            : _IslamicColors.gold.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      downloaded
                          ? Icons.download_done_rounded
                          : Icons.play_arrow_rounded,
                      color: downloaded
                          ? _IslamicColors.emeraldMid
                          : _IslamicColors.gold,
                      size: 20,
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

// ════════════════════════════════════════════════════
//  بادج رقم السورة الإسلامي
// ════════════════════════════════════════════════════

class _IslamicSurahBadge extends StatelessWidget {
  const _IslamicSurahBadge({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    final isDark = _IslamicColors.isDark(context);
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // نجمة ثمانية
          Transform.rotate(
            angle: 0.0,
            child: CustomPaint(
              size: const Size(44, 44),
              painter: _EightPointStarPainter(
                color: isDark
                    ? _IslamicColors.gold.withValues(alpha: 0.25)
                    : const Color(0xFFFFF3CD),
                strokeColor: _IslamicColors.gold.withValues(alpha: 0.5),
              ),
            ),
          ),
          Text(
            _toArabicDigits(number),
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: isDark
                  ? _IslamicColors.goldLight
                  : _IslamicColors.goldDeep,
            ),
          ),
        ],
      ),
    );
  }
}

// رسام النجمة الثمانية الإسلامية
class _EightPointStarPainter extends CustomPainter {
  const _EightPointStarPainter({
    required this.color,
    required this.strokeColor,
  });
  final Color color;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2;
    final innerR = outerR * 0.5;
    const points = 8;
    final path = Path();

    for (int i = 0; i < points * 2; i++) {
      final angle = (i * math.pi / points) - math.pi / 2;
      final r = i.isEven ? outerR : innerR;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_EightPointStarPainter old) => false;
}

// ════════════════════════════════════════════════════
//  زر التحميل
// ════════════════════════════════════════════════════

class _DownloadButton extends StatelessWidget {
  const _DownloadButton({
    required this.downloaded,
    required this.downloading,
    required this.progress,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
  });

  final bool downloaded;
  final bool downloading;
  final double? progress;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    if (downloading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _IslamicColors.surface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _IslamicColors.border(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 2.5,
                    color: _IslamicColors.emeraldMid,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    progress != null
                        ? 'جاري التحميل... ${_toArabicDigits((progress! * 100).toInt())}٪'
                        : 'جاري بدء التحميل...',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _IslamicColors.text(context),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Colors.redAccent,
                  ),
                  label: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.redAccent,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: _IslamicColors.emeraldMid.withValues(
                    alpha: 0.12,
                  ),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    _IslamicColors.emeraldMid,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (downloaded) {
      return Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _IslamicColors.surface(context),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: _IslamicColors.emeraldMid.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.download_done_rounded,
              color: _IslamicColors.emeraldMid,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'السورة محفوظة بدون إنترنت',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 14.2,
                  fontWeight: FontWeight.w500,
                  color: _IslamicColors.text(context),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: Colors.redAccent,
              ),
              label: const Text(
                'حذف',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.redAccent,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: onDownload,
        icon: const Icon(Icons.download_rounded, size: 22),
        label: const Text(
          'تحميل السورة',
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _IslamicColors.emeraldMid,
          foregroundColor: _IslamicColors.parchment,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════
//  ويدجتس مشتركة
// ════════════════════════════════════════════════════

class _IslamicAvatar extends StatelessWidget {
  const _IslamicAvatar({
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
        gradient: RadialGradient(
          colors: onDark
              ? [
                  Colors.white.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.06),
                ]
              : [
                  reciter.color.withValues(alpha: 0.18),
                  reciter.color.withValues(alpha: 0.06),
                ],
        ),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.25)
              : reciter.color.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: ClipOval(
        child: reciter.photoUrl == null
            ? _initials()
            : Image.network(
                reciter.photoUrl!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                // فك الصورة بمقاس الصورة المصغّرة بدل مقاسها الأصلي.
                cacheWidth: _cacheWidth(context),
                errorBuilder: (_, __, ___) => _initials(),
              ),
      ),
    );
  }

  int? _cacheWidth(BuildContext context) {
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return pixels > 0 ? pixels : null;
  }

  Widget _initials() => Center(
    child: Text(
      reciter.initials,
      style: TextStyle(
        color: onDark ? Colors.white : reciter.color,
        fontFamily: 'NotoSansArabic',
        fontSize: size * 0.28,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _IslamicPill extends StatelessWidget {
  const _IslamicPill({
    required this.icon,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppScreenColors.isDark(context)
                  ? color.withValues(alpha: 0.9)
                  : color,
            ),
          ),
        ],
      ),
    );
  }
}

class _IslamicHeroPill extends StatelessWidget {
  const _IslamicHeroPill({required this.text, required this.icon});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: _IslamicColors.goldLight),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Color(0xFFF0EBE0),
            ),
          ),
        ],
      ),
    );
  }
}

class _IslamicChip extends StatelessWidget {
  const _IslamicChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _IslamicColors.gold, size: 15),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFF0EBE0),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 10,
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

class _IslamicSearchField extends StatelessWidget {
  const _IslamicSearchField({
    required this.controller,
    required this.onChanged,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = _IslamicColors.isDark(context);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: TextStyle(
        fontFamily: 'NotoSansArabic',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _IslamicColors.text(context),
      ),
      decoration: InputDecoration(
        hintText: 'ابحث باسم السورة أو رقمها...',
        hintStyle: TextStyle(
          fontSize: 14,
          fontFamily: 'NotoSansArabic',
          fontWeight: FontWeight.w500,
          color: _IslamicColors.muted(context),
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: _IslamicColors.muted(context),
          size: 22,
        ),
        filled: true,
        fillColor: _IslamicColors.surface(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _IslamicColors.border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _IslamicColors.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? _IslamicColors.emeraldBright
                : _IslamicColors.emeraldMid,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _IslamicAlertDialog extends StatelessWidget {
  const _IslamicAlertDialog({
    required this.title,
    required this.content,
    required this.confirmLabel,
    required this.confirmColor,
  });

  final String title;
  final String content;
  final String confirmLabel;
  final Color confirmColor;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: _IslamicColors.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: _IslamicColors.emeraldMid,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          content,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _IslamicColors.text(context),
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'إلغاء',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontWeight: FontWeight.w800,
                color: _IslamicColors.muted(context),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: confirmColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IslamicErrorBanner extends StatelessWidget {
  const _IslamicErrorBanner({required this.message});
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
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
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

// ════════════════════════════════════════════════════
//  نماذج البيانات
// ════════════════════════════════════════════════════

class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.name,
    required this.title,
    required this.serverUrl,
    required this.color,
    this.photoUrl,
    this.surahNumbers,
  });

  final String id;
  final String name;
  final String title;
  final String serverUrl;
  final Color color;
  final String? photoUrl;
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
      if (surahs[index] < currentSurah) return surahs[index];
    }
    return null;
  }

  String audioUrl(int surahNumber) =>
      '$serverUrl${_threeDigits(surahNumber)}.mp3';

  String get initials {
    final parts = name.split(' ').where((p) => p.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'ق';
    if (parts.length == 1) return String.fromCharCode(parts.first.runes.first);
    return '${String.fromCharCode(parts.first.runes.first)}${String.fromCharCode(parts.last.runes.first)}';
  }
}

// ════════════════════════════════════════════════════
//  خدمات التحميل والملفات (خلفية مستقلة عن الصفحة)
// ════════════════════════════════════════════════════

class DownloadCancelledException implements Exception {
  const DownloadCancelledException([this.message = 'تم إلغاء التحميل']);
  final String message;
  @override
  String toString() => message;
}

class DownloadCancellationToken {
  bool _isCancelled = false;
  http.Client? _activeClient;

  bool get isCancelled => _isCancelled;

  void attachClient(http.Client client) => _activeClient = client;

  void cancel() {
    _isCancelled = true;
    try {
      _activeClient?.close();
    } catch (_) {}
    _activeClient = null;
  }
}

/// يدير تحميل السور في الخلفية حتى بعد مغادرة صفحة القارئ.
class QuranAudioDownloadService extends ChangeNotifier {
  QuranAudioDownloadService._();
  static final QuranAudioDownloadService instance =
      QuranAudioDownloadService._();

  final Map<String, DownloadCancellationToken> _surahTokens = {};
  final Map<String, double?> _surahProgress = {};
  final Map<String, String?> _surahErrors = {};

  final Map<String, DownloadCancellationToken> _fullTokens = {};
  final Map<String, double?> _fullProgress = {};
  final Map<String, int?> _fullCurrentSurah = {};
  final Map<String, String?> _fullErrors = {};
  final Map<String, Set<int>> _fullDownloadedSurahs = {};

  String _surahKey(String reciterId, int surahNumber) =>
      '$reciterId:$surahNumber';

  bool isDownloadingSurah(String reciterId, int surahNumber) =>
      _surahTokens.containsKey(_surahKey(reciterId, surahNumber));

  double? surahProgress(String reciterId, int surahNumber) =>
      _surahProgress[_surahKey(reciterId, surahNumber)];

  String? surahError(String reciterId, int surahNumber) =>
      _surahErrors[_surahKey(reciterId, surahNumber)];

  bool isDownloadingFull(String reciterId) =>
      _fullTokens.containsKey(reciterId);

  double? fullProgress(String reciterId) => _fullProgress[reciterId];

  int? fullCurrentSurah(String reciterId) => _fullCurrentSurah[reciterId];

  String? fullError(String reciterId) => _fullErrors[reciterId];

  bool isSurahMarkedDownloaded(String reciterId, int surahNumber) =>
      _fullDownloadedSurahs[reciterId]?.contains(surahNumber) ?? false;

  Future<void> downloadSurah({
    required QuranReciter reciter,
    required int surahNumber,
  }) async {
    final key = _surahKey(reciter.id, surahNumber);
    if (_surahTokens.containsKey(key)) return;

    final existing = await _audioFileFor(reciter, surahNumber);
    if (await existing.exists()) {
      _surahErrors.remove(key);
      notifyListeners();
      return;
    }

    final token = DownloadCancellationToken();
    _surahTokens[key] = token;
    _surahProgress[key] = 0;
    _surahErrors.remove(key);
    notifyListeners();

    try {
      await _downloadAudioFile(
        reciter: reciter,
        surahNumber: surahNumber,
        cancelToken: token,
        onProgress: (progress) {
          if (token.isCancelled) return;
          _surahProgress[key] = progress;
          notifyListeners();
        },
      );
      if (token.isCancelled) throw const DownloadCancelledException();
      _fullDownloadedSurahs
          .putIfAbsent(reciter.id, () => <int>{})
          .add(surahNumber);
      _showGlobalMessage('تم تحميل السورة للتشغيل بدون إنترنت');
    } on DownloadCancelledException {
      rethrow;
    } catch (_) {
      if (token.isCancelled) throw const DownloadCancelledException();
      _surahErrors[key] = 'تعذر تحميل السورة. جرّب مرة أخرى عند توفر الإنترنت.';
      rethrow;
    } finally {
      _surahTokens.remove(key);
      _surahProgress.remove(key);
      notifyListeners();
    }
  }

  void cancelSurah(String reciterId, int surahNumber) {
    final key = _surahKey(reciterId, surahNumber);
    final token = _surahTokens.remove(key);
    if (token == null) return;
    token.cancel();
    _surahProgress.remove(key);
    notifyListeners();
  }

  Future<void> downloadFullQuran(QuranReciter reciter) async {
    if (_fullTokens.containsKey(reciter.id)) return;

    final pendingSurahs = <int>[];
    final knownDownloaded = <int>{};
    for (final number in reciter.availableSurahs) {
      final file = await _audioFileFor(reciter, number);
      if (await file.exists()) {
        knownDownloaded.add(number);
      } else {
        pendingSurahs.add(number);
      }
    }
    _fullDownloadedSurahs[reciter.id] = knownDownloaded;

    if (pendingSurahs.isEmpty) {
      final message = reciter.isFullMushaf
          ? 'المصحف كامل محفوظ بالفعل بدون إنترنت'
          : 'كل السور المتاحة محفوظة بالفعل بدون إنترنت';
      _showGlobalMessage(message);
      notifyListeners();
      return;
    }

    final token = DownloadCancellationToken();
    _fullTokens[reciter.id] = token;
    _fullProgress[reciter.id] = (knownDownloaded.length / reciter.surahCount)
        .clamp(0.0, 1.0);
    _fullCurrentSurah[reciter.id] = pendingSurahs.first;
    _fullErrors.remove(reciter.id);
    notifyListeners();

    try {
      for (final surahNumber in pendingSurahs) {
        if (token.isCancelled) throw const DownloadCancelledException();
        _fullCurrentSurah[reciter.id] = surahNumber;
        notifyListeners();

        await _downloadAudioFile(
          reciter: reciter,
          surahNumber: surahNumber,
          cancelToken: token,
          onProgress: (progress) {
            if (token.isCancelled) return;
            final currentProgress = progress ?? 0;
            final done = _fullDownloadedSurahs[reciter.id]?.length ?? 0;
            _fullProgress[reciter.id] =
                ((done + currentProgress) / reciter.surahCount).clamp(0.0, 1.0);
            notifyListeners();
          },
        );

        if (token.isCancelled) throw const DownloadCancelledException();
        _fullDownloadedSurahs
            .putIfAbsent(reciter.id, () => <int>{})
            .add(surahNumber);
        final done = _fullDownloadedSurahs[reciter.id]?.length ?? 0;
        _fullProgress[reciter.id] = (done / reciter.surahCount).clamp(0.0, 1.0);
        notifyListeners();
      }

      final collectionName = reciter.isFullMushaf
          ? 'المصحف كاملًا'
          : 'كل السور المتاحة';
      _showGlobalMessage('تم تحميل $collectionName بصوت ${reciter.name}');
    } on DownloadCancelledException {
      rethrow;
    } catch (_) {
      if (token.isCancelled) throw const DownloadCancelledException();
      final collectionName = reciter.isFullMushaf
          ? 'المصحف كاملًا'
          : 'السور المتاحة';
      _fullErrors[reciter.id] =
          'تعذر تحميل $collectionName. تحقق من اتصال الإنترنت ثم حاول مرة أخرى.';
      rethrow;
    } finally {
      _fullTokens.remove(reciter.id);
      _fullProgress.remove(reciter.id);
      _fullCurrentSurah.remove(reciter.id);
      notifyListeners();
    }
  }

  void cancelFullQuran(String reciterId) {
    final token = _fullTokens.remove(reciterId);
    if (token == null) return;
    token.cancel();
    _fullProgress.remove(reciterId);
    _fullCurrentSurah.remove(reciterId);
    notifyListeners();
  }

  void markSurahDeleted(String reciterId, int surahNumber) {
    _fullDownloadedSurahs[reciterId]?.remove(surahNumber);
    notifyListeners();
  }

  void markAllDeleted(String reciterId) {
    _fullDownloadedSurahs[reciterId]?.clear();
    notifyListeners();
  }

  void _showGlobalMessage(String message) {
    final context = NavigationService.navigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, textDirection: TextDirection.rtl),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }
}

Future<void> _downloadAudioFile({
  required QuranReciter reciter,
  required int surahNumber,
  DownloadCancellationToken? cancelToken,
  ValueChanged<double?>? onProgress,
}) async {
  if (cancelToken?.isCancelled == true) {
    throw const DownloadCancelledException();
  }

  final client = http.Client();
  cancelToken?.attachClient(client);

  final file = await _audioFileFor(reciter, surahNumber);
  final tempFile = File('${file.path}.download');
  IOSink? sink;

  if (await tempFile.exists()) {
    try {
      await tempFile.delete();
    } catch (_) {}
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
      if (cancelToken?.isCancelled == true) {
        throw const DownloadCancelledException();
      }
      receivedBytes += chunk.length;
      sink.add(chunk);
      onProgress?.call(
        totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null,
      );
    }

    if (cancelToken?.isCancelled == true) {
      throw const DownloadCancelledException();
    }

    await sink.flush();
    await sink.close();
    sink = null;

    if (await file.exists()) await file.delete();
    await tempFile.rename(file.path);
  } catch (e) {
    await sink?.close();
    if (await tempFile.exists()) {
      try {
        await tempFile.delete();
      } catch (_) {}
    }
    if (cancelToken?.isCancelled == true) {
      throw const DownloadCancelledException();
    }
    rethrow;
  } finally {
    client.close();
  }
}

Future<void> _deleteAudioFile(QuranReciter reciter, int surahNumber) async {
  final file = await _audioFileFor(reciter, surahNumber);
  if (await file.exists()) await file.delete();
}

Future<void> _deleteAllDownloadedSurahs(QuranReciter reciter) async {
  final documentsDirectory = await getApplicationDocumentsDirectory();
  final audioDirectory = Directory(
    '${documentsDirectory.path}/quran_audio/${reciter.id}',
  );
  if (await audioDirectory.exists()) {
    await audioDirectory.delete(recursive: true);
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

// ════════════════════════════════════════════════════
//  دوال مساعدة
// ════════════════════════════════════════════════════

String _threeDigits(int value) => value.toString().padLeft(3, '0');

String _revelationType(int surahNumber) =>
    quran.getPlaceOfRevelation(surahNumber) == 'Makkah' ? 'مكية' : 'مدنية';

String _formatDuration(Duration duration) {
  final safeDuration = duration.isNegative ? Duration.zero : duration;
  final hours = safeDuration.inHours;
  final minutes = (safeDuration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (safeDuration.inSeconds % 60).toString().padLeft(2, '0');
  if (hours > 0) return _toArabicDigits('$hours:$minutes:$seconds');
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

