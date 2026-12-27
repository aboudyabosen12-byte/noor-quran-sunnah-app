import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// جسر الاتصال مع محرك الأذان التلقائي في Android (AlarmManager.setAlarmClock + AzanPlaybackService)
class AzanBridge {
  AzanBridge._() {
    if (_supported) {
      _channel.setMethodCallHandler(_handleCall);
    }
  }

  static final AzanBridge instance = AzanBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.abdoehany.noor_islamic_app/azan');

  final StreamController<bool> _azanPlayingCtrl =
      StreamController<bool>.broadcast();
  Stream<bool> get azanPlayingStream => _azanPlayingCtrl.stream;

  bool get _supported => !kIsWeb && Platform.isAndroid;

  Future<dynamic> _handleCall(MethodCall call) async {
    if (call.method == 'onAzanState') {
      final args = call.arguments as Map<dynamic, dynamic>?;
      final playing = (args?['playing'] as bool?) ?? false;
      _azanPlayingCtrl.add(playing);
    }
  }

  Future<void> scheduleAzans({
    required bool masterEnabled,
    required String defaultRaw,
    required String defaultMuezzinName,
    required bool respectSilent,
    required bool fajrGradual,
    required bool vibrate,
    required bool showScreen,
    required List<Map<String, dynamic>> alarms,
  }) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('scheduleAzans', {
        'masterEnabled': masterEnabled,
        'defaultRaw': defaultRaw,
        'defaultMuezzinName': defaultMuezzinName,
        'respectSilent': respectSilent,
        'fajrGradual': fajrGradual,
        'vibrate': vibrate,
        'showScreen': showScreen,
        'scheduleJson': jsonEncode(alarms),
      });
    } catch (_) {}
  }

  Future<void> previewAzan({
    required String rawName,
    String? customPath,
    required String muezzinName,
    required String prayerName,
    String prayerKey = 'dhuhr',
    bool openScreen = false,
    String mode = 'full',
  }) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('previewAzan', {
        'rawName': rawName,
        'customPath': customPath,
        'muezzinName': muezzinName,
        'prayerName': prayerName,
        'prayerKey': prayerKey,
        'openScreen': openScreen,
        'mode': mode,
      });
    } catch (_) {}
  }

  Future<void> stopAzan() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('stopAzan');
    } catch (_) {}
  }
}
