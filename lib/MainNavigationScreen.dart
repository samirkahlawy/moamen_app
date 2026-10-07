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

// ─── ألوان شريط التنقل الإسلامي ─────────────────────────────────────────────

abstract final class _NavColors {
  static const bar = Color(0xFFFFFCF7);
  static const emerald = Color(0xFF1E8B6F);
  static const emeraldDark = Color(0xFF0D5B47);
  static const gold = Color(0xFFCDA036);
  static const muted = Color(0xFF8A9A94);
  static const pill = Color(0xFFE8F5F0);
}

class MainNavigationScreen extends ConsumerWidget {
  const MainNavigationScreen({super.key});

  static const _items = [
    _NavItem(label: 'الرئيسية', asset: 'assets/icons/home_8138301.png'),
    _NavItem(label: 'القراء', asset: 'assets/icons_2/image.png'),
    _NavItem(
      label: 'البحث',
      asset: 'assets/icons_2/search-alt-svgrepo-com.svg',
    ),
    _NavItem(label: 'المزيد', asset: 'assets/icons/application_5997060.png'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(bottomNavProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final screens = [
      const QuranAppUI(),
      const RecitersScreen(),
      const UnifiedSearchScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppThemeColors.background(isDark),
      // يجعل الصفحة تمتد خلف الزوايا الدائرية للشريط، فلا تظهر
      // طبقة مستطيلة أو خط بلون الـ Scaffold فوق شريط التنقل.
      extendBody: true,
      body: screens[currentIndex],
      bottomNavigationBar: _IslamicBottomBar(
        currentIndex: currentIndex,
        items: _items,
        isDark: isDark,
        onTap: (i) => ref.read(bottomNavProvider.notifier).state = i,
      ),
    );
  }
}

class _NavItem {
  final String label;
  final String asset;

  const _NavItem({required this.label, required this.asset});
}

class _IslamicBottomBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;
  final bool isDark;

  const _IslamicBottomBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final barColor = isDark ? AppThemeColors.darkSurface : _NavColors.bar;
    final shadowColor = isDark ? Colors.black : _NavColors.emeraldDark;

    return Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(
              color: shadowColor.withValues(alpha: isDark ? 0.38 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, -8),
            ),
          ],
          border: Border(
            top: BorderSide(
              color: _NavColors.gold.withValues(alpha: isDark ? 0.52 : 0.35),
              width: 1,
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // خط زخرفي علوي
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0x00CDA036),
                        _NavColors.gold,
                        _NavColors.emerald,
                        _NavColors.gold,
                        Color(0x00CDA036),
                      ],
                      stops: [0, 0.25, 0.5, 0.75, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  top: 10,
                  bottom: bottom > 0 ? bottom : 10,
                ),
                child: Row(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarTile extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _NavBarTile({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = selected
        ? (isDark ? AppThemeColors.emeraldBright : _NavColors.emerald)
        : (isDark ? AppThemeColors.darkMuted : _NavColors.muted);
    final labelColor = selected
        ? (isDark ? AppThemeColors.darkText : _NavColors.emeraldDark)
        : (isDark ? AppThemeColors.darkMuted : _NavColors.muted);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: _NavColors.emerald.withValues(alpha: 0.12),
        highlightColor: _NavColors.emerald.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? (isDark
                            ? AppThemeColors.emerald.withValues(alpha: 0.16)
                            : _NavColors.pill)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  border: selected
                      ? Border.all(
                          color: _NavColors.emerald.withValues(
                            alpha: isDark ? 0.34 : 0.2,
                          ),
                        )
                      : null,
                ),
                child: _NavIcon(asset: item.asset, color: iconColor, size: 24),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: selected ? 12 : 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w600,
                  color: labelColor,
                  height: 1.1,
                ),
                child: Text(item.label),
              ),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 18 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: isDark ? AppThemeColors.goldSoft : _NavColors.gold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
