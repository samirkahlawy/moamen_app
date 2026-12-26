import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';

enum NisabBasis { gold, silver }

enum IrrigationType { natural, artificial, mixed }

enum LivestockType { sheep, cows, camels }

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const Color _primary = Color(0xFF1E8B6F);
  static const Color _gold = Color(0xFFCDA036);

  NisabBasis _nisabBasis = NisabBasis.gold;

  // إجابة سؤال الحول: null = لسه ما اتجاوبش، ومفيش حكم زكاة قبل الإجابة.
  bool? _hawlCompleted;

  final TextEditingController _gold24PriceController = TextEditingController();
  final TextEditingController _silverPriceController = TextEditingController();

  final TextEditingController _cashController = TextEditingController();
  final TextEditingController _bankSavingsController = TextEditingController();
  final TextEditingController _debtsToGetController = TextEditingController();
  final TextEditingController _debtsToPayController = TextEditingController();

  String _selectedGoldKarat = '24';
  final TextEditingController _goldWeightController = TextEditingController();

  final TextEditingController _silverWeightController = TextEditingController();

  final TextEditingController _businessGoodsValueController =
      TextEditingController();
  final TextEditingController _businessCashController = TextEditingController();
  final TextEditingController _businessDebtsToGetController =
      TextEditingController();
  final TextEditingController _businessDebtsToPayController =
      TextEditingController();

  final TextEditingController _stocksMarketValueController =
      TextEditingController();
  final TextEditingController _investmentCashController =
      TextEditingController();
  final TextEditingController _investmentDebtsController =
      TextEditingController();

  final TextEditingController _cropsWeightController = TextEditingController();
  final TextEditingController _cropUnitPriceController =
      TextEditingController();
  IrrigationType _irrigationType = IrrigationType.natural;

  LivestockType _livestockType = LivestockType.sheep;
  final TextEditingController _livestockCountController =
      TextEditingController();

  final TextEditingController _rikazValueController = TextEditingController();

  final TextEditingController _fitrPersonsController = TextEditingController();
  final TextEditingController _fitrValuePerPersonController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 8, vsync: this);

    for (final c in _allControllers) {
      c.addListener(_refresh);
    }
  }

  List<TextEditingController> get _allControllers => [
    _gold24PriceController,
    _silverPriceController,
    _cashController,
    _bankSavingsController,
    _debtsToGetController,
    _debtsToPayController,
    _goldWeightController,
    _silverWeightController,
    _businessGoodsValueController,
    _businessCashController,
    _businessDebtsToGetController,
    _businessDebtsToPayController,
    _stocksMarketValueController,
    _investmentCashController,
    _investmentDebtsController,
    _cropsWeightController,
    _cropUnitPriceController,
    _livestockCountController,
    _rikazValueController,
    _fitrPersonsController,
    _fitrValuePerPersonController,
  ];

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabController.dispose();

    for (final c in _allControllers) {
      c.dispose();
    }

    super.dispose();
  }

  double _parseDouble(String text) {
    if (text.trim().isEmpty) return 0.0;

    final normalized = text
        .trim()
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('٫', '.')
        .replaceAll(',', '')
        .replaceAll('،', '');

    return double.tryParse(normalized) ?? 0.0;
  }

  int _parseInt(String text) => _parseDouble(text).round();

  String _formatCurrency(double amount) {
    final safe = amount < 0 ? 0.0 : amount;
    final parts = safe.toStringAsFixed(2).split('.');
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formattedInt = parts[0].replaceAllMapped(reg, (m) => '${m[1]},');
    return '$formattedInt.${parts[1]}';
  }

  double get _goldNisabValue =>
      85.0 * _parseDouble(_gold24PriceController.text);
  double get _silverNisabValue =>
      595.0 * _parseDouble(_silverPriceController.text);

  double get _selectedNisabValue {
    if (_nisabBasis == NisabBasis.gold) return _goldNisabValue;
    return _silverNisabValue;
  }

  bool get _selectedNisabPriceMissing {
    if (_nisabBasis == NisabBasis.gold) {
      return _parseDouble(_gold24PriceController.text) <= 0;
    }
    return _parseDouble(_silverPriceController.text) <= 0;
  }

  String get _selectedNisabName {
    return _nisabBasis == NisabBasis.gold ? 'نصاب الذهب' : 'نصاب الفضة';
  }

  TextInputFormatter get _numberFormatter {
    return FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫،]'));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppScreenColors.background(context),
        appBar: AppBar(
          backgroundColor: AppScreenColors.surface(context),
          elevation: 0,
          centerTitle: true,
          leadingWidth: 58,
          leading: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _circleBackButton(context),
          ),
          title: Text(
            'حساب زكاة الفريضة',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: AppScreenColors.text(context),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              alignment: Alignment.centerRight,
              color: AppScreenColors.surface(context),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                labelColor: _primary,
                unselectedLabelColor: AppScreenColors.muted(context),
                dividerColor: Colors.transparent,
                dividerHeight: 0,
                indicator: const BoxDecoration(),
                labelStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                tabs: const [
                  Tab(text: 'المال'),
                  Tab(text: 'الذهب'),
                  Tab(text: 'الفضة'),
                  Tab(text: 'التجارة'),
                  Tab(text: 'الاستثمار'),
                  Tab(text: 'الزروع'),
                  Tab(text: 'الأنعام'),
                  Tab(text: 'أخرى'),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  final index = _tabController.index;

                  if (index == 0 || index == 3 || index == 4) {
                    return _buildCompactNisabHeader();
                  }

                  if (index == 1) {
                    return _buildSingleMetalPriceHeader(
                      title: 'سعر الذهب',
                      label: 'جرام ذهب 24',
                      controller: _gold24PriceController,
                      icon: Icons.brightness_high_rounded,
                      iconColor: _gold,
                    );
                  }

                  if (index == 2) {
                    return _buildSingleMetalPriceHeader(
                      title: 'سعر الفضة',
                      label: 'جرام فضة',
                      controller: _silverPriceController,
                      icon: Icons.brightness_medium_rounded,
                      iconColor: Colors.blueGrey,
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCashTab(),
                    _buildGoldTab(),
                    _buildSilverTab(),
                    _buildBusinessTab(),
                    _buildInvestmentTab(),
                    _buildCropsTab(),
                    _buildLivestockTab(),
                    _buildOtherZakatTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleBackButton(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(),
          customBorder: const CircleBorder(),
          child: Ink(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _primary.withOpacity(0.07),
              shape: BoxShape.circle,
              border: Border.all(color: _primary.withOpacity(0.12)),
            ),
            child: Icon(
              Icons.arrow_back_ios_rounded,
              color: AppScreenColors.text(context),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSingleMetalPriceHeader({
    required String title,
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppScreenColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppScreenColors.text(context),
              ),
            ),
          ),
          SizedBox(
            width: 150,
            height: 44,
            child: _buildHeaderPriceField(
              controller: controller,
              label: label,
              icon: icon,
              iconColor: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactNisabHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppScreenColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.price_check_rounded,
                  color: _primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'أسعار المعادن',
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.text(context),
                  ),
                ),
              ),
              Text(
                _selectedNisabName,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _primary.withOpacity(0.75),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _buildHeaderPriceField(
                  controller: _gold24PriceController,
                  label: 'ذهب 24',
                  icon: Icons.brightness_high_rounded,
                  iconColor: _gold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildHeaderPriceField(
                  controller: _silverPriceController,
                  label: 'فضة',
                  icon: Icons.brightness_medium_rounded,
                  iconColor: Colors.blueGrey,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          _buildNisabSelector(),
        ],
      ),
    );
  }

  Widget _buildHeaderPriceField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppScreenColors.surfaceAlt(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppScreenColors.border(context)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 7),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_numberFormatter],
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppScreenColors.text(context),
              ),
              decoration: InputDecoration(
                isDense: true,
                labelText: label,
                labelStyle: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppScreenColors.muted(context),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hawlQuestionCard() {
    final answered = _hawlCompleted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _primary.withOpacity(0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _smallIconCircle(
                Icons.hourglass_bottom_rounded,
                _primary,
                _primary.withOpacity(0.10),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'هل مرّ حول هجري كامل على هذا المال؟',
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.text(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'تجب إذا بلغ المال النصاب المختار ومرّ عليه حول هجري كامل.',
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppScreenColors.muted(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _hawlChip(
                  label: 'نعم، مرّ الحول',
                  selected: answered == true,
                  onTap: () => setState(() => _hawlCompleted = true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _hawlChip(
                  label: 'لا، لم يكتمل',
                  selected: answered == false,
                  onTap: () => setState(() => _hawlCompleted = false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hawlChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? _primary.withOpacity(0.08)
                : AppScreenColors.surfaceAlt(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? _primary.withOpacity(0.35)
                  : AppScreenColors.border(context),
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? _primary : AppScreenColors.muted(context),
                size: 17,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? _primary : AppScreenColors.text(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNisabSelector() {
    final goldValue = _goldNisabValue;
    final silverValue = _silverNisabValue;

    return Row(
      children: [
        Expanded(
          child: _nisabChip(
            title: 'الذهب',
            subtitle: '85 جم = ${_formatCurrency(goldValue)}',
            selected: _nisabBasis == NisabBasis.gold,
            onTap: () => setState(() => _nisabBasis = NisabBasis.gold),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _nisabChip(
            title: 'الفضة',
            subtitle: '595 جم = ${_formatCurrency(silverValue)}',
            selected: _nisabBasis == NisabBasis.silver,
            onTap: () => setState(() => _nisabBasis = NisabBasis.silver),
          ),
        ),
      ],
    );
  }

  Widget _nisabChip({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? _primary.withOpacity(0.08)
                : AppScreenColors.surfaceAlt(context),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected
                  ? _primary.withOpacity(0.35)
                  : AppScreenColors.border(context),
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? _primary : AppScreenColors.muted(context),
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? _primary
                            : AppScreenColors.text(context),
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.muted(context),
                        height: 1.1,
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

  Widget _buildCashTab() {
    final cash = _parseDouble(_cashController.text);
    final bank = _parseDouble(_bankSavingsController.text);
    final debtsGet = _parseDouble(_debtsToGetController.text);
    final debtsPay = _parseDouble(_debtsToPayController.text);

    final total = (cash + bank + debtsGet - debtsPay).clamp(
      0.0,
      double.infinity,
    );
    final isDue = !_selectedNisabPriceMissing && total >= _selectedNisabValue;
    final zakat = isDue ? total * 0.025 : 0.0;

    return _tabScroll(
      children: [
        _hawlQuestionCard(),
        _explanationCard(
          title: 'زكاة المال والمدخرات',
          points: [
            'تجب إذا بلغ المال النصاب المختار ومرّ عليه حول هجري كامل.',
            'تُجمع الأموال النقدية، أرصدة البنوك، والديون المرجوة السداد.',
            'تُخصم الديون الحالّة الواجبة السداد من الوعاء الزكوي.',
            'المقدار الواجب: 2.5% من صافي الوعاء الزكوي.',
          ],
        ),
        _inputCard(
          title: 'بيانات المال',
          icon: Image.asset(
            'assets/icons/image copy 9.png',
            width: 55,
            height: 55,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _cashController,
              'النقد المتوفر',
              Icons.payments_rounded,
            ),
            _inputField(
              _bankSavingsController,
              'أرصدة البنوك والودائع',
              Icons.account_balance_rounded,
            ),
            _inputField(
              _debtsToGetController,
              'ديون لك مرجوة السداد',
              Icons.trending_up_rounded,
            ),
            _inputField(
              _debtsToPayController,
              'ديون عليك حالّة السداد',
              Icons.trending_down_rounded,
            ),
          ],
        ),
        _moneyResultCard(
          title: 'نتيجة زكاة المال',
          totalWealth: total,
          zakatAmount: zakat,
          isDue: isDue,
        ),
      ],
    );
  }

  Widget _buildGoldTab() {
    final weight = _parseDouble(_goldWeightController.text);
    final price = _parseDouble(_gold24PriceController.text);

    final multiplier = switch (_selectedGoldKarat) {
      '24' => 1.0,
      '22' => 22 / 24,
      '21' => 21 / 24,
      '18' => 18 / 24,
      _ => 1.0,
    };

    final pureWeight = weight * multiplier;
    final isDue = pureWeight >= 85.0;
    final zakatGrams = isDue ? pureWeight * 0.025 : 0.0;
    final zakatCash = price > 0 ? zakatGrams * price : 0.0;

    return _tabScroll(
      children: [
        _hawlQuestionCard(),
        _explanationCard(
          title: 'زكاة الذهب',
          points: [
            'نصاب الذهب: 85 جرامًا من الذهب الخالص عيار 24.',
            'الأعيرة الأقل تُحوّل إلى ما يعادلها من الذهب الخالص.',
            'المقدار الواجب عند بلوغ النصاب ومرور الحول: 2.5%.',
            'ذهب الزينة للاستعمال فيه خلاف فقهي؛ أضف تنبيهًا للمستخدم باستشارة عالم موثوق.',
          ],
        ),
        _inputCard(
          title: 'بيانات الذهب',
          icon: Image.asset(
            'assets/icons/image copy 10.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _karatSelector(),
            _inputField(
              _goldWeightController,
              'وزن الذهب الكلي بالجرام',
              Icons.monitor_weight_rounded,
            ),
          ],
        ),
        _weightResultCard(
          title: 'نتيجة زكاة الذهب',
          weightLabel: 'الوزن الصافي عيار 24',
          weight: pureWeight,
          nisab: 85,
          unit: 'جرام',
          isDue: isDue,
          zakatWeight: zakatGrams,
          zakatCash: zakatCash,
          priceMissingMessage: price <= 0
              ? 'أدخل سعر جرام الذهب 24 لعرض القيمة النقدية.'
              : null,
        ),
      ],
    );
  }

  Widget _karatSelector() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'عيار الذهب',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppScreenColors.text(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: ['24', '22', '21', '18'].map((karat) {
              final selected = _selectedGoldKarat == karat;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _selectedGoldKarat = karat),
                      borderRadius: BorderRadius.circular(16),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? _gold.withOpacity(0.14)
                              : AppScreenColors.surfaceAlt(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? _gold
                                : AppScreenColors.border(context),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          'عيار $karat',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? _gold
                                : AppScreenColors.muted(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSilverTab() {
    final weight = _parseDouble(_silverWeightController.text);
    final price = _parseDouble(_silverPriceController.text);

    final isDue = weight >= 595.0;
    final zakatGrams = isDue ? weight * 0.025 : 0.0;
    final zakatCash = price > 0 ? zakatGrams * price : 0.0;

    return _tabScroll(
      children: [
        _hawlQuestionCard(),
        _explanationCard(
          title: 'زكاة الفضة',
          points: [
            'نصاب الفضة: 595 جرامًا من الفضة.',
            'تجب عند بلوغ النصاب ومرور الحول الهجري.',
            'المقدار الواجب: 2.5% من الوزن أو قيمته النقدية.',
          ],
        ),
        _inputCard(
          title: 'بيانات الفضة',
          icon: Image.asset(
            'assets/icons/image copy 11.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _silverWeightController,
              'وزن الفضة الكلي بالجرام',
              Icons.monitor_weight_outlined,
            ),
          ],
        ),
        _weightResultCard(
          title: 'نتيجة زكاة الفضة',
          weightLabel: 'وزن الفضة',
          weight: weight,
          nisab: 595,
          unit: 'جرام',
          isDue: isDue,
          zakatWeight: zakatGrams,
          zakatCash: zakatCash,
          priceMissingMessage: price <= 0
              ? 'أدخل سعر جرام الفضة لعرض القيمة النقدية.'
              : null,
        ),
      ],
    );
  }

  Widget _buildBusinessTab() {
    final goods = _parseDouble(_businessGoodsValueController.text);
    final cash = _parseDouble(_businessCashController.text);
    final debtsGet = _parseDouble(_businessDebtsToGetController.text);
    final debtsPay = _parseDouble(_businessDebtsToPayController.text);

    final total = (goods + cash + debtsGet - debtsPay).clamp(
      0.0,
      double.infinity,
    );
    final isDue = !_selectedNisabPriceMissing && total >= _selectedNisabValue;
    final zakat = isDue ? total * 0.025 : 0.0;

    return _tabScroll(
      children: [
        _hawlQuestionCard(),
        _explanationCard(
          title: 'زكاة عروض التجارة',
          points: [
            'تُقوّم البضائع المعدّة للبيع بسعر السوق يوم الزكاة.',
            'تُضاف السيولة النقدية والديون المرجوة على العملاء.',
            'تُخصم الديون الحالّة المتعلقة بالتجارة.',
            'المقدار الواجب: 2.5% عند بلوغ النصاب ومرور الحول.',
          ],
        ),
        _inputCard(
          title: 'بيانات النشاط التجاري',
          icon: Image.asset(
            'assets/icons/image copy 12.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _businessGoodsValueController,
              'قيمة البضائع المعدّة للبيع',
              Icons.inventory_2_rounded,
            ),
            _inputField(
              _businessCashController,
              'السيولة النقدية للتجارة',
              Icons.payments_rounded,
            ),
            _inputField(
              _businessDebtsToGetController,
              'ديون مرجوة على العملاء',
              Icons.receipt_long_rounded,
            ),
            _inputField(
              _businessDebtsToPayController,
              'ديون والتزامات حالّة',
              Icons.assignment_late_rounded,
            ),
          ],
        ),
        _moneyResultCard(
          title: 'نتيجة زكاة التجارة',
          totalWealth: total,
          zakatAmount: zakat,
          isDue: isDue,
        ),
      ],
    );
  }

  Widget _buildInvestmentTab() {
    final market = _parseDouble(_stocksMarketValueController.text);
    final cash = _parseDouble(_investmentCashController.text);
    final debts = _parseDouble(_investmentDebtsController.text);

    final total = (market + cash - debts).clamp(0.0, double.infinity);
    final isDue = !_selectedNisabPriceMissing && total >= _selectedNisabValue;
    final zakat = isDue ? total * 0.025 : 0.0;

    return _tabScroll(
      children: [
        _hawlQuestionCard(),
        _explanationCard(
          title: 'زكاة الأسهم والاستثمارات',
          points: [
            'للمضاربة أو البيع: تُحسب غالبًا على القيمة السوقية مع السيولة والأرباح المستحقة.',
            'للاقتناء طويل الأجل: قد تختلف طريقة الحساب حسب نشاط الشركة ونوع الاستثمار.',
            'في الحالات المختلطة يُنصح باستشارة جهة شرعية موثوقة.',
            'الحساب هنا يستخدم الطريقة العامة: صافي القيمة الزكوية × 2.5%.',
          ],
        ),
        _inputCard(
          title: 'بيانات الاستثمار',
          icon: Image.asset(
            'assets/icons/image copy 13.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _stocksMarketValueController,
              'القيمة السوقية للأسهم/الصناديق',
              Icons.query_stats_rounded,
            ),
            _inputField(
              _investmentCashController,
              'أرباح أو سيولة مستحقة',
              Icons.savings_rounded,
            ),
            _inputField(
              _investmentDebtsController,
              'التزامات حالّة تخص الاستثمار',
              Icons.trending_down_rounded,
            ),
          ],
        ),
        _moneyResultCard(
          title: 'نتيجة زكاة الاستثمار',
          totalWealth: total,
          zakatAmount: zakat,
          isDue: isDue,
        ),
      ],
    );
  }

  Widget _buildCropsTab() {
    final weightKg = _parseDouble(_cropsWeightController.text);
    final price = _parseDouble(_cropUnitPriceController.text);

    const nisabKg = 653.0;
    final isDue = weightKg >= nisabKg;

    final rate = switch (_irrigationType) {
      IrrigationType.natural => 0.10,
      IrrigationType.artificial => 0.05,
      IrrigationType.mixed => 0.075,
    };

    final zakatKg = isDue ? weightKg * rate : 0.0;
    final zakatCash = price > 0 ? zakatKg * price : 0.0;

    return _tabScroll(
      children: [
        _explanationCard(
          title: 'زكاة الزروع والثمار',
          points: [
            'نصاب الزروع والثمار تقريبًا 653 كجم.',
            'لا يُشترط الحول؛ تُخرج الزكاة يوم الحصاد.',
            'ما سُقي بلا تكلفة: 10%.',
            'ما سُقي بتكلفة ومؤونة: 5%.',
            'إذا كان الري مختلطًا يمكن استخدام 7.5% كاختيار تقريبي.',
          ],
        ),
        _inputCard(
          title: 'بيانات المحصول',
          icon: Image.asset(
            'assets/icons/image copy 14.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _irrigationSelector(),
            _inputField(
              _cropsWeightController,
              'وزن المحصول بالكيلو جرام',
              Icons.scale_rounded,
            ),
            _inputField(
              _cropUnitPriceController,
              'سعر الكيلو اختياريًا',
              Icons.price_change_rounded,
            ),
          ],
        ),
        _cropsResultCard(
          weight: weightKg,
          nisab: nisabKg,
          rate: rate,
          isDue: isDue,
          zakatKg: zakatKg,
          zakatCash: zakatCash,
        ),
      ],
    );
  }

  Widget _irrigationSelector() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'طريقة الري',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppScreenColors.text(context),
            ),
          ),
          const SizedBox(height: 10),
          _radioTile<IrrigationType>(
            title: 'ري طبيعي بلا تكلفة',
            subtitle: 'المقدار: 10%',
            value: IrrigationType.natural,
            groupValue: _irrigationType,
            onChanged: (v) => setState(() => _irrigationType = v),
          ),
          _radioTile<IrrigationType>(
            title: 'ري بتكلفة ومؤونة',
            subtitle: 'المقدار: 5%',
            value: IrrigationType.artificial,
            groupValue: _irrigationType,
            onChanged: (v) => setState(() => _irrigationType = v),
          ),
          _radioTile<IrrigationType>(
            title: 'ري مختلط',
            subtitle: 'المقدار التقريبي: 7.5%',
            value: IrrigationType.mixed,
            groupValue: _irrigationType,
            onChanged: (v) => setState(() => _irrigationType = v),
          ),
        ],
      ),
    );
  }

  Widget _buildLivestockTab() {
    final count = _parseInt(_livestockCountController.text);
    final result = _livestockZakat(_livestockType, count);

    return _tabScroll(
      children: [
        _explanationCard(
          title: 'زكاة بهيمة الأنعام',
          points: [
            'تختص بالإبل والبقر والغنم إذا كانت سائمة وبلغت النصاب ومرّ عليها الحول.',
            'الحساب هنا يغطّي أشهر الأنصبة الأساسية، وقد توجد تفاصيل أكثر في الجداول الفقهية.',
            'للأعداد الكبيرة أو الحالات التجارية يُنصح بمراجعة عالم موثوق.',
          ],
        ),
        _inputCard(
          title: 'بيانات الأنعام',
          icon: Image.asset(
            'assets/icons/image copy 8.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _livestockSelector(),
            _inputField(
              _livestockCountController,
              'عدد الرؤوس',
              Icons.format_list_numbered_rtl_rounded,
            ),
          ],
        ),
        _livestockResultCard(count: count, result: result),
      ],
    );
  }

  Widget _livestockSelector() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          _radioTile<LivestockType>(
            title: 'الغنم والماعز',
            subtitle: 'النصاب يبدأ من 40',
            value: LivestockType.sheep,
            groupValue: _livestockType,
            onChanged: (v) => setState(() => _livestockType = v),
          ),
          _radioTile<LivestockType>(
            title: 'البقر',
            subtitle: 'النصاب يبدأ من 30',
            value: LivestockType.cows,
            groupValue: _livestockType,
            onChanged: (v) => setState(() => _livestockType = v),
          ),
          _radioTile<LivestockType>(
            title: 'الإبل',
            subtitle: 'النصاب يبدأ من 5',
            value: LivestockType.camels,
            groupValue: _livestockType,
            onChanged: (v) => setState(() => _livestockType = v),
          ),
        ],
      ),
    );
  }

  String _livestockZakat(LivestockType type, int count) {
    if (count <= 0) return 'أدخل عدد الرؤوس لعرض النتيجة.';

    switch (type) {
      case LivestockType.sheep:
        if (count < 40) return 'لم يبلغ النصاب. لا زكاة.';
        if (count <= 120) return 'الواجب: شاة واحدة.';
        if (count <= 200) return 'الواجب: شاتان.';
        if (count <= 399) return 'الواجب: ثلاث شياه.';
        final due = count ~/ 100;
        return 'الواجب تقريبًا: $due شاة، بواقع شاة عن كل 100 بعد ذلك.';

      case LivestockType.cows:
        if (count < 30) return 'لم يبلغ النصاب. لا زكاة.';
        final musinnah = count ~/ 40;

        if (count >= 40 && count % 40 == 0) {
          return 'الواجب: $musinnah مسنّة.';
        }

        return 'الواجب يُقدّر حسب التركيب بين كل 30 تبيع/تبيعة وكل 40 مسنّة. للأعداد الدقيقة راجع الجدول الفقهي.';

      case LivestockType.camels:
        if (count < 5) return 'لم يبلغ النصاب. لا زكاة.';
        if (count <= 9) return 'الواجب: شاة واحدة.';
        if (count <= 14) return 'الواجب: شاتان.';
        if (count <= 19) return 'الواجب: ثلاث شياه.';
        if (count <= 24) return 'الواجب: أربع شياه.';
        if (count <= 35) return 'الواجب: بنت مخاض.';
        if (count <= 45) return 'الواجب: بنت لبون.';
        if (count <= 60) return 'الواجب: حِقّة.';
        if (count <= 75) return 'الواجب: جذعة.';
        if (count <= 90) return 'الواجب: بنتا لبون.';
        if (count <= 120) return 'الواجب: حقتان.';
        return 'للعدد الأكبر من 120 توجد تفصيلات؛ راجع الجدول الفقهي المعتمد.';
    }
  }

  Widget _buildOtherZakatTab() {
    final rikaz = _parseDouble(_rikazValueController.text);
    final rikazZakat = rikaz * 0.20;

    final persons = _parseInt(_fitrPersonsController.text);
    final fitrValue = _parseDouble(_fitrValuePerPersonController.text);
    final fitrTotal = persons * fitrValue;

    return _tabScroll(
      children: [
        _explanationCard(
          title: 'زكاة الركاز والمعادن وزكاة الفطر',
          points: [
            'الركاز: المال المدفون من الجاهلية، ويخرج منه الخُمس 20% عند العثور عليه.',
            'المعادن لها تفاصيل فقهية بحسب نوعها وطريقة استخراجها.',
            'زكاة الفطر تكون عن كل مسلم، وتُخرج قبل صلاة العيد، ومقدارها صاع من قوت البلد أو قيمته حسب الجهة الشرعية المعتمدة في بلدك.',
          ],
        ),
        _inputCard(
          title: 'الركاز',
          icon: Image.asset(
            'assets/icons/image copy 15.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _rikazValueController,
              'قيمة الركاز أو الكنز المكتشف',
              Icons.account_balance_rounded,
            ),
          ],
        ),
        _simpleResultCard(
          title: 'نتيجة زكاة الركاز',
          rows: [
            _ResultRowData(
              'القيمة المدخلة:',
              '${_formatCurrency(rikaz)} عملة محلية',
            ),
            _ResultRowData('النسبة:', '20%'),
            _ResultRowData(
              'الواجب إخراجه:',
              '${_formatCurrency(rikazZakat)} عملة محلية',
            ),
          ],
          highlightedValue: '${_formatCurrency(rikazZakat)} عملة محلية',
        ),
        _inputCard(
          title: 'زكاة الفطر',
          icon: Image.asset(
            'assets/icons/image copy 16.png',
            width: 60,
            height: 60,
            fit: BoxFit.contain,
          ),
          fields: [
            _inputField(
              _fitrPersonsController,
              'عدد الأشخاص',
              Icons.people_alt_rounded,
            ),
            _inputField(
              _fitrValuePerPersonController,
              'قيمة زكاة الفطر للفرد حسب بلدك',
              Icons.price_check_rounded,
            ),
          ],
        ),
        _simpleResultCard(
          title: 'نتيجة زكاة الفطر',
          rows: [
            _ResultRowData('عدد الأشخاص:', '$persons'),
            _ResultRowData(
              'قيمة الفرد:',
              '${_formatCurrency(fitrValue)} عملة محلية',
            ),
            _ResultRowData(
              'الإجمالي:',
              '${_formatCurrency(fitrTotal)} عملة محلية',
            ),
          ],
          highlightedValue: '${_formatCurrency(fitrTotal)} عملة محلية',
        ),
      ],
    );
  }

  Widget _tabScroll({required List<Widget> children}) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: Column(
        children: [
          ...children.expand((w) => [w, const SizedBox(height: 14)]),
        ],
      ),
    );
  }

  Widget _explanationCard({
    required String title,
    required List<String> points,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppScreenColors.isDark(context)
            ? AppScreenColors.surfaceAlt(context)
            : _primary.withOpacity(0.055),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppScreenColors.isDark(context)
              ? AppScreenColors.border(context)
              : _primary.withOpacity(0.13),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            title: title,
            subtitle: 'تنبيه إرشادي للحساب، وليس فتوى خاصة',
            icon: Icons.auto_awesome_rounded,
            iconColor: _primary,
          ),
          const SizedBox(height: 12),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsetsDirectional.only(top: 8, end: 9),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12.3,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.muted(context),
                        height: 1.55,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputCard({
    required String title,
    required Widget icon,
    required List<Widget> fields,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _gold.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.text(context),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'املأ البيانات المطلوبة بدقة',
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.muted(context),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          ...fields,
        ],
      ),
    );
  }

  Widget _sectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _smallIconCircle(icon, iconColor, iconColor.withOpacity(0.12)),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppScreenColors.text(context),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppScreenColors.muted(context),
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inputField(
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        decoration: BoxDecoration(
          color: AppScreenColors.surfaceAlt(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppScreenColors.border(context)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.start,
          inputFormatters: [_numberFormatter],
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppScreenColors.text(context),
          ),
          decoration: InputDecoration(
            isDense: true,
            icon: Icon(icon, color: _primary.withOpacity(0.72), size: 21),
            labelText: label,
            labelStyle: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppScreenColors.muted(context),
            ),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _radioTile<T>({
    required String title,
    required String subtitle,
    required T value,
    required T groupValue,
    required ValueChanged<T> onChanged,
  }) {
    final selected = value == groupValue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(value),
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: selected
                  ? _primary.withOpacity(0.07)
                  : AppScreenColors.surfaceAlt(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? _primary.withOpacity(0.26)
                    : AppScreenColors.border(context),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? _primary : AppScreenColors.muted(context),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontSize: 12.7,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? _primary
                              : AppScreenColors.text(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppScreenColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _moneyResultCard({
    required String title,
    required double totalWealth,
    required double zakatAmount,
    required bool isDue,
  }) {
    if (_selectedNisabPriceMissing) {
      return _warningCard(
        'يرجى إدخال سعر ${_nisabBasis == NisabBasis.gold ? 'جرام الذهب عيار 24' : 'جرام الفضة'} بالأعلى لحساب النصاب.',
      );
    }

    // بلغ النصاب لكن لسه ما اتجاوبش على سؤال الحول: بنسأل بدل ما نحكم.
    if (isDue && _hawlCompleted == null) {
      return _warningCard(
        'لسه محتاج تجاوب على سؤال الحول بالأعلى: هل مرّ حول هجري كامل على هذا المال؟ تجب الزكاة إذا بلغ المال النصاب ومرّ عليه حول هجري كامل.',
      );
    }

    final hawlPending = isDue && _hawlCompleted == false;
    final isActuallyDue = isDue && _hawlCompleted == true;

    return _simpleResultCard(
      title: title,
      badge: hawlPending
          ? 'لم يكتمل الحول'
          : (isActuallyDue ? 'تجب الزكاة' : 'لا تجب'),
      badgeColor: isActuallyDue ? _primary : Colors.grey,
      rows: [
        _ResultRowData(
          'صافي الوعاء الزكوي:',
          '${_formatCurrency(totalWealth)} عملة محلية',
        ),
        _ResultRowData(
          '$_selectedNisabName:',
          '${_formatCurrency(_selectedNisabValue)} عملة محلية',
        ),
        _ResultRowData('النسبة:', '2.5%'),
        // المقدار ما بيتعرضش كمستحق غير لما الحول يكون كامل.
        if (!hawlPending)
          _ResultRowData(
            'مقدار الزكاة:',
            '${_formatCurrency(zakatAmount)} عملة محلية',
          ),
      ],
      highlightedValue: isActuallyDue
          ? '${_formatCurrency(zakatAmount)} عملة محلية'
          : (hawlPending ? 'لسه مش واجبة' : '0.00'),
      note: hawlPending
          ? 'بلغ المال النصاب، بس الحول الهجري لسه ما كملش. تجب الزكاة بعد مرور حول هجري كامل على المال الزائد عن الحاجة.'
          : isActuallyDue
          ? 'تأكد من مرور حول هجري كامل على المال الزائد عن الحاجة.'
          : 'لم يبلغ المال النصاب المختار أو لم تكتمل الشروط.',
    );
  }

  Widget _weightResultCard({
    required String title,
    required String weightLabel,
    required double weight,
    required double nisab,
    required String unit,
    required bool isDue,
    required double zakatWeight,
    required double zakatCash,
    String? priceMissingMessage,
  }) {
    // بلغ النصاب لكن لسه ما اتجاوبش على سؤال الحول: بنسأل بدل ما نحكم.
    if (isDue && _hawlCompleted == null) {
      return _warningCard(
        'لسه محتاج تجاوب على سؤال الحول بالأعلى: هل مرّ حول هجري كامل على هذا المال؟ تجب الزكاة إذا بلغ المال النصاب ومرّ عليه حول هجري كامل.',
      );
    }

    final hawlPending = isDue && _hawlCompleted == false;
    final isActuallyDue = isDue && _hawlCompleted == true;

    return _simpleResultCard(
      title: title,
      badge: hawlPending
          ? 'لم يكتمل الحول'
          : (isDue ? 'بلغ النصاب' : 'لم يبلغ'),
      badgeColor: isActuallyDue ? _primary : Colors.grey,
      rows: [
        _ResultRowData('$weightLabel:', '${weight.toStringAsFixed(2)} $unit'),
        _ResultRowData('النصاب:', '${nisab.toStringAsFixed(0)} $unit'),
        _ResultRowData('النسبة:', '2.5%'),
        // المقدار ما بيتعرضش كمستحق غير لما الحول يكون كامل.
        if (!hawlPending)
          _ResultRowData(
            'الواجب عينًا:',
            '${zakatWeight.toStringAsFixed(3)} $unit',
          ),
        if (!hawlPending && zakatCash > 0)
          _ResultRowData(
            'القيمة النقدية:',
            '${_formatCurrency(zakatCash)} عملة محلية',
          ),
      ],
      highlightedValue: isActuallyDue
          ? '${zakatWeight.toStringAsFixed(3)} $unit'
          : (hawlPending ? 'لسه مش واجبة' : '0.000 $unit'),
      note: !isDue
          ? 'الوزن المدخل أقل من النصاب.'
          : hawlPending
          ? 'بلغ الوزن النصاب، بس الحول الهجري لسه ما كملش. تجب الزكاة بعد مرور حول هجري كامل.'
          : priceMissingMessage ??
                'يمكن إخراجها عينًا أو بقيمتها حسب ما تعتمده.',
    );
  }

  Widget _cropsResultCard({
    required double weight,
    required double nisab,
    required double rate,
    required bool isDue,
    required double zakatKg,
    required double zakatCash,
  }) {
    return _simpleResultCard(
      title: 'نتيجة زكاة الزروع',
      badge: isDue ? 'تجب الزكاة' : 'لا تجب',
      badgeColor: isDue ? _primary : Colors.grey,
      rows: [
        _ResultRowData('وزن المحصول:', '${weight.toStringAsFixed(2)} كجم'),
        _ResultRowData('النصاب:', '${nisab.toStringAsFixed(0)} كجم تقريبًا'),
        _ResultRowData('النسبة:', '${(rate * 100).toStringAsFixed(1)}%'),
        _ResultRowData('الواجب عينًا:', '${zakatKg.toStringAsFixed(2)} كجم'),
        if (zakatCash > 0)
          _ResultRowData(
            'القيمة النقدية:',
            '${_formatCurrency(zakatCash)} عملة محلية',
          ),
      ],
      highlightedValue: isDue
          ? '${zakatKg.toStringAsFixed(2)} كجم'
          : '0.00 كجم',
      note: isDue ? 'تخرج زكاة الزروع يوم الحصاد.' : 'المحصول أقل من النصاب.',
    );
  }

  Widget _livestockResultCard({required int count, required String result}) {
    return _simpleResultCard(
      title: 'نتيجة زكاة الأنعام',
      rows: [
        _ResultRowData('عدد الرؤوس:', '$count'),
        _ResultRowData('النتيجة:', result),
      ],
      highlightedValue: result,
      note: 'الحساب هنا مختصر لأشهر الأنصبة، وللتفصيل راجع جهة شرعية موثوقة.',
    );
  }

  Widget _simpleResultCard({
    required String title,
    required List<_ResultRowData> rows,
    required String highlightedValue,
    String? badge,
    Color? badgeColor,
    String? note,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _primary.withOpacity(0.13)),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _smallIconCircle(
                Icons.fact_check_rounded,
                _primary,
                _primary.withOpacity(0.10),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.text(context),
                  ),
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (badgeColor ?? _primary).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badgeColor ?? _primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ...rows.map((r) => _resultRow(r.label, r.value)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_primary, Color(0xFF19745E)],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  'الخلاصة',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  highlightedValue,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 12),
            Text(
              note,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppScreenColors.muted(context),
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _warningCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _gold.withOpacity(0.09),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _gold.withOpacity(0.22)),
      ),
      child: Column(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _gold, size: 34),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppScreenColors.text(context),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppScreenColors.muted(context),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppScreenColors.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallIconCircle(IconData icon, Color iconColor, Color bgColor) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: iconColor.withOpacity(0.14)),
      ),
      child: Icon(icon, color: iconColor, size: 21),
    );
  }
}

class _ResultRowData {
  final String label;
  final String value;

  const _ResultRowData(this.label, this.value);
}
