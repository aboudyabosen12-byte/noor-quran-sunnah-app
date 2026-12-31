import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/mushaf_style.dart';
import '../../core/widgets/developer_card.dart';
import '../notifications/dhikr_alerts_screen.dart';
import '../prayer/azan_settings_screen.dart';
import '../prayer/islamic_calendar_screen.dart';
import '../quran/widgets/mushaf_frame.dart';
import '../quran/widgets/reciter_picker_sheet.dart';
import '../radio/radio_screen.dart';
import 'privacy_policy_screen.dart';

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
        title: const Text('الإعدادات الشاملة'),
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // بطاقة المطور: عبده هانى - 01003454792
              DeveloperCard(palette: s.palette),
              const SizedBox(height: 18),

              // لوحة الإعدادات الرئيسية للمؤذن والأذكار العائمة والراديو
              _Header('إعدادات المؤذن والأذكار العائمة والراديو'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.primary.withValues(alpha: 0.14),
                        foregroundColor: cs.primary,
                        child: const Icon(Icons.mosque_rounded),
                      ),
                      title: const Text(
                        'إعدادات المؤذن وتحميل أصوات المؤذنين',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        s.azanEnabled
                            ? 'مفعّل • اختيار المؤذن، وضع كل صلاة، تنبيه قبل الأذان'
                            : 'متوقف حالياً',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AzanSettingsScreen(settings: s),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.secondary.withValues(alpha: 0.18),
                        foregroundColor: cs.primary,
                        child: const Icon(Icons.auto_awesome_rounded),
                      ),
                      title: const Text(
                        'إعدادات الأذكار العائمة والنغمات المخصصة',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        s.notificationsEnabled
                            ? 'مفعّلة كل ${AppConstants.toArabicDigits(s.notificationIntervalMinutes)} دقيقة • 4 تصميمات + نغمات'
                            : 'متوقفة حالياً',
                        style: const TextStyle(fontSize: 12),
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
                      leading: CircleAvatar(
                        backgroundColor: cs.primary.withValues(alpha: 0.14),
                        foregroundColor: cs.primary,
                        child: const Icon(Icons.radio_rounded),
                      ),
                      title: const Text(
                        'الإذاعات الإسلامية المباشرة (شبكة الجوال)',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'إذاعة القاهرة 98.2 FM + أكثر من ١٧٠ إذاعة + موفر الباقة',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RadioScreen(settings: s),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.secondary.withValues(alpha: 0.18),
                        foregroundColor: cs.primary,
                        child: const Icon(Icons.calendar_month_rounded),
                      ),
                      title: const Text(
                        'التقويم الهجري والميلادي والمناسبات',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'الأيام البيض • صيام السنة • تعديل الرؤية ±٢ يوم',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => IslamicCalendarScreen(settings: s),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // تخصيص المصحف المطبوع مع معاينة حية
              _Header('تخصيص المصحف (البرواز، الأرضية، التقليب)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MushafMiniPreview(
                        frame: s.activeMushafFrame,
                        paper: s.activeMushafPaper,
                        fontFamily: s.mushafFontFamily,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'طريقة تقليب صفحات المصحف',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      SegmentedButton<MushafScrollMode>(
                        segments: const [
                          ButtonSegment(
                            value: MushafScrollMode.horizontal,
                            icon: Icon(Icons.swap_horiz_rounded, size: 18),
                            label: Text('عرضي بالتاتش'),
                          ),
                          ButtonSegment(
                            value: MushafScrollMode.vertical,
                            icon: Icon(Icons.swap_vert_rounded, size: 18),
                            label: Text('طولي'),
                          ),
                        ],
                        selected: {s.mushafScrollMode},
                        onSelectionChanged: (set) =>
                            s.setMushafScrollMode(set.first),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'لون البرواز الزخرفي',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MushafThemes.frameStyles.map((f) {
                          final sel = s.mushafFrameId == f.id;
                          return ChoiceChip(
                            avatar: CircleAvatar(
                              backgroundColor: f.primary,
                              radius: 9,
                            ),
                            label: Text(
                              f.name,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: sel,
                            onSelected: (_) => s.setMushafFrame(f.id),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'لون أرضية الصفحة',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MushafThemes.paperStyles.map((p) {
                          final sel = s.mushafPaperId == p.id;
                          return ChoiceChip(
                            avatar: Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: p.background,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey),
                              ),
                            ),
                            label: Text(
                              p.name,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            selected: sel,
                            onSelected: (_) => s.setMushafPaper(p.id),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.primary.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_rounded,
                                size: 20, color: cs.primary),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'خط المصحف المعتمد: مصحف المدينة الرسمي QCF4 (مجمع الملك فهد — ١٤٤١ هـ)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _Header('مظهر التطبيق العام'),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                    Icon(Icons.check_circle_rounded,
                                        color: p.primary),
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
                            'حجم خط المصحف الشريف (QCF4)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: s.quranFontSize > 22
                                  ? cs.primary.withValues(alpha: 0.14)
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${AppConstants.toArabicDigits(s.quranFontSize.round())}${s.quranFontSize > 22 ? ' • عرض طولي' : ''}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: s.quranFontSize > 22
                                    ? cs.primary
                                    : cs.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'فوق ٢٢ يتحول العرض تلقائياً للطولي لتكبير خط مصحف المدينة بوضوح كامل بدون تصغير.',
                        style: TextStyle(
                          fontSize: 11.2,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      Slider(
                        value: s.quranFontSize.clamp(17, 36),
                        min: 17,
                        max: 36,
                        divisions: 19,
                        onChanged: s.setQuranFontSize,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'حجم خط الحديث والتفسير والأذكار',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(AppConstants.toArabicDigits(
                              s.generalFontSize.round())),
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
                      leading: Icon(Icons.notifications_active_rounded,
                          color: cs.primary),
                      title: const Text(
                        'تنبيهات الأذكار وشاشة القفل',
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
                      leading: Icon(Icons.record_voice_over_rounded,
                          color: cs.primary),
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
                      leading: Icon(Icons.auto_stories_rounded,
                          color: cs.primary),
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
                      leading: Icon(Icons.verified_user_rounded,
                          color: cs.primary),
                      title: const Text(
                        'سياسة الخصوصية والأذونات',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('متوافق مع معايير متجر Google Play'),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.cleaning_services_rounded,
                          color: cs.secondary),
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
          );
        },
      ),
    );
  }

  void _pickReciter(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReciterPickerSheet(
        selectedReciterId: widget.settings.defaultReciterId,
        onSelected: (reciter) {
          widget.settings.setReciterInfo(reciter);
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
