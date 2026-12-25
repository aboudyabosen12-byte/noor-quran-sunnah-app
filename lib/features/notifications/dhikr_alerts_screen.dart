import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/overlay_bridge.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/adhkar_data.dart';

/// شاشة التحكم الكامل في تنبيهات الأذكار والذكر العائم فوق التطبيقات
/// متوافقة مع هواتف سامسونج One UI وشاومي وأندرويد 12–16
class DhikrAlertsScreen extends StatefulWidget {
  final SettingsController settings;

  const DhikrAlertsScreen({super.key, required this.settings});

  @override
  State<DhikrAlertsScreen> createState() => _DhikrAlertsScreenState();
}

class _DhikrAlertsScreenState extends State<DhikrAlertsScreen>
    with WidgetsBindingObserver {
  bool _canDrawOverlay = false;
  bool _ignoringBattery = false;
  bool _canExactAlarm = true;
  bool _keepAlive = true;
  bool _checking = true;

  SettingsController get settings => widget.settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    final results = await Future.wait([
      OverlayBridge.canDrawOverlays(),
      OverlayBridge.isIgnoringBatteryOptimizations(),
      OverlayBridge.canScheduleExactAlarms(),
      OverlayBridge.isKeepAliveEnabled(),
    ]);
    if (!mounted) return;
    setState(() {
      _canDrawOverlay = results[0];
      _ignoringBattery = results[1];
      _canExactAlarm = results[2];
      _keepAlive = results[3];
      _checking = false;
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

  Future<void> _testAfter3Seconds() async {
    if (!_canDrawOverlay) {
      await OverlayBridge.requestOverlayPermission();
      return;
    }
    final pool = AdhkarData.allAlertDhikrs(settings.notificationGroups);
    final dhikr = pool[Random().nextInt(pool.length)];
    final ok = await OverlayBridge.showOverlayDelayed(dhikr, seconds: 3);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Text(
          ok
              ? 'اخرج من التطبيق الآن وافتح المتصفح أو الشاشة الرئيسية — سيظهر الذكر خلال ٣ ثوانٍ!'
              : 'يرجى تفعيل إذن الظهور فوق التطبيقات الأخرى أولاً.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = settings;
    final poolNames = AdhkarData.alertPools.keys.toList();
    final allReady = _canDrawOverlay && _ignoringBattery && _canExactAlarm;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنبيهات الأذكار على الشاشة'),
        actions: [
          IconButton(
            tooltip: 'تحديث حالة الصلاحيات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshStatuses,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        children: [
          // لوحة جاهزية الظهور فوق التطبيقات (3 خطوات حاسمة لسامسونج وأندرويد الحديث)
          Card(
            color: allReady
                ? const Color(0xFF0E6E54).withValues(alpha: 0.10)
                : const Color(0xFFD4AF5A).withValues(alpha: 0.14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: allReady
                    ? const Color(0xFF0E6E54).withValues(alpha: 0.50)
                    : const Color(0xFFD4AF5A),
                width: 1.3,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        allReady
                            ? Icons.verified_rounded
                            : Icons.layers_rounded,
                        color: allReady
                            ? const Color(0xFF0E6E54)
                            : const Color(0xFF8C6214),
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _checking
                              ? 'جاري فحص جاهزية الهاتف...'
                              : allReady
                                  ? 'ممتاز ✓ الذكر العائم جاهز فوق كل التطبيقات'
                                  : 'خطوات تشغيل الذكر فوق التطبيقات أثناء التصفح',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PermissionRow(
                    title: '١. إذن الظهور فوق التطبيقات الأخرى',
                    subtitle: 'ليظهر الذكر فوق المتصفح وواتساب ويوتيوب',
                    granted: _canDrawOverlay,
                    buttonText: 'تفعيل',
                    onTap: () => OverlayBridge.requestOverlayPermission(),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٢. استثناء من توفير البطارية',
                    subtitle: 'مهم جداً لهواتف سامسونج وشاومي لعدم إيقاف التذكير',
                    granted: _ignoringBattery,
                    buttonText: 'سماح',
                    onTap: () => OverlayBridge.requestIgnoreBatteryOptimizations(),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٣. إذن المنبّه الدقيق (بالدقيقة)',
                    subtitle: 'ليظهر الذكر في موعده تماماً دون تأخير',
                    granted: _canExactAlarm,
                    buttonText: 'تفعيل',
                    onTap: () => OverlayBridge.requestExactAlarmPermission(),
                  ),
                  const Divider(height: 18),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'وضع الضمان المستمر فوق التطبيقات',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: const Text(
                      'إشعار صامت خفيف يمنع النظام من إيقاف الذكر العائم أثناء التصفح',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: _keepAlive,
                    onChanged: (v) async {
                      setState(() => _keepAlive = v);
                      await OverlayBridge.setKeepAliveEnabled(v);
                    },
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
                                : 'قم بتفعيل الزر لإظهار الأذكار دورياً',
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
                  label: const Text('اختبر البطاقة العائمة الآن'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  ),
                  onPressed: _testAfter3Seconds,
                  icon: const Icon(Icons.timer_3_rounded, size: 20),
                  label: const Text('اختبار بعد ٣ ثوانٍ (اخرج وتصفّح!)'),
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
                      'بطاقة الذكر العائمة تظهر بخط أميري ذهبي فوق المتصفح وواتساب وأي تطبيق آخر مع زر ✕ للإغلاق وإمكانية السحب للأسفل أو جانباً لإزالتها دون إيقاف تصفحك. يعمل النظام بثلاث طبقات (الخدمة الصامتة + المنبّه الدقيق + Workmanager) لضمان استمراره دائماً.',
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

class _PermissionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool granted;
  final String buttonText;
  final VoidCallback onTap;

  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.buttonText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
          color: granted ? const Color(0xFF0E6E54) : const Color(0xFFB8862B),
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (!granted)
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onTap,
            child: Text(
              buttonText,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          )
        else
          const Text(
            'مفعّل',
            style: TextStyle(
              color: Color(0xFF0E6E54),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
      ],
    );
  }
}
