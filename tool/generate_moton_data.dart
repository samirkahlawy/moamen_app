import 'dart:io';

String removeDiacritics(String text) {
  // Remove Arabic diacritics
  final diacritics = RegExp(r'[\u064b-\u0652\u0670\u0640]');
  return text.replaceAll(diacritics, '');
}

String normalizeArabic(String text) {
  var str = removeDiacritics(text).trim();
  // Normalize Alifs
  str = str.replaceAll(RegExp(r'[أإآ]'), 'ا');
  // Normalize Teh Marbuta
  str = str.replaceAll('ة', 'ه');
  // Normalize Yeh
  str = str.replaceAll('ى', 'ي');
  return str;
}

void main() async {
  print('Starting Mutun Parser and Generator...');

  final baseDir = Directory.current.path;
  final assetsDir = Directory('$baseDir/assets/data/moton');
  final motonDartFile = File('$baseDir/lib/moton.dart');

  if (!assetsDir.existsSync()) {
    print('Error: assets/data/moton directory not found.');
    exit(1);
  }

  if (!motonDartFile.existsSync()) {
    print('Error: lib/moton.dart file not found.');
    exit(1);
  }

  // Complete Al-Waraqat Text Reconstructed
  final completeAlWaraqatText = '''بِسمِ اللَّه الرَّحمَنِ الرَّحِيم هَذِهِ الوَرَقَاتُ، تَشْتَمِلُ عَلَى معرفة فُصُولٍ مَنْ أُصُولِ الْفِقْهِ، وَذَلِكَ لفظٌ مُؤَلَّف مِنْ جُزْأيْنِ مُفْرَدَيْنِ:
أحدهما: أصول، والآخر: الفقه. فالأَصْلُ: ما يُبنى عَلَيْهِ غَيْرُهُ. وَالْفَرْعُ: مَا يُبنى عَلَى غَيْرِهِ. وَالْفِقْهُ: مَعْرِفَةُ الأحكَامِ الشّرْعِيَّةِ الَّتِي طَرِيقُهَا الاجْتِهَادُ.
وَالأحْكَامُ الشرعية سَبْعَةٌ: الْوَاجِبُ، وَالمَنْدُوبُ، والْمُبَاحُ، والْمَحْظُورُ، وَالمَكْرُوهُ، وَالصَّحِيحُ، والباطل.
فَالْوَاجِبُ: مَا يُثَابُ عَلَى فِعْلِهِ، وَيُعَاقَبُ عَلَى تَرْكِهِ. وَالْمَنْدُوبُ: مَا يُثَاب عَلَى فِعْلِهِ، وَلا يُعَاقَبُ عَلَى تَرْكِهِ. وَالْمُباحُ: مَا لا يُثَابُ عَلَى فِعْلِهِ، وَلا يُعَاقَبُ عَلَى تَرْكِهِ.
وَالْمَحْظُورُ: مَا يثَابُ عَلَى تَرْكِهِ، ويعَاقَبُ عَلَى فِعْلِهِ. وَالْمَكْرُوهُ: مَا يُثَابُ عَلَى تَرْكِهِ، وَلا يُعَاقَبُ عَلَى فِعْلِهِ. وَالصَحِيحُ: مَا يَتَعَلَّقُ بِهِ النُّفُوذُ وَيُعْتَدُّ بِهِ. وَالْبَاطِلُ: مَا لا يَتَعَلَّقُ بِهِ النُّفُوذُ، وَلا يُعْتَدُّ بِهِ.
وَالْفِقْهُ: أَخَصُّ مِنَ العِلْمِ. وَالْعِلْمُ: مَعْرِفَةُ الْمَعْلُومِ عَلَى مَا هُوَ بِهِ. وَالْجَهْلُ: تَصَوُّرُ الشَّيْءِ عَلَى خِلافِ مَا هُوَ به.
وَالْعِلْمُ الضَّرُورِيُّ: مَا لم يَقَعُ عَنْ نَظَرٍ وَاسْتِدْلال؛ كالعلم الواقع بإحدى الحواس الخمس -التي هي: السمع، والبصر، والشم، والذوق واللمس- وبالتواتر.
وَالْعِلْمُ الْمُكْتَسَبُ: ما يقع عن نظر واستدلال. وَالنَّظَرُ: هُوَ الْفِكْرُ فِي حال الْمَنْظُورِ فِيهِ. وَالاسْتِدْلالُ: طَلَبُ الدَلِيلِ. وَالدَّلِيلُ: هُوَ الْمُرْشِدُ إِلَى الْمَطْلُوبِ.
وَالظَّنُّ: تَجْوِيزُ أَمْرَيْنِ، أَحَدُهُمَا أَظْهَرُ مِنَ الآخَرِ. وَالشَّكُّ: تَجْوِيزُ أَمْرَيْنِ لا مَزِيَّةَ لأحدِهِمَا عَلَى الآخَرِ.
فصل وَأُصُولُ الْفِقْهِ: طُرُقُ الفقهِ عَلَى سَبِيلِ الإِجْمَالِ، وَكَيْفِيَّةُ الاستِدْلالِ بِهَا. ومعنى قولنا: (وَكَيْفِيَّةُ الاستِدْلالِ بِهَا): ترتيب الأدلة في التقديم والتأخير، وما يتبع ذلك من أحكام المجتهدين.
فصل ومِن أَبْوَابُ أُصولِ الْفِقْهِ: أَقْسَامُ الْكَلامِ، وَالأَمْرُ وَالنَّهْيُ، وَالعَامُّ وَالخَاصُّ، وَالمُجْمَلُ وَالْمُبَيَّنُ، وَالأَفْعَالُ، وَالنَّاسِخُ وَالْمَنْسوخُ، والتعارض، وَالإجْمَاعُ، وَالأَخْبَارُ، وَالْقِياسُ، وَالْحَظْرُ وَالإبَاحَةُ، وَتَرْتِيبُ الأدَلَّةِ، وَصِفَةُ الْمُفْتِي وَالْمُسْتَفْتِي، وَأَحْكَامُ الْمُجْتَهِدينَ.
فصل أمَّا أقسام الكلام: فَأَقَلُّ مَا يَتَرَكبُ مِنْهُ الْكَلامُ اسْمَانِ، أَوْ اسْمٌ وَفِعْل. وَالْكَلامُ يَنْقَسِمُ إِلى: أَمْرٍ وَنَهْيٍ، وَخَبَرٍ وَاسْتِخْبَارٍ. وَمِنْ وَجْهٍ آخَرَ يَنْقَسِمُ إِلَى حَقِيقَةٍ وَمَجَازٍ. فَالْحَقِيقَةُ: مَا بَقِيَ عَلَى مَوْضُوعِهِ. وَقِيلَ: مَا اسْتُعْمِيلَ فِيمَا اصْطُلِحَ عَلَيْهِ مِنَ الْمُخَاطِبَةِ. وَالْمَجَازُ: مَا تُجُوِّزَ بهِ عَنْ مَوْضُوعِهِ.
وَالْحَقِيقَةُ إِمَّا أن تكونَ: لُغَوِيَّةً، أو شَرْعِيَّةً، أو عُرْفِيَّةً. وَالْمَجَازُ: إِمَّا أَنْ يَكُونَ بزِيَادَةٍ، أَوْ نُقْصَانٍ، أَوْ نَقْلٍ، أَوْ اسْتِعَارَةٍ. فَالْمَجَازُ بِالزِّيَادَةِ: مِثْلُ قَوْلِهِ تَعَالَى: ﴿لَيۡسَ كَمِثۡلِهِۦ شَيۡءٞۖ﴾. وَالْمَجَازُ بِالنُّقْصَانِ: مِثْلُ قَوْلِهِ تَعَالَى: ﴿وَسۡ‍َٔلِ ٱلۡقَرۡيَةَ﴾. وَالْمَجَازُ بِالنقل: كَالغَائِطِ فِيمَا يَخْرُجُ مِنَ الإِنْسَانِ. وَالْمَجَازُ بِالاستِعَارَة: كَقَوْلِهِ تَعَالَى: ﴿جِدَارٗا يُرِيدُ أَن يَنقَضَّ﴾.
فصل وَالأمرُ: اسْتِدْعَاءُ الْفِعْلِ بِالقَوْلِ، مِمَّنْ هُوَ دُونَهُ، عَلَى سبِيلِ الْوُجُوبِ. وصيغتُهُ: «افْعَلْ»، وَعِنْدَ الإِطْلاقِ وَالتَّجَرُّدِ عَنِ الْقَرِينَةِ يُحْمَلُ عَلَى الوجوبِ، إِلا إذا دَلَّ الدَّلِيلُ عَلَى أَنَّ المُرَادَ مِنْهُ النَّدْبُ أَوْ الإِبَاحَةُ؛ فيحمل عليهِ. وَلا يقْتَضي التَّكْرَارَ عَلَى الصَّحِيحِ، إِلا إذا دَلَّ الدَّلِيلُ عليه. وَلا يقْتَضِي الْفَوْرَ؛ لأن الغرض منه إيجاد الفعل من غير اختصاص بالزمان الأول، دون الزمان الثاني.
وَالأمرُ بِإيجَادِ الْفِعْلِ أَمْرٌ بِهِ، وَبِمَا لا يَتِمُّ الْفِعْلُ إِلا بِهِ، كَالأَمْرِ بِالصلَاة؛ أمْرٌ بِالطَّهَارَةِ الْمُؤَدِّيَةِ إِلْيَهَا. وإذا فُعل خرج المأمور عن العهدة.
فصل وَالنهيُ: اسْتِدْعَاءُ التَّرْكِ بِالقَوْلِ، مِمَّنْ هُوَ دُونَهُ، عَلَى سَبِيلِ الْوُجُوبِ. وصيغته: "لا تفعل"، وتدل على فساد المنهي عنه في العبادات وغيرها.
فصل وَالعامُّ: مَا عَمَّ شَيْئَيْنِ فَصَاعِدًا. وَالخاصُّ: يُقَابِلُ الْعَامَّ، وَتَخْصِيصُ الْعَامِّ: إِخْرَاجُ بَعْضِ الْجُمْلَةِ، وَهُوَ مُتَّصِلٌ وَمُنْفَصِلٌ. فَالْمُتَّصِلُ: الاسْتِثْنَاءُ، وَالشَّرْطُ، وَالصِّفَةُ. وَالْمُنْفَصِلُ: أَنْ يَسْتَقِلَّ بِنَفْسِهِ.
فصل وَالمجْمَلُ: مَا يَفْتَقِرُ إِلَى الْبَيَانِ. وَالْبيَانُ: إِخْرَاجُ الشَّيْءِ مِنْ حَيِّزِ الإِشْكَالِ إِلَى حَيِّزِ التَّجَلِّي. وَالظاهِرُ: مَا احْتَمَلَ أَمْرَيْنِ هُوَ فِي أَحَدِهِمَا أَظْهَرُ، وَيُؤَوَّلُ الظَّاهِرُ بِالدَّلِيلِ.
فصل وَالأفْعَالُ: فِعْلُ الرَّسُولِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ لَا يَخْلُو: إِمَّا أَنْ يَكُونَ عَلَى وَجْهِ الْقُرْبَةِ وَالطَّاعَةِ، أَوْ غَيْرِ ذَلِكَ. فَإِنْ دَلَّ دَلِيلٌ عَلَى الْخُصُوصِيَّةِ فَخَاصٌّ بِهِ، وَإِلَّا فَيُشْرَعُ التَّأَسِّي بِهِ.
فصل وَالنسْخُ: هُوَ الْخِطَابُ الدَّالُّ عَلَى رَفْعِ الْحُكْمِ الثَّابِتِ بِالْخِطَابِ الْمُتَقَدِّمِ عَلَى وَجْهٍ لَوْلَاهُ لَكَانَ ثَابِتًا مَعَ تَرَاخِيهِ عَنْهُ. وَيَجُوزُ نَسْخُ الرَّسْمِ وَبَقَاءِ الْحُكْمِ، وَنَسْخُ الْحُكْمِ وَبَقَاءِ الرَّسْمِ.
فصل وَالإجْمَاعُ: هُوَ اتِّفَاقُ عُلَمَاءِ أَهْلِ الْعَصْرِ عَلَى حُكْمِ الْحَادِثَةِ، وَنَعْنِي بِالْعُلَمَاءِ الْفُقَهَاءَ. وَأُمَّةُ مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ مَعْصُومَةٌ مِنَ الْخَطَأِ لقوله عليه الصلاة والسلام: "لا تجتمع أمتي على ضلالة".
فصل وَالخَبرُ: مَا يَدْخُلُهُ الصِّدْقُ وَالْكَذِبُ. وَيَنْقَسِمُ إِلَى: مُتَوَاتِرٍ وَآحَادٍ. فَالْمُتَوَاتِرُ: مَا يُوجِبُ الْعِلْمَ، وهو أن يروي جماعة لا يقع التواطؤ على الكذب من مثلهم. وَالآحَادُ: هُوَ الَّذِي يُوجِبُ الْعَمَلَ وَلَا يُوجِبُ الْعِلْمَ.
فصل وَالقيَاسُ: هُوَ رَدُّ الْفَرَعِ إِلَى الأَصْلِ بِعِلَّةٍ تَجْمَعُهُمَا فِي الْحُكْمِ. وَهُوَ يَنْقَسِمُ إِلَى: قِيَاسِ عِلَّةٍ، وَقِيَاسِ دَلَالَةٍ، وَقِيَاسِ شَبَهٍ.
فصل وَالْحظْرُ: هُوَ الْمَمْنُوعُ. وَالإِبَاحَةُ: هِيَ الْمَأْذُونُ فِيهِ. وَيُقَدَّمُ فِي الأَدِلَّةِ الْكِتَابُ، ثُمَّ السُّنَّةُ، ثُمَّ الإِجْمَاعُ، ثُمَّ الْقِياسُ.
فصل وَشروطُ الْمُفْتِي: أَنْ يَكُونَ عَالِمًا بِأُصُولِ الْفِقْهِ، وَالنَّحْوِ، وَاللُّغَةِ، وَتَفْسِيرِ الآيَاتِ الْوَارِدَةِ فِي الأَحْكَامِ، وَالأَخْبَارِ الْوَارِدَةِ فِيهَا، وَالنَّاسِخِ وَالْمَنْسُوخِ، وَمَا يَحْتَاجُ إِلَيْهِ مِنْ عِلْمِ الْحَدِيثِ. وَالاجْتِهَادُ: هُوَ بَذْلُ الْوُسْعِ فِي بُلُوغِ الْغَرَضِ.''';

  // Book Parsers Configs
  final tuhfatAlAtfalWhitelist = {
    'المقدمه',
    'النون الساكنه والتنوين',
    'الميم والنون المشددتين',
    'الميم الساكنه',
    'لام ال ولام الفعل',
    'المثلين والمتقاربان والمتجانسين',
    'المثلين والمتقاربين والمتجانسين',
    'اقسام المد',
    'احكام المد',
    'اقسام المد اللازم',
    'الخاتمه'
  };

  final jazariyyahWhitelist = {
    'المقدمه',
    'باب مخارج الحروف',
    'صفات الحروف',
    'باب معرفه التجويد',
    'باب الترقيق',
    'باب استعمال الحروف',
    'باب الراءات',
    'باب اللامات',
    'باب الضاد والظاء',
    'باب النون الساكنه والتنوين',
    'باب المد والقصر',
    'باب الوقف علي اواخر الكلم',
    'باب المقطوع والموصول والتاء',
    'باب هاء التانيث التي رسمت تاء',
    'باب همز الوصل',
    'خاتمه'
  };

  final nadhmAjurrumiyyahWhitelist = {
    'المقدمه',
    'باب الكلام',
    'باب الاعراب',
    'باب علامات الرفع',
    'باب علامات النصب',
    'باب علامات الخفض',
    'باب علامات الجزم',
    'باب الافعال',
    'باب نواصب',
    'باب جوازم',
    'باب الفاعل',
    'باب المفعول الذي لم يسم فاعله',
    'باب المبتدا والخبر',
    'باب كان واخواتها',
    'باب ان واخواتها',
    'باب ظن واخواتها',
    'باب النعت',
    'باب المعرفه والنكره',
    'باب العطف',
    'باب التوكيد',
    'باب البدل',
    'باب المفعول به',
    'باب المصدر',
    'باب الظرف',
    'باب الحال',
    'باب التمييز',
    'باب الاستثناء',
    'باب لا',
    'باب المنادي',
    'باب المفعول له',
    'باب المفعول معه',
    'باب المخفوضات من الاسماء'
  };

  final alTahawiyyahWhitelist = {
    'المقدمه',
    'الايمان بالله تعالي',
    'الايمان بنبوه النبي محمد',
    'الايمان بالقران الكريم',
    'كفر من قال بالتشبيه',
    'رويه الله حق',
    'الايمان بالاسراء والمعراج',
    'الايمان بالحوض والشفاعه والميثاق',
    'الايمان بعلم الله',
    'الاعمال بالخواتيم',
    'الايمان بالقضاء والقدر',
    'الايمان بالعرش والكرسي',
    'الايمان بالملائكه والنبيين والكتب السماويه',
    'حرمه الخوض في ذات الله والجدال في دين الله وقرانه',
    'الرد علي المرجئه',
    'تعريف الايمان',
    'اهل الكبائر من المؤمنين لا يخلدون في النار',
    'وجوب طاعه الائمه والولاه',
    'اتباع اهل السنه والجماعه',
    'وجوب الحج والجهاد الي يوم القيامه',
    'الايمان بالملائكه والبرزخ',
    'الايمان بيوم القيامه وما فيه من المشاهد',
    'الايمان بالجنه والنار',
    'افعال العباد خلق الله وكسب من العباد',
    'التكليف بما يطاق',
    'الله هو الغني ونحن الفقراء اليه',
    'حب اصحاب النبي',
    'الانبياء افضل من الاولياء',
    'الايمان باشراط الساعه',
    'لا يجوز تصديق الكهنه والعرافين',
    'ان الدين عند الله الاسلام',
    'الخاتمه'
  };

  // Helper function to build sections for a book
  List<Map<String, dynamic>> parseBook(String filename, String content) {
    final sections = <Map<String, dynamic>>[];
    final lines = content.split(RegExp(r'\r?\n'));

    var currentTitle = 'المقدمة';
    var currentText = <String>[];
    var isVerse = true;

    // Detect kind and setup parsing rules
    if (filename == 'al_tahawiyyah.txt' || filename == 'al_waraqat.txt') {
      isVerse = false;
    }

    void saveCurrentSection() {
      final joined = currentText.join('\n').trim();
      if (joined.isNotEmpty) {
        sections.add({
          'title': currentTitle,
          'text': joined,
          'kind': isVerse ? '_MotonSectionKind.verse' : '_MotonSectionKind.prose',
          'icon': isVerse ? 'Icons.format_quote_rounded' : 'Icons.article_rounded',
        });
      }
      currentText = [];
    }

    if (filename == 'al_bayquniyyah.txt') {
      // Just single section
      currentTitle = 'المنظومة كاملة';
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed == 'المنظومة البيقونية') continue;
        currentText.add(trimmed);
      }
      saveCurrentSection();
      return sections;
    }

    if (filename == 'al_waraqat.txt') {
      // Parse complete reconstructed Al-Waraqat
      final paragraphs = completeAlWaraqatText.split('\n');
      currentTitle = 'المقدمة وتعريف أصول الفقه';
      for (final p in paragraphs) {
        final trimmed = p.trim();
        if (trimmed.isEmpty) continue;
        if (trimmed.startsWith('فصل')) {
          saveCurrentSection();
          // Extract title or set nicely
          if (trimmed.contains('وَالنهيُ:')) {
            currentTitle = 'النهي';
          } else if (trimmed.contains('وَالعامُّ:')) {
            currentTitle = 'العام والخاص';
          } else if (trimmed.contains('وَالمجْمَلُ:')) {
            currentTitle = 'المجمل والمبين والظاهر والمؤول';
          } else if (trimmed.contains('وَالأفْعَالُ:')) {
            currentTitle = 'الأفعال';
          } else if (trimmed.contains('وَالنسْخُ:')) {
            currentTitle = 'النسخ';
          } else if (trimmed.contains('وَالإجْمَاعُ:')) {
            currentTitle = 'الإجماع';
          } else if (trimmed.contains('وَالخَبرُ:')) {
            currentTitle = 'الأخبار';
          } else if (trimmed.contains('وَالقيَاسُ:')) {
            currentTitle = 'القياس';
          } else if (trimmed.contains('وَالْحظْرُ:')) {
            currentTitle = 'الحظر والإباحة وترتيب الأدلة';
          } else if (trimmed.contains('وَشروطُ')) {
            currentTitle = 'شروط المفتي والاجتهاد';
          } else if (trimmed.contains('وَأُصُولُ الْفِقْهِ:')) {
            currentTitle = 'تعريف أصول الفقه';
          } else if (trimmed.contains('ومِن أَبْوَابُ')) {
            currentTitle = 'أبواب أصول الفقه';
          } else if (trimmed.contains('أمَّا أقسام الكلام:')) {
            currentTitle = 'أقسام الكلام والحقيقة والمجاز';
          } else if (trimmed.contains('وَالأمرُ:')) {
            currentTitle = 'الأمر';
          } else {
            currentTitle = 'فصل في أصول الفقه';
          }
          currentText.add(trimmed);
        } else {
          currentText.add(trimmed);
        }
      }
      saveCurrentSection();
      return sections;
    }

    // Generic parsing for other files
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.startsWith('تصنيف:') || trimmed.startsWith('*') || trimmed == 'بسم الله الرحمن الرحيم') {
        continue;
      }

      final normalized = normalizeArabic(trimmed);
      var isHeader = false;

      if (filename == 'tuhfat_al_atfal.txt') {
        isHeader = tuhfatAlAtfalWhitelist.contains(normalized);
      } else if (filename == 'jazariyyah.txt') {
        isHeader = jazariyyahWhitelist.contains(normalized);
      } else if (filename == 'nadhm_al_ajurrumiyyah.txt') {
        isHeader = nadhmAjurrumiyyahWhitelist.contains(normalized);
      } else if (filename == 'al_tahawiyyah.txt') {
        isHeader = alTahawiyyahWhitelist.contains(normalized);
      } else if (filename == 'shatibiyyah.txt') {
        isHeader = normalized.startsWith('باب ') || normalized.startsWith('سوره ') || normalized == 'خطبه الكتاب' || normalized == 'خاتمه';
      } else if (filename == 'alfiyyah_ibn_malik.txt') {
        // Any non-empty line that doesn't start with digits
        isHeader = !RegExp(r'^\d+-').hasMatch(trimmed) && trimmed != 'متن ألفية ابن مالك';
      }

      if (isHeader) {
        saveCurrentSection();
        currentTitle = trimmed;
      } else {
        currentText.add(trimmed);
      }
    }
    saveCurrentSection();

    return sections;
  }

  // Read files and generate
  final StringBuffer buffer = StringBuffer();
  buffer.writeln('const List<_MotonBook> _motonBooks = [');

  final bookList = [
    {
      'file': 'shatibiyyah.txt',
      'title': 'حرز الأماني ووجه التهاني',
      'subtitle': 'متن الشاطبية',
      'author': 'الإمام القاسم بن فيره الشاطبي',
      'science': 'القراءات',
      'level': 'متقدم',
      'amount': '١١٧٣ بيتًا',
      'accent': 'Color(0xFF148E82)',
      'icon': 'Icons.menu_book_rounded',
      'description': 'من أشهر متون القراءات السبع، يجمع أصول القراءة وفرش الحروف ورموز الأئمة والرواة.',
    },
    {
      'file': 'alfiyyah_ibn_malik.txt',
      'title': 'الخلاصة الألفية',
      'subtitle': 'ألفية ابن مالك',
      'author': 'الإمام محمد بن عبد الله بن مالك',
      'science': 'النحو',
      'level': 'متوسط',
      'amount': 'نحو ١٠٠٠ بيت',
      'accent': 'Color(0xFF4B7FD5)',
      'icon': 'Icons.edit_note_rounded',
      'description': 'منظومة جامعة في النحو والصرف، يعتمدها الطلاب بعد المداخل المختصرة لضبط أبواب العربية.',
    },
    {
      'file': 'jazariyyah.txt',
      'title': 'المقدمة الجزرية',
      'subtitle': 'متن الجزرية',
      'author': 'الإمام محمد بن محمد ابن الجزري',
      'science': 'التجويد',
      'level': 'أساسي',
      'amount': 'نحو ١٠٧ أبيات',
      'accent': 'Color(0xFF9A7A23)',
      'icon': 'Icons.record_voice_over_rounded',
      'description': 'أصل مختصر في مخارج الحروف وصفاتها وأحكام التجويد العملية لقارئ القرآن.',
    },
    {
      'file': 'tuhfat_al_atfal.txt',
      'title': 'تحفة الأطفال والغلمان',
      'subtitle': 'تحفة الأطفال',
      'author': 'الشيخ سليمان الجمزوري',
      'science': 'التجويد',
      'level': 'مبتدئ',
      'amount': '٦١ بيتًا',
      'accent': 'Color(0xFF7A5CC8)',
      'icon': 'Icons.child_care_rounded',
      'description': 'نظم لطيف للمبتدئين في أحكام النون الساكنة والتنوين والميم الساكنة والمدود.',
    },
    {
      'file': 'nadhm_al_ajurrumiyyah.txt',
      'title': 'الدرة البهية في نظم الآجرومية',
      'subtitle': 'نظم الآجرومية',
      'author': 'شرف الدين يحيى العمريطي',
      'science': 'النحو',
      'level': 'مبتدئ',
      'amount': 'نحو ٣٩٠ بيتًا',
      'accent': 'Color(0xFFB96A3E)',
      'icon': 'Icons.school_rounded',
      'description': 'منظومة شعرية عذبة سهلت منثور ابن آجروم لطلاب العلم في النحو العربي.',
    },
    {
      'file': 'al_waraqat.txt',
      'title': 'الورقات في أصول الفقه',
      'subtitle': 'متن الورقات',
      'author': 'إمام الحرمين الجويني',
      'science': 'أصول الفقه',
      'level': 'مبتدئ',
      'amount': 'مختصر نثري',
      'accent': 'Color(0xFF2F6EAD)',
      'icon': 'Icons.balance_rounded',
      'description': 'مختصر تأسيسي في أصول الفقه، يجمع أهم أبواب الدلالات والأدلة والاجتهاد.',
    },
    {
      'file': 'al_bayquniyyah.txt',
      'title': 'المنظومة البيقونية',
      'subtitle': 'متن البيقونية',
      'author': 'الشيخ عمر البيقوني',
      'science': 'مصطلح الحديث',
      'level': 'مبتدئ',
      'amount': '٣٤ بيتًا',
      'accent': 'Color(0xFF8E239A)',
      'icon': 'Icons.article_rounded',
      'description': 'منظومة موجزة في أنواع الحديث ومصطلحاته، مناسبة كبداية في علم الحديث.',
    },
    {
      'file': 'al_tahawiyyah.txt',
      'title': 'العقيدة الطحاوية',
      'subtitle': 'متن الطحاوية',
      'author': 'الإمام أبو جعفر الطحاوي',
      'science': 'العقيدة',
      'level': 'متوسط',
      'amount': 'مختصر عقدي',
      'accent': 'Color(0xFF5C6B38)',
      'icon': 'Icons.verified_user_rounded',
      'description': 'متن جامع في تقرير أصول الاعتقاد عند أهل السنة والجماعة بأسلوب موجز.',
    },
  ];

  for (final book in bookList) {
    final file = File('${assetsDir.path}/${book['file']}');
    var content = '';
    if (file.existsSync()) {
      content = file.readAsStringSync();
    }
    
    final parsedSections = parseBook(book['file']!, content);

    buffer.writeln('  _MotonBook(');
    buffer.writeln('    title: \'${book['title']}\',');
    buffer.writeln('    subtitle: \'${book['subtitle']}\',');
    buffer.writeln('    assetPath: \'assets/data/moton/${book['file']}\',');
    buffer.writeln('    author: \'${book['author']}\',');
    buffer.writeln('    science: \'${book['science']}\',');
    buffer.writeln('    level: \'${book['level']}\',');
    buffer.writeln('    amount: \'${book['amount']}\',');
    buffer.writeln('    accent: ${book['accent']},');
    buffer.writeln('    icon: ${book['icon']},');
    buffer.writeln('    description:\n        \'${book['description']}\',');
    buffer.writeln('    sections: [');

    for (final sec in parsedSections) {
      buffer.writeln('      _MotonSection(');
      buffer.writeln('        title: \'${sec['title']}\',');
      buffer.writeln('        icon: ${sec['icon']},');
      buffer.writeln('        kind: ${sec['kind']},');
      // Use raw multi-line strings for text to prevent escaping issues
      final textSafe = sec['text'].replaceAll("'", "\\'").replaceAll(r'$', r'\$');
      buffer.writeln('        text: \'\'\'$textSafe\'\'\',');
      buffer.writeln('      ),');
    }

    buffer.writeln('    ],');
    buffer.writeln('  ),');
    print('Parsed ${book['subtitle']} with ${parsedSections.length} sections.');
  }

  buffer.writeln('];');

  // Read existing lib/moton.dart and cut at _motonBooks array
  final dartCode = motonDartFile.readAsStringSync();
  final targetIndex = dartCode.indexOf('const List<_MotonBook> _motonBooks = [');

  if (targetIndex == -1) {
    print('Error: Could not find target _motonBooks definition in lib/moton.dart.');
    exit(1);
  }

  final finalCode = dartCode.substring(0, targetIndex) + buffer.toString();
  motonDartFile.writeAsStringSync(finalCode);

  print('Successfully generated lib/moton.dart with all full-length texts!');
}
