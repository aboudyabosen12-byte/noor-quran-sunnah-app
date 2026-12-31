import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/azan_bridge.dart';
import '../../core/services/azan_catalog.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';

/// شاشة إعدادات المؤذن الكاملة ومكتبة تحميل أصوات المؤذنين
class AzanSettingsScreen extends StatefulWidget {
  final SettingsController settings;

  const AzanSettingsScreen({super.key, required this.settings});

  @override
  State<AzanSettingsScreen> createState() => _AzanSettingsScreenState();
}

class _AzanSettingsScreenState extends State<AzanSettingsScreen> {
  Set<String> _downloadedIds = {};
  final Set<String> _downloadingIds = {};
  String? _previewingId;

  SettingsController get s => widget.settings;

  @override
  void initState() {
    super.initState();
    _loadDownloaded();
  }

  Future<void> _loadDownloaded() async {
    final ids = await AzanCatalog.getDownloadedVoiceIds();
    if (mounted) setState(() => _downloadedIds = ids);
  }

  Future<void> _previewVoice(MuezzinVoice voice, {bool openScreen = false}) async {
    if (_previewingId == voice.id && !openScreen) {
      await AzanBridge.instance.stopAzan();
      if (mounted) setState(() => _previewingId = null);
      return;
    }
    String? customPath;
    if (!voice.isBundled) {
      customPath = await AzanCatalog.localFilePathFor(voice.id);
      if (customPath == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('حمّل صوت المؤذن أولاً للاستماع إليه')),
          );
        }
        return;
      }
    }
    if (mounted) setState(() => _previewingId = voice.id);
    await AzanBridge.instance.previewAzan(
      rawName: voice.rawName,
      customPath: customPath,
      muezzinName: voice.name,
      prayerName: voice.isFajr ? 'الفجر' : 'الظهر',
      prayerKey: voice.isFajr ? 'fajr' : 'dhuhr',
      openScreen: openScreen,
    );
  }

  Future<void> _downloadVoice(MuezzinVoice voice) async {
    setState(() => _downloadingIds.add(voice.id));
    try {
      await AzanCatalog.downloadVoice(voice);
      await _loadDownloaded();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم تحميل صوت ${voice.name} بنجاح ✓')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر التحميل. تأكد من اتصال الإنترنت.')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingIds.remove(voice.id));
    }
  }

  Future<void> _deleteVoice(MuezzinVoice voice) async {
    await AzanCatalog.deleteDownloadedVoice(voice.id);
    if (s.defaultMuezzinId == voice.id) {
      await s.updateAzanSettings(muezzinId: AzanCatalog.bundledVoices.first.id);
    }
    if (s.fajrMuezzinId == voice.id) {
      await s.updateAzanSettings(fajrVoiceId: AzanCatalog.fajrVoices.first.id);
    }
    await _loadDownloaded();
  }

  String _modeLabel(String mode) {
    switch (mode) {
      case 'full':
        return 'أذان كامل';
      case 'short':
        return 'تنبيه قصير';
      case 'vibrate':
        return 'اهتزاز فقط';
      default:
        return 'صامت';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const prayers = [
      ('fajr', 'الفجر', Icons.wb_twilight_rounded),
      ('dhuhr', 'الظهر', Icons.wb_sunny_rounded),
      ('asr', 'العصر', Icons.light_mode_rounded),
      ('maghrib', 'المغرب', Icons.nights_stay_outlined),
      ('isha', 'العشاء', Icons.nights_stay_rounded),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات المؤذن وأصوات الأذان'),
        actions: [
          if (_previewingId != null)
            IconButton(
              tooltip: 'إيقاف المعاينة',
              icon: const Icon(Icons.stop_circle_rounded),
              onPressed: () {
                AzanBridge.instance.stopAzan();
                setState(() => _previewingId = null);
              },
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final activeVoice = AzanCatalog.byId(s.defaultMuezzinId);
          final fajrVoice = AzanCatalog.byId(s.fajrMuezzinId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // البطاقة الرئيسية لتشغيل/معاينة المؤذن
              IslamicHeroCard(
                palette: s.palette,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cs.secondary, width: 1.3),
                          ),
                          child: Icon(Icons.mosque_rounded,
                              color: cs.secondary, size: 26),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'الأذان التلقائي لكل صلاة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                activeVoice.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: cs.secondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: s.azanEnabled,
                          onChanged: (v) => s.updateAzanSettings(enabled: v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: cs.secondary,
                              foregroundColor: const Color(0xFF141106),
                            ),
                            onPressed: () =>
                                _previewVoice(activeVoice, openScreen: true),
                            icon: const Icon(Icons.fullscreen_rounded, size: 19),
                            label: const Text('اختبر شاشة الأذان الآن'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'إيقاف الصوت',
                          onPressed: () {
                            AzanBridge.instance.stopAzan();
                            setState(() => _previewingId = null);
                          },
                          icon: const Icon(Icons.stop_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // خيارات الأذان الذكية
              _SectionTitle('خيارات التنبيه الذكية'),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'تذكير قبل موعد الأذان',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        s.preAzanEnabled
                            ? 'تنبيه لطيف قبل كل صلاة بـ ${AppConstants.toArabicDigits(s.preAzanMinutes)} دقائق'
                            : 'متوقف',
                      ),
                      value: s.preAzanEnabled,
                      onChanged: (v) => s.updateAzanSettings(preEnabled: v),
                    ),
                    if (s.preAzanEnabled)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: Wrap(
                          spacing: 8,
                          children: [5, 10, 15, 20, 30].map((m) {
                            return ChoiceChip(
                              label: Text('${AppConstants.toArabicDigits(m)} د'),
                              selected: s.preAzanMinutes == m,
                              onSelected: (_) =>
                                  s.updateAzanSettings(preMinutes: m),
                            );
                          }).toList(),
                        ),
                      ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text(
                        'تدرّج صوت أذان الفجر تدريجياً',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'يرتفع صوت الفجر بهدوء خلال ١٠ ثوانٍ لاستيقاظ مريح',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: s.fajrGradualVolume,
                      onChanged: (v) => s.updateAzanSettings(gradualFajr: v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text(
                        'فتح شاشة الأذان والدعاء فوق القفل',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      value: s.azanShowScreen,
                      onChanged: (v) => s.updateAzanSettings(showScreen: v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text(
                        'اهتزاز مع الأذان',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      value: s.azanVibrate,
                      onChanged: (v) => s.updateAzanSettings(vibrate: v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text(
                        'احترام وضع الهاتف الصامت',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'عند إيقافه سيؤذن على قناة المنبّه حتى لو الهاتف صامت',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: s.respectSilentMode,
                      onChanged: (v) => s.updateAzanSettings(respectSilent: v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // تحكم وضع كل صلاة على حدة
              _SectionTitle('وضع التنبيه لكل صلاة'),
              Card(
                child: Column(
                  children: prayers.map((entry) {
                    final (key, label, icon) = entry;
                    final currentMode = s.modeForPrayer(key);
                    return Column(
                      children: [
                        ListTile(
                          leading: Icon(icon, color: cs.primary),
                          title: Text(
                            'صلاة $label',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(_modeLabel(currentMode)),
                          trailing: DropdownButton<String>(
                            value: currentMode,
                            underline: const SizedBox.shrink(),
                            items: const [
                              DropdownMenuItem(
                                  value: 'full', child: Text('أذان كامل')),
                              DropdownMenuItem(
                                  value: 'short', child: Text('تنبيه قصير')),
                              DropdownMenuItem(
                                  value: 'vibrate', child: Text('اهتزاز فقط')),
                              DropdownMenuItem(
                                  value: 'silent', child: Text('صامت')),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                s.updateAzanSettings(
                                    prayerKeyMode: key, prayerModeValue: v);
                              }
                            },
                          ),
                        ),
                        if (key != 'isha') const Divider(height: 1),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 18),

              // أصوات المؤذنين المدمجة أوفلاين
              _SectionTitle('أصوات المؤذنين (مدمجة أوفلاين ١٠٠٪)'),
              ...AzanCatalog.bundledVoices.map((v) {
                final selected = s.defaultMuezzinId == v.id;
                final isPlaying = _previewingId == v.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: selected
                        ? cs.primaryContainer.withValues(alpha: 0.55)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: selected
                          ? BorderSide(color: cs.primary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: () => s.updateAzanSettings(muezzinId: v.id),
                      leading: CircleAvatar(
                        backgroundColor: selected
                            ? cs.primary
                            : cs.secondary.withValues(alpha: 0.16),
                        foregroundColor: selected ? Colors.white : cs.primary,
                        child: Icon(
                          selected ? Icons.check_rounded : Icons.record_voice_over_rounded,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        v.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13.8),
                      ),
                      subtitle: Text(v.origin,
                          style: const TextStyle(fontSize: 11.5)),
                      trailing: IconButton(
                        tooltip: isPlaying ? 'إيقاف' : 'استماع',
                        icon: Icon(
                          isPlaying
                              ? Icons.stop_circle_rounded
                              : Icons.play_circle_fill_rounded,
                          color: isPlaying ? Colors.redAccent : cs.primary,
                          size: 30,
                        ),
                        onPressed: () => _previewVoice(v),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),

              // أصوات الفجر المخصصة
              _SectionTitle('صوت أذان الفجر («الصلاة خير من النوم»)'),
              Text(
                'المؤذن المختار للفجر: ${fajrVoice.name}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              ...AzanCatalog.fajrVoices.map((v) {
                final selected = s.fajrMuezzinId == v.id;
                final isPlaying = _previewingId == v.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: selected
                        ? cs.secondaryContainer.withValues(alpha: 0.45)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: selected
                          ? BorderSide(color: cs.secondary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: () => s.updateAzanSettings(fajrVoiceId: v.id),
                      leading: Icon(
                        selected
                            ? Icons.verified_rounded
                            : Icons.wb_twilight_rounded,
                        color: cs.primary,
                      ),
                      title: Text(v.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13.8)),
                      subtitle: Text(v.origin,
                          style: const TextStyle(fontSize: 11.5)),
                      trailing: IconButton(
                        icon: Icon(
                          isPlaying
                              ? Icons.stop_circle_rounded
                              : Icons.play_circle_fill_rounded,
                          color: cs.primary,
                          size: 28,
                        ),
                        onPressed: () => _previewVoice(v),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),

              // مكتبة تحميل مؤذنين إضافيين عبر الإنترنت
              _SectionTitle('تحميل أصوات مؤذنين إضافيين'),
              ...AzanCatalog.downloadableVoices.map((v) {
                final isDownloaded = _downloadedIds.contains(v.id);
                final isDownloading = _downloadingIds.contains(v.id);
                final isSelected = v.isFajr
                    ? s.fajrMuezzinId == v.id
                    : s.defaultMuezzinId == v.id;
                final isPlaying = _previewingId == v.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: isSelected
                          ? BorderSide(color: cs.primary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: isDownloaded
                          ? () => s.updateAzanSettings(
                                muezzinId: v.isFajr ? null : v.id,
                                fajrVoiceId: v.isFajr ? v.id : null,
                              )
                          : null,
                      leading: CircleAvatar(
                        backgroundColor: isDownloaded
                            ? cs.primary.withValues(alpha: 0.14)
                            : cs.surfaceContainerHighest,
                        child: Icon(
                          isDownloaded
                              ? Icons.download_done_rounded
                              : Icons.cloud_download_rounded,
                          color: isDownloaded ? cs.primary : cs.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      title: Text(v.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13.5)),
                      subtitle: Text(
                        '${v.origin} • ${(v.sizeKb / 1024).toStringAsFixed(1)} ميجا',
                        style: const TextStyle(fontSize: 11.2),
                      ),
                      trailing: isDownloading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.2),
                            )
                          : isDownloaded
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'استماع',
                                      icon: Icon(
                                        isPlaying
                                            ? Icons.stop_circle_rounded
                                            : Icons.play_circle_rounded,
                                        color: cs.primary,
                                      ),
                                      onPressed: () => _previewVoice(v),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف الملف',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                      ),
                                      onPressed: () => _deleteVoice(v),
                                    ),
                                  ],
                                )
                              : FilledButton.tonal(
                                  onPressed: () => _downloadVoice(v),
                                  child: const Text('تحميل'),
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

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
