import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/hijri_date_service.dart';
import '../../core/services/prayer_times_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';

/// شاشة التقويم الهجري والميلادي الشهري التفاعلي مع مواقيت أي يوم والمناسبات الإسلامية
class IslamicCalendarScreen extends StatefulWidget {
  final SettingsController settings;

  const IslamicCalendarScreen({super.key, required this.settings});

  @override
  State<IslamicCalendarScreen> createState() => _IslamicCalendarScreenState();
}

class _IslamicCalendarScreenState extends State<IslamicCalendarScreen> {
  DateTime _viewMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selected = DateTime.now();

  SettingsController get s => widget.settings;

  static const List<(int, int, String)> _occasions = [
    (1, 1, 'رأس السنة الهجرية'),
    (1, 10, 'يوم عاشوراء المبارك'),
    (3, 12, 'المولد النبوي الشريف'),
    (7, 27, 'ليلة الإسراء والمعراج'),
    (8, 15, 'ليلة النصف من شعبان'),
    (9, 1, 'بداية شهر رمضان المبارك'),
    (9, 27, 'ليلة القدر (المتحرى بها)'),
    (10, 1, 'عيد الفطر المبارك'),
    (12, 9, 'يوم عرفة المبارك'),
    (12, 10, 'عيد الأضحى المبارك'),
  ];

  String? _occasionFor(HijriDate h) {
    for (final (m, d, name) in _occasions) {
      if (h.month == m && h.day == d) return name;
    }
    return null;
  }

  String _fmtTime(DateTime t) {
    final suf = t.hour >= 12 ? 'م' : 'ص';
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    return '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(t.minute.toString().padLeft(2, '0'))} $suf';
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final first = DateTime(_viewMonth.year, _viewMonth.month, 1);
    final last = DateTime(_viewMonth.year, _viewMonth.month + 1, 0);
    // DateTime.weekday: 1=Mon .. 7=Sun -> shift so Sun=0 .. Sat=6
    final startOffset = first.weekday % 7;

    final hStart =
        HijriDateService.fromGregorian(first, dayAdjustment: s.hijriAdjustDays);
    final hEnd =
        HijriDateService.fromGregorian(last, dayAdjustment: s.hijriAdjustDays);
    final selHijri = HijriDateService.fromGregorian(_selected,
        dayAdjustment: s.hijriAdjustDays);
    final selPrayers = PrayerTimesService.calculate(
      date: _selected,
      latitude: s.latitude,
      longitude: s.longitude,
      utcOffset: s.useDeviceTimezone ? null : s.utcOffsetHours,
    );

    final upcoming = <(String, int, HijriDate, DateTime)>[];
    for (var i = 0; i < 365; i++) {
      final d = DateTime(today.year, today.month, today.day + i);
      final h =
          HijriDateService.fromGregorian(d, dayAdjustment: s.hijriAdjustDays);
      final occ = _occasionFor(h);
      if (occ != null && !upcoming.any((u) => u.$1 == occ)) {
        upcoming.add((occ, i, h, d));
      }
      if (upcoming.length >= 6) break;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقويم الهجري والميلادي'),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _viewMonth = DateTime(today.year, today.month, 1);
              _selected = today;
            }),
            child: const Text('اليوم'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // رأس التقويم الشهري
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              _viewMonth = DateTime(
                                  _viewMonth.year, _viewMonth.month - 1, 1);
                            }),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  hStart.month == hEnd.month
                                      ? '${hStart.monthName} ${AppConstants.toArabicDigits(hStart.year)} هـ'
                                      : '${hStart.monthName} – ${hEnd.monthName} ${AppConstants.toArabicDigits(hEnd.year)} هـ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: cs.primary,
                                  ),
                                ),
                                Text(
                                  '${HijriDate.gregorianMonths[_viewMonth.month]} ${AppConstants.toArabicDigits(_viewMonth.year)} م',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              _viewMonth = DateTime(
                                  _viewMonth.year, _viewMonth.month + 1, 1);
                            }),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('تعديل الرؤية الشرعية:',
                              style: TextStyle(
                                  fontSize: 11.5, fontWeight: FontWeight.w700)),
                          Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 20),
                                onPressed: s.hijriAdjustDays > -2
                                    ? () => s
                                        .setHijriAdjustDays(s.hijriAdjustDays - 1)
                                    : null,
                              ),
                              Text(
                                s.hijriAdjustDays == 0
                                    ? 'قياسي'
                                    : '${s.hijriAdjustDays > 0 ? '+' : ''}${AppConstants.toArabicDigits(s.hijriAdjustDays)} يوم',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 20),
                                onPressed: s.hijriAdjustDays < 2
                                    ? () => s
                                        .setHijriAdjustDays(s.hijriAdjustDays + 1)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 12),
                      Row(
                        children: ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت']
                            .map(
                              (w) => Expanded(
                                child: Text(
                                  w,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: w == 'جمعة'
                                        ? cs.primary
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: startOffset + last.day,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 5,
                          crossAxisSpacing: 5,
                          childAspectRatio: 0.92,
                        ),
                        itemBuilder: (_, idx) {
                          if (idx < startOffset) return const SizedBox.shrink();
                          final day = idx - startOffset + 1;
                          final dt = DateTime(
                              _viewMonth.year, _viewMonth.month, day);
                          final h = HijriDateService.fromGregorian(dt,
                              dayAdjustment: s.hijriAdjustDays);
                          final isToday = _sameDay(dt, today);
                          final isSel = _sameDay(dt, _selected);
                          final isWhite =
                              h.day == 13 || h.day == 14 || h.day == 15;
                          final hasOcc = _occasionFor(h) != null;

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _selected = dt),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSel
                                    ? cs.primary
                                    : isToday
                                        ? cs.secondary.withValues(alpha: 0.18)
                                        : cs.surfaceContainerHighest
                                            .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSel
                                      ? cs.secondary
                                      : isToday
                                          ? cs.secondary
                                          : Colors.transparent,
                                  width: isSel || isToday ? 1.4 : 0,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    AppConstants.toArabicDigits(h.day),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: isSel
                                          ? cs.secondary
                                          : cs.onSurface,
                                    ),
                                  ),
                                  Text(
                                    AppConstants.toArabicDigits(day),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: isSel
                                          ? Colors.white70
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (isWhite)
                                        Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.only(top: 1),
                                          decoration: const BoxDecoration(
                                            color: Colors.teal,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      if (hasOcc)
                                        Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.only(
                                              top: 1, right: 2),
                                          decoration: const BoxDecoration(
                                            color: Colors.amber,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // تفاصيل اليوم المختار ومواقيته
              IslamicHeroCard(
                palette: s.palette,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selHijri.formatArabic(),
                      style: TextStyle(
                        color: cs.secondary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                      ),
                    ),
                    Text(
                      HijriDate.formatGregorianArabic(_selected),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (_occasionFor(selHijri) != null)
                          _TagChip(_occasionFor(selHijri)!, Colors.amber),
                        if (selHijri.day >= 13 && selHijri.day <= 15)
                          const _TagChip('الأيام البيض', Colors.tealAccent),
                        if (_selected.weekday == DateTime.monday ||
                            _selected.weekday == DateTime.thursday)
                          const _TagChip('سُنة الصيام', Colors.lightGreenAccent),
                        if (_selected.weekday == DateTime.friday)
                          const _TagChip('الجمعة • سورة الكهف', Colors.amberAccent),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.75,
                      children: selPrayers.map((p) {
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(p.name,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                              Text(_fmtTime(p.time),
                                  style: TextStyle(
                                      color: cs.secondary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'المناسبات الإسلامية القادمة',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: cs.primary),
              ),
              const SizedBox(height: 8),
              ...upcoming.map((u) {
                final (name, daysLeft, h, d) = u;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.secondary.withValues(alpha: 0.18),
                        foregroundColor: cs.primary,
                        child: const Icon(Icons.auto_awesome_rounded, size: 20),
                      ),
                      title: Text(name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13.8)),
                      subtitle: Text(
                        '${AppConstants.toArabicDigits(h.day)} ${h.monthName} • ${AppConstants.toArabicDigits(d.day)} ${HijriDate.gregorianMonths[d.month]}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          daysLeft == 0
                              ? 'اليوم'
                              : 'بعد ${AppConstants.toArabicDigits(daysLeft)} يوم',
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String text;
  final Color color;
  const _TagChip(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }
}
