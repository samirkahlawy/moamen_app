import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  static const Color _primary = Color(0xFF0F7A63);
  static const Color _gold = Color(0xFFCDA036);

  static Future<void> _openEmailComposer([BuildContext? context]) async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'samir.kahlawy.codes@gmail.com',
      queryParameters: {
        'subject': 'اقتراح / استفسار لتطبيق مؤمن',
        'body': 'السلام عليكم ورحمة الله وبركاته،\n\n',
      },
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        final fallbackLaunched = await launchUrl(uri);
        if (!fallbackLaunched && context != null && context.mounted) {
          _copyEmailWithFeedback(context);
        }
      }
    } catch (e) {
      debugPrint('Could not launch email app: $e');
      if (context != null && context.mounted) {
        _copyEmailWithFeedback(context);
      } else {
        await Clipboard.setData(
          const ClipboardData(text: 'samir.kahlawy.codes@gmail.com'),
        );
      }
    }
  }

  static Future<void> _copyEmailWithFeedback(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: 'samir.kahlawy.codes@gmail.com'),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تم نسخ البريد الإلكتروني للحافظة: samir.kahlawy.codes@gmail.com',
            style: TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }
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
            child: _CircleIconButton(
              icon: Icons.arrow_back_ios_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          title: Text(
            'عن التطبيق',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w600,
              fontSize: 19,
              color: AppScreenColors.text(context),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroHeader(context),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    children: [
                      _buildAboutCard(
                        context: context,
                        title: 'رؤية التطبيق',
                        subtitle: ' علم ينتفع به ',
                        icon: Icons.favorite_rounded,
                        iconColor: Colors.redAccent,
                        content:
                            '''تم إنشاء تطبيق "مؤمن" ابتغاء لوجه الله عز وجل و تقربا لله و عسى أن يكون سببا ليغفر لي  و يرحمني و تبليغا عن النبي محمد ﷺ فقال "بلغوا عني و لو آية" ،
 و أيضا علم ينتفع به المطور بعد وفاته و لنشر دين الحق  ''',
                      ),
                      const SizedBox(height: 14),

                      _buildFeaturesCard(),
                      const SizedBox(height: 14),

                      _buildAboutCard(
                        context: context,
                        title: 'دقة وموثوقية المصادر',
                        subtitle: 'محتوى ديني موثوق',
                        icon: Icons.verified_user_rounded,
                        iconColor: _primary,
                        content:
                            'يحرص التطبيق على الاعتماد على مصادر شرعية موثوقة لدى أهل السنة والجماعة، مع تقديم المحتوى بأسلوب مبسط وواضح يناسب المسلم العادي.',
                      ),
                      const SizedBox(height: 14),

                      _buildContactCard(context),
                      const SizedBox(height: 26),

                      _buildFooter(context),
                      const SizedBox(height: 24),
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

  Widget _buildHeroHeader(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: AppThemeColors.shadow(isDark),
            blurRadius: 30,
            spreadRadius: -14,
            offset: const Offset(0, 18),
          ),
          if (!isDark)
            BoxShadow(
              color: _gold.withOpacity(0.12),
              blurRadius: 24,
              spreadRadius: -18,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: isDark
                    ? LinearGradient(
                        colors: [
                          AppThemeColors.darkSurfaceAlt,
                          AppThemeColors.darkSurface,
                          AppThemeColors.darkBackground,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : const LinearGradient(
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFFFFBF0),
                          Color(0xFFEAF7F1),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 36),
            child: Column(
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? AppThemeColors.darkBackground.withValues(
                              alpha: 0.55,
                            )
                          : Colors.white.withOpacity(0.80),
                      border: Border.all(
                        color: _gold.withOpacity(isDark ? 0.24 : 0.18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _primary.withOpacity(isDark ? 0.08 : 0.14),
                          blurRadius: 24,
                          spreadRadius: -10,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/moamen.png',
                      width: 132,
                      height: 122,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'تطبيق مُؤمِن',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 27,
                    fontWeight: FontWeight.w600,
                    color: AppScreenColors.text(context),
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _primary.withOpacity(isDark ? 0.18 : 0.10),
                        _gold.withOpacity(isDark ? 0.16 : 0.11),
                      ],
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                    ),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: _primary.withOpacity(isDark ? 0.22 : 0.14),
                    ),
                  ),
                  child: Text(
                    'صديقك الصدوق للتقرب إلى الله',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppThemeColors.emeraldBright : _primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String content,
  }) {
    return _IslamicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: title,
            subtitle: subtitle,
            icon: icon,
            iconColor: iconColor,
          ),
          const SizedBox(height: 14),
          Text(
            content,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 13.2,
              fontWeight: FontWeight.w500,
              color: AppScreenColors.muted(context),
              height: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesCard() {
    final features = [
      _FeatureItem(
        icon: Icons.menu_book_rounded,
        title: 'القرآن الكريم',
        desc: 'التفاسير والتلاوات الصوتية للقراءات ',
      ),
      _FeatureItem(
        icon: Icons.access_time_filled_rounded,
        title: 'مواقيت الصلاة',
        desc: 'تحديد مواقيت الصلاة بدقة حسب موقعك.',
      ),
      _FeatureItem(
        icon: Icons.auto_awesome_rounded,
        title: 'الأذكار والأدعية',
        desc: 'حصن المسلم وأذكار اليوم والليلة.',
      ),
      _FeatureItem(
        icon: Icons.touch_app_rounded,
        title: 'المسبحة الإلكترونية',
        desc: 'تسبيح تفاعلي لحساب الأوراد بسهولة.',
      ),
      _FeatureItem(
        icon: Icons.explore_rounded,
        title: 'اتجاه القبلة',
        desc: 'تحديد القبلة أينما كنت بدقة.',
      ),
      _FeatureItem(
        icon: Icons.calculate_rounded,
        title: 'حاسبة الزكاة',
        desc: 'للمال والذهب والفضة والتجارة.',
      ),
      _FeatureItem(
        icon: Icons.collections_bookmark_rounded,
        title: 'كتاب البداية والنهاية',
        desc: 'تاريخ البشرية من الخلق إلى النهاية في كتاب واحد.',
      ),
      _FeatureItem(
        icon: Icons.school_rounded,
        title: 'الأحاديث النبوية',
        desc: 'كل كتب الحديث في مكان واحد',
      ),
    ];

    return _IslamicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'ماذا يقدم لك التطبيق؟',
            subtitle: 'خدمات إسلامية في مكان واحد',
            icon: Icons.star_rounded,
            iconColor: _gold,
          ),
          const SizedBox(height: 16),

          ...features.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FeatureTile(item: item),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(BuildContext context) {
    return _IslamicCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'تواصل معنا',
            subtitle: 'اقتراحاتكم تساعدنا على نشر الخير',
            icon: Icons.mail_rounded,
            iconColor: _gold,
          ),
          const SizedBox(height: 14),
          Text(
            'يسعدنا دائمًا استقبال اقتراحاتكم أو الإبلاغ عن أي ملاحظات لتطوير التطبيق وتحسينه باستمرار.',
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppScreenColors.muted(context),
              height: 1.7,
            ),
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => AboutAppScreen._openEmailComposer(context),
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 14,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _primary.withOpacity(0.10),
                      _gold.withOpacity(0.10),
                    ],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _primary.withOpacity(0.16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.email_outlined, color: _primary, size: 20),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        'samir.kahlawy.codes@gmail.com',
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 46,
          height: 4,
          decoration: BoxDecoration(
            color: _gold.withOpacity(0.65),
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'إصدار التطبيق v1.0.0',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppScreenColors.muted(context),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'جميع الحقوق محفوظة للمطور © ٢٠٢٦',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppScreenColors.muted(context).withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}

class _IslamicCard extends StatelessWidget {
  final Widget child;

  const _IslamicCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AboutAppScreen._gold.withOpacity(isDark ? 0.28 : 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: AppThemeColors.shadow(isDark),
            blurRadius: 26,
            spreadRadius: -12,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.11),
            shape: BoxShape.circle,
            border: Border.all(color: iconColor.withOpacity(0.18)),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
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
                  fontSize: 15.5,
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
                  fontSize: 11.5,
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
}

class _FeatureItem {
  final IconData icon;
  final String title;
  final String desc;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.desc,
  });
}

class _FeatureTile extends StatelessWidget {
  final _FeatureItem item;

  const _FeatureTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AboutAppScreen._primary.withOpacity(0.075),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(item.icon, color: AboutAppScreen._primary, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13.3,
                  fontWeight: FontWeight.w600,
                  color: AppScreenColors.text(context),
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.desc,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 12.2,
                  fontWeight: FontWeight.w500,
                  color: AppScreenColors.muted(context),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Ink(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AboutAppScreen._primary.withOpacity(0.07),
              shape: BoxShape.circle,
              border: Border.all(
                color: AboutAppScreen._primary.withOpacity(0.10),
              ),
            ),
            child: Icon(icon, color: AppScreenColors.text(context), size: 18),
          ),
        ),
      ),
    );
  }
}
