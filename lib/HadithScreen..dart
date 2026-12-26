// =============================================================================
// islamic_library_screen.dart — المكتبة الإسلامية — Premium UI
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';
import 'hadith_book_screen.dart';
import 'global_hadith_search_screen.dart';
import 'hadith_repository.dart';
import 'book_downloads_screen.dart';

// ─────────────────────────────────────────────
// THEME COLORS
// ─────────────────────────────────────────────
class LibraryColors {
  LibraryColors._();

  static const Color primaryGreen = Color(0xFF137A5F);
  static const Color accentGold = Color(0xFFD4AF37);

  static Color background(BuildContext context) =>
      AppScreenColors.background(context);

  static Color cardBg(BuildContext context) => AppScreenColors.surface(context);

  static Color textDark(BuildContext context) => AppScreenColors.text(context);

  static Color dividerColor(BuildContext context) =>
      AppScreenColors.border(context);
}

class IslamicLibraryScreen extends StatelessWidget {
  IslamicLibraryScreen({super.key});

  final List<Map<String, String>> gridBooks = [
    {
      'title': 'صحيح البخاري',
      'iconPath': 'assets/icons/bukhari.png',
      'author': 'الإمام محمد بن إسماعيل البخاري',
      'jsonPath': 'assets/data/by_book/the_9_books/bukhari.json',
    },
    {
      'title': 'صحيح مسلم',
      'iconPath': 'assets/icons/muslim.png',
      'author': 'الإمام مسلم بن الحجاج',
      'jsonPath': 'assets/data/by_book/the_9_books/muslim.json',
    },
    {
      'title': 'سنن أبي داود',
      'iconPath': 'assets/icons/abudawud.png',
      'author': 'الإمام أبو داود السجستاني',
      'jsonPath': 'assets/data/by_book/the_9_books/abudawud.json',
    },
    {
      'title': 'سنن الترمذي',
      'iconPath': 'assets/icons/termezi.png',
      'author': 'الإمام أبو عيسى الترمذي',
      'jsonPath': 'assets/data/by_book/the_9_books/tirmidhi.json',
    },
    {
      'title': 'سنن النسائي',
      'iconPath': 'assets/icons/nasai.png',
      'author': 'الإمام أحمد بن شعيب النسائي',
      'jsonPath': 'assets/data/by_book/the_9_books/nasai.json',
    },
    {
      'title': 'سنن ابن ماجه',
      'iconPath': 'assets/icons/ibnmajah.png',
      'author': 'الإمام محمد بن يزيد بن ماجه',
      'jsonPath': 'assets/data/by_book/the_9_books/ibnmajah.json',
    },
    {
      'title': 'مسند أحمد',
      'iconPath': 'assets/icons/ahmad.png',
      'author': 'الإمام أحمد بن حنبل',
      'jsonPath': 'assets/data/by_book/the_9_books/ahmed.json',
    },
    {
      'title': 'موطأ مالك',
      'iconPath': 'assets/icons/malik.png',
      'author': 'الإمام مالك بن أنس',
      'jsonPath': 'assets/data/by_book/the_9_books/malik.json',
    },
    {
      'title': 'صحيح دارمي',
      'iconPath': 'assets/icons/darimi.png',
      'author': 'الإمام دارمي',
      'jsonPath': 'assets/data/by_book/the_9_books/darimi.json',
    },
  ];

  @override
  Widget build(BuildContext context) {
    HadithRepository.instance.warmSearchIndex(gridBooks);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: LibraryColors.background(context),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(context),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 24, bottom: 24),
                child: _buildHeaderGraphic()
                    .animate()
                    .fade(duration: 600.ms)
                    .slideY(begin: -0.2, curve: Curves.easeOutBack),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.95,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final book = gridBooks[index];
                  return _LibraryCard(
                        title: book['title']!,
                        iconPath: book['iconPath']!,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => HadithBookScreen(
                                bookName: book['title']!,
                                authorName: book['author']!,
                                jsonPath: book['jsonPath']!,
                              ),
                            ),
                          );
                        },
                      )
                      .animate()
                      .fade(delay: (index * 50).ms)
                      .scale(begin: const Offset(0.9, 0.9));
                }, childCount: gridBooks.length),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // WIDGETS
  // ===========================================================================

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 80,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              LibraryColors.primaryGreen,
              LibraryColors.primaryGreen.withOpacity(0.99),
            ],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
        ),
        child: const FlexibleSpaceBar(
          titlePadding: EdgeInsets.only(bottom: 16),
          centerTitle: true,
          title: Text(
            "أحاديث الرسول",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.normal,
              fontSize: 20,
            ),
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.white,
          size: 28,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      // ===== الإضافة الجديدة: زر البحث =====
      actions: [
        IconButton(
          tooltip: 'تنزيلات الكتب',
          icon: const Icon(
            Icons.download_for_offline_rounded,
            color: Colors.white,
            size: 25,
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BookDownloadsScreen()),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.search_rounded, color: Colors.white, size: 28),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GlobalHadithSearchScreen(
                  allBooks:
                      gridBooks, // نمرر قائمة الكتب الكاملة (مع المؤلف ومسار الملف)
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeaderGraphic() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.star_rounded,
                color: LibraryColors.accentGold.withOpacity(
                  index == 1 ? 1.0 : 0.6,
                ),
                size: index == 1 ? 38 : 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// كارت المكتبة المصغر (Library Card)
// =============================================================================
class _LibraryCard extends StatelessWidget {
  final String title;
  final String iconPath;
  final VoidCallback onTap;

  const _LibraryCard({
    required this.title,
    required this.iconPath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: LibraryColors.cardBg(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          splashColor: LibraryColors.primaryGreen.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: LibraryColors.primaryGreen.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset(
                        iconPath,
                        width: 75,
                        height: 75,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Divider(
                  color: LibraryColors.dividerColor(context),
                  thickness: 1.5,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: LibraryColors.textDark(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
