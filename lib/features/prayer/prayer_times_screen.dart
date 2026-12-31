import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/azan_bridge.dart';
import '../../core/services/azan_catalog.dart';
import '../../core/services/hijri_date_service.dart';
import '../../core/services/prayer_times_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';
import 'azan_settings_screen.dart';
import 'islamic_calendar_screen.dart';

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
        title: const Text('المؤذن ومواقيت الصلاة'),
        actions: [
          IconButton(
            tooltip: 'التقويم الهجري الشهري',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => IslamicCalendarScreen(settings: s),
              ),
            ),
          ),
          IconButton(
            tooltip: 'إعدادات المؤذن وأصوات الأذان',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AzanSettingsScreen(settings: s),
              ),
            ),
          ),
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

          // أزرار الوصول السريع لإعدادات المؤذن والتقويم الشهري
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AzanSettingsScreen(settings: s),
                    ),
                  ),
                  icon: const Icon(Icons.record_voice_over_rounded, size: 18),
                  label: const Text('إعدادات المؤذن',
                      style: TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IslamicCalendarScreen(settings: s),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: const Text('التقويم الشهري',
                      style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // بطاقة متابعة الصلوات اليومية وسلسلة الالتزام
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: cs.primary.withValues(alpha: 0.14),
                    foregroundColor: cs.primary,
                    child: Text(
                      '${AppConstants.toArabicDigits(s.prayedToday.length)}/٥',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'تتبّع صلواتك اليوم',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          s.prayedToday.length == 5
                              ? 'تقبّل الله! أتممت صلوات اليوم كاملة 🌟'
                              : 'اضغط ✓ بجانب كل صلاة أديتها اليوم لتعزيز التزامك',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (s.salahStreak > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: cs.secondary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '🔥 ${AppConstants.toArabicDigits(s.salahStreak)} يوم',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: cs.primary,
                        ),
                      ),
                    ),
                ],
              ),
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
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: CustomPaint(
                      painter: _QiblaCompassPainter(
                        bearingDeg: qibla,
                        primary: cs.primary,
                        gold: cs.secondary,
                      ),
                    ),
                  ),
                  title: const Text(
                    'اتجاه القبلة الشريفة',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 13.8),
                  ),
                  subtitle: Text(
                    'نحو الكعبة المشرفة من مدينة ${s.cityName.split('،').first}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Text(
                    '${AppConstants.toArabicDigits(qibla.round())}°',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // جدول الصلوات الخمس + الشروق مع تتبع الصلاة واختبار الأذان
          ...times.map((p) {
            final isNext = p.key == nextInfo.next.key;
            final isObligatory = p.key != 'sunrise';
            final isPrayed = s.prayedToday.contains(p.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: isNext
                    ? cs.primaryContainer.withValues(alpha: 0.6)
                    : isPrayed
                        ? const Color(0xFF0E6E54).withValues(alpha: 0.08)
                        : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: isNext
                      ? BorderSide(color: cs.primary, width: 1.4)
                      : isPrayed
                          ? const BorderSide(
                              color: Color(0xFF0E6E54), width: 1.0)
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
                      fontSize: 16,
                      color: isNext ? cs.primary : null,
                    ),
                  ),
                  subtitle: Text(
                    isNext
                        ? 'القادمة • بعد ${_formatCountdown(nextInfo.remaining)}'
                        : _formatTime(p.time),
                    style: TextStyle(
                      color: isNext ? cs.primary : cs.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isNext)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            _formatTime(p.time),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      if (isObligatory) ...[
                        IconButton(
                          tooltip: 'اختبر أذان ${p.name}',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.volume_up_rounded,
                            color: cs.primary,
                            size: 21,
                          ),
                          onPressed: () {
                            final voice = AzanCatalog.byId(
                              p.key == 'fajr'
                                  ? s.fajrMuezzinId
                                  : s.defaultMuezzinId,
                            );
                            AzanBridge.instance.previewAzan(
                              rawName: voice.rawName,
                              muezzinName: voice.name,
                              prayerName: p.name,
                              prayerKey: p.key,
                              openScreen: true,
                            );
                          },
                        ),
                        IconButton(
                          tooltip: isPrayed ? 'تمت الصلاة' : 'تحديد كـ تم أداؤها',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            isPrayed
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            color: isPrayed
                                ? const Color(0xFF0E6E54)
                                : cs.onSurfaceVariant,
                            size: 24,
                          ),
                          onPressed: () async {
                            await s.togglePrayedToday(p.key);
                            if (mounted) setState(() {});
                          },
                        ),
                      ] else
                        Text(
                          _formatTime(p.time),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                    ],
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

class _QiblaCompassPainter extends CustomPainter {
  final double bearingDeg;
  final Color primary;
  final Color gold;

  _QiblaCompassPainter({
    required this.bearingDeg,
    required this.primary,
    required this.gold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = primary.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = gold.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final rad = (bearingDeg - 90) * math.pi / 180.0;
    final tip = Offset(c.dx + math.cos(rad) * (r - 5), c.dy + math.sin(rad) * (r - 5));
    final perp1 = Offset(
      c.dx + math.cos(rad + math.pi / 2) * 4.5,
      c.dy + math.sin(rad + math.pi / 2) * 4.5,
    );
    final perp2 = Offset(
      c.dx + math.cos(rad - math.pi / 2) * 4.5,
      c.dy + math.sin(rad - math.pi / 2) * 4.5,
    );
    final needle = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(perp1.dx, perp1.dy)
      ..lineTo(perp2.dx, perp2.dy)
      ..close();
    canvas.drawPath(needle, Paint()..color = gold);
    canvas.drawCircle(c, 3.5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _QiblaCompassPainter old) =>
      old.bearingDeg != bearingDeg || old.primary != primary || old.gold != gold;
}
