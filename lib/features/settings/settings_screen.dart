import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/developer_card.dart';
import '../notifications/dhikr_alerts_screen.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsController settings;

  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _cacheSize = 'جاري الحساب...';

  @override
  void initState() {
    super.initState();
    _refreshCacheSize();
  }

  Future<void> _refreshCacheSize() async {
    final sz = await CacheService.instance.getFormattedCacheSize();
    if (mounted) setState(() => _cacheSize = sz);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات والمطور'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // بطاقة المطور في الأعلى/البارزة
          DeveloperCard(palette: s.palette),
          const SizedBox(height: 20),

          _Header('المظهر والهوية البصرية'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                        label: Text('نهاري'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                        label: Text('ليلي'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        label: Text('تلقائي'),
                      ),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (set) => s.setThemeMode(set.first),
                  ),
                  const SizedBox(height: 14),
                  ...AppTheme.palettes.map((p) {
                    final selected = s.palette == p.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => s.setPalette(p.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? p.accent : cs.outline,
                              width: selected ? 2 : 1,
                            ),
                            color: selected
                                ? p.primary.withValues(alpha: 0.08)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [p.primary, p.accent],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      p.subtitle,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(Icons.check_circle_rounded, color: p.primary),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          _Header('أحجام الخطوط'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'حجم خط المصحف الشريف',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(AppConstants.toArabicDigits(s.quranFontSize.round())),
                    ],
                  ),
                  Slider(
                    value: s.quranFontSize,
                    min: 18,
                    max: 40,
                    divisions: 11,
                    onChanged: s.setQuranFontSize,
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                      textAlign: TextAlign.center,
                      style: AppTheme.quranStyle(context, size: s.quranFontSize),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'حجم خط الحديث والتفسير والأذكار',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(AppConstants.toArabicDigits(s.generalFontSize.round())),
                    ],
                  ),
                  Slider(
                    value: s.generalFontSize,
                    min: 14,
                    max: 26,
                    divisions: 12,
                    onChanged: s.setGeneralFontSize,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          _Header('القرآن والتفسير والتنبيهات'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.notifications_active_rounded, color: cs.primary),
                  title: const Text(
                    'تنبيهات الأذكار على شاشة الجوال',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.notificationsEnabled
                        ? 'مفعّلة كل ${AppConstants.toArabicDigits(s.notificationIntervalMinutes)} دقيقة'
                        : 'متوقفة حالياً',
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DhikrAlertsScreen(settings: s),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.record_voice_over_rounded, color: cs.primary),
                  title: const Text(
                    'القارئ الافتراضي للتلاوة',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(s.activeReciter.name),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _pickReciter(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.auto_stories_rounded, color: cs.primary),
                  title: const Text(
                    'التفسير الافتراضي',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(s.activeTafsir.name),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => _pickTafsir(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.cleaning_services_rounded, color: cs.secondary),
                  title: const Text(
                    'إدارة التخزين المؤقت (الأحاديث والتفاسير)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('المساحة المستخدمة: $_cacheSize'),
                  trailing: TextButton(
                    onPressed: () async {
                      await CacheService.instance.clearCache();
                      await _refreshCacheSize();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم مسح البيانات المؤقتة بنجاح'),
                          ),
                        );
                      }
                    },
                    child: const Text('مسح'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              '${AppConstants.appName} • الإصدار ${AppConstants.appVersion}\nتطوير: ${AppConstants.developerName} • ${AppConstants.developerPhone}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurfaceVariant,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pickReciter(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: AppConstants.reciters.length,
        itemBuilder: (_, idx) {
          final r = AppConstants.reciters[idx];
          final sel = r.id == widget.settings.defaultReciterId;
          return ListTile(
            leading: Icon(
              sel ? Icons.check_circle_rounded : Icons.person_outline_rounded,
              color: sel ? Theme.of(ctx).colorScheme.primary : null,
            ),
            title: Text(r.name),
            onTap: () {
              widget.settings.setReciter(r.id);
              Navigator.pop(ctx);
            },
          );
        },
      ),
    );
  }

  void _pickTafsir(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: AppConstants.tafsirEditions.length,
        itemBuilder: (_, idx) {
          final t = AppConstants.tafsirEditions[idx];
          final sel = t.id == widget.settings.defaultTafsirId;
          return ListTile(
            leading: Icon(
              sel ? Icons.check_circle_rounded : Icons.auto_stories_outlined,
              color: sel ? Theme.of(ctx).colorScheme.primary : null,
            ),
            title: Text(t.name),
            subtitle: Text(t.author),
            onTap: () {
              widget.settings.setDefaultTafsir(t.id);
              Navigator.pop(ctx);
            },
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}
