// =============================================================================
// electronic_rosary_screen.dart — المسبحة الإلكترونية — Premium UI & Interactive
// =============================================================================

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RosaryColors {
  static const Color primaryGreen = Color(0xFF137A5F);
  static const Color darkGreen = Color(0xFF0A4538);
  static const Color deepGreen = Color(0xFF062F27);
  static const Color jade = Color(0xFF19B88A);
  static const Color mint = Color(0xFF64E7BF);
  static Color background(BuildContext context) =>
      AppScreenColors.background(context);
  static Color surface(BuildContext context) =>
      AppScreenColors.surface(context);
  static Color surfaceGreen(BuildContext context) {
    return surfaceGreenFor(AppScreenColors.isDark(context));
  }

  static Color surfaceGreenFor(bool isDark) {
    return isDark
        ? AppThemeColors.emerald.withValues(alpha: 0.14)
        : const Color(0xFFE9F3EF);
  }

  static Color mutedTextFor(bool isDark) => AppThemeColors.muted(isDark);
  static Color surfaceAlt(BuildContext context) =>
      AppScreenColors.surfaceAlt(context);

  static Color centerDisc(BuildContext context) =>
      AppScreenColors.isDark(context)
      ? AppThemeColors.darkSurfaceAlt
      : const Color(0xFFFFF8DF);

  static const Color beadLight = Color(0xFF54EBC2);
  static const Color beadMid = Color(0xFF119872);
  static const Color beadDark = Color(0xFF055441);
  static const Color goldAccent = Color(0xFFD9B738);
  static const Color goldSoft = Color(0xFFFFEAA2);
  static Color textDark(BuildContext context) => AppScreenColors.text(context);
  static Color mutedText(BuildContext context) =>
      AppScreenColors.muted(context);
  static Color elevatedSurface(BuildContext context) =>
      AppScreenColors.surface(context);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
  static const Color cord = Color(0xFF34413C);
}

class TasbihApp extends StatefulWidget {
  const TasbihApp({super.key});

  @override
  State<TasbihApp> createState() => _TasbihAppState();
}

class _TasbihAppState extends State<TasbihApp>
    with SingleTickerProviderStateMixin {
  int _currentCount = 0;
  int _dailyTotal = 0;
  int _rounds = 0;
  final int _targetCount = 33;

  List<String> _adhkarList = [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'اللَّهُ أَكْبَرُ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
  ];
  int _selectedZikrIndex = 0;

  late AnimationController _beadAnimationController;

  @override
  void initState() {
    super.initState();
    _loadData();
    _beadAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 430),
    );
  }

  @override
  void dispose() {
    _beadAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _dailyTotal = prefs.getInt('dailyTotal') ?? 0;
      _rounds = prefs.getInt('rounds') ?? 0;
      _currentCount = prefs.getInt('currentCount') ?? 0;

      try {
        final String? savedAdhkar = prefs.getString('customAdhkar');
        if (savedAdhkar != null) {
          final decoded = json.decode(savedAdhkar);
          if (decoded is List) {
            final customAdhkar = decoded
                .whereType<String>()
                .map(_normalizeZikrText)
                .where((zikr) => zikr.isNotEmpty)
                .toList();
            if (customAdhkar.isNotEmpty) {
              _adhkarList = customAdhkar;
            }
          }
        }
      } catch (_) {
        prefs.remove('customAdhkar');
      }

      if (_selectedZikrIndex >= _adhkarList.length) {
        _selectedZikrIndex = 0;
      }
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('dailyTotal', _dailyTotal);
    await prefs.setInt('rounds', _rounds);
    await prefs.setInt('currentCount', _currentCount);
    await prefs.setString('customAdhkar', json.encode(_adhkarList));
  }

  void _incrementCounter() {
    HapticFeedback.lightImpact();
    _beadAnimationController.forward(from: 0.0);

    setState(() {
      _currentCount++;
      _dailyTotal++;

      if (_currentCount >= _targetCount) {
        _rounds++;
        _currentCount = 0;
        HapticFeedback.vibrate();
      }
    });
    _saveData();
  }

  void _resetCounter() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: RosaryColors.surface(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'إعادة تعيين',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: RosaryColors.textDark(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'هل تريد تصفير عداد اليوم والجولات؟',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: RosaryColors.textDark(context),
              fontSize: 15,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'إلغاء',
                style: TextStyle(color: RosaryColors.mutedText(context)),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                setState(() {
                  _currentCount = 0;
                  _dailyTotal = 0;
                  _rounds = 0;
                });
                _saveData();
                Navigator.pop(context);
              },
              child: const Text('تصفير'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addNewZikr() async {
    final newZikr = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _AddZikrBottomSheet(
        normalize: _normalizeZikrText,
        onSubmit: (value) => Navigator.of(sheetContext).pop(value),
        onCancel: () => Navigator.of(sheetContext).pop(),
      ),
    );

    final zikr = _normalizeZikrText(newZikr ?? '');
    if (!mounted || zikr.isEmpty) return;

    final alreadyExists = _adhkarList.any(
      (saved) => _normalizeZikrText(saved) == zikr,
    );
    if (alreadyExists) {
      _showSnackBar('هذا الذكر موجود بالفعل');
      return;
    }

    setState(() {
      _adhkarList.add(zikr);
      _selectedZikrIndex = _adhkarList.length - 1;
      _currentCount = 0;
    });
    await _saveData();
  }

  String _normalizeZikrText(String value) {
    return value.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.right),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade700 : RosaryColors.darkGreen,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _confirmDeleteZikr(int index) {
    if (index < 0 || index >= _adhkarList.length) return;

    if (_adhkarList.length <= 1) {
      _showSnackBar('يجب أن يبقى ذكر واحد على الأقل');
      return;
    }

    final zikr = _adhkarList[index];
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: RosaryColors.surface(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'حذف الذكر',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: RosaryColors.textDark(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'هل تريد حذف "$zikr"؟',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: RosaryColors.textDark(context),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'إلغاء',
                style: TextStyle(color: RosaryColors.mutedText(context)),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                final deletedSelected = index == _selectedZikrIndex;
                setState(() {
                  _adhkarList.removeAt(index);
                  if (_selectedZikrIndex > index) {
                    _selectedZikrIndex--;
                  } else if (_selectedZikrIndex >= _adhkarList.length) {
                    _selectedZikrIndex = _adhkarList.length - 1;
                  }
                  if (deletedSelected) {
                    _currentCount = 0;
                  }
                });
                _saveData();
                Navigator.pop(context);
              },
              child: const Text('حذف', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: RosaryColors.background(context),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AppScreenColors.isDark(context)
                  ? [
                      AppThemeColors.darkBackground,
                      AppThemeColors.darkSurface,
                      const Color(0xFF06100F),
                    ]
                  : const [
                      Color(0xFFEAF2EF),
                      Color(0xFFF2F6F4),
                      Color(0xFFFFFBF0),
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildTopBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                    child: Column(
                      children: [
                        _buildStatsStrip(),
                        const SizedBox(height: 14),
                        _buildZikrSelector(),
                        const SizedBox(height: 14),
                        _buildCountingStage(),
                        const SizedBox(height: 14),
                        _buildFooterActions(),
                        SizedBox(
                          height: MediaQuery.paddingOf(context).bottom + 6,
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

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          _buildRoundIconButton(
            context: context,
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المسبحة الإلكترونية',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: RosaryColors.textDark(context),
                    fontSize: 24,
                    fontWeight: FontWeight.normal,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundIconButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback? onTap,
    bool isDanger = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onTap == null ? 0.4 : 1,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: isDanger
                ? Colors.red.withValues(alpha: 0.08)
                : RosaryColors.elevatedSurface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDanger
                  ? Colors.red.withValues(alpha: 0.18)
                  : AppScreenColors.border(context),
            ),
            boxShadow: [
              BoxShadow(
                color: RosaryColors.shadow(context),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: 22,
            color: isDanger ? Colors.red.shade500 : RosaryColors.primaryGreen,
          ),
        ),
      ),
    );
  }

  Widget _buildStatsStrip() {
    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            label: 'الإجمالي',
            value: '$_dailyTotal',
            icon: Icons.today_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildMetricTile(
            label: 'الجولات',
            value: '$_rounds',
            icon: Icons.all_inclusive_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: RosaryColors.elevatedSurface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppScreenColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: RosaryColors.shadow(context),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: RosaryColors.surfaceGreen(context),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: RosaryColors.primaryGreen, size: 18),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: RosaryColors.textDark(context),
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: RosaryColors.mutedText(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZikrSelector() {
    return SizedBox(
      height: 58,
      width: double.infinity,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _adhkarList.length + 1,
        itemBuilder: (context, index) {
          if (index == _adhkarList.length) {
            return _buildAddZikrButton();
          }
          return _buildZikrTab(index);
        },
      ),
    );
  }

  Widget _buildCountingStage() {
    final progress = (_currentCount / _targetCount).clamp(0.0, 1.0);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compact = screenHeight < 760;

    return GestureDetector(
      onTap: _incrementCounter,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: compact ? 536 : 580,
        padding: EdgeInsets.fromLTRB(18, compact ? 18 : 22, 18, 20),
        decoration: BoxDecoration(
          color: RosaryColors.surface(context),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppScreenColors.border(context)),
          boxShadow: [
            BoxShadow(
              color: RosaryColors.shadow(context),
              blurRadius: 28,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _RosaryBackgroundPainter()),
              ),
              Column(
                children: [
                  _buildCurrentZikrText(compact: compact),
                  SizedBox(height: compact ? 8 : 12),
                  _buildRosaryLoop(progress, compact: compact),
                  const Spacer(),
                  _buildTapAffordance(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentZikrText({required bool compact}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: RosaryColors.primaryGreen.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'الذكر الحالي',
            style: TextStyle(
              color: RosaryColors.primaryGreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: compact ? 10 : 12),
        Text(
          _adhkarList[_selectedZikrIndex],
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Amiri',
            color: RosaryColors.textDark(context),
            fontSize: compact ? 27 : 31,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildRosaryLoop(double progress, {required bool compact}) {
    final availableWidth = MediaQuery.sizeOf(context).width - 68;
    final loopSize = math
        .min(availableWidth, compact ? 286.0 : 318.0)
        .clamp(252.0, 318.0)
        .toDouble();
    final centerSize = compact ? 152.0 : 170.0;

    return SizedBox(
      width: loopSize,
      height: loopSize + (compact ? 26 : 34),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          AnimatedBuilder(
            animation: _beadAnimationController,
            builder: (context, child) {
              final curvedValue = Curves.easeOutBack.transform(
                _beadAnimationController.value,
              );
              return CustomPaint(
                size: Size(loopSize, loopSize + (compact ? 26 : 34)),
                painter: _RosaryLoopPainter(
                  isDark: AppScreenColors.isDark(context),
                  currentCount: _currentCount,
                  targetCount: _targetCount,
                  animationValue: curvedValue,
                ),
              );
            },
          ),
          Positioned(
            top: compact ? 58 : 68,
            child: Container(
              width: centerSize,
              height: centerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RosaryColors.centerDisc(context),
                border: Border.all(
                  color: RosaryColors.goldAccent.withValues(alpha: 0.26),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: RosaryColors.deepGreen.withValues(alpha: 0.13),
                    blurRadius: 28,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: centerSize - 16,
                    height: centerSize - 16,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      backgroundColor: RosaryColors.primaryGreen.withValues(
                        alpha: 0.08,
                      ),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        RosaryColors.goldAccent,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_currentCount',
                        style: TextStyle(
                          color: RosaryColors.textDark(context),
                          fontSize: compact ? 52 : 60,
                          fontWeight: FontWeight.w600,
                          height: 0.94,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'من $_targetCount',
                        style: TextStyle(
                          color: RosaryColors.mutedText(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: compact ? 2 : 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: RosaryColors.elevatedSurface(context),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: RosaryColors.goldAccent.withValues(alpha: 0.22),
                ),
              ),
              child: Text(
                'كل ضغطة تحرك حبة',
                style: TextStyle(
                  color: RosaryColors.mutedText(context),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTapAffordance() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: RosaryColors.surfaceGreen(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'سبّح',
            style: TextStyle(
              color: RosaryColors.primaryGreen,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(width: 8),
          Icon(
            Icons.touch_app_rounded,
            size: 18,
            color: RosaryColors.primaryGreen,
          ),
        ],
      ),
    );
  }

  Widget _buildFooterActions() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: RosaryColors.elevatedSurface(context),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppScreenColors.border(context)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: RosaryColors.surfaceGreen(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.ads_click_rounded,
                    color: RosaryColors.primaryGreen,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اضغط على مساحة السبحة للعد',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: RosaryColors.mutedText(context),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _buildResetButton(),
      ],
    );
  }

  Widget _buildResetButton() {
    return InkWell(
      onTap: _resetCounter,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.red.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'تصفير',
              style: TextStyle(
                color: Colors.red,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.refresh_rounded, size: 20, color: Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _buildZikrTab(int index) {
    final isSelected = index == _selectedZikrIndex;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedZikrIndex = index;
            _currentCount = 0;
          });
          _saveData();
        },
        onLongPress: () => _confirmDeleteZikr(index),
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? RosaryColors.primaryGreen
                : RosaryColors.elevatedSurface(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected
                  ? RosaryColors.primaryGreen
                  : RosaryColors.textDark(context).withValues(alpha: 0.07),
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (isSelected
                            ? RosaryColors.primaryGreen
                            : RosaryColors.deepGreen)
                        .withValues(alpha: isSelected ? 0.18 : 0.05),
                blurRadius: isSelected ? 16 : 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: Text(
                  _adhkarList[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : RosaryColors.mutedText(context),
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w600,
                  ),
                ),
              ),
              if (isSelected && _adhkarList.length > 1) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _confirmDeleteZikr(index),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddZikrButton() {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InkWell(
        onTap: _addNewZikr,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: RosaryColors.goldAccent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: RosaryColors.goldAccent.withValues(alpha: 0.25),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ذكر جديد',
                style: TextStyle(
                  color: RosaryColors.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 6),
              Icon(
                Icons.add_rounded,
                color: RosaryColors.primaryGreen,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddZikrBottomSheet extends StatefulWidget {
  final String Function(String value) normalize;
  final void Function(String value) onSubmit;
  final VoidCallback onCancel;

  const _AddZikrBottomSheet({
    required this.normalize,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  State<_AddZikrBottomSheet> createState() => _AddZikrBottomSheetState();
}

class _AddZikrBottomSheetState extends State<_AddZikrBottomSheet> {
  late final TextEditingController _zikrController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _zikrController = TextEditingController();
  }

  @override
  void dispose() {
    _zikrController.dispose();
    super.dispose();
  }

  void _submit() {
    final value = widget.normalize(_zikrController.text);
    if (value.isEmpty) {
      setState(() => _errorText = 'اكتب الذكر أولاً');
      return;
    }
    widget.onSubmit(value);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: RosaryColors.surface(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: RosaryColors.mutedText(
                      context,
                    ).withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'إضافة ذكر جديد',
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: RosaryColors.textDark(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _zikrController,
                textAlign: TextAlign.right,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                style: TextStyle(
                  color: RosaryColors.textDark(context),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
                cursorColor: RosaryColors.primaryGreen,
                decoration: InputDecoration(
                  hintText: 'اكتب الذكر هنا...',
                  hintStyle: TextStyle(
                    color: RosaryColors.mutedText(
                      context,
                    ).withValues(alpha: 0.85),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  errorText: _errorText,
                  errorStyle: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: RosaryColors.background(context),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: RosaryColors.primaryGreen,
                      width: 1.5,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.red.shade300),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.red.shade500),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RosaryColors.mutedText(context),
                        side: BorderSide(
                          color: RosaryColors.mutedText(
                            context,
                          ).withValues(alpha: 0.18),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: widget.onCancel,
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: RosaryColors.primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: _submit,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('إضافة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RosaryBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = RosaryColors.primaryGreen.withValues(alpha: 0.032)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const spacing = 36.0;

    for (double x = -size.height; x < size.width + size.height; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        linePaint,
      );
    }

    final circlePaint = Paint()
      ..color = RosaryColors.goldAccent.withValues(alpha: 0.052)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.42),
      width: size.width * 0.96,
      height: size.width * 0.96,
    );
    canvas.drawOval(rect, circlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RosaryLoopPainter extends CustomPainter {
  const _RosaryLoopPainter({
    required this.isDark,
    required this.currentCount,
    required this.targetCount,
    required this.animationValue,
  });

  final bool isDark;
  final int currentCount;
  final int targetCount;
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final loopHeight = size.height - 28;
    final center = Offset(size.width / 2, loopHeight * 0.48);
    final radiusX = size.width * 0.38;
    final radiusY = loopHeight * 0.40;
    final loopRect = Rect.fromCenter(
      center: center,
      width: radiusX * 2,
      height: radiusY * 2,
    );

    _drawCord(canvas, loopRect);
    _drawTassel(canvas, center + Offset(0, radiusY + 5));

    final beads = <_LoopBead>[];
    final activeIndex = currentCount == 0
        ? -1
        : (currentCount - 1) % targetCount;
    final completedCount = currentCount % targetCount;
    final pulse = math.sin(animationValue.clamp(0.0, 1.0) * math.pi);

    for (var i = 0; i < targetCount; i++) {
      final angle = -math.pi / 2 + (math.pi * 2 * i / targetCount);
      final centerPoint = Offset(
        center.dx + math.cos(angle) * radiusX,
        center.dy + math.sin(angle) * radiusY,
      );
      final depth = ((math.sin(angle) + 1) / 2).clamp(0.0, 1.0);
      final isActive = i == activeIndex;
      final isDone = completedCount > 0 && i < completedCount;
      final baseRadius = (size.width * 0.030).clamp(8.0, 10.5).toDouble();

      beads.add(
        _LoopBead(
          center: centerPoint,
          radius: baseRadius + depth * 1.6 + (isActive ? pulse * 2.4 : 0),
          depth: depth,
          isActive: isActive,
          isDone: isDone,
        ),
      );
    }

    beads.sort((a, b) => a.depth.compareTo(b.depth));
    for (final bead in beads) {
      _drawBead(canvas, bead);
    }
  }

  void _drawCord(Canvas canvas, Rect rect) {
    canvas.drawOval(
      rect.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = RosaryColors.cord.withValues(alpha: 0.64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawTassel(Canvas canvas, Offset anchor) {
    final cordPaint = Paint()
      ..color = RosaryColors.cord.withValues(alpha: 0.62)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final goldPaint = Paint()
      ..color = RosaryColors.goldAccent.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(anchor, anchor + const Offset(0, 28), cordPaint);
    canvas.drawCircle(
      anchor + const Offset(0, 10),
      6,
      Paint()..color = RosaryColors.goldAccent.withValues(alpha: 0.92),
    );

    final tasselTop = anchor + const Offset(0, 26);
    for (var i = -2; i <= 2; i++) {
      final end = tasselTop + Offset(i * 5.5, 28 + (i.abs() * 2));
      canvas.drawLine(tasselTop, end, i == 0 ? goldPaint : cordPaint);
    }
  }

  void _drawBead(Canvas canvas, _LoopBead bead) {
    final shadowRect = Rect.fromCenter(
      center: bead.center + Offset(1.6, 3.2 + bead.depth * 2),
      width: bead.radius * 1.9,
      height: bead.radius * 0.92,
    );
    canvas.drawOval(
      shadowRect,
      Paint()..color = Colors.black.withValues(alpha: 0.10 + bead.depth * 0.08),
    );

    final beadRect = Rect.fromCircle(center: bead.center, radius: bead.radius);
    final colors = bead.isActive
        ? const [Colors.white, RosaryColors.goldSoft, RosaryColors.goldAccent]
        : bead.isDone
        ? const [Colors.white, RosaryColors.mint, RosaryColors.primaryGreen]
        : [
            Colors.white.withValues(alpha: 0.96),
            RosaryColors.surfaceGreenFor(isDark),
            RosaryColors.mutedTextFor(isDark).withValues(alpha: 0.52),
          ];

    canvas.drawCircle(
      bead.center,
      bead.radius,
      Paint()
        ..shader = RadialGradient(
          colors: colors,
          stops: const [0.0, 0.52, 1.0],
          center: const Alignment(-0.35, -0.42),
          radius: 0.9,
        ).createShader(beadRect),
    );

    canvas.drawCircle(
      bead.center + Offset(-bead.radius * 0.28, -bead.radius * 0.34),
      bead.radius * 0.20,
      Paint()..color = Colors.white.withValues(alpha: 0.54),
    );

    canvas.drawCircle(
      bead.center,
      bead.radius,
      Paint()
        ..color = Colors.white.withValues(alpha: bead.isActive ? 0.30 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = bead.isActive ? 1.7 : 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _RosaryLoopPainter oldDelegate) {
    return oldDelegate.currentCount != currentCount ||
        oldDelegate.targetCount != targetCount ||
        oldDelegate.animationValue != animationValue;
  }
}

class _LoopBead {
  const _LoopBead({
    required this.center,
    required this.radius,
    required this.depth,
    required this.isActive,
    required this.isDone,
  });

  final Offset center;
  final double radius;
  final double depth;
  final bool isActive;
  final bool isDone;
}
