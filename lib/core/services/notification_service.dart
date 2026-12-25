import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';
import '../../data/adhkar_data.dart';
import 'overlay_bridge.dart';

const String kDhikrPeriodicTaskName = 'noor_dhikr_periodic_alert';
const String kDhikrChannelId = 'noor_dhikr_heads_up_channel';
const String kDhikrChannelName = 'تنبيهات الأذكار على الشاشة';
const String kDhikrChannelDesc =
    'إشعارات عالية الأولوية لعرض الأذكار على شاشة الجوال بشكل دوري';

@pragma('vm:entry-point')
void dhikrWorkmanagerDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notif_enabled') ?? true;
      if (!enabled) return true;

      final quietEnabled = prefs.getBool('notif_quiet_enabled') ?? true;
      if (quietEnabled) {
        final nowHour = DateTime.now().hour;
        final start = prefs.getInt('notif_quiet_start') ?? 23;
        final end = prefs.getInt('notif_quiet_end') ?? 5;
        if (_isWithinQuietHours(nowHour, start, end)) {
          return true;
        }
      }

      final groups = prefs.getStringList('notif_groups') ??
          ['تسبيح', 'استغفار', 'صلاة على النبي', 'أدعية'];
      final pool = AdhkarData.allAlertDhikrs(groups);
      final dhikr = pool[Random().nextInt(pool.length)];

      final plugin = FlutterLocalNotificationsPlugin();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      await plugin.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: 'نور • ذكّر قلبك بالله',
        body: dhikr,
        notificationDetails: NotificationService.buildNotificationDetails(
          sound: prefs.getBool('notif_sound') ?? true,
          vibrate: prefs.getBool('notif_vibrate') ?? true,
        ),
      );
    } catch (_) {}
    return true;
  });
}

bool _isWithinQuietHours(int hour, int startHour, int endHour) {
  if (startHour == endHour) return false;
  if (startHour < endHour) {
    return hour >= startHour && hour < endHour;
  }
  // يمتد عبر منتصف الليل مثل 23 إلى 5
  return hour >= startHour || hour < endHour;
}

/// محرك تنبيهات الأذكار على شاشة الجوال + التنبيه العائم داخل التطبيق
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _inAppDhikrController =
      StreamController<String>.broadcast();
  Timer? _inAppTimer;
  bool _initialized = false;

  Stream<String> get inAppDhikrStream => _inAppDhikrController.stream;

  static NotificationDetails buildNotificationDetails({
    bool sound = true,
    bool vibrate = true,
  }) {
    final android = AndroidNotificationDetails(
      kDhikrChannelId,
      kDhikrChannelName,
      channelDescription: kDhikrChannelDesc,
      importance: Importance.max,
      priority: Priority.max,
      playSound: sound,
      enableVibration: vibrate,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      styleInformation: const BigTextStyleInformation(''),
      ticker: 'ذكر الله يطمئن القلوب',
      autoCancel: true,
    );
    final ios = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: sound,
      presentBanner: true,
      presentList: true,
    );
    return NotificationDetails(android: android, iOS: ios);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      tz.initializeTimeZones();
    } catch (_) {}

    if (kIsWeb) return;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          kDhikrChannelId,
          kDhikrChannelName,
          description: kDhikrChannelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );

      await Workmanager().initialize(dhikrWorkmanagerDispatcher);
    } catch (_) {}
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  /// إعادة جدولة جميع تنبيهات الأذكار (داخل التطبيق + النظام + الخلفية)
  Future<void> rescheduleDhikrAlerts({
    required bool enabled,
    required int intervalMinutes,
    required List<String> groups,
    required bool quietEnabled,
    required int quietStartHour,
    required int quietEndHour,
    required bool sound,
    required bool vibrate,
  }) async {
    _inAppTimer?.cancel();
    _inAppTimer = null;

    if (!enabled) {
      await OverlayBridge.scheduleOverlayAlerts(
        enabled: false,
        intervalMinutes: intervalMinutes,
        quietEnabled: quietEnabled,
        quietStart: quietStartHour,
        quietEnd: quietEndHour,
        dhikrs: const [],
      );
      if (!kIsWeb) {
        try {
          await _plugin.cancelAll();
          await Workmanager().cancelByUniqueName(kDhikrPeriodicTaskName);
        } catch (_) {}
      }
      return;
    }

    final safeMinutes = intervalMinutes.clamp(1, 240);
    final pool = AdhkarData.allAlertDhikrs(groups);
    final random = Random();

    // 0) جدولة الذكر العائم فوق التطبيقات على أندرويد (Native AlarmManager + WindowManager)
    await OverlayBridge.scheduleOverlayAlerts(
      enabled: true,
      intervalMinutes: safeMinutes,
      quietEnabled: quietEnabled,
      quietStart: quietStartHour,
      quietEnd: quietEndHour,
      dhikrs: pool,
    );

    // 1) تنبيه عائم داخل التطبيق كل مدة يحددها المستخدم
    _inAppTimer = Timer.periodic(Duration(minutes: safeMinutes), (_) {
      if (quietEnabled &&
          _isWithinQuietHours(
              DateTime.now().hour, quietStartHour, quietEndHour)) {
        return;
      }
      final dhikr = pool[random.nextInt(pool.length)];
      _inAppDhikrController.add(dhikr);
    });

    if (kIsWeb) return;

    try {
      await _plugin.cancelAll();

      // 2) جدولة 24 إشعاراً متتابعاً عالي الأولوية (Heads-Up) على شاشة الجوال
      final details =
          buildNotificationDetails(sound: sound, vibrate: vibrate);
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = now;
      var created = 0;
      var attempts = 0;

      while (created < 24 && attempts < 120) {
        attempts++;
        scheduled = scheduled.add(Duration(minutes: safeMinutes));
        if (quietEnabled &&
            _isWithinQuietHours(scheduled.hour, quietStartHour, quietEndHour)) {
          continue;
        }
        final dhikr = pool[(created + random.nextInt(pool.length)) % pool.length];
        await _plugin.zonedSchedule(
          id: 5000 + created,
          title: 'نور • ذكّر قلبك بالله',
          body: dhikr,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        created++;
      }

      // 3) Workmanager لضمان استمرار التذكير حتى لو أغلق النظام التطبيق (الحد الأدنى بأندرويد 15 دقيقة)
      await Workmanager().cancelByUniqueName(kDhikrPeriodicTaskName);
      final wmMinutes = safeMinutes < 15 ? 15 : safeMinutes;
      await Workmanager().registerPeriodicTask(
        kDhikrPeriodicTaskName,
        kDhikrPeriodicTaskName,
        frequency: Duration(minutes: wmMinutes),
        initialDelay: Duration(minutes: wmMinutes),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
      );
    } catch (_) {}
  }

  /// اختبار إشعار ذكر على الشاشة فوراً (بطاقة عائمة فوق التطبيقات + داخل التطبيق + إشعار النظام)
  Future<void> triggerTestAlert({
    required List<String> groups,
    required bool sound,
    required bool vibrate,
  }) async {
    final pool = AdhkarData.allAlertDhikrs(groups);
    final dhikr = pool[Random().nextInt(pool.length)];

    // محاولة إظهار البطاقة العائمة الأصلية فوق جميع التطبيقات إن تم منح الصلاحية
    final shownNative = await OverlayBridge.showOverlayNow(dhikr);

    // شريط عائم داخل التطبيق أيضاً كخيار فوري مضمون
    if (!shownNative) {
      _inAppDhikrController.add(dhikr);
    }

    if (kIsWeb) return;
    try {
      await _plugin.show(
        id: 9999,
        title: 'نور • اختبار تنبيه الذكر',
        body: dhikr,
        notificationDetails:
            buildNotificationDetails(sound: sound, vibrate: vibrate),
      );
    } catch (_) {}
  }

  void cancelInAppTimer() {
    _inAppTimer?.cancel();
    _inAppTimer = null;
  }

  void dispose() {
    cancelInAppTimer();
    _inAppDhikrController.close();
  }
}
