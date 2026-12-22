// =============================================================================
// islamic_books_library_screen.dart — المكتبة الإسلامية (الأربعين + كتب أخرى)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';

import 'HadithScreen..dart';
import 'hadith_book_screen.dart';
import 'hadith_repository.dart';
import 'book_downloads_screen.dart';

class IslamicBooksLibraryScreen extends StatelessWidget {
  IslamicBooksLibraryScreen({super.key});

  final List<Map<String, String>> fortiesBooks = [
    {
      'title': 'الأربعون النووية',
      'author': 'الإمام يحيى بن شرف النووي',
      'jsonPath': 'assets/data/by_book/forties/nawawi40.json',
    },
    {
      'title': 'الأربعون القدسية',
      'author': '',
      'jsonPath': 'assets/data/by_book/forties/qudsi40.json',
    },
    {
      'title': 'أربعون ولي الله الدهلوي',
      'author': 'الشاه ولي الدين الدهلوي',
      'jsonPath': 'assets/data/by_book/forties/shahwaliullah40.json',
    },
  ];

  final List<Map<String, String>> otherBooks = [
    {
      'title': 'الأدب المفرد',
      'author': 'الإمام محمد بن إسماعيل البخاري',
      'jsonPath': 'assets/data/by_book/other_books/aladab_almufrad.json',
    },
    {
      'title': 'بلوغ المرام',
      'author': 'الإمام ابن حجر العسقلاني',
      'jsonPath': 'assets/data/by_book/other_books/bulugh_almaram.json',
    },
    {
      'title': 'مشكاة المصابيح',
      'author': 'الإمام الكاتب التبريزي',
      'jsonPath': 'assets/data/by_book/other_books/mishkat_almasabih.json',
    },
    {
      'title': 'رياض الصالحين',
      'author': 'الإمام يحيى بن شرف النووي',
      'jsonPath': 'assets/data/by_book/other_books/riyad_assalihin.json',
    },
    {
      'title': 'الشمائل المحمدية',
      'author': 'الإمام الترمذي',
      'jsonPath': 'assets/data/by_book/other_books/shamail_muhammadiyah.json',
    },
  ];

  List<Map<String, String>> get allBooks => [...fortiesBooks, ...otherBooks];

  @override
  Widget build(BuildContext context) {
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
                padding: const EdgeInsets.only(top: 24, bottom: 8),
                child: _buildHeaderGraphic()
                    .animate()
                    .fade(duration: 600.ms)
                    .slideY(begin: -0.2, curve: Curves.easeOutBack),
              ),
            ),
            _buildSectionTitle(context, 'الأربعين'),
            _buildBooksGrid(fortiesBooks, startIndex: 0),
            _buildSectionTitle(context, 'كتب أخرى'),
            _buildBooksGrid(otherBooks, startIndex: fortiesBooks.length),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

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
              const Color(0xFF8E239A),
              const Color(0xFF8E239A).withValues(alpha: 0.92),
            ],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
        ),
        child: const FlexibleSpaceBar(
          titlePadding: EdgeInsets.only(bottom: 16),
          centerTitle: true,
          title: Text(
            'المكتبة الإسلامية',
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
      actions: [
        IconButton(
          tooltip: 'تنزيلات الكتب',
          icon: const Icon(Icons.download_for_offline_rounded, color: Colors.white),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookDownloadsScreen())),
        ),
      ],
    );
  }

  Widget _buildHeaderGraphic() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF8E239A).withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Image.asset(
            'assets/icons/maktaba.png',
            width: 72,
            height: 72,
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  SliverToBoxAdapter _buildSectionTitle(BuildContext context, String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Text(
          title,
          style: TextStyle(
            color: LibraryColors.textDark(context),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  SliverPadding _buildBooksGrid(
    List<Map<String, String>> books, {
    required int startIndex,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.95,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final book = books[index];
          final globalIndex = startIndex + index;
          return _LibraryBookCard(
                title: book['title']!,
                onTap: () {
                  HadithRepository.instance.warmBook(book['jsonPath']!);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HadithBookScreen(
                        bookName: book['title']!,
                        authorName: book['author'] ?? '',
                        jsonPath: book['jsonPath']!,
                      ),
                    ),
                  );
                },
              )
              .animate()
              .fade(delay: (globalIndex * 50).ms)
              .scale(begin: const Offset(0.9, 0.9));
        }, childCount: books.length),
      ),
    );
  }
}

class _LibraryBookCard extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _LibraryBookCard({required this.title, required this.onTap});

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
          splashColor: const Color(0xFF8E239A).withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8E239A).withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Image.asset(
                        'assets/icons/maktaba.png',
                        width: 56,
                        height: 56,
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: LibraryColors.textDark(context),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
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
