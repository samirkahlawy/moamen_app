import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:moamen_app/app_theme.dart';

class HijriCalendarScreen extends StatelessWidget {
  const HijriCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final hijriToday = HijriCalendar.fromDate(today);
    final monthDays = _monthDaysFor(today, hijriToday);
    final events = _upcomingEvents(today, hijriToday);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _CalendarColors.background(context),
        body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                _CalendarHero(today: today, hijriToday: hijriToday),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    20,
                    18,
                    MediaQuery.paddingOf(context).bottom + 28,
                  ),
                  child: Column(
                    children: [
                      _MonthCard(hijriToday: hijriToday, monthDays: monthDays),
                      const SizedBox(height: 16),
                      _RamadanAndEidCard(events: events),
                      const SizedBox(height: 16),
                      _EventsTimeline(events: events),
                      const SizedBox(height: 14),
                      const _CalendarNote(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }

  static List<_HijriDay> _monthDaysFor(
    DateTime anchor,
    HijriCalendar hijriAnchor,
  ) {
    final days = <_HijriDay>[];
    final seenDays = <int>{};

    for (var offset = -45; offset <= 45; offset++) {
      final date = DateTime(anchor.year, anchor.month, anchor.day + offset);
      final hijri = HijriCalendar.fromDate(date);

      if (hijri.hYear != hijriAnchor.hYear ||
          hijri.hMonth != hijriAnchor.hMonth ||
          !seenDays.add(hijri.hDay)) {
        continue;
      }

      days.add(
        _HijriDay(
          day: hijri.hDay,
          gregorianDate: date,
          eventName: _eventNameFor(hijri.hMonth, hijri.hDay),
        ),
      );
    }

    days.sort((a, b) => a.day.compareTo(b.day));
    return days;
  }

  static List<_HijriEventInstance> _upcomingEvents(
    DateTime today,
    HijriCalendar hijriToday,
  ) {
    final todayOnly = DateTime(today.year, today.month, today.day);
    final events = <_HijriEventInstance>[];

    for (var year = hijriToday.hYear; year <= hijriToday.hYear + 2; year++) {
      for (final spec in _eventSpecs) {
        final date = _findGregorianDate(
          hYear: year,
          hMonth: spec.hMonth,
          hDay: spec.hDay,
          around: today,
        );

        if (date == null || date.isBefore(todayOnly)) continue;

        events.add(
          _HijriEventInstance(spec: spec, hijriYear: year, gregorianDate: date),
        );
      }
    }

    events.sort((a, b) => a.gregorianDate.compareTo(b.gregorianDate));
    return events.take(10).toList();
  }

  static DateTime? _findGregorianDate({
    required int hYear,
    required int hMonth,
    required int hDay,
    required DateTime around,
  }) {
    final start = DateTime(around.year - 1, 1, 1);
    final end = DateTime(around.year + 3, 12, 31);

    for (
      var date = start;
      !date.isAfter(end);
      date = date.add(const Duration(days: 1))
    ) {
      final hijri = HijriCalendar.fromDate(date);
      if (hijri.hYear == hYear &&
          hijri.hMonth == hMonth &&
          hijri.hDay == hDay) {
        return DateTime(date.year, date.month, date.day);
      }
    }

    return null;
  }

  static String? _eventNameFor(int month, int day) {
    for (final event in _eventSpecs) {
      if (event.hMonth == month && event.hDay == day) return event.title;
    }
    return null;
  }
}

abstract final class _CalendarColors {
  static Color background(BuildContext context) =>
      AppScreenColors.background(context);
  static Color surface(BuildContext context) => AppScreenColors.surface(context);
  static Color emeraldSoft(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return isDark
        ? AppThemeColors.emerald.withValues(alpha: 0.14)
        : const Color(0xFFE6F3EE);
  }
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color muted(BuildContext context) => AppScreenColors.muted(context);
  static Color border(BuildContext context) => AppScreenColors.border(context);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
  static Color dayCell(BuildContext context) {
    return AppScreenColors.isDark(context)
        ? AppScreenColors.surfaceAlt(context)
        : const Color(0xFFF8F1E4);
  }

  static Color eventDayCell(BuildContext context) {
    return AppScreenColors.isDark(context)
        ? gold.withValues(alpha: 0.16)
        : goldSoft;
  }

  static Color noteBg(BuildContext context) {
    return AppScreenColors.isDark(context)
        ? gold.withValues(alpha: 0.12)
        : goldSoft;
  }

  static const emerald = Color(0xFF176F5A);
  static const emeraldDark = Color(0xFF073A31);
  static const gold = Color(0xFFCDA036);
  static const goldSoft = Color(0xFFFFF2CF);
  static const rose = Color(0xFFB85C45);
}

class _CalendarHero extends StatelessWidget {
  const _CalendarHero({required this.today, required this.hijriToday});

  final DateTime today;
  final HijriCalendar hijriToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
        gradient: LinearGradient(
          colors: [Color(0xFF0A3D34), Color(0xFF176F5A), Color(0xFF0C5546)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: _IslamicPatternPainter(
                color: Color(0x20FFFFFF),
                accentColor: Color(0x24CDA036),
              ),
            ),
          ),
          Positioned(
            top: 112,
            left: -52,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              child: Column(
                children: [
                  Row(
                    children: [
                      _HeaderCircleButton(
                        icon: Icons.arrow_back_ios_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'التقويم الهجري',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const _HeaderCircleIcon(
                        icon: Icons.calendar_month_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.12),
                      border: Border.all(
                        color: _CalendarColors.gold.withValues(alpha: 0.72),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 6,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _toArabicDigits(hijriToday.hDay.toString()),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w500,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _weekdayName(today.weekday),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.76),
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_toArabicDigits(hijriToday.hDay.toString())} ${_hijriMonthName(hijriToday.hMonth)} ${_toArabicDigits(hijriToday.hYear.toString())} هـ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatGregorianDate(today),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.76),
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeroPill(
                        icon: Icons.auto_awesome_rounded,
                        label: _hijriMonthName(hijriToday.hMonth),
                      ),
                      _HeroPill(
                        icon: Icons.history_edu_rounded,
                        label:
                            '${_toArabicDigits(hijriToday.hYear.toString())} هـ',
                      ),
                      _HeroPill(
                        icon: Icons.event_available_rounded,
                        label: _formatGregorianDate(today, compact: true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}

class _HeaderCircleIcon extends StatelessWidget {
  const _HeaderCircleIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _CalendarColors.gold, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.hijriToday, required this.monthDays});

  final HijriCalendar hijriToday;
  final List<_HijriDay> monthDays;

  @override
  Widget build(BuildContext context) {
    final firstWeekOffset = monthDays.isEmpty
        ? 0
        : _saturdayBasedWeekday(monthDays.first.gregorianDate);
    final cells = <Widget>[
      for (var i = 0; i < firstWeekOffset; i++) const SizedBox.shrink(),
      for (final day in monthDays)
        _DayCell(day: day, isToday: day.day == hijriToday.hDay),
    ];

    return _SurfacePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.calendar_view_month_rounded,
            title: 'شهر ${_hijriMonthName(hijriToday.hMonth)}',
            subtitle: '${_toArabicDigits(hijriToday.hYear.toString())} هـ',
          ),
          const SizedBox(height: 18),
          Row(
            children: const [
              _WeekdayLabel('سبت'),
              _WeekdayLabel('أحد'),
              _WeekdayLabel('إثن'),
              _WeekdayLabel('ثلا'),
              _WeekdayLabel('أرب'),
              _WeekdayLabel('خمي'),
              _WeekdayLabel('جمع'),
            ],
          ),
          const SizedBox(height: 9),
          GridView.count(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            childAspectRatio: 0.78,
            children: cells,
          ),
        ],
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _CalendarColors.muted(context).withValues(alpha: 0.82),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.isToday});

  final _HijriDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final hasEvent = day.eventName != null;
    final foreground = isToday
        ? Colors.white
        : hasEvent
        ? (AppScreenColors.isDark(context) ? _CalendarColors.gold : _CalendarColors.emeraldDark)
        : _CalendarColors.ink(context);

    return Tooltip(
      message: day.eventName ?? _formatGregorianDate(day.gregorianDate),
      child: Container(
        decoration: BoxDecoration(
          color: isToday
              ? null
              : hasEvent
              ? _CalendarColors.eventDayCell(context)
              : _CalendarColors.dayCell(context),
          gradient: isToday
              ? const LinearGradient(
                  colors: [_CalendarColors.emerald, _CalendarColors.gold],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                )
              : null,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isToday
                ? Colors.white.withValues(alpha: 0.0)
                : hasEvent
                ? _CalendarColors.gold.withValues(alpha: 0.42)
                : _CalendarColors.border(context).withValues(alpha: 0.01),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _toArabicDigits(day.day.toString()),
              style: TextStyle(
                color: foreground,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: hasEvent || isToday ? 15 : 5,
              height: 4,
              decoration: BoxDecoration(
                color: isToday
                    ? Colors.white
                    : hasEvent
                    ? _CalendarColors.gold
                    : _CalendarColors.border(context),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RamadanAndEidCard extends StatelessWidget {
  const _RamadanAndEidCard({required this.events});

  final List<_HijriEventInstance> events;

  @override
  Widget build(BuildContext context) {
    final ramadan = _firstEvent('بداية رمضان');
    final fitr = _firstEvent('عيد الفطر');
    final adha = _firstEvent('عيد الأضحى');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _CalendarColors.emeraldDark,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _CalendarColors.emeraldDark.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -22,
            top: -22,
            child: Icon(
              Icons.mosque_rounded,
              color: Colors.white.withValues(alpha: 0.06),
              size: 120,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _CalendarColors.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.nightlight_round,
                      color: _CalendarColors.gold,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'رمضان والأعياد القادمة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SpotlightDate(
                      label: 'رمضان',
                      event: ramadan,
                      icon: Icons.bedtime_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SpotlightDate(
                      label: 'الفطر',
                      event: fitr,
                      icon: Icons.celebration_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SpotlightDate(
                      label: 'الأضحى',
                      event: adha,
                      icon: Icons.workspace_premium_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  _HijriEventInstance? _firstEvent(String title) {
    for (final event in events) {
      if (event.spec.title == title) return event;
    }
    return null;
  }
}

class _SpotlightDate extends StatelessWidget {
  const _SpotlightDate({
    required this.label,
    required this.event,
    required this.icon,
  });

  final String label;
  final _HijriEventInstance? event;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 108),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _CalendarColors.gold, size: 20),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            event == null
                ? 'قريبًا'
                : _formatGregorianDate(event!.gregorianDate, compact: true),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventsTimeline extends StatelessWidget {
  const _EventsTimeline({required this.events});

  final List<_HijriEventInstance> events;

  @override
  Widget build(BuildContext context) {
    return _SurfacePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            icon: Icons.stars_rounded,
            title: 'المناسبات الهجرية',
            subtitle: 'أقرب التواريخ المهمة',
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < events.length; i++) ...[
            _EventTile(event: events[i]),
            if (i != events.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final _HijriEventInstance event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: event.spec.color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: event.spec.color.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: event.spec.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(event.spec.icon, color: event.spec.color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.spec.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _CalendarColors.ink(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_toArabicDigits(event.spec.hDay.toString())} ${_hijriMonthName(event.spec.hMonth)} ${_toArabicDigits(event.hijriYear.toString())} هـ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _CalendarColors.muted(context),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatGregorianDate(event.gregorianDate),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _CalendarColors.ink(context).withValues(alpha: 0.58),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppScreenColors.isDark(context)
                  ? event.spec.color.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: event.spec.color.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              _remainingLabel(event.gregorianDate),
              style: TextStyle(
                color: event.spec.color,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarNote extends StatelessWidget {
  const _CalendarNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _CalendarColors.noteBg(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _CalendarColors.gold.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: _CalendarColors.gold,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'بداية الشهور الهجرية قد تختلف يومًا حسب الرؤية الشرعية في بلدك.',
              style: TextStyle(
                color: _CalendarColors.ink(context).withValues(alpha: 0.72),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SurfacePanel extends StatelessWidget {
  const _SurfacePanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _CalendarColors.surface(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _CalendarColors.border(context).withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: _CalendarColors.shadow(context),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _CalendarColors.emeraldSoft(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: _CalendarColors.emerald, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _CalendarColors.ink(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _CalendarColors.muted(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IslamicPatternPainter extends CustomPainter {
  const _IslamicPatternPainter({
    required this.color,
    required this.accentColor,
  });

  final Color color;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final accentPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var y = -24.0; y < size.height + 48; y += 72) {
      for (var x = -24.0; x < size.width + 48; x += 72) {
        _drawEightPoint(canvas, Offset(x, y), 22, linePaint);
        canvas.drawCircle(Offset(x + 36, y + 36), 13, accentPaint);
      }
    }

    final archPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final archPath = Path()
      ..moveTo(size.width * 0.18, size.height)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.30,
        size.width * 0.82,
        size.height,
      );
    canvas.drawPath(archPath, archPaint);
  }

  void _drawEightPoint(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final currentRadius = i.isEven ? radius : radius * 0.42;
      final angle = (-math.pi / 2) + (i * math.pi / 8);
      final point = Offset(
        center.dx + math.cos(angle) * currentRadius,
        center.dy + math.sin(angle) * currentRadius,
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _IslamicPatternPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.accentColor != accentColor;
  }
}

class _HijriDay {
  const _HijriDay({
    required this.day,
    required this.gregorianDate,
    required this.eventName,
  });

  final int day;
  final DateTime gregorianDate;
  final String? eventName;
}

class _HijriEventSpec {
  const _HijriEventSpec({
    required this.title,
    required this.hMonth,
    required this.hDay,
    required this.icon,
    required this.color,
  });

  final String title;
  final int hMonth;
  final int hDay;
  final IconData icon;
  final Color color;
}

class _HijriEventInstance {
  const _HijriEventInstance({
    required this.spec,
    required this.hijriYear,
    required this.gregorianDate,
  });

  final _HijriEventSpec spec;
  final int hijriYear;
  final DateTime gregorianDate;
}

const _eventSpecs = [
  _HijriEventSpec(
    title: 'رأس السنة الهجرية',
    hMonth: 1,
    hDay: 1,
    icon: Icons.auto_awesome_rounded,
    color: _CalendarColors.emerald,
  ),
  _HijriEventSpec(
    title: 'يوم عاشوراء',
    hMonth: 1,
    hDay: 10,
    icon: Icons.water_drop_rounded,
    color: Color(0xFF3E7CB1),
  ),
  _HijriEventSpec(
    title: 'المولد النبوي',
    hMonth: 3,
    hDay: 12,
    icon: Icons.favorite_rounded,
    color: Color(0xFF9C6B2F),
  ),
  _HijriEventSpec(
    title: 'الإسراء والمعراج',
    hMonth: 7,
    hDay: 27,
    icon: Icons.nights_stay_rounded,
    color: Color(0xFF5D5AC7),
  ),
  _HijriEventSpec(
    title: 'ليلة النصف من شعبان',
    hMonth: 8,
    hDay: 15,
    icon: Icons.brightness_3_rounded,
    color: _CalendarColors.rose,
  ),
  _HijriEventSpec(
    title: 'بداية رمضان',
    hMonth: 9,
    hDay: 1,
    icon: Icons.bedtime_rounded,
    color: _CalendarColors.emerald,
  ),
  _HijriEventSpec(
    title: 'ليلة القدر',
    hMonth: 9,
    hDay: 27,
    icon: Icons.workspace_premium_rounded,
    color: _CalendarColors.gold,
  ),
  _HijriEventSpec(
    title: 'عيد الفطر',
    hMonth: 10,
    hDay: 1,
    icon: Icons.celebration_rounded,
    color: Color(0xFFD0922F),
  ),
  _HijriEventSpec(
    title: 'يوم عرفة',
    hMonth: 12,
    hDay: 9,
    icon: Icons.landscape_rounded,
    color: Color(0xFF2F7C72),
  ),
  _HijriEventSpec(
    title: 'عيد الأضحى',
    hMonth: 12,
    hDay: 10,
    icon: Icons.workspace_premium_rounded,
    color: Color(0xFFB96A3E),
  ),
];

String _hijriMonthName(int month) {
  const months = [
    '',
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];
  return months[month.clamp(1, 12)];
}

String _gregorianMonthName(int month) {
  const months = [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return months[month.clamp(1, 12)];
}

String _weekdayName(int weekday) {
  const weekdays = {
    DateTime.saturday: 'السبت',
    DateTime.sunday: 'الأحد',
    DateTime.monday: 'الإثنين',
    DateTime.tuesday: 'الثلاثاء',
    DateTime.wednesday: 'الأربعاء',
    DateTime.thursday: 'الخميس',
    DateTime.friday: 'الجمعة',
  };
  return weekdays[weekday] ?? '';
}

String _formatGregorianDate(DateTime date, {bool compact = false}) {
  final day = _toArabicDigits(date.day.toString());
  final year = _toArabicDigits(date.year.toString());
  final month = _gregorianMonthName(date.month);

  if (compact) return '$day $month';
  return '$day $month $year';
}

String _remainingLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final days = target.difference(today).inDays;

  if (days == 0) return 'اليوم';
  if (days == 1) return 'غدًا';
  return 'بعد ${_toArabicDigits(days.toString())} يوم';
}

int _saturdayBasedWeekday(DateTime date) {
  return (date.weekday + 1) % 7;
}

String _toArabicDigits(String input) {
  const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  var output = input;
  for (var i = 0; i < english.length; i++) {
    output = output.replaceAll(english[i], arabic[i]);
  }
  return output;
}
