import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:moamen_app/HomeScreen.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/more_page.dart';
import 'package:moamen_app/reciters_screen.dart';
import 'package:moamen_app/unified_search_screen.dart';

final bottomNavProvider = StateProvider<int>((ref) => 0);

// ─────────────────────────────────────────────────────────────
// Navigation Items - Original Assets
// ─────────────────────────────────────────────────────────────

abstract final class _NavColors {
  static const emerald = Color(0xFF1E8B6F);
}

class _NavItem {
  final String label;
  final String asset;

  const _NavItem({required this.label, required this.asset});
}

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  static const _items = [
    _NavItem(label: 'الرئيسية', asset: 'assets/icons/home_8138301.png'),
    _NavItem(label: 'القراء', asset: 'assets/icons_2/image.png'),
    _NavItem(
      label: 'البحث',
      asset: 'assets/icons_2/search-alt-svgrepo-com.svg',
    ),
    _NavItem(label: 'المزيد', asset: 'assets/icons/application_5997060.png'),
  ];

  // التاب بيتبني أول مرة يتزار، وبعد كده بيفضل عايش بحالته.
  final Set<int> _visitedTabs = <int>{0};

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(bottomNavProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    _visitedTabs.add(currentIndex);

    final screens = [
      const QuranAppUI(),
      const RecitersScreen(),
      const UnifiedSearchScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppThemeColors.background(isDark),

      // امنع ظهور محتوى البحث والمزيد خلف شريط التنقل الزجاجي،
      // مع الإبقاء على السلوك الحالي في باقي التبويبات.
      extendBody: currentIndex != 2 && currentIndex != 3,

      // IndexedStack بيحفظ حالة كل تاب بدل ما يتبني من الأول كل مرة.
      // والبناء المتأخر (أول زيارة بس) بيمنع بناء الشاشات الأربعة وقت الفتح.
      body: IndexedStack(
        index: currentIndex,
        children: [
          for (var i = 0; i < screens.length; i++)
            TickerMode(
              enabled: i == currentIndex,
              child: _visitedTabs.contains(i)
                  ? screens[i]
                  : const SizedBox.shrink(),
            ),
        ],
      ),

      bottomNavigationBar: _GlassBottomBar(
        currentIndex: currentIndex,
        items: _items,
        isDark: isDark,
        onTap: (index) {
          ref.read(bottomNavProvider.notifier).state = index;
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Glass Bottom Bar
// ─────────────────────────────────────────────────────────────

class _GlassBottomBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;
  final bool isDark;

  const _GlassBottomBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(100);

    // Search and More need a clean area behind the bar: use an opaque
    // page-colored surface so scrolling cards cannot show through the glass.
    final hideContentBehindBar = currentIndex == 2 || currentIndex == 3;
    final backgroundColor = hideContentBehindBar
        ? AppThemeColors.background(isDark)
        : isDark
            ? Colors.white.withValues(alpha: 0.075)
            : Colors.white.withValues(alpha: 0.28);

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.65);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),

        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.10),
                blurRadius: 28,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              ),
            ],
          ),

          child: ClipRRect(
            borderRadius: borderRadius,

            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),

              child: Container(
                height: 78,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),

                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: borderRadius,
                  border: Border.all(color: borderColor, width: 1.2),
                ),

                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / items.length;

                    // حساب مكان الأيقونة المختارة.
                    final alignmentX = items.length == 1
                        ? 0.0
                        : -1.0 + (2.0 * currentIndex / (items.length - 1));

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // ──────────────────────────────────
                        // Animated Sliding Selection
                        // ──────────────────────────────────
                        AnimatedAlign(
                          alignment: Alignment(alignmentX, 0),
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeInOutCubic,

                          child: Container(
                            width: itemWidth,
                            height: 60,

                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.13)
                                  : Colors.white.withValues(alpha: 0.62),

                              borderRadius: BorderRadius.circular(100),

                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.17)
                                    : Colors.white.withValues(alpha: 0.75),
                                width: 1,
                              ),
                            ),
                          ),
                        ),

                        // ──────────────────────────────────
                        // Navigation Icons
                        // ──────────────────────────────────
                        Row(
                          children: List.generate(items.length, (i) {
                            return Expanded(
                              child: _NavBarTile(
                                item: items[i],
                                selected: currentIndex == i,
                                isDark: isDark,
                                onTap: () => onTap(i),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Navigation Tile
// ─────────────────────────────────────────────────────────────

class _NavBarTile extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _NavBarTile({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = isDark
        ? Colors.white.withValues(alpha: selected ? 1.0 : 0.68)
        : const Color(0xFF26342F).withValues(alpha: selected ? 0.95 : 0.55);

    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),

        splashColor: _NavColors.emerald.withValues(alpha: 0.12),
        highlightColor: Colors.white.withValues(alpha: 0.05),

        child: SizedBox(
          height: 60,
          child: Center(
            child: AnimatedScale(
              scale: selected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,

              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: iconColor),
                duration: const Duration(milliseconds: 250),
                builder: (context, animatedColor, child) {
                  return _NavIcon(
                    asset: item.asset,
                    color: animatedColor ?? iconColor,
                    size: 23.5,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Original PNG / SVG Icon Renderer
// ─────────────────────────────────────────────────────────────

class _NavIcon extends StatelessWidget {
  final String asset;
  final Color color;
  final double size;

  const _NavIcon({
    required this.asset,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (!asset.toLowerCase().endsWith('.svg')) {
      return Image.asset(
        asset,
        width: size,
        height: size,
        color: color,
        colorBlendMode: BlendMode.srcIn,
        fit: BoxFit.contain,
      );
    }

    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
