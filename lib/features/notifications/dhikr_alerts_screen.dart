import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/overlay_bridge.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/adhkar_data.dart';

/// شاشة التحكم الكامل في تنبيهات الأذكار والبطاقة العائمة فوق التطبيقات
class DhikrAlertsScreen extends StatefulWidget {
  final SettingsController settings;

  const DhikrAlertsScreen({super.key, required this.settings});

  @override
  State<DhikrAlertsScreen> createState() => _DhikrAlertsScreenState();
}

class _DhikrAlertsScreenState extends State<DhikrAlertsScreen>
    with WidgetsBindingObserver {
  bool _canDrawOverlay = false;
  bool _checkingOverlay = true;

  SettingsController get settings => widget.settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshOverlayStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshOverlayStatus();
    }
  }

  Future<void> _refreshOverlayStatus() async {
    final allowed = await OverlayBridge.canDrawOverlays();
    if (!mounted) return;
    setState(() {
      _canDrawOverlay = allowed;
      _checkingOverlay = false;
    });
  }

  String _formatInterval(int mins) {
    if (mins == 1) return 'كل دقيقة';
    if (mins == 60) return 'كل ساعة';
    if (mins == 120) return 'كل ساعتين';
    if (mins == 180) return 'كل ٣ ساعات';
    return 'كل ${AppConstants.toArabicDigits(mins)} دقيقة';
  }

  String _formatHour(int hour) {
    final suffix = hour >= 12 ? 'م' : 'ص';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${AppConstants.toArabicDigits(h12)}:٠٠ $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = settings;
    final poolNames = AdhkarData.alertPools.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنبيهات الأذكار على الشاشة'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          // بطاقة صلاحية الظهور العائم فوق التطبيقات
          Card(
            color: _canDrawOverlay
                ? const Color(0xFF0E6E54).withValues(alpha: 0.10)
                : const Color(0xFFD4AF5A).withValues(alpha: 0.16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: _canDrawOverlay
                    ? const Color(0xFF0E6E54).withValues(alpha: 0.45)
                    : const Color(0xFFD4AF5A),
                width: 1.4,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (_canDrawOverlay
                                  ? const Color(0xFF0E6E54)
                                  : const Color(0xFFB8862B))
                              .withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _canDrawOverlay
                              ? Icons.layers_rounded
                              : Icons.layers_clear_rounded,
                          color: _canDrawOverlay
                              ? const Color(0xFF0E6E54)
                              : const Color(0xFF8C6214),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الذكر العائم فوق التطبيقات',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _checkingOverlay
                                  ? 'جاري التحقق من الصلاحية...'
                                  : _canDrawOverlay
                                      ? 'مفعّل ✓ • يظهر فوق جميع التطبيقات'
                                      : 'يحتاج تفعيل إذن «الظهور فوق التطبيقات الأخرى»',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _canDrawOverlay
                                    ? const Color(0xFF0E6E54)
                                    : const Color(0xFF8C6214),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _canDrawOverlay
                              ? const Color(0xFF0E6E54)
                              : const Color(0xFFB8862B),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _canDrawOverlay ? 'مفعّل' : 'غير مفعّل',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'تظهر بطاقة ذكر فاخرة بخط أميري مباشر فوق أي تطبيق تستخدمه (واتساب، فيسبوك، يوتيوب...) وتحتوي على زر ✕ للإغلاق وإمكانية السحب للأسفل للإخفاء الفوري وزر نسخ الذكر.',
                    style: TextStyle(fontSize: 12.5, height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  if (!_canDrawOverlay)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0E6E54),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        await OverlayBridge.requestOverlayPermission();
                      },
                      icon: const Icon(Icons.security_rounded),
                      label: const Text('تفعيل الظهور العائم فوق التطبيقات'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: _refreshOverlayStatus,
                      icon: const Icon(Icons.verified_rounded, size: 18),
                      label: const Text('تحديث حالة الصلاحية'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          IslamicHeroCard(
            palette: s.palette,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.secondary.withValues(alpha: 0.24),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        s.notificationsEnabled
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded,
                        color: cs.secondary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.notificationsEnabled
                                ? 'التنبيهات مفعّلة'
                                : 'التنبيهات متوقفة',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            s.notificationsEnabled
                                ? 'يظهر ذكر على شاشة جوالك ${_formatInterval(s.notificationIntervalMinutes)}'
                                : 'قم بتفعيل الزر بالأسفل لإظهار الأذكار دورياً',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: s.notificationsEnabled,
                      activeThumbColor: cs.secondary,
                      onChanged: (v) =>
                          s.updateNotificationSettings(enabled: v),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.secondary,
                    foregroundColor: const Color(0xFF1F1604),
                  ),
                  onPressed: () {
                    NotificationService.instance.triggerTestAlert(
                      groups: s.notificationGroups,
                      sound: s.notificationSound,
                      vibrate: s.notificationVibrate,
                    );
                  },
                  icon: const Icon(Icons.flash_on_rounded),
                  label: const Text('اختبر البطاقة العائمة على الشاشة الآن'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'المدة بين كل ذكر والآخر',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.notificationIntervals.map((mins) {
                  final sel = s.notificationIntervalMinutes == mins;
                  return ChoiceChip(
                    label: Text(_formatInterval(mins)),
                    selected: sel,
                    selectedColor: cs.primary,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : cs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    onSelected: (_) =>
                        s.updateNotificationSettings(intervalMinutes: mins),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'أنواع الأذكار التي تظهر في التنبيه',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: poolNames.map((name) {
                final checked = s.notificationGroups.contains(name);
                return CheckboxListTile(
                  value: checked,
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${AppConstants.toArabicDigits(AdhkarData.alertPools[name]?.length ?? 0)} صيغة متنوعة',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: (v) {
                    final next = List<String>.from(s.notificationGroups);
                    if (v == true) {
                      if (!next.contains(name)) next.add(name);
                    } else if (next.length > 1) {
                      next.remove(name);
                    }
                    s.updateNotificationSettings(groups: next);
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'ساعات الهدوء وخيارات الإشعار',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'ساعات الهدوء الليلية',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'إيقاف الإشعارات مؤقتاً من ${_formatHour(s.quietStartHour)} إلى ${_formatHour(s.quietEndHour)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: s.quietHoursEnabled,
                  onChanged: (v) =>
                      s.updateNotificationSettings(quietEnabled: v),
                ),
                if (s.quietHoursEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime:
                                    TimeOfDay(hour: s.quietStartHour, minute: 0),
                              );
                              if (picked != null) {
                                s.updateNotificationSettings(
                                  quietStart: picked.hour,
                                );
                              }
                            },
                            child: Text('من: ${_formatHour(s.quietStartHour)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime:
                                    TimeOfDay(hour: s.quietEndHour, minute: 0),
                              );
                              if (picked != null) {
                                s.updateNotificationSettings(
                                  quietEnd: picked.hour,
                                );
                              }
                            },
                            child: Text('إلى: ${_formatHour(s.quietEndHour)}'),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'صوت التنبيه',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: s.notificationSound,
                  onChanged: (v) => s.updateNotificationSettings(sound: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'الاهتزاز عند ظهور الذكر',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: s.notificationVibrate,
                  onChanged: (v) => s.updateNotificationSettings(vibrate: v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: cs.primaryContainer.withValues(alpha: 0.45),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'لضمان استمرار ظهور الأذكار على شاشة جوالك حتى عند إغلاق التطبيق، اسمح للتطبيق بالإشعارات واستثنِهِ من توفير البطارية في إعدادات الهاتف. يعمل المحرك المزدوج (الإشعارات المجدولة + Workmanager) تلقائياً حتى بعد إعادة تشغيل الهاتف.',
                      style: TextStyle(fontSize: 12.5, height: 1.6),
                    ),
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
