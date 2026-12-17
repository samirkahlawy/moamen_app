import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';

class ProphetInfoScreen extends StatefulWidget {
  const ProphetInfoScreen({super.key});

  @override
  State<ProphetInfoScreen> createState() => _ProphetInfoScreenState();
}

class _ProphetInfoScreenState extends State<ProphetInfoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const Color _primary = Color(0xFF4B7FD5);
  static const Color _gold = Color(0xFFCDA036);

  final List<String> _tabs = const [
    'النسب والنشأة',
    'قبل البعثة',
    'البعثة والهجرة',
    'المدينة والغزوات',
    'أهل بيته ﷺ',
    'شمائله وأخلاقه',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
            'تعرف على نبيك ﷺ',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w900,
              fontSize: 19,
              color: AppScreenColors.text(context),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(54),
            child: Container(
              alignment: Alignment.centerRight,
              color: AppScreenColors.surface(context),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.symmetric(horizontal: 13),
                labelColor: _primary,
                unselectedLabelColor: AppScreenColors.muted(context),
                dividerColor: Colors.transparent,
                dividerHeight: 0,
                indicator: const BoxDecoration(),
                labelStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                tabs: _tabs.map((t) => Tab(text: t)).toList(),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildLineageTab(),
              _buildBeforeProphethoodTab(),
              _buildMissionAndHijrahTab(),
              _buildMadinahAndBattlesTab(),
              _buildFamilyTab(),
              _buildQualitiesTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleBackButton(BuildContext context) {
    return Center(
      child: Material(
        color: const Color.fromARGB(0, 255, 255, 255),
        child: InkWell(
          onTap: () => Navigator.of(context).pop(),
          customBorder: const CircleBorder(),
          child: Ink(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _primary.withOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(color: _primary.withOpacity(0.14)),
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

  // ───────────────── النسب والنشأة ─────────────────

  Widget _buildLineageTab() {
    final items = [
      _InfoBlock(
        title: 'اسمه الشريف',
        text:
            'هو محمد بن عبد الله بن عبد المطلب بن هاشم بن عبد مناف بن قصي بن كلاب بن مرة بن كعب بن لؤي بن غالب بن فهر بن مالك بن النضر بن كنانة بن خزيمة بن مدركة بن إلياس بن مضر بن نزار بن معد بن عدنان، وينتهي نسبه الشريف إلى إسماعيل بن إبراهيم عليهما السلام.',
        icon: Icons.account_tree_rounded,
      ),
      _InfoBlock(
        title: 'أشهر أسمائه ﷺ',
        text:
            'من أسمائه: محمد، وأحمد، والماحي، والحاشر، والعاقب. وكثرة أسمائه تدل على شرفه ﷺ.',
        icon: Icons.workspace_premium_rounded,
      ),
      _InfoBlock(
        title: 'مولده الشريف',
        text:
            'ولد ﷺ في مكة المكرمة في عام الفيل، يوم الاثنين من شهر ربيع الأول، ونشأ يتيم الأب؛ فقد توفي عبد الله بن عبد المطلب قبل ولادته أو وهو حمل في بطن أمه.',
        icon: Icons.wb_sunny_rounded,
      ),
      _InfoBlock(
        title: 'أمه ورضاعته',
        text:
            'أمه آمنة بنت وهب من بني زهرة. ومن مرضعاته ثويبة مولاة أبي لهب، ثم حليمة السعدية التي مكث عندها في بني سعد، وفي تلك البيئة العربية الفصيحة القوية نشأ أول طفولته.',
        icon: Icons.child_care_rounded,
      ),
      _InfoBlock(
        title: 'وفاة أمه وكفالة جده',
        text:
            'توفيت أمه آمنة بالأبواء وهو في السادسة من عمره تقريبًا، فكفله جده عبد المطلب وأحبه حبًا شديدًا، ثم توفي الجد وهو في الثامنة، فانتقلت كفالته إلى عمه أبي طالب.',
        icon: Icons.family_restroom_rounded,
      ),
      _InfoBlock(
        title: 'حكمة اليتم في حياته ﷺ',
        text:
            'نشأ ﷺ يتيمًا ليكون قلبه متعلقًا بالله وحده، وليكون أرحم الناس بالضعفاء واليتامى والمساكين، فكانت سيرته مدرسة في الرحمة والاعتماد على الله.',
        icon: Icons.favorite_rounded,
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'النسب الشريف والنشأة المباركة',
          subtitle:
              'بداية السيرة من بيت شريف، وطفولة اصطفاها الله لحمل أعظم رسالة.',
          icon: Icons.auto_stories_rounded,
        ),
        _sectionTitle('بطاقة تعريف بالنبي ﷺ'),
        _summaryGrid([
          _SummaryItem('الكنية', 'أبو القاسم'),
          _SummaryItem('الميلاد', 'عام الفيل'),
          _SummaryItem('البلد', 'مكة المكرمة'),
          _SummaryItem('القبيلة', 'قريش'),
        ]),
        _sectionTitle('تفاصيل النسب والنشأة'),
        ...items.map(_infoCard),
      ],
    );
  }

  // ───────────────── قبل البعثة ─────────────────

  Widget _buildBeforeProphethoodTab() {
    final items = [
      _InfoBlock(
        title: 'رعي الغنم',
        text:
            'عمل ﷺ في صغره برعي الغنم، وفي ذلك تدريب على الصبر والحلم والرعاية والقيادة؛ فالنبي الراعي للغنم يتعلم الرفق والتدرج وحفظ الأمانة.',
        icon: Icons.grass_rounded,
      ),
      _InfoBlock(
        title: 'رحلة الشام مع عمه',
        text:
            'خرج مع عمه أبي طالب في تجارة إلى الشام وهو صغير، وهناك ظهرت عليه علامات النجابة والتميز، وكانت رحلات التجارة بابًا لمعرفة أحوال الناس والبلدان.',
        icon: Icons.travel_explore_rounded,
      ),
      _InfoBlock(
        title: 'الصادق الأمين',
        text:
            'اشتهر في مكة قبل البعثة بالصدق والأمانة، حتى لُقّب بالصادق الأمين، وكان أهل مكة يأتمنونه على ودائعهم رغم اختلافهم معه بعد البعثة.',
        icon: Icons.verified_user_rounded,
      ),
      _InfoBlock(
        title: 'حلف الفضول',
        text:
            'شهد ﷺ حلف الفضول في مكة، وهو حلف لنصرة المظلوم ورد الحقوق لأهلها، وكان يذكره بعد النبوة بخير، وفي ذلك بيان عظيم لمكانة العدل ونصرة الضعيف.',
        icon: Icons.handshake_rounded,
      ),
      _InfoBlock(
        title: 'تجارته في مال خديجة رضي الله عنها',
        text:
            'خرج ﷺ تاجرًا في مال خديجة بنت خويلد رضي الله عنها، فرأت من أمانته وحسن خلقه وبركته ما عظم في نفسها، فكان ذلك من مقدمات الزواج المبارك.',
        icon: Icons.storefront_rounded,
      ),
      _InfoBlock(
        title: 'زواجه من خديجة رضي الله عنها',
        text:
            'تزوج ﷺ خديجة رضي الله عنها وعمره خمس وعشرون سنة، وكانت له السكن والسند، وآمنت به حين كذبه الناس، وواسته بنفسها ومالها.',
        icon: Icons.favorite_rounded,
      ),
      _InfoBlock(
        title: 'بناء الكعبة والتحكيم بين قريش',
        text:
            'عند إعادة بناء الكعبة اختلفت قريش فيمن يضع الحجر الأسود، فحكّموه ﷺ، فوضع الحجر في ثوب وأمر كل قبيلة أن تأخذ بطرف منه، ثم وضعه بيده الشريفة، فكان حلًا حكيمًا جمع القلوب ومنع النزاع.',
        icon: Icons.mosque_rounded,
      ),
      _InfoBlock(
        title: 'حبه للخلوة والتأمل',
        text:
            'قبل البعثة حُبّب إليه الخلاء، فكان يخلو بغار حراء يتعبد ويتأمل، بعيدًا عن صخب الجاهلية، حتى جاءه الوحي وهو في الأربعين من عمره.',
        icon: Icons.nights_stay_rounded,
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'حياته قبل البعثة',
          subtitle:
              'أربعون عامًا من الصدق والطهر والأمانة؛ تهيئة ربانية لحمل الرسالة.',
          icon: Icons.history_edu_rounded,
        ),
        _sectionTitle('ملامح ما قبل النبوة'),
        ...items.map(_infoCard),
      ],
    );
  }

  // ───────────────── البعثة والهجرة ─────────────────

  Widget _buildMissionAndHijrahTab() {
    final events = [
      _TimelineEvent(
        date: 'سن الأربعين',
        title: 'نزول الوحي في غار حراء',
        desc:
            'جاء جبريل عليه السلام إلى النبي ﷺ في غار حراء، وكانت بداية الرسالة بكلمة: اقرأ. فرجع إلى خديجة رضي الله عنها يرجف فؤاده، فثبتته وذكّرته بفضائله.',
      ),
      _TimelineEvent(
        date: 'بداية الدعوة',
        title: 'الدعوة السرية',
        desc:
            'بدأ ﷺ بدعوة الأقربين ومن يثق بهم، فآمنت خديجة، وأبو بكر، وعلي، وزيد بن حارثة رضي الله عنهم، ثم بدأ الإسلام ينتشر بهدوء.',
      ),
      _TimelineEvent(
        date: 'بعد ثلاث سنوات تقريبًا',
        title: 'الدعوة الجهرية',
        desc:
            'أمره الله بالجهر بالدعوة، فصدع بالحق ودعا قريشًا إلى التوحيد وترك عبادة الأصنام، فبدأ الأذى والابتلاء.',
      ),
      _TimelineEvent(
        date: 'سنوات الابتلاء',
        title: 'إيذاء قريش للمؤمنين',
        desc:
            'اشتد الأذى على المسلمين، فمنهم من عُذّب، ومنهم من هاجر، وثبت النبي ﷺ وأصحابه على الحق، وكان الصبر عنوان المرحلة.',
      ),
      _TimelineEvent(
        date: 'الهجرة إلى الحبشة',
        title: 'أول هجرة في الإسلام',
        desc:
            'أذن النبي ﷺ لبعض أصحابه بالهجرة إلى الحبشة حيث ملك عادل لا يظلم عنده أحد، فكانت ملاذًا للمستضعفين من المؤمنين.',
      ),
      _TimelineEvent(
        date: 'عام الحزن',
        title: 'وفاة خديجة وأبي طالب',
        desc:
            'توفيت خديجة رضي الله عنها، ثم أبو طالب، ففقد النبي ﷺ سندين عظيمين: سند البيت وسند الحماية الاجتماعية.',
      ),
      _TimelineEvent(
        date: 'رحلة الطائف',
        title: 'الدعوة خارج مكة',
        desc:
            'خرج ﷺ إلى الطائف يلتمس النصرة للدعوة، فقوبل بالأذى، ومع ذلك دعا لقومه ولم ينتقم، فكانت الرحمة أوسع من الألم.',
      ),
      _TimelineEvent(
        date: 'الإسراء والمعراج',
        title: 'تكريم بعد الابتلاء',
        desc:
            'أسرى الله بعبده من المسجد الحرام إلى المسجد الأقصى، ثم عُرج به إلى السماوات العلا، وفي هذه الليلة فُرضت الصلاة.',
      ),
      _TimelineEvent(
        date: 'بيعتا العقبة',
        title: 'بداية النصرة من أهل المدينة',
        desc:
            'التقى النبي ﷺ بأهل يثرب، فآمن به نفر منهم، ثم تمت بيعتا العقبة، وكانتا تمهيدًا للهجرة وبناء المجتمع الإسلامي.',
      ),
      _TimelineEvent(
        date: 'الهجرة',
        title: 'الخروج إلى المدينة',
        desc:
            'هاجر ﷺ مع أبي بكر رضي الله عنه، واختبآ في غار ثور، ثم وصلا إلى المدينة حيث بدأ عهد جديد للدعوة والدولة.',
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'البعثة والهجرة',
          subtitle:
              'من غار حراء إلى المدينة؛ طريق طويل من الصبر واليقين ونصرة الدين.',
          icon: Icons.route_rounded,
        ),
        _sectionTitle('الخط الزمني للبعثة والهجرة'),
        _timeline(events),
      ],
    );
  }

  // ───────────────── المدينة والغزوات ─────────────────

  Widget _buildMadinahAndBattlesTab() {
    final events = [
      _TimelineEvent(
        date: '١ هـ',
        title: 'بناء المسجد النبوي',
        desc:
            'كان أول عمل عظيم في المدينة بناء المسجد النبوي، ليكون مركز العبادة والعلم والقضاء والتربية وإدارة شؤون المجتمع.',
      ),
      _TimelineEvent(
        date: '١ هـ',
        title: 'المؤاخاة بين المهاجرين والأنصار',
        desc:
            'آخى النبي ﷺ بين المهاجرين والأنصار، فكانت أخوة إيمانية صنعت مجتمعًا متماسكًا يقدم الإيمان على العصبية والمال.',
      ),
      _TimelineEvent(
        date: '١ هـ',
        title: 'وثيقة المدينة',
        desc:
            'نظم النبي ﷺ العلاقة بين مكونات المدينة، وأرسى قواعد التعايش والحقوق والواجبات والدفاع المشترك.',
      ),
      _TimelineEvent(
        date: '٢ هـ',
        title: 'غزوة بدر الكبرى',
        desc:
            'كانت يوم الفرقان، انتصر فيها المسلمون رغم قلة عددهم، وظهر صدق التوكل على الله مع الأخذ بالأسباب.',
      ),
      _TimelineEvent(
        date: '٣ هـ',
        title: 'غزوة أحد',
        desc:
            'ابتُلي المسلمون بسبب مخالفة بعض الرماة للأمر، وفيها دروس عظيمة في الطاعة والثبات وعدم الاغترار بالنصر.',
      ),
      _TimelineEvent(
        date: '٥ هـ',
        title: 'غزوة الخندق',
        desc:
            'اجتمعت الأحزاب على المدينة، فأشار سلمان الفارسي رضي الله عنه بحفر الخندق، فكان النصر بالصبر والتخطيط.',
      ),
      _TimelineEvent(
        date: '٦ هـ',
        title: 'صلح الحديبية',
        desc:
            'رآه بعض الصحابة في ظاهره شديدًا، لكنه كان فتحًا مبينًا؛ إذ أتاح للدعوة الانتشار ودخول الناس في الإسلام.',
      ),
      _TimelineEvent(
        date: '٧ هـ',
        title: 'خيبر ومرحلة القوة',
        desc:
            'بعد الحديبية اتسع أفق الدعوة، ووقعت خيبر، ثم بدأت الرسائل إلى الملوك خارج الجزيرة لدعوتهم إلى الإسلام.',
      ),
      _TimelineEvent(
        date: '٨ هـ',
        title: 'فتح مكة',
        desc:
            'دخل النبي ﷺ مكة متواضعًا شاكرًا، وعفا عن كثير ممن آذوه، وقال لأهل مكة: اذهبوا فأنتم الطلقاء.',
      ),
      _TimelineEvent(
        date: '٨ هـ',
        title: 'حنين والطائف',
        desc:
            'بعد فتح مكة وقعت حنين، فتعلم المسلمون ألا يغتروا بالكثرة، ثم تبعتها أحداث الطائف وما فيها من دروس في الصبر.',
      ),
      _TimelineEvent(
        date: '٩ هـ',
        title: 'غزوة تبوك',
        desc:
            'كانت في شدة الحر وبعد المسافة، وظهر فيها صدق المؤمنين، وسميت غزوة العسرة لما صاحبها من مشقة.',
      ),
      _TimelineEvent(
        date: '١٠ هـ',
        title: 'حجة الوداع',
        desc:
            'حج النبي ﷺ حجة الوداع، وخطب خطبته الجامعة التي قررت حرمة الدماء والأموال، وحقوق النساء، والتمسك بكتاب الله.',
      ),
      _TimelineEvent(
        date: '١١ هـ',
        title: 'الوفاة الشريفة',
        desc:
            'توفي ﷺ في المدينة بعد أن بلغ الرسالة وأدى الأمانة ونصح الأمة، ودفن في حجرة عائشة رضي الله عنها.',
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'المدينة والغزوات الكبرى',
          subtitle:
              'مرحلة بناء المجتمع، وتربية الأمة، وحماية الدعوة، ونشر الرحمة للعالمين.',
          icon: Icons.account_balance_rounded,
        ),
        _sectionTitle('أحداث العهد المدني'),
        _timeline(events),
      ],
    );
  }

  // ───────────────── أهل بيته ﷺ ─────────────────

  Widget _buildFamilyTab() {
    final wives = [
      _PersonInfo(
        name: 'خديجة بنت خويلد رضي الله عنها',
        desc:
            'أولى زوجاته، وأول من آمن به، رزق منها بأولاده كلهم إلا إبراهيم، وكانت سنده الأول عند نزول الوحي.',
      ),
      _PersonInfo(
        name: 'سودة بنت زمعة رضي الله عنها',
        desc:
            'تزوجها بعد وفاة خديجة رضي الله عنها، وكانت صالحة كريمة، وبقيت في بيت النبوة أمًا للمؤمنين.',
      ),
      _PersonInfo(
        name: 'عائشة بنت أبي بكر رضي الله عنها',
        desc:
            'من أعلم نساء الأمة، روت علمًا كثيرًا، وكانت مرجعًا في الفقه والحديث والسيرة.',
      ),
      _PersonInfo(
        name: 'حفصة بنت عمر رضي الله عنها',
        desc:
            'ابنة عمر بن الخطاب رضي الله عنه، وكانت صوامة قوامة، وحُفظت عندها الصحف التي جمع فيها القرآن أولًا.',
      ),
      _PersonInfo(
        name: 'زينب بنت خزيمة رضي الله عنها',
        desc:
            'لقبت بأم المساكين لكثرة عطفها وصدقتها على الفقراء، وتوفيت بعد زواجها من النبي ﷺ بمدة قصيرة.',
      ),
      _PersonInfo(
        name: 'أم سلمة هند بنت أبي أمية رضي الله عنها',
        desc:
            'من المهاجرات الصابرات، وكانت ذات عقل ورأي، ومن أشهر مواقفها رأيها يوم الحديبية.',
      ),
      _PersonInfo(
        name: 'زينب بنت جحش رضي الله عنها',
        desc:
            'ابنة عمة النبي ﷺ، وكان زواجها بأمر من الله لإبطال عادة التبني الجاهلية، وكانت كثيرة الصدقة.',
      ),
      _PersonInfo(
        name: 'جويرية بنت الحارث رضي الله عنها',
        desc:
            'كان في زواجها خير عظيم على قومها؛ إذ أعتق المسلمون بسببها عددًا كبيرًا من بني المصطلق.',
      ),
      _PersonInfo(
        name: 'أم حبيبة رملة بنت أبي سفيان رضي الله عنها',
        desc:
            'هاجرت إلى الحبشة وثبتت على دينها، وتزوجها النبي ﷺ وهي هناك، وفي قصتها معنى الثبات والكرامة.',
      ),
      _PersonInfo(
        name: 'صفية بنت حيي رضي الله عنها',
        desc:
            'أسلمت وتزوجها النبي ﷺ بعد خيبر، وكانت من أمهات المؤمنين، وفي قصتها معانٍ من الرفق وجبر الخاطر.',
      ),
      _PersonInfo(
        name: 'ميمونة بنت الحارث رضي الله عنها',
        desc:
            'آخر من تزوج النبي ﷺ من أمهات المؤمنين، وكانت من بيت كريم له صلات واسعة بأهل الإيمان.',
      ),
    ];

    final children = [
      _PersonInfo(
        name: 'القاسم رضي الله عنه',
        desc:
            'أول أولاده الذكور، وبه كان يكنى النبي ﷺ أبا القاسم، وتوفي صغيرًا في مكة.',
      ),
      _PersonInfo(
        name: 'عبد الله رضي الله عنه',
        desc:
            'كان يلقب بالطاهر والطيب، وتوفي صغيرًا في مكة، وكان من أبناء خديجة رضي الله عنها.',
      ),
      _PersonInfo(
        name: 'إبراهيم رضي الله عنه',
        desc:
            'ولد في المدينة من مارية القبطية رضي الله عنها، وتوفي صغيرًا، وحزن عليه النبي ﷺ حزن رحمة لا اعتراض فيه.',
      ),
      _PersonInfo(
        name: 'زينب رضي الله عنها',
        desc:
            'كبرى بناته، تزوجت أبا العاص بن الربيع، وكانت من السابقات الصابرات.',
      ),
      _PersonInfo(
        name: 'رقية رضي الله عنها',
        desc:
            'تزوجت عثمان بن عفان رضي الله عنه، وهاجرت معه إلى الحبشة ثم المدينة، وتوفيت زمن بدر.',
      ),
      _PersonInfo(
        name: 'أم كلثوم رضي الله عنها',
        desc:
            'تزوجت عثمان بن عفان رضي الله عنه بعد وفاة أختها رقية، ولذلك لقب عثمان بذي النورين.',
      ),
      _PersonInfo(
        name: 'فاطمة رضي الله عنها',
        desc:
            'أحب بناته إليه، زوجة علي بن أبي طالب رضي الله عنه، وأم الحسن والحسين، وتوفيت بعده بأشهر.',
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'أهل بيته ﷺ',
          subtitle:
              'بيت النبوة: رحمة، علم، صبر، تربية، ونساء عظيمات حملن للأمة علمًا وسيرة.',
          icon: Icons.family_restroom_rounded,
        ),
        _sectionTitle('أمهات المؤمنين رضي الله عنهن'),
        _peopleList(wives),
        _noteCard(
          'تنبيه مهم',
          'مارية القبطية رضي الله عنها أم إبراهيم ليست من أمهات المؤمنين، بل كانت أم ولد للنبي ﷺ، ولذلك جُعلت في قسم مستقل عن الزوجات.',
        ),
        _sectionTitle('أولاده وبناته ﷺ'),
        _peopleList(children),
        _sectionTitle('مارية القبطية رضي الله عنها'),
        _infoCard(
          _InfoBlock(
            title: 'أم إبراهيم رضي الله عنه',
            text:
                'أهداها المقوقس إلى النبي ﷺ، وأسلمت، وأنجبت إبراهيم رضي الله عنه. ولها مكانة في السيرة لكونها أم ولد النبي ﷺ.',
            icon: Icons.person_rounded,
          ),
        ),
      ],
    );
  }

  // ───────────────── الشمائل والأخلاق ─────────────────

  Widget _buildQualitiesTab() {
    final physical = [
      _InfoBlock(
        title: 'وجهه الشريف',
        text:
            'كان ﷺ أزهر اللون، مشرق الوجه، إذا سُرّ استنار وجهه كأنه قطعة قمر، وكانت رؤيته تبعث الهيبة والمحبة.',
        icon: Icons.light_mode_rounded,
      ),
      _InfoBlock(
        title: 'قامته وهيئته',
        text:
            'كان ﷺ مربوعًا؛ ليس بالطويل المفرط ولا بالقصير، حسن الهيئة، إذا مشى مشى بقوة وتواضع.',
        icon: Icons.accessibility_new_rounded,
      ),
      _InfoBlock(
        title: 'طيب رائحته',
        text:
            'كان ﷺ طيب الرائحة، حتى إن الصحابة وصفوا طيب عرقه وريحه، وكان يحب الطيب والنظافة والجمال.',
        icon: Icons.spa_rounded,
      ),
      _InfoBlock(
        title: 'ابتسامته وكلامه',
        text:
            'كان كثير التبسم، قليل الضحك العالي، كلامه واضح بيّن، يفصل بين كلماته حتى يفهمها من يسمعها.',
        icon: Icons.record_voice_over_rounded,
      ),
    ];

    final moral = [
      _InfoBlock(
        title: 'الرحمة',
        text:
            'كان رحمة للعالمين؛ رحم الصغير والكبير، والفقير والضعيف، بل رحم الحيوان والجماد، وكان ينهى عن القسوة والظلم.',
        icon: Icons.favorite_rounded,
      ),
      _InfoBlock(
        title: 'العفو عند المقدرة',
        text:
            'بلغ عفوه ذروته يوم فتح مكة، حين قدر على من آذوه وأخرجوه، فعفا وصفح، وفتح باب التوبة والرحمة.',
        icon: Icons.volunteer_activism_rounded,
      ),
      _InfoBlock(
        title: 'التواضع',
        text:
            'كان يخدم أهله، ويجلس بين أصحابه بلا تكلف، ويكره الغلو في مدحه، ويعلم الناس أن العظمة في العبودية لله.',
        icon: Icons.self_improvement_rounded,
      ),
      _InfoBlock(
        title: 'العدل',
        text:
            'كان أعدل الناس في الحكم والقول والعمل، لا يحابي في حدود الله، ويقيم الحق ولو على القريب.',
        icon: Icons.balance_rounded,
      ),
      _InfoBlock(
        title: 'الحياء',
        text:
            'كان شديد الحياء، لا يواجه أحدًا بما يكره إلا بقدر الحاجة إلى التعليم والإصلاح، وكان حياؤه مع قوة الحق.',
        icon: Icons.verified_rounded,
      ),
      _InfoBlock(
        title: 'الجود والكرم',
        text:
            'كان أجود الناس، لا يرد سائلًا إن وجد، وكان يعطي عطاء من لا يخشى الفقر، ويؤثر غيره على نفسه.',
        icon: Icons.card_giftcard_rounded,
      ),
      _InfoBlock(
        title: 'الصبر والثبات',
        text:
            'صبر على اليتم، والفقر، والأذى، وفقد الأحبة، ومشاق الدعوة، فكان صبره صبر نبي يعلم أن العاقبة لله.',
        icon: Icons.shield_rounded,
      ),
      _InfoBlock(
        title: 'حسن العشرة',
        text:
            'كان خير الناس لأهله، يلاطفهم، ويسمع منهم، ويقدر مشاعرهم، ويعلم الأمة أن حسن الخلق يبدأ من البيت.',
        icon: Icons.home_rounded,
      ),
      _InfoBlock(
        title: 'العبادة والخشوع',
        text:
            'كان يقوم الليل حتى تتفطر قدماه، ويقول: أفلا أكون عبدًا شكورًا، فجمع بين مقام النبوة وكمال العبودية.',
        icon: Icons.nightlight_round,
      ),
    ];

    return _pageScroll(
      children: [
        _heroCard(
          title: 'شمائله وأخلاقه ﷺ',
          subtitle:
              'كان خلقه القرآن؛ جمال في الظاهر، وكمال في الباطن، ورحمة تهدي القلوب.',
          icon: Icons.auto_awesome_rounded,
        ),
        _sectionTitle('صفاته الخَلقية'),
        ...physical.map(_infoCard),
        _sectionTitle('صفاته الخُلقية'),
        ...moral.map(_infoCard),
      ],
    );
  }

  // ───────────────── Widgets مشتركة ─────────────────

  Widget _pageScroll({required List<Widget> children}) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...children.expand((w) => [w, const SizedBox(height: 14)]),
        ],
      ),
    );
  }

  Widget _heroCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF183A66), Color(0xFF4B7FD5)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -22,
            top: -28,
            child: Icon(
              Icons.mosque_rounded,
              size: 120,
              color: Colors.white.withOpacity(0.055),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _gold.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gold.withOpacity(0.30)),
                ),
                child: Icon(icon, color: _gold, size: 27),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13.3,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(0.75),
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 24,
            decoration: BoxDecoration(
              color: _gold,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppScreenColors.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryGrid(List<_SummaryItem> items) {
    return GridView.builder(
      itemCount: items.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.25,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppScreenColors.surface(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppScreenColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: AppScreenColors.shadow(context),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.label,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppScreenColors.muted(context),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.value,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppScreenColors.text(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoCard(_InfoBlock block) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppScreenColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconBox(block.icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: AppScreenColors.text(context),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  block.text,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14.2,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.muted(context),
                    height: 1.75,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBox(IconData icon) {
    return Container(
      width: 43,
      height: 43,
      decoration: BoxDecoration(
        color: _primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _primary.withOpacity(0.12)),
      ),
      child: Icon(icon, color: _primary, size: 22),
    );
  }

  Widget _timeline(List<_TimelineEvent> events) {
    return Column(
      children: List.generate(events.length, (index) {
        final event = events[index];
        final isLast = index == events.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: AppScreenColors.surface(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: _primary, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: _primary.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 3,
                    height: 92,
                    decoration: BoxDecoration(
                      color: _primary.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppScreenColors.surface(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppScreenColors.border(context)),
                  boxShadow: [
                    BoxShadow(
                      color: AppScreenColors.shadow(context),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.date,
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: _gold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.title,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppScreenColors.text(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      event.desc,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.muted(context),
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _peopleList(List<_PersonInfo> people) {
    return Column(
      children: List.generate(people.length, (index) {
        final p = people[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppScreenColors.surface(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppScreenColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: AppScreenColors.shadow(context),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: _gold.withOpacity(0.12),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: _gold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppScreenColors.text(context),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      p.desc,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13.4,
                        fontWeight: FontWeight.w600,
                        color: AppScreenColors.muted(context),
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _noteCard(String title, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _gold.withOpacity(0.09),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold.withOpacity(0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: _gold, size: 24),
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
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: AppScreenColors.text(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.muted(context),
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBlock {
  final String title;
  final String text;
  final IconData icon;

  const _InfoBlock({
    required this.title,
    required this.text,
    required this.icon,
  });
}

class _SummaryItem {
  final String label;
  final String value;

  const _SummaryItem(this.label, this.value);
}

class _TimelineEvent {
  final String date;
  final String title;
  final String desc;

  const _TimelineEvent({
    required this.date,
    required this.title,
    required this.desc,
  });
}

class _PersonInfo {
  final String name;
  final String desc;

  const _PersonInfo({required this.name, required this.desc});
}
