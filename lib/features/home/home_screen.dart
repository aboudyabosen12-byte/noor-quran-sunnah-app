import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/hijri_date_service.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/prayer_times_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/bundled_hadith_data.dart';
import '../adhkar/adhkar_home_screen.dart';
import '../adhkar/asma_allah_screen.dart';
import '../hadith/hadith_detail_screen.dart';
import '../hadith/hadith_home_screen.dart';
import '../misbaha/misbaha_screen.dart';
import '../notifications/dhikr_alerts_screen.dart';
import '../prayer/islamic_calendar_screen.dart';
import '../prayer/prayer_times_screen.dart';
import '../quran/mushaf_page_reader_screen.dart';
import '../quran/quran_search_screen.dart';
import '../quran/tafsir_explorer_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final SettingsController settings;
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.onNavigateTab,
  });

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'أسعد الله صباحك بذكر الله';
    if (h < 18) return 'طاب يومك بنور القرآن';
    return 'أمسيتم وأمسى الملك لله';
  }

  String _formatTime(DateTime t) {
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    final h12 = t.hour == 0 ? 12 : (t.hour > 12 ? t.hour - 12 : t.hour);
    final m = t.minute.toString().padLeft(2, '0');
    return '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(m)} $suffix';
  }

  Future<void> _openMushaf(BuildContext context) async {
    final surahs = await IslamicApiService.instance.loadAllSurahs();
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafPageReaderScreen(
          settings: settings,
          allSurahs: surahs,
          initialPage: settings.lastMushafPage,
        ),
      ),
    );
  }

  Future<void> _openQuranSearch(BuildContext context) async {
    final surahs = await IslamicApiService.instance.loadAllSurahs();
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranSearchScreen(
          settings: settings,
          allSurahs: surahs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dailyHadith = BundledHadithData.featuredExplained[
        DateTime.now().day % BundledHadithData.featuredExplained.length];
    final now = DateTime.now();
    final hijri = HijriDateService.fromGregorian(
      now,
      dayAdjustment: settings.hijriAdjustDays,
    );
    final nextPrayer = PrayerTimesService.nextPrayer(
      now: now,
      latitude: settings.latitude,
      longitude: settings.longitude,
      utcOffset: settings.useDeviceTimezone ? null : settings.utcOffsetHours,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.secondary, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: cs.secondary.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8.5),
                child: Image.asset(
                  'assets/images/app_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تنبيهات الأذكار',
            icon: Icon(
              settings.notificationsEnabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              color: settings.notificationsEnabled ? cs.primary : null,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DhikrAlertsScreen(settings: settings),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'الإعدادات وتخصيص المصحف',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(settings: settings),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          // الترويسة الملكية الفاخرة
          IslamicHeroCard(
            palette: settings.palette,
            padding: const EdgeInsets.all(20),
            onTap: () => _openMushaf(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.secondary.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _greeting(),
                        style: TextStyle(
                          color: cs.secondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PrayerTimesScreen(settings: settings),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${nextPrayer.next.name} ${_formatTime(nextPrayer.next.time)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PrayerTimesScreen(settings: settings),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${hijri.formatArabic()}  •  ${HijriDate.formatGregorianArabic(now, includeWeekday: false)}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
                  style: TextStyle(
                    fontFamily: 'AmiriQuran',
                    fontSize: 24,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.menu_book_rounded, color: cs.secondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'مصحف المدينة QCF4 • ٦٠٤ صفحات أوفلاين',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              'استكمال: سورة ${settings.lastSurahName} • ص ${AppConstants.toArabicDigits(settings.lastMushafPage)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // محرك البحث السريع في القرآن
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openQuranSearch(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.secondary.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: cs.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'ابحث في القرآن الكريم بالكلمة أو الآية...',
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
                    ),
                  ),
                  Text(
                    'بحث شامل',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // شريط تنبيهات الأذكار
          Card(
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              leading: CircleAvatar(
                backgroundColor: cs.secondaryContainer,
                foregroundColor: cs.onSecondaryContainer,
                child: Icon(
                  settings.notificationsEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_paused_rounded,
                ),
              ),
              title: Text(
                settings.notificationsEnabled
                    ? 'تنبيه الشاشة نشط (كل ${AppConstants.toArabicDigits(settings.notificationIntervalMinutes)} د)'
                    : 'تنبيهات الأذكار متوقفة',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              subtitle: const Text(
                'اضغط للتعديل أو تجربة ظهور الذكر فوراً',
                style: TextStyle(fontSize: 11.5),
              ),
              trailing: TextButton(
                onPressed: () {
                  NotificationService.instance.triggerTestAlert(
                    groups: settings.notificationGroups,
                    sound: settings.notificationSound,
                    vibrate: settings.notificationVibrate,
                  );
                },
                child: const Text('جرّب الآن'),
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DhikrAlertsScreen(settings: settings),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'أقسام التطبيق الشاملة',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.28,
            children: [
              _QuickSectionCard(
                title: 'مواقيت الصلاة والقبلة',
                subtitle: nextPrayer.next.name,
                icon: Icons.access_time_filled_rounded,
                color: cs.primary,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PrayerTimesScreen(settings: settings),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'الأذكار العائمة',
                subtitle: 'تظهر تلقائياً على الشاشة',
                icon: Icons.notifications_active_rounded,
                color: const Color(0xFF8C6A24),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DhikrAlertsScreen(settings: settings),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'الإذاعة المباشرة',
                subtitle: 'القاهرة 98.2 • ١٧٠+ إذاعة',
                icon: Icons.radio_rounded,
                color: const Color(0xFF1E5F53),
                onTap: () => onNavigateTab(4),
              ),
              _QuickSectionCard(
                title: 'التقويم الشهري',
                subtitle: hijri.monthName,
                icon: Icons.calendar_month_rounded,
                color: const Color(0xFF28527A),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IslamicCalendarScreen(settings: settings),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'المصحف الشريف',
                subtitle: 'مصحف المدينة QCF4 أوفلاين',
                icon: Icons.menu_book_rounded,
                color: cs.primary,
                onTap: () => _openMushaf(context),
              ),
              _QuickSectionCard(
                title: 'تفسير القرآن',
                subtitle: '٧ تفاسير عربية معتمدة',
                icon: Icons.auto_stories_rounded,
                color: const Color(0xFF7A4E2D),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TafsirExplorerScreen(
                        settings: settings,
                        initialSurahNumber: settings.lastSurahNumber,
                        initialAyahNumber: settings.lastAyahNumber,
                      ),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'الأحاديث والشروح',
                subtitle: 'معاني الكلمات و٩ دواوين',
                icon: Icons.library_books_rounded,
                color: const Color(0xFF1E5F53),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => HadithHomeScreen(settings: settings),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'الأذكار والأدعية',
                subtitle: '١٤ قسماً • ١٠٥+ ذكراً كاملاً',
                icon: Icons.wb_twilight_rounded,
                color: const Color(0xFF7A4E2D),
                onTap: () => onNavigateTab(3),
              ),
              _QuickSectionCard(
                title: 'المسبحة الذكية',
                subtitle:
                    '٣٨+ تسبيحاً • اليوم ${AppConstants.toArabicDigits(settings.todayTotal)}',
                icon: Icons.toll_rounded,
                color: cs.primary,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MisbahaScreen(settings: settings),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'أسماء الله الحسنى',
                subtitle: '٩٩ اسماً بمعانيها',
                icon: Icons.stars_rounded,
                color: const Color(0xFF8B2E3E),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AsmaAllahScreen(),
                    ),
                  );
                },
              ),
              _QuickSectionCard(
                title: 'الرقية الشرعية',
                subtitle: 'من القرآن والسنة',
                icon: Icons.shield_rounded,
                color: const Color(0xFF1C4775),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdhkarHomeScreen(
                        settings: settings,
                        initialTab: 1,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: cs.secondary, size: 21),
              const SizedBox(width: 6),
              Text(
                'حديث اليوم وشرحه',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HadithDetailScreen(
                      settings: settings,
                      preloadedHadith: dailyHadith,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      dailyHadith.text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.naskhStyle(
                        context,
                        size: 18,
                        height: 1.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            dailyHadith.attribution,
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'اقرأ المعاني والشرح ←',
                          style: TextStyle(
                            color: cs.secondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(settings: settings),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'تطوير وتصميم: ${AppConstants.developerName} • ${AppConstants.developerPhone} • v${AppConstants.appVersion}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickSectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
