import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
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
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(DateTime t) {
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final m = t.minute.toString().padLeft(2, '0');
    return '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(m)} $suffix';
  }

  String _formatRemaining(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${AppConstants.toArabicDigits(h)} س و ${AppConstants.toArabicDigits(m)} د';
  }

  void _pickCity() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: PrayerTimesService.cities.length,
        itemBuilder: (_, idx) {
          final c = PrayerTimesService.cities[idx];
          final sel = c.name == widget.settings.cityName;
          return ListTile(
            leading: Icon(
              sel ? Icons.check_circle_rounded : Icons.location_city_rounded,
              color: sel ? Theme.of(ctx).colorScheme.primary : null,
            ),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;
    final times = PrayerTimesService.calculate(
      date: _now,
      latitude: s.latitude,
      longitude: s.longitude,
      utcOffset: s.utcOffsetHours,
    );
    final nextInfo = PrayerTimesService.nextPrayer(
      now: _now,
      latitude: s.latitude,
      longitude: s.longitude,
      utcOffset: s.utcOffsetHours,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('مواقيت الصلاة'),
        actions: [
          IconButton(
            tooltip: 'تغيير المدينة',
            icon: const Icon(Icons.location_on_rounded),
            onPressed: _pickCity,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          IslamicHeroCard(
            palette: s.palette,
            padding: const EdgeInsets.all(20),
            onTap: _pickCity,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_rounded, color: cs.secondary, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      s.cityName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'الصلاة القادمة: ${nextInfo.next.name}',
                  style: TextStyle(
                    color: cs.secondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(nextInfo.next.time),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'متبقٍ ${_formatRemaining(nextInfo.remaining)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...times.map((p) {
            final isNext = p.key == nextInfo.next.key;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: isNext
                    ? cs.primaryContainer.withValues(alpha: 0.55)
                    : null,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  leading: Icon(
                    _iconFor(p.key),
                    color: isNext ? cs.primary : cs.secondary,
                  ),
                  title: Text(
                    p.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isNext ? cs.primary : null,
                    ),
                  ),
                  trailing: Text(
                    _formatTime(p.time),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isNext ? cs.primary : cs.onSurface,
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Text(
            'تُحسب المواقيت فلكياً أوفلاين وفق طريقة الهيئة المصرية العامة للمساحة (قد تختلف دقيقة واحدة حسب التوقيت الصيفي أو موقع الحي).',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant, height: 1.6),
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
