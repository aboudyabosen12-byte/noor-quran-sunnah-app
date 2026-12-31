import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/dhikr_alert_catalog.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/overlay_bridge.dart';
import '../../core/services/settings_controller.dart';
import '../../core/widgets/islamic_card.dart';
import '../../data/adhkar_data.dart';

/// شاشة التحكم الكامل في تنبيهات الأذكار فوق التطبيقات وعلى شاشة القفل
/// متوافقة مع هواتف سامسونج One UI وشاومي وأندرويد 12–16
class DhikrAlertsScreen extends StatefulWidget {
  final SettingsController settings;

  const DhikrAlertsScreen({super.key, required this.settings});

  @override
  State<DhikrAlertsScreen> createState() => _DhikrAlertsScreenState();
}

class _DhikrAlertsScreenState extends State<DhikrAlertsScreen>
    with WidgetsBindingObserver {
  bool _notifAllowed = true;
  bool _canDrawOverlay = false;
  bool _canFullScreen = true;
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
      _refreshStatuses(syncAfter: true);
    }
  }

  Future<void> _refreshStatuses({bool syncAfter = false}) async {
    final results = await Future.wait([
      OverlayBridge.areNotificationsEnabled(),
      OverlayBridge.canDrawOverlays(),
      OverlayBridge.canUseFullScreenIntent(),
      OverlayBridge.isIgnoringBatteryOptimizations(),
      OverlayBridge.canScheduleExactAlarms(),
      OverlayBridge.isKeepAliveEnabled(),
    ]);
    if (!mounted) return;
    setState(() {
      _notifAllowed = results[0];
      _canDrawOverlay = results[1];
      _canFullScreen = results[2];
      _ignoringBattery = results[3];
      _canExactAlarm = results[4];
      _keepAlive = results[5];
      _checking = false;
    });
    if (syncAfter && settings.notificationsEnabled) {
      await settings.syncNotifications();
    }
  }

  Future<void> _enableNotifications() async {
    final granted = await NotificationService.instance.requestPermissions();
    if (!granted) {
      await OverlayBridge.openNotificationSettings();
    }
    await _refreshStatuses(syncAfter: true);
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

  Future<void> _testLockScreenAfter5Seconds() async {
    if (!_notifAllowed) {
      await _enableNotifications();
      return;
    }
    final pool = AdhkarData.allAlertDhikrs(settings.notificationGroups);
    final dhikr = pool[Random().nextInt(pool.length)];
    final ok = await OverlayBridge.showLockScreenDelayed(dhikr, seconds: 5);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text(
          ok
              ? 'اقفل شاشة الهاتف الآن! سيُضيء الهاتف ويعرض بطاقة الذكر على شاشة القفل خلال ٥ ثوانٍ.'
              : 'تعذر جدولة اختبار شاشة القفل. تأكد من صلاحيات الإشعارات.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = settings;
    final poolNames = AdhkarData.alertPools.keys.toList();
    final allReady = _notifAllowed &&
        _canDrawOverlay &&
        _canFullScreen &&
        _ignoringBattery &&
        _canExactAlarm;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنبيهات الأذكار وشاشة القفل'),
        actions: [
          IconButton(
            tooltip: 'تحديث حالة الصلاحيات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refreshStatuses(syncAfter: true),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // لوحة جاهزية من 5 خطوات (تشمل إذن الإشعارات الأساسي لمنع أي حجب صامت على سامسونج/أندرويد 13+)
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
                            : Icons.notifications_active_rounded,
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
                                  ? 'ممتاز ✓ الإشعارات والذكر العائم وشاشة القفل جاهزة تماماً'
                                  : 'فعّل الأذونات التالية ليظهر الذكر دائماً بدون توقف',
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
                    title: '١. إذن الإشعارات الأساسي (مطلوب دائماً)',
                    subtitle: 'بدونه يمنع أندرويد جميع التنبيهات وشاشة القفل',
                    granted: _notifAllowed,
                    buttonText: 'سماح',
                    onTap: _enableNotifications,
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٢. إذن الظهور فوق التطبيقات الأخرى',
                    subtitle: 'ليظهر الذكر فوق المتصفح وواتساب ويوتيوب',
                    granted: _canDrawOverlay,
                    buttonText: 'تفعيل',
                    onTap: () => OverlayBridge.requestOverlayPermission(),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٣. إذن العرض على شاشة القفل (ملء الشاشة)',
                    subtitle: 'ليوقظ الهاتف ويعرض الذكر حتى وهو مقفول',
                    granted: _canFullScreen,
                    buttonText: 'تفعيل',
                    onTap: () =>
                        OverlayBridge.requestFullScreenIntentPermission(),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٤. استثناء من توفير البطارية',
                    subtitle: 'ضروري لسامسونج وشاومي لعدم إيقاف التذكير',
                    granted: _ignoringBattery,
                    buttonText: 'سماح',
                    onTap: () =>
                        OverlayBridge.requestIgnoreBatteryOptimizations(),
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    title: '٥. إذن المنبّه الدقيق (بالدقيقة)',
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
                      'عرض الذكر على شاشة القفل عند إغلاق الهاتف',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: const Text(
                      'يُضيء الشاشة برفق ويعرض بطاقة الذكر فوق القفل مع زر ✕',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: s.lockScreenDhikrEnabled,
                    onChanged: (v) async {
                      await s.updateNotificationSettings(lockScreenEnabled: v);
                      await OverlayBridge.setLockScreenEnabled(v);
                      if (mounted) setState(() {});
                    },
                  ),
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
                      'إشعار صامت خفيف يمنع النظام من إيقاف التذكير بالخلفية',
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
                                ? 'يظهر ذكر على الشاشة وشاشة القفل ${_formatInterval(s.notificationIntervalMinutes)}'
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
                      onChanged: (v) async {
                        await s.updateNotificationSettings(enabled: v);
                        if (mounted) setState(() {});
                      },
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
                      lockScreenEnabled: s.lockScreenDhikrEnabled,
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
                  label: const Text('اختبار فوق التطبيقات (٣ ثوانٍ — اخرج!)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.secondary,
                    side: BorderSide(color: cs.secondary.withValues(alpha: 0.8)),
                  ),
                  onPressed: _testLockScreenAfter5Seconds,
                  icon: const Icon(Icons.screen_lock_portrait_rounded, size: 20),
                  label: const Text('اختبار شاشة القفل (٥ ثوانٍ — اقفل الهاتف!)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // تصميم البطاقة العائمة الاحترافية الجديدة + معاينة حية
          Text(
            'تصميم البطاقة العائمة (معاينة حية)',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _LiveOverlayPreview(
            styleId: s.dhikrOverlayStyle,
            fontSizeId: s.dhikrOverlayFontSize,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'شكل البطاقة وألوانها',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DhikrAlertCatalog.overlayStyles.map((st) {
                      final sel = s.dhikrOverlayStyle == st.id;
                      return ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: Color(st.primaryHex),
                          radius: 9,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Color(st.borderHex),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        label: Text(st.name, style: const TextStyle(fontSize: 12)),
                        selected: sel,
                        onSelected: (_) async {
                          await s.updateNotificationSettings(overlayStyle: st.id);
                          if (mounted) setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'مكان ظهور البطاقة على الشاشة',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'top', label: Text('الأعلى')),
                      ButtonSegment(value: 'center', label: Text('المنتصف')),
                      ButtonSegment(value: 'bottom', label: Text('الأسفل')),
                    ],
                    selected: {s.dhikrOverlayPosition},
                    onSelectionChanged: (set) async {
                      await s.updateNotificationSettings(
                        overlayPosition: set.first,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'حجم خط الذكر',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'small', label: Text('صغير')),
                      ButtonSegment(value: 'medium', label: Text('متوسط')),
                      ButtonSegment(value: 'large', label: Text('كبير')),
                    ],
                    selected: {s.dhikrOverlayFontSize},
                    onSelectionChanged: (set) async {
                      await s.updateNotificationSettings(
                        overlayFontSize: set.first,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'مدة بقاء البطاقة: ${AppConstants.toArabicDigits(s.dhikrOverlayDurationSec)} ثانية',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [8, 12, 14, 20, 25].map((sec) {
                      return ChoiceChip(
                        label: Text('${AppConstants.toArabicDigits(sec)} ث'),
                        selected: s.dhikrOverlayDurationSec == sec,
                        onSelected: (_) async {
                          await s.updateNotificationSettings(
                            overlayDurationSec: sec,
                          );
                          if (mounted) setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'إظهار الذكر في شريط الإشعارات أيضاً',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    subtitle: const Text(
                      'يظهر في البطاقة العائمة + شريط الإشعارات بأزرار (سبّح، نسخ)',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: s.dhikrAlsoShowNotification,
                    onChanged: (v) async {
                      await s.updateNotificationSettings(
                        alsoShowNotification: v,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // اختيار نغمة إشعار مخصصة للأذكار مع زر معاينة فورية
          Text(
            'نغمة إشعار الأذكار المخصصة',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: DhikrAlertCatalog.dhikrTones.map((tone) {
                final sel = s.dhikrToneId == tone.id;
                return Column(
                  children: [
                    ListTile(
                      onTap: () async {
                        await s.updateNotificationSettings(
                          toneId: tone.id,
                          sound: tone.id != 'none',
                        );
                        if (tone.id != 'none') {
                          await OverlayBridge.previewDhikrTone(tone.id);
                        }
                        if (mounted) setState(() {});
                      },
                      leading: Icon(
                        sel
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: sel ? cs.primary : cs.onSurfaceVariant,
                      ),
                      title: Text(
                        tone.name,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      subtitle: Text(
                        tone.subtitle,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: tone.id == 'none'
                          ? null
                          : IconButton(
                              tooltip: 'استماع للنغمة',
                              icon: Icon(Icons.play_circle_fill_rounded, color: cs.primary),
                              onPressed: () =>
                                  OverlayBridge.previewDhikrTone(tone.id),
                            ),
                    ),
                    if (tone.id != DhikrAlertCatalog.dhikrTones.last.id)
                      const Divider(height: 1),
                  ],
                );
              }).toList(),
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
                    onSelected: (_) async {
                      await s.updateNotificationSettings(intervalMinutes: mins);
                      if (mounted) setState(() {});
                    },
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
                  onChanged: (v) async {
                    final next = List<String>.from(s.notificationGroups);
                    if (v == true) {
                      if (!next.contains(name)) next.add(name);
                    } else if (next.length > 1) {
                      next.remove(name);
                    }
                    await s.updateNotificationSettings(groups: next);
                    if (mounted) setState(() {});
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
                    'إيقاف التنبيهات مؤقتاً من ${_formatHour(s.quietStartHour)} إلى ${_formatHour(s.quietEndHour)} بتوقيت هاتفك',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: s.quietHoursEnabled,
                  onChanged: (v) async {
                    await s.updateNotificationSettings(quietEnabled: v);
                    if (mounted) setState(() {});
                  },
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
                                initialTime: TimeOfDay(
                                  hour: s.quietStartHour,
                                  minute: 0,
                                ),
                              );
                              if (picked != null) {
                                await s.updateNotificationSettings(
                                  quietStart: picked.hour,
                                );
                                if (mounted) setState(() {});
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
                                initialTime: TimeOfDay(
                                  hour: s.quietEndHour,
                                  minute: 0,
                                ),
                              );
                              if (picked != null) {
                                await s.updateNotificationSettings(
                                  quietEnd: picked.hour,
                                );
                                if (mounted) setState(() {});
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
                  subtitle: const Text(
                    'نغمة إشعار هادئة عند ظهور الذكر',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: s.notificationSound,
                  onChanged: (v) async {
                    await s.updateNotificationSettings(sound: v);
                    if (mounted) setState(() {});
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text(
                    'الاهتزاز عند ظهور الذكر',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  value: s.notificationVibrate,
                  onChanged: (v) async {
                    await s.updateNotificationSettings(vibrate: v);
                    if (mounted) setState(() {});
                  },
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
                      'عندما يكون الهاتف مفتوحاً تظهر بطاقة الذكر العائمة فوق المتصفح وواتساب وأي تطبيق. وعندما يكون الهاتف مقفولاً يُضيء الهاتف ويعرض بطاقة الذكر الإسلامية على شاشة القفل مع أزرار (ذكر آخر، نسخ، فتح التطبيق، إغلاق ✕) دون تكرار الإشعارات.',
                      style: TextStyle(fontSize: 12.5, height: 1.65),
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
    final color = granted ? const Color(0xFF0E6E54) : const Color(0xFF9E6E15);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: color,
            size: 21,
          ),
          const SizedBox(width: 9),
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
          const SizedBox(width: 8),
          if (granted)
            const Text(
              'مفعّل',
              style: TextStyle(
                color: Color(0xFF0E6E54),
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: onTap,
              child: Text(buttonText, style: const TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _LiveOverlayPreview extends StatelessWidget {
  final String styleId;
  final String fontSizeId;

  const _LiveOverlayPreview({
    required this.styleId,
    required this.fontSizeId,
  });

  @override
  Widget build(BuildContext context) {
    final style = DhikrAlertCatalog.overlayStyles.firstWhere(
      (s) => s.id == styleId,
      orElse: () => DhikrAlertCatalog.overlayStyles.first,
    );
    final isLight = style.id == 'ivory';
    final border = Color(style.borderHex);
    final titleColor = isLight ? const Color(0xFF0A4F3C) : const Color(0xFFF2D782);
    final textColor = Color(style.textHex);
    final pillBg = isLight
        ? const Color(0x180D614A)
        : Colors.white.withValues(alpha: 0.16);
    final btnBg = border;
    final btnText = isLight ? Colors.white : const Color(0xFF0A241C);
    final fontSize = fontSizeId == 'small'
        ? 15.5
        : fontSizeId == 'large'
            ? 20.5
            : 18.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(style.primaryHex), Color(style.secondaryHex)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 3,
                  decoration: BoxDecoration(
                    color: border.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pillBg,
                        border: Border.all(color: border),
                      ),
                      child: Text('۞',
                          style: TextStyle(color: titleColor, fontSize: 13)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ذكّر قلبك بالله',
                            style: TextStyle(
                              color: titleColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            'نور القرآن والسنة • اسحب للإخفاء',
                            style: TextStyle(
                              color: textColor.withValues(alpha: 0.68),
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pillBg,
                      ),
                      child: Text('✕',
                          style: TextStyle(color: textColor, fontSize: 13)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontWeight: FontWeight.w700,
                    fontSize: fontSize,
                    color: textColor,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color: btnBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'سبّح • ١٢',
                        style: TextStyle(
                          color: btnText,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'ذكر آخر',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'نسخ',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // شريط التقدم الذهبي
          Container(
            height: 4,
            width: double.infinity,
            color: textColor.withValues(alpha: 0.14),
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: 0.68,
              child: Container(color: border),
            ),
          ),
        ],
      ),
    );
  }
}
