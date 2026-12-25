import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/islamic_api_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/bundled_hadith_data.dart';
import '../adhkar/adhkar_home_screen.dart';
import '../hadith/hadith_detail_screen.dart';
import '../notifications/dhikr_alerts_screen.dart';
import '../quran/mushaf_reader_screen.dart';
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

  Future<void> _resumeQuran(BuildContext context) async {
    final surahs = await IslamicApiService.instance.loadAllSurahs();
    if (!context.mounted) return;
    final idx = (settings.lastSurahNumber - 1).clamp(0, surahs.length - 1);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MushafReaderScreen(
          settings: settings,
          allSurahs: surahs,
          initialSurahIndex: idx,
          initialAyah: settings.lastAyahNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dailyHadith = BundledHadithData.featuredExplained[
        DateTime.now().day % BundledHadithData.featuredExplained.length];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: cs.secondary, size: 22),
            const SizedBox(width: 8),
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
            tooltip: 'الإعدادات والمطور',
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
            padding: const EdgeInsets.all(22),
            onTap: () => _resumeQuran(context),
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
                    const Icon(
                      Icons.nights_stay_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 27,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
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
                              'متابعة ورد القرآن الكريم',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                            Text(
                              'سورة ${settings.lastSurahName} • آية ${AppConstants.toArabicDigits(settings.lastAyahNumber)}',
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
          const SizedBox(height: 14),

          // شريط تنبيهات الأذكار المباشر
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
          const SizedBox(height: 18),

          // شبكة الأقسام الستة الرئيسية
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
            childAspectRatio: 1.24,
            children: [
              _QuickSectionCard(
                title: 'القرآن الكريم',
                subtitle: '١١٤ سورة كاملة أوفلاين',
                icon: Icons.menu_book_rounded,
                color: cs.primary,
                onTap: () => onNavigateTab(1),
              ),
              _QuickSectionCard(
                title: 'تفسير القرآن',
                subtitle: '٧ تفاسير عربية معتمدة',
                icon: Icons.auto_stories_rounded,
                color: const Color(0xFF8C6A24),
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
                subtitle: 'معاني الكلمات ودواوين السنة',
                icon: Icons.library_books_rounded,
                color: const Color(0xFF1E5F53),
                onTap: () => onNavigateTab(2),
              ),
              _QuickSectionCard(
                title: 'الرقية الشرعية',
                subtitle: 'كاملة من القرآن والسنة',
                icon: Icons.shield_rounded,
                color: const Color(0xFF28527A),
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
              _QuickSectionCard(
                title: 'الأذكار والأدعية',
                subtitle: 'الصباح والمساء والجوامع',
                icon: Icons.wb_twilight_rounded,
                color: const Color(0xFF7A4E2D),
                onTap: () => onNavigateTab(3),
              ),
              _QuickSectionCard(
                title: 'المسبحة الذكية',
                subtitle: '٣٨+ تسبيحاً • اليوم ${AppConstants.toArabicDigits(settings.todayTotal)}',
                icon: Icons.toll_rounded,
                color: cs.primary,
                onTap: () => onNavigateTab(4),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // حديث اليوم المشروح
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
          const SizedBox(height: 20),

          // توقيع المطور اللطيف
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
                'تطوير وتصميم: ${AppConstants.developerName} • ${AppConstants.developerPhone}',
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 25),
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
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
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
