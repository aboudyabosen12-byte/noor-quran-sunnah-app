import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// جسر الاتصال مع خدمة الذكر العائم فوق التطبيقات وشاشة القفل والنغمات المخصصة (Android Native)
class OverlayBridge {
  OverlayBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.abdoehany.noor_islamic_app/overlay');

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  static Future<bool> areNotificationsEnabled() async {
    if (!_supported) return true;
    try {
      return (await _channel.invokeMethod<bool>('areNotificationsEnabled')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openNotificationSettings() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } catch (_) {}
  }

  static Future<bool> canDrawOverlays() async {
    if (!_supported) return false;
    try {
      return (await _channel.invokeMethod<bool>('canDrawOverlays')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<bool> canUseFullScreenIntent() async {
    if (!_supported) return true;
    try {
      return (await _channel.invokeMethod<bool>('canUseFullScreenIntent')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestFullScreenIntentPermission() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('requestFullScreenIntentPermission');
    } catch (_) {}
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!_supported) return false;
    try {
      return (await _channel
              .invokeMethod<bool>('isIgnoringBatteryOptimizations')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  static Future<bool> canScheduleExactAlarms() async {
    if (!_supported) return true;
    try {
      return (await _channel.invokeMethod<bool>('canScheduleExactAlarms')) ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> requestExactAlarmPermission() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('requestExactAlarmPermission');
    } catch (_) {}
  }

  static Future<bool> isKeepAliveEnabled() async {
    if (!_supported) return true;
    try {
      return (await _channel.invokeMethod<bool>('isKeepAliveEnabled')) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setKeepAliveEnabled(bool enabled) async {
    if (!_supported) return;
    try {
      await _channel
          .invokeMethod<void>('setKeepAliveEnabled', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<bool> isLockScreenEnabled() async {
    if (!_supported) return true;
    try {
      return (await _channel.invokeMethod<bool>('isLockScreenEnabled')) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setLockScreenEnabled(bool enabled) async {
    if (!_supported) return;
    try {
      await _channel
          .invokeMethod<void>('setLockScreenEnabled', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> previewDhikrTone(String toneId) async {
    if (!_supported) return;
    try {
      await _channel
          .invokeMethod<void>('previewDhikrTone', {'toneId': toneId});
    } catch (_) {}
  }

  static Future<bool> showOverlayNow(String text) async {
    if (!_supported) return false;
    try {
      return (await _channel.invokeMethod<bool>('showOverlayNow', {
            'text': text,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> showOverlayDelayed(String text, {int seconds = 3}) async {
    if (!_supported) return false;
    try {
      return (await _channel.invokeMethod<bool>('showOverlayDelayed', {
            'text': text,
            'seconds': seconds,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> showLockScreenDelayed(
    String text, {
    int seconds = 5,
  }) async {
    if (!_supported) return false;
    try {
      return (await _channel.invokeMethod<bool>('showLockScreenDelayed', {
            'text': text,
            'seconds': seconds,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> scheduleOverlayAlerts({
    required bool enabled,
    required int intervalMinutes,
    required bool quietEnabled,
    required int quietStart,
    required int quietEnd,
    required bool sound,
    required bool vibrate,
    required bool lockScreenEnabled,
    required bool alsoShowNotification,
    required String toneId,
    required String overlayStyle,
    required String overlayPosition,
    required int overlayDurationSec,
    required String overlayFontSize,
    required List<String> dhikrs,
  }) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('scheduleOverlayAlerts', {
        'enabled': enabled,
        'intervalMinutes': intervalMinutes,
        'quietEnabled': quietEnabled,
        'quietStart': quietStart,
        'quietEnd': quietEnd,
        'sound': sound,
        'vibrate': vibrate,
        'lockScreenEnabled': lockScreenEnabled,
        'alsoShowNotification': alsoShowNotification,
        'toneId': toneId,
        'overlayStyle': overlayStyle,
        'overlayPosition': overlayPosition,
        'overlayDurationSec': overlayDurationSec,
        'overlayFontSize': overlayFontSize,
        'dhikrs': dhikrs,
      });
    } catch (_) {}
  }
}
