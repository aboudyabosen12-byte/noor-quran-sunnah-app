import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// جسر الاتصال مع خدمة الذكر العائم فوق التطبيقات (Android Native Overlay)
class OverlayBridge {
  OverlayBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.abdoehany.noor_islamic_app/overlay');

  static bool get _supported => !kIsWeb && Platform.isAndroid;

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

  static Future<void> scheduleOverlayAlerts({
    required bool enabled,
    required int intervalMinutes,
    required bool quietEnabled,
    required int quietStart,
    required int quietEnd,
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
        'dhikrs': dhikrs,
      });
    } catch (_) {}
  }
}
