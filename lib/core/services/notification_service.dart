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
const String kDhikrChannelPrefix = 'noor_dhikr_heads_up_';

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
        if (NotificationService.isWithinQuietHours(nowHour, start, end)) {
          return true;
        }
      }

      // منع التكرار: لا ترسل إشعاراً احتياطياً إذا تم عرض تنبيه للتو خلال آخر نصف فترة
      final intervalMins = (prefs.getInt('notif_interval') ?? 15).clamp(1, 240);
      final lastBackupMs = prefs.getInt('notif_last_wm_ms') ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final minGapMs = (intervalMins * 60 * 1000 * 0.65).round();
      if (lastBackupMs > 0 && (nowMs - lastBackupMs) < minGapMs) {
        return true;
      }
      await prefs.setInt('notif_last_wm_ms', nowMs);

      final groups = prefs.getStringList('notif_groups') ??
          ['تسبيح', 'استغفار', 'صلاة على النبي', 'أدعية'];
      final pool = AdhkarData.allAlertDhikrs(groups);
      final dhikr = pool[Random().nextInt(pool.length)];
      final sound = prefs.getBool('notif_sound') ?? true;
      final vibrate = prefs.getBool('notif_vibrate') ?? true;
      final lockScreen = prefs.getBool('notif_lock_screen') ?? true;

      final plugin = FlutterLocalNotificationsPlugin();
      const androidInit = AndroidInitializationSettings('@drawable/ic_stat_noor');
      const darwinInit = DarwinInitializationSettings();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      await plugin.show(
        id: nowMs.remainder(100000),
        title: '۞ نور • ذكّر قلبك بالله',
        body: dhikr,
        notificationDetails: NotificationService.buildNotificationDetails(
          title: '۞ نور • ذكّر قلبك بالله',
          body: dhikr,
          sound: sound,
          vibrate: vibrate,
          fullScreenIntent: lockScreen,
        ),
      );
    } catch (_) {}
    return true;
  });
}

/// محرك تنبيهات الأذكار على شاشة الجوال + شاشة القفل + البطاقة العائمة (الإصدار 6.2)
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

  /// فحص ساعات الهدوء بالتوقيت المحلي للهاتف (تم إصلاح خطأ UTC السابق)
  static bool isWithinQuietHours(int hour, int startHour, int endHour) {
    if (startHour == endHour) return false;
    if (startHour < endHour) {
      return hour >= startHour && hour < endHour;
    }
    // يمتد عبر منتصف الليل مثل 23 إلى 5
    return hour >= startHour || hour < endHour;
  }

  /// معرّف قناة مستقل لكل تركيبة صوت/اهتزاز حتى تعمل الإعدادات فعلياً على أندرويد 8+
  static String channelIdFor({required bool sound, required bool vibrate}) {
    return '$kDhikrChannelPrefix${sound ? 's' : 'n'}${vibrate ? 'v' : 'n'}';
  }

  static String _channelNameFor({required bool sound, required bool vibrate}) {
    if (sound && vibrate) return 'تنبيهات الأذكار (صوت + اهتزاز)';
    if (sound) return 'تنبيهات الأذكار (صوت فقط)';
    if (vibrate) return 'تنبيهات الأذكار (اهتزاز فقط)';
    return 'تنبيهات الأذكار (صامتة على الشاشة)';
  }

  static NotificationDetails buildNotificationDetails({
    String title = '۞ نور • ذكّر قلبك بالله',
    String body = '',
    bool sound = true,
    bool vibrate = true,
    bool fullScreenIntent = false,
  }) {
    final android = AndroidNotificationDetails(
      channelIdFor(sound: sound, vibrate: vibrate),
      _channelNameFor(sound: sound, vibrate: vibrate),
      channelDescription:
          'إشعارات عالية الأولوية لعرض الأذكار على شاشة الجوال وشاشة القفل بشكل دوري',
      icon: '@drawable/ic_stat_noor',
      importance: Importance.max,
      priority: Priority.max,
      playSound: sound,
      enableVibration: vibrate,
      fullScreenIntent: fullScreenIntent,
      category: fullScreenIntent
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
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
      const androidInit = AndroidInitializationSettings('@drawable/ic_stat_noor');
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

      // إنشاء القنوات الأربع حتى يحترم أندرويد 8+ تبديل الصوت والاهتزاز فوراً
      for (final sound in [true, false]) {
        for (final vibrate in [true, false]) {
          await androidImpl?.createNotificationChannel(
            AndroidNotificationChannel(
              channelIdFor(sound: sound, vibrate: vibrate),
              _channelNameFor(sound: sound, vibrate: vibrate),
              description:
                  'إشعارات عالية الأولوية لعرض الأذكار على شاشة الجوال وشاشة القفل بشكل دوري',
              importance: Importance.max,
              playSound: sound,
              enableVibration: vibrate,
            ),
          );
        }
      }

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

  /// إعادة جدولة جميع تنبيهات الأذكار (البطاقة العائمة + شاشة القفل + الإشعارات المجدولة + داخل التطبيق)
  Future<void> rescheduleDhikrAlerts({
    required bool enabled,
    required int intervalMinutes,
    required List<String> groups,
    required bool quietEnabled,
    required int quietStartHour,
    required int quietEndHour,
    required bool sound,
    required bool vibrate,
    bool lockScreenEnabled = true,
    bool alsoShowNotification = true,
    String toneId = 'breeze',
    String overlayStyle = 'emerald',
    String overlayPosition = 'top',
    int overlayDurationSec = 14,
    String overlayFontSize = 'medium',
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
        sound: sound,
        vibrate: vibrate,
        lockScreenEnabled: lockScreenEnabled,
        alsoShowNotification: alsoShowNotification,
        toneId: toneId,
        overlayStyle: overlayStyle,
        overlayPosition: overlayPosition,
        overlayDurationSec: overlayDurationSec,
        overlayFontSize: overlayFontSize,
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

    // 0) جدولة النظام الأصلي لأندرويد (البطاقة العائمة + شاشة القفل + خدمة الضمان + المنبّه الدقيق)
    await OverlayBridge.scheduleOverlayAlerts(
      enabled: true,
      intervalMinutes: safeMinutes,
      quietEnabled: quietEnabled,
      quietStart: quietStartHour,
      quietEnd: quietEndHour,
      sound: sound,
      vibrate: vibrate,
      lockScreenEnabled: lockScreenEnabled,
      alsoShowNotification: alsoShowNotification,
      toneId: toneId,
      overlayStyle: overlayStyle,
      overlayPosition: overlayPosition,
      overlayDurationSec: overlayDurationSec,
      overlayFontSize: overlayFontSize,
      dhikrs: pool,
    );

    // 1) تنبيه عائم داخل التطبيق كل مدة يحددها المستخدم
    _inAppTimer = Timer.periodic(Duration(minutes: safeMinutes), (_) {
      if (quietEnabled &&
          isWithinQuietHours(
              DateTime.now().hour, quietStartHour, quietEndHour)) {
        return;
      }
      final dhikr = pool[random.nextInt(pool.length)];
      _inAppDhikrController.add(dhikr);
    });

    if (kIsWeb) return;

    try {
      await _plugin.cancelAll();

      // على أندرويد نستخدم المحرك الأصلي كمحرك رئيسي (لمنع تكرار البطاقة والإشعار في نفس اللحظة)،
      // ونبقي Workmanager وإشعارات النظام الاحتياطية على iOS أو في حال أُغلق المحرك
      final canExact = await OverlayBridge.canScheduleExactAlarms();
      final scheduleMode = canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      final localNow = DateTime.now();
      final utcNow = tz.TZDateTime.now(tz.UTC);
      var offset = Duration.zero;
      var created = 0;
      var attempts = 0;

      // جدولة إشعارات عامة (VISIBILITY_PUBLIC) مرئية على شاشة القفل
      // في أندرويد نجدولها بفاصل إزاحة لطيف كطبقة احتياطية عندما لا تتوفر خدمة Overlay
      final canDrawOverlay = await OverlayBridge.canDrawOverlays();
      final keepAlive = await OverlayBridge.isKeepAliveEnabled();
      final shouldSchedulePlugin = !canDrawOverlay || !keepAlive;

      if (shouldSchedulePlugin) {
        while (created < 24 && attempts < 120) {
          attempts++;
          offset += Duration(minutes: safeMinutes);
          final scheduledLocal = localNow.add(offset);
          if (quietEnabled &&
              isWithinQuietHours(
                scheduledLocal.hour,
                quietStartHour,
                quietEndHour,
              )) {
            continue;
          }
          final dhikr =
              pool[(created + random.nextInt(pool.length)) % pool.length];
          final scheduledTz = utcNow.add(offset);
          await _plugin.zonedSchedule(
            id: 5000 + created,
            title: '۞ نور • ذكّر قلبك بالله',
            body: dhikr,
            scheduledDate: scheduledTz,
            notificationDetails: buildNotificationDetails(
              title: '۞ نور • ذكّر قلبك بالله',
              body: dhikr,
              sound: sound,
              vibrate: vibrate,
              fullScreenIntent: lockScreenEnabled,
            ),
            androidScheduleMode: scheduleMode,
          );
          created++;
        }
      }

      // طبقة أمان أخيرة عبر Workmanager (أدنى حد بأندرويد 15 دقيقة)
      await Workmanager().cancelByUniqueName(kDhikrPeriodicTaskName);
      if (shouldSchedulePlugin) {
        final wmMinutes = safeMinutes < 15 ? 15 : safeMinutes;
        await Workmanager().registerPeriodicTask(
          kDhikrPeriodicTaskName,
          kDhikrPeriodicTaskName,
          frequency: Duration(minutes: wmMinutes),
          initialDelay: Duration(minutes: wmMinutes),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
        );
      }
    } catch (_) {}
  }

  /// اختبار إشعار ذكر على الشاشة فوراً (بطاقة عائمة فوق التطبيقات + داخل التطبيق + إشعار عام)
  Future<void> triggerTestAlert({
    required List<String> groups,
    required bool sound,
    required bool vibrate,
    bool lockScreenEnabled = true,
  }) async {
    final pool = AdhkarData.allAlertDhikrs(groups);
    final dhikr = pool[Random().nextInt(pool.length)];

    final shownNative = await OverlayBridge.showOverlayNow(dhikr);
    if (!shownNative) {
      _inAppDhikrController.add(dhikr);
    }

    if (kIsWeb) return;
    try {
      await _plugin.show(
        id: 9999,
        title: '۞ نور • اختبار تنبيه الذكر',
        body: dhikr,
        notificationDetails: buildNotificationDetails(
          title: '۞ نور • اختبار تنبيه الذكر',
          body: dhikr,
          sound: sound,
          vibrate: vibrate,
          fullScreenIntent: false,
        ),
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
