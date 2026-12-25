import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/tasbihat_data.dart';
import '../../models/dhikr_model.dart';
import '../../models/surah_model.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'notification_service.dart';

/// وحدة التحكم المركزية في حالة وإعدادات التطبيق بالكامل
class SettingsController extends ChangeNotifier {
  SharedPreferences? _prefs;

  // المظهر والخطوط
  AppPalette palette = AppPalette.emeraldGold;
  ThemeMode themeMode = ThemeMode.light;
  double quranFontSize = 26;
  double generalFontSize = 18;

  // القرآن والتفسير
  String defaultReciterId = AppConstants.reciters.first.id;
  String defaultTafsirId = AppConstants.tafsirEditions.first.id;
  int lastSurahNumber = 1;
  String lastSurahName = 'الفاتحة';
  int lastAyahNumber = 1;
  List<BookmarkModel> bookmarks = [];

  // المفضلات (أحاديث وأدعية)
  Set<String> favoriteHadithIds = {};
  Set<String> favoriteDuaIds = {};

  // المسبحة الذكية
  String activeTasbihId = TasbihatData.allTasbihat.first.id;
  int currentCount = 0;
  int targetCount = 33;
  int todayTotal = 0;
  int lifetimeTotal = 0;
  bool autoAdvanceTasbih = true;
  bool misbahaHaptics = true;
  String _lastStatsDate = '';
  List<TasbihItem> customTasbihat = [];

  // محرك تنبيهات الأذكار على الشاشة
  bool notificationsEnabled = true;
  int notificationIntervalMinutes = 15;
  List<String> notificationGroups = [
    'تسبيح',
    'استغفار',
    'صلاة على النبي',
    'أدعية',
  ];
  bool quietHoursEnabled = true;
  int quietStartHour = 23;
  int quietEndHour = 5;
  bool notificationSound = true;
  bool notificationVibrate = true;

  // المدينة الافتراضية لمواقيت الصلاة (مصر)
  String cityName = 'القاهرة، مصر';
  double latitude = 30.0444;
  double longitude = 31.2357;

  bool get isLoaded => _prefs != null;

  List<TasbihItem> get allTasbihat =>
      [...TasbihatData.allTasbihat, ...customTasbihat];

  TasbihItem get activeTasbih => allTasbihat.firstWhere(
        (t) => t.id == activeTasbihId,
        orElse: () => TasbihatData.allTasbihat.first,
      );

  ReciterInfo get activeReciter => AppConstants.reciters.firstWhere(
        (r) => r.id == defaultReciterId,
        orElse: () => AppConstants.reciters.first,
      );

  TafsirEdition get activeTafsir => AppConstants.tafsirEditions.firstWhere(
        (t) => t.id == defaultTafsirId,
        orElse: () => AppConstants.tafsirEditions.first,
      );

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;

    final paletteIdx = p.getInt('palette') ?? 0;
    palette = AppPalette.values[paletteIdx.clamp(0, AppPalette.values.length - 1)];

    final modeIdx = p.getInt('theme_mode') ?? ThemeMode.light.index;
    themeMode = ThemeMode.values[modeIdx.clamp(0, ThemeMode.values.length - 1)];

    quranFontSize = p.getDouble('quran_font_size') ?? 26;
    generalFontSize = p.getDouble('general_font_size') ?? 18;
    defaultReciterId = p.getString('default_reciter') ?? AppConstants.reciters.first.id;
    defaultTafsirId = p.getString('default_tafsir') ?? AppConstants.tafsirEditions.first.id;

    lastSurahNumber = p.getInt('last_surah') ?? 1;
    lastSurahName = p.getString('last_surah_name') ?? 'الفاتحة';
    lastAyahNumber = p.getInt('last_ayah') ?? 1;

    final rawBookmarks = p.getString('bookmarks');
    if (rawBookmarks != null && rawBookmarks.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBookmarks) as List<dynamic>;
        bookmarks = decoded
            .whereType<Map<String, dynamic>>()
            .map(BookmarkModel.fromJson)
            .toList();
      } catch (_) {}
    }

    favoriteHadithIds = (p.getStringList('fav_hadiths') ?? []).toSet();
    favoriteDuaIds = (p.getStringList('fav_duas') ?? []).toSet();

    activeTasbihId = p.getString('tasbih_id') ?? TasbihatData.allTasbihat.first.id;
    currentCount = p.getInt('tasbih_current') ?? 0;
    targetCount = p.getInt('tasbih_target') ?? 33;
    lifetimeTotal = p.getInt('tasbih_lifetime') ?? 0;
    autoAdvanceTasbih = p.getBool('tasbih_auto_advance') ?? true;
    misbahaHaptics = p.getBool('tasbih_haptics') ?? true;

    final todayKey = _todayKey();
    _lastStatsDate = p.getString('tasbih_stats_date') ?? todayKey;
    if (_lastStatsDate == todayKey) {
      todayTotal = p.getInt('tasbih_today') ?? 0;
    } else {
      todayTotal = 0;
      _lastStatsDate = todayKey;
      await p.setString('tasbih_stats_date', todayKey);
      await p.setInt('tasbih_today', 0);
    }

    final rawCustom = p.getString('custom_tasbihat');
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final list = jsonDecode(rawCustom) as List<dynamic>;
        customTasbihat = list
            .whereType<Map<String, dynamic>>()
            .map(TasbihItem.fromJson)
            .toList();
      } catch (_) {}
    }

    notificationsEnabled = p.getBool('notif_enabled') ?? true;
    notificationIntervalMinutes = p.getInt('notif_interval') ?? 15;
    notificationGroups = p.getStringList('notif_groups') ??
        ['تسبيح', 'استغفار', 'صلاة على النبي', 'أدعية'];
    quietHoursEnabled = p.getBool('notif_quiet_enabled') ?? true;
    quietStartHour = p.getInt('notif_quiet_start') ?? 23;
    quietEndHour = p.getInt('notif_quiet_end') ?? 5;
    notificationSound = p.getBool('notif_sound') ?? true;
    notificationVibrate = p.getBool('notif_vibrate') ?? true;

    cityName = p.getString('city_name') ?? 'القاهرة، مصر';
    latitude = p.getDouble('city_lat') ?? 30.0444;
    longitude = p.getDouble('city_lng') ?? 31.2357;

    notifyListeners();
    await _syncNotifications();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  // --- المظهر ---
  Future<void> setPalette(AppPalette value) async {
    palette = value;
    await _prefs?.setInt('palette', value.index);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) async {
    themeMode = value;
    await _prefs?.setInt('theme_mode', value.index);
    notifyListeners();
  }

  Future<void> setQuranFontSize(double value) async {
    quranFontSize = value.clamp(18, 42);
    await _prefs?.setDouble('quran_font_size', quranFontSize);
    notifyListeners();
  }

  Future<void> setGeneralFontSize(double value) async {
    generalFontSize = value.clamp(14, 28);
    await _prefs?.setDouble('general_font_size', generalFontSize);
    notifyListeners();
  }

  // --- القرآن والتفسير ---
  Future<void> setReciter(String reciterId) async {
    defaultReciterId = reciterId;
    await _prefs?.setString('default_reciter', reciterId);
    notifyListeners();
  }

  Future<void> setDefaultTafsir(String tafsirId) async {
    defaultTafsirId = tafsirId;
    await _prefs?.setString('default_tafsir', tafsirId);
    notifyListeners();
  }

  Future<void> saveLastRead(int surah, String surahName, int ayah) async {
    lastSurahNumber = surah;
    lastSurahName = surahName;
    lastAyahNumber = ayah;
    await _prefs?.setInt('last_surah', surah);
    await _prefs?.setString('last_surah_name', surahName);
    await _prefs?.setInt('last_ayah', ayah);
    notifyListeners();
  }

  bool isBookmarked(int surah, int ayah) =>
      bookmarks.any((b) => b.id == '$surah:$ayah');

  Future<void> toggleBookmark({
    required int surahNumber,
    required String surahName,
    required int ayahNumber,
    required String ayahPreview,
  }) async {
    final id = '$surahNumber:$ayahNumber';
    if (bookmarks.any((b) => b.id == id)) {
      bookmarks.removeWhere((b) => b.id == id);
    } else {
      bookmarks.insert(
        0,
        BookmarkModel(
          id: id,
          surahNumber: surahNumber,
          surahName: surahName,
          ayahNumber: ayahNumber,
          ayahPreview: ayahPreview,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _prefs?.setString(
      'bookmarks',
      jsonEncode(bookmarks.map((b) => b.toJson()).toList()),
    );
    notifyListeners();
  }

  // --- المفضلات ---
  Future<void> toggleFavoriteHadith(String id) async {
    if (favoriteHadithIds.contains(id)) {
      favoriteHadithIds.remove(id);
    } else {
      favoriteHadithIds.add(id);
    }
    await _prefs?.setStringList('fav_hadiths', favoriteHadithIds.toList());
    notifyListeners();
  }

  Future<void> toggleFavoriteDua(String id) async {
    if (favoriteDuaIds.contains(id)) {
      favoriteDuaIds.remove(id);
    } else {
      favoriteDuaIds.add(id);
    }
    await _prefs?.setStringList('fav_duas', favoriteDuaIds.toList());
    notifyListeners();
  }

  // --- المسبحة الذكية ---
  /// ترجع true إذا اكتملت الدورة الحالية
  Future<bool> incrementTasbih() async {
    final today = _todayKey();
    if (_lastStatsDate != today) {
      todayTotal = 0;
      _lastStatsDate = today;
      await _prefs?.setString('tasbih_stats_date', today);
    }

    currentCount++;
    todayTotal++;
    lifetimeTotal++;

    var completed = false;
    if (targetCount > 0 && currentCount >= targetCount) {
      completed = true;
      if (autoAdvanceTasbih) {
        currentCount = 0;
        final list = allTasbihat;
        final idx = list.indexWhere((t) => t.id == activeTasbihId);
        final next = list[(idx + 1) % list.length];
        activeTasbihId = next.id;
        targetCount = next.defaultTarget;
        await _prefs?.setString('tasbih_id', activeTasbihId);
        await _prefs?.setInt('tasbih_target', targetCount);
      }
    }

    await _prefs?.setInt('tasbih_current', currentCount);
    await _prefs?.setInt('tasbih_today', todayTotal);
    await _prefs?.setInt('tasbih_lifetime', lifetimeTotal);
    notifyListeners();
    return completed;
  }

  Future<void> selectTasbih(TasbihItem item) async {
    activeTasbihId = item.id;
    currentCount = 0;
    targetCount = item.defaultTarget;
    await _prefs?.setString('tasbih_id', activeTasbihId);
    await _prefs?.setInt('tasbih_current', 0);
    await _prefs?.setInt('tasbih_target', targetCount);
    notifyListeners();
  }

  Future<void> setTargetCount(int value) async {
    targetCount = value;
    await _prefs?.setInt('tasbih_target', value);
    notifyListeners();
  }

  Future<void> setAutoAdvanceTasbih(bool value) async {
    autoAdvanceTasbih = value;
    await _prefs?.setBool('tasbih_auto_advance', value);
    notifyListeners();
  }

  Future<void> setMisbahaHaptics(bool value) async {
    misbahaHaptics = value;
    await _prefs?.setBool('tasbih_haptics', value);
    notifyListeners();
  }

  Future<void> resetCurrentTasbih() async {
    currentCount = 0;
    await _prefs?.setInt('tasbih_current', 0);
    notifyListeners();
  }

  Future<void> addCustomTasbih(String text, int target, String virtue) async {
    final item = TasbihItem(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      text: text.trim(),
      virtue: virtue.trim().isEmpty ? 'ذكر مخصص أضفته بنفسك' : virtue.trim(),
      defaultTarget: target,
      group: 'مخصص',
      isCustom: true,
    );
    customTasbihat.add(item);
    await _prefs?.setString(
      'custom_tasbihat',
      jsonEncode(customTasbihat.map((e) => e.toJson()).toList()),
    );
    await selectTasbih(item);
  }

  Future<void> deleteCustomTasbih(String id) async {
    customTasbihat.removeWhere((e) => e.id == id);
    await _prefs?.setString(
      'custom_tasbihat',
      jsonEncode(customTasbihat.map((e) => e.toJson()).toList()),
    );
    if (activeTasbihId == id) {
      await selectTasbih(TasbihatData.allTasbihat.first);
    } else {
      notifyListeners();
    }
  }

  // --- تنبيهات الأذكار ---
  Future<void> updateNotificationSettings({
    bool? enabled,
    int? intervalMinutes,
    List<String>? groups,
    bool? quietEnabled,
    int? quietStart,
    int? quietEnd,
    bool? sound,
    bool? vibrate,
  }) async {
    if (enabled != null) {
      notificationsEnabled = enabled;
      await _prefs?.setBool('notif_enabled', enabled);
      if (enabled) {
        await NotificationService.instance.requestPermissions();
      }
    }
    if (intervalMinutes != null) {
      notificationIntervalMinutes = intervalMinutes;
      await _prefs?.setInt('notif_interval', intervalMinutes);
    }
    if (groups != null) {
      notificationGroups = List<String>.from(groups);
      await _prefs?.setStringList('notif_groups', notificationGroups);
    }
    if (quietEnabled != null) {
      quietHoursEnabled = quietEnabled;
      await _prefs?.setBool('notif_quiet_enabled', quietEnabled);
    }
    if (quietStart != null) {
      quietStartHour = quietStart;
      await _prefs?.setInt('notif_quiet_start', quietStart);
    }
    if (quietEnd != null) {
      quietEndHour = quietEnd;
      await _prefs?.setInt('notif_quiet_end', quietEnd);
    }
    if (sound != null) {
      notificationSound = sound;
      await _prefs?.setBool('notif_sound', sound);
    }
    if (vibrate != null) {
      notificationVibrate = vibrate;
      await _prefs?.setBool('notif_vibrate', vibrate);
    }
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> _syncNotifications() async {
    await NotificationService.instance.rescheduleDhikrAlerts(
      enabled: notificationsEnabled,
      intervalMinutes: notificationIntervalMinutes,
      groups: notificationGroups,
      quietEnabled: quietHoursEnabled,
      quietStartHour: quietStartHour,
      quietEndHour: quietEndHour,
      sound: notificationSound,
      vibrate: notificationVibrate,
    );
  }

  Future<void> setCity(String name, double lat, double lng) async {
    cityName = name;
    latitude = lat;
    longitude = lng;
    await _prefs?.setString('city_name', name);
    await _prefs?.setDouble('city_lat', lat);
    await _prefs?.setDouble('city_lng', lng);
    notifyListeners();
  }
}
