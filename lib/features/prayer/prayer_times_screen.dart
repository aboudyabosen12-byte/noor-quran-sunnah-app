import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/hijri_date_service.dart';
import '../../core/services/prayer_times_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';

class PrayerTimesScreen extends StatefulWidget {
  final SettingsController settings;

  const PrayerTimesScreen({super.key, required this.settings});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // تحديث مباشر كل ثانية لمزامنة الساعة والعد التنازلي مع وقت الهاتف تماماً
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(DateTime t, {bool showSeconds = false}) {
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final m = t.minute.toString().padLeft(2, '0');
    if (showSeconds) {
      final s = t.second.toString().padLeft(2, '0');
      return '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(m)}:${AppConstants.toArabicDigits(s)} $suffix';
    }
    return '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(m)} $suffix';
  }

  String _formatCountdown(Duration d) {
    final total = d.isNegative ? Duration.zero : d;
    final h = total.inHours.toString().padLeft(2, '0');
    final m = total.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = total.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${AppConstants.toArabicDigits(h)}:${AppConstants.toArabicDigits(m)}:${AppConstants.toArabicDigits(s)}';
  }

  void _pickCity() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, ctrl) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                'اختر المحافظة أو المدينة',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: ctrl,
                itemCount: PrayerTimesService.cities.length,
                itemBuilder: (_, idx) {
                  final c = PrayerTimesService.cities[idx];
                  final sel = c.name == widget.settings.cityName;
                  return ListTile(
                    leading: Icon(
                      sel
                          ? Icons.check_circle_rounded
                          : Icons.location_city_rounded,
                      color: sel ? Theme.of(ctx).colorScheme.primary : null,
                    ),
                    title: Text(
                      c.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: Text(
                      'UTC+${AppConstants.toArabicDigits(c.utcOffset.toInt())}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () {
                      widget.settings.setCity(
                        c.name,
                        c.latitude,
                        c.longitude,
                        c.utcOffset,
                      );
                      Navigator.pop(ctx);
                      setState(() {});
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;
    final activeOffset = s.useDeviceTimezone
        ? PrayerTimesService.deviceUtcOffset(_now)
        : s.utcOffsetHours;
    final tzLabel = s.useDeviceTimezone
        ? 'بتوقيت الهاتف (${PrayerTimesService.deviceTimezoneLabel(_now)})'
        : 'بتوقيت المدينة (UTC+${s.utcOffsetHours.toInt()})';

    final times = PrayerTimesService.calculate(
      date: _now,
      latitude: s.latitude,
      longitude: s.longitude,
      utcOffset: activeOffset,
    );
    final nextInfo = PrayerTimesService.nextPrayer(
      now: _now,
      latitude: s.latitude,
      longitude: s.longitude,
      utcOffset: activeOffset,
    );
    final hijri = HijriDateService.fromGregorian(
      _now,
      dayAdjustment: s.hijriAdjustDays,
    );
    final occasion = HijriDateService.upcomingOccasion(hijri);
    final qibla = PrayerTimesService.qiblaBearing(s.latitude, s.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('مواقيت الصلاة والتقويم'),
        actions: [
          IconButton(
            tooltip: 'تغيير المحافظة أو المدينة',
            icon: const Icon(Icons.location_on_rounded),
            onPressed: _pickCity,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // بطاقة الصلاة القادمة والساعة الحية المتزامنة مع الهاتف
          IslamicHeroCard(
            palette: s.palette,
            padding: const EdgeInsets.all(20),
            onTap: _pickCity,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_rounded,
                        color: cs.secondary, size: 18),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        s.cityName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.edit_location_alt_rounded,
                        color: Colors.white70, size: 16),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'وقت الهاتف الآن: ${_formatTime(_now, showSeconds: true)} • $tzLabel',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'الصلاة القادمة: ${nextInfo.next.name}',
                  style: TextStyle(
                    color: cs.secondary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatTime(nextInfo.next.time),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: cs.secondary.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'متبقٍ: ${_formatCountdown(nextInfo.remaining)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // بطاقة التقويمين الهجري والميلادي
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.nights_stay_rounded,
                                      size: 16, color: cs.primary),
                                  const SizedBox(width: 5),
                                  Text(
                                    'التقويم الهجري',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: cs.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hijri.formatArabic(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.secondaryContainer.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.calendar_month_rounded,
                                      size: 16, color: cs.secondary),
                                  const SizedBox(width: 5),
                                  Text(
                                    'التقويم الميلادي',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: cs.onSecondaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                HijriDate.formatGregorianArabic(_now),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (occasion != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: cs.secondary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 15, color: cs.secondary),
                          const SizedBox(width: 6),
                          Text(
                            occasion,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'تعديل الرؤية الهجرية:',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                      Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_circle_outline,
                                size: 20),
                            onPressed: s.hijriAdjustDays > -2
                                ? () {
                                    s.setHijriAdjustDays(s.hijriAdjustDays - 1);
                                    setState(() {});
                                  }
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
                            icon:
                                const Icon(Icons.add_circle_outline, size: 20),
                            onPressed: s.hijriAdjustDays < 2
                                ? () {
                                    s.setHijriAdjustDays(s.hijriAdjustDays + 1);
                                    setState(() {});
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // شريط مزامنة وقت الهاتف واتجاه القبلة
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'مزامنة المواقيت مع توقيت الهاتف تلقائياً',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    'يعالج التوقيت الصيفي والشتوي تلقائياً (${PrayerTimesService.deviceTimezoneLabel(_now)})',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  value: s.useDeviceTimezone,
                  onChanged: (v) {
                    s.setUseDeviceTimezone(v);
                    setState(() {});
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: Icon(Icons.explore_rounded, color: cs.primary),
                  title: const Text(
                    'اتجاه القبلة الشريفة',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  trailing: Text(
                    '${AppConstants.toArabicDigits(qibla.round())}° من الشمال',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // جدول الصلوات الخمس + الشروق
          ...times.map((p) {
            final isNext = p.key == nextInfo.next.key;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: isNext
                    ? cs.primaryContainer.withValues(alpha: 0.6)
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: isNext
                      ? BorderSide(color: cs.primary, width: 1.4)
                      : BorderSide.none,
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isNext
                        ? cs.primary
                        : cs.secondary.withValues(alpha: 0.16),
                    foregroundColor: isNext ? Colors.white : cs.secondary,
                    child: Icon(_iconFor(p.key), size: 22),
                  ),
                  title: Text(
                    p.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                      color: isNext ? cs.primary : null,
                    ),
                  ),
                  subtitle: isNext
                      ? Text(
                          'الصلاة القادمة • بعد ${_formatCountdown(nextInfo.remaining)}',
                          style: TextStyle(
                            color: cs.primary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                  trailing: Text(
                    _formatTime(p.time),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isNext ? cs.primary : cs.onSurface,
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          Text(
            'تُحسب المواقيت فلكياً أوفلاين وفق طريقة الهيئة المصرية العامة للمساحة ومزامَنة مع ساعة وتوقيت الهاتف (${PrayerTimesService.deviceTimezoneLabel(_now)}).',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: cs.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String key) {
    switch (key) {
      case 'fajr':
        return Icons.wb_twilight_rounded;
      case 'sunrise':
        return Icons.wb_sunny_outlined;
      case 'dhuhr':
        return Icons.wb_sunny_rounded;
      case 'asr':
        return Icons.light_mode_rounded;
      case 'maghrib':
        return Icons.nights_stay_outlined;
      default:
        return Icons.nights_stay_rounded;
    }
  }
}
