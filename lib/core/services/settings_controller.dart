import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/tasbihat_data.dart';
import '../../models/dhikr_model.dart';
import '../../models/surah_model.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../theme/mushaf_style.dart';
import 'azan_bridge.dart';
import 'azan_catalog.dart';
import 'notification_service.dart';
import 'prayer_times_service.dart';

/// وحدة التحكم المركزية في حالة وإعدادات التطبيق بالكامل (الإصدار 7.0)
class SettingsController extends ChangeNotifier {
  SharedPreferences? _prefs;

  // المظهر العام والخطوط
  AppPalette palette = AppPalette.emeraldGold;
  ThemeMode themeMode = ThemeMode.light;
  double quranFontSize = 20.0;
  double generalFontSize = 18;

  // تخصيص المصحف المطبوع الموحد (البرواز، الأرضية، اتجاه التقليب، الخط)
  String mushafFrameId = MushafThemes.frameStyles.first.id;
  String mushafPaperId = MushafThemes.paperStyles.first.id;
  MushafScrollMode mushafScrollMode = MushafScrollMode.horizontal;
  String mushafFontFamily = 'UthmanicHafs';
  int lastMushafPage = 1;

  // ختمة القرآن الكريم
  int khatmahTargetDays = 30;
  int khatmahCurrentPage = 1;
  DateTime? khatmahStartDate;

  // سجل البحث الأخير في القرآن
  List<String> recentQuranSearches = [];

  // القرآن والتفسير والقارئ
  String defaultReciterId = AppConstants.reciters.first.id;
  String defaultReciterName = AppConstants.reciters.first.name;
  String defaultReciterStyle = AppConstants.reciters.first.style;
  String defaultReciterServer = AppConstants.reciters.first.server;
  String defaultTafsirId = AppConstants.tafsirEditions.first.id;
  int lastSurahNumber = 1;
  String lastSurahName = 'الفاتحة';
  int lastAyahNumber = 1;
  List<BookmarkModel> bookmarks = [];

  // المفضلات (أحاديث وأدعية) وتقدم الأذكار اليومي
  Set<String> favoriteHadithIds = {};
  Set<String> favoriteDuaIds = {};
  Set<String> completedAdhkarToday = {};
  String _adhkarDate = '';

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
  bool lockScreenDhikrEnabled = true;
  bool dhikrAlsoShowNotification = true;
  String dhikrToneId = 'breeze';
  String dhikrOverlayStyle = 'emerald';
  String dhikrOverlayPosition = 'top';
  int dhikrOverlayDurationSec = 14;
  String dhikrOverlayFontSize = 'medium';

  // محرك المؤذن الكامل وأصوات الأذان
  bool azanEnabled = true;
  String defaultMuezzinId = 'abdelbaset';
  String fajrMuezzinId = 'fajr_makkah';
  bool preAzanEnabled = true;
  int preAzanMinutes = 10;
  bool respectSilentMode = false;
  bool fajrGradualVolume = true;
  bool azanVibrate = true;
  bool azanShowScreen = true;
  Map<String, String> prayerAzanModes = {
    'fajr': 'full',
    'dhuhr': 'full',
    'asr': 'full',
    'maghrib': 'full',
    'isha': 'full',
  };

  // تتبّع الصلوات اليومية وسلسلة الالتزام (Streak)
  Set<String> prayedToday = {};
  int salahStreak = 0;
  String _salahDate = '';

  // المدينة الافتراضية لمواقيت الصلاة (الهيئة المصرية العامة للمساحة)
  String cityName = 'القاهرة، مصر';
  double latitude = 30.0444;
  double longitude = 31.2357;
  double utcOffsetHours = 2.0;
  bool useDeviceTimezone = true;
  int hijriAdjustDays = 0;

  bool get isLoaded => _prefs != null;

  MushafFrameStyle get activeMushafFrame =>
      MushafThemes.frameById(mushafFrameId);

  MushafPaperStyle get activeMushafPaper =>
      MushafThemes.paperById(mushafPaperId);

  List<TasbihItem> get allTasbihat =>
      [...TasbihatData.allTasbihat, ...customTasbihat];

  TasbihItem get activeTasbih => allTasbihat.firstWhere(
        (t) => t.id == activeTasbihId,
        orElse: () => TasbihatData.allTasbihat.first,
      );

  ReciterInfo get activeReciter => ReciterInfo(
        id: defaultReciterId,
        name: defaultReciterName,
        style: defaultReciterStyle,
        server: defaultReciterServer,
      );

  TafsirEdition get activeTafsir => AppConstants.tafsirEditions.firstWhere(
        (t) => t.id == defaultTafsirId,
        orElse: () => AppConstants.tafsirEditions.first,
      );

  int get khatmahDailyPages => (604 / khatmahTargetDays).ceil();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;

    final paletteIdx = p.getInt('palette') ?? 0;
    palette =
        AppPalette.values[paletteIdx.clamp(0, AppPalette.values.length - 1)];

    final modeIdx = p.getInt('theme_mode') ?? ThemeMode.light.index;
    themeMode = ThemeMode.values[modeIdx.clamp(0, ThemeMode.values.length - 1)];

    quranFontSize = (p.getDouble('quran_font_size') ?? 20.0).clamp(17.0, 36.0);
    generalFontSize = p.getDouble('general_font_size') ?? 18;

    // تخصيص المصحف
    mushafFrameId =
        p.getString('mushaf_frame_id') ?? MushafThemes.frameStyles.first.id;
    mushafPaperId =
        p.getString('mushaf_paper_id') ?? MushafThemes.paperStyles.first.id;
    final scrollIdx = p.getInt('mushaf_scroll_mode') ?? 0;
    mushafScrollMode = MushafScrollMode
        .values[scrollIdx.clamp(0, MushafScrollMode.values.length - 1)];
    if (quranFontSize > 22.0) {
      mushafScrollMode = MushafScrollMode.vertical;
    }
    // تثبيت خط مصحف المدينة الرسمي QCF4 دائماً
    mushafFontFamily = 'UthmanicHafs';
    lastMushafPage = (p.getInt('last_mushaf_page') ?? 1).clamp(1, 604);

    // الختمة
    khatmahTargetDays = p.getInt('khatmah_target_days') ?? 30;
    khatmahCurrentPage = (p.getInt('khatmah_current_page') ?? lastMushafPage)
        .clamp(1, 604);
    final startStr = p.getString('khatmah_start_date');
    khatmahStartDate =
        startStr != null ? DateTime.tryParse(startStr) : null;

    recentQuranSearches = p.getStringList('recent_quran_searches') ?? [];

    defaultReciterId =
        p.getString('default_reciter') ?? AppConstants.reciters.first.id;
    defaultReciterName =
        p.getString('default_reciter_name') ?? AppConstants.reciters.first.name;
    defaultReciterStyle =
        p.getString('default_reciter_style') ?? AppConstants.reciters.first.style;
    final savedServer = p.getString('default_reciter_server') ?? '';
    defaultReciterServer = savedServer.startsWith('https://')
        ? savedServer
        : AppConstants.reciters.first.server;
    defaultTafsirId =
        p.getString('default_tafsir') ?? AppConstants.tafsirEditions.first.id;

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

    final todayKey = _todayKey();
    _adhkarDate = p.getString('adhkar_date') ?? todayKey;
    if (_adhkarDate == todayKey) {
      completedAdhkarToday =
          (p.getStringList('completed_adhkar_today') ?? []).toSet();
    } else {
      completedAdhkarToday = {};
      _adhkarDate = todayKey;
      await p.setString('adhkar_date', todayKey);
      await p.setStringList('completed_adhkar_today', []);
    }

    activeTasbihId =
        p.getString('tasbih_id') ?? TasbihatData.allTasbihat.first.id;
    currentCount = p.getInt('tasbih_current') ?? 0;
    targetCount = p.getInt('tasbih_target') ?? 33;
    lifetimeTotal = p.getInt('tasbih_lifetime') ?? 0;
    autoAdvanceTasbih = p.getBool('tasbih_auto_advance') ?? true;
    misbahaHaptics = p.getBool('tasbih_haptics') ?? true;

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
    lockScreenDhikrEnabled = p.getBool('notif_lock_screen') ?? true;
    dhikrAlsoShowNotification = p.getBool('notif_also_notify') ?? true;
    dhikrToneId = p.getString('notif_tone_id') ?? 'breeze';
    dhikrOverlayStyle = p.getString('notif_overlay_style') ?? 'emerald';
    dhikrOverlayPosition = p.getString('notif_overlay_position') ?? 'top';
    dhikrOverlayDurationSec = (p.getInt('notif_overlay_duration_sec') ?? 14).clamp(6, 40);
    dhikrOverlayFontSize = p.getString('notif_overlay_font_size') ?? 'medium';

    // المؤذن
    azanEnabled = p.getBool('azan_enabled') ?? true;
    defaultMuezzinId = p.getString('azan_default_muezzin') ?? 'abdelbaset';
    fajrMuezzinId = p.getString('azan_fajr_muezzin') ?? 'fajr_makkah';
    preAzanEnabled = p.getBool('azan_pre_enabled') ?? true;
    preAzanMinutes = (p.getInt('azan_pre_minutes') ?? 10).clamp(5, 30);
    respectSilentMode = p.getBool('azan_respect_silent') ?? false;
    fajrGradualVolume = p.getBool('azan_fajr_gradual') ?? true;
    azanVibrate = p.getBool('azan_vibrate') ?? true;
    azanShowScreen = p.getBool('azan_show_screen') ?? true;
    final rawModes = p.getString('azan_prayer_modes');
    if (rawModes != null && rawModes.isNotEmpty) {
      try {
        final m = jsonDecode(rawModes) as Map<String, dynamic>;
        prayerAzanModes = m.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }

    // تتبع الصلوات اليومية
    salahStreak = p.getInt('salah_streak') ?? 0;
    _salahDate = p.getString('salah_date') ?? todayKey;
    if (_salahDate == todayKey) {
      prayedToday = (p.getStringList('prayed_today') ?? []).toSet();
    } else {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
      if (_salahDate != yKey) {
        salahStreak = 0;
        await p.setInt('salah_streak', 0);
      }
      prayedToday = {};
      _salahDate = todayKey;
      await p.setString('salah_date', todayKey);
      await p.setStringList('prayed_today', []);
    }

    cityName = p.getString('city_name') ?? 'القاهرة، مصر';
    latitude = p.getDouble('city_lat') ?? 30.0444;
    longitude = p.getDouble('city_lng') ?? 31.2357;
    utcOffsetHours = p.getDouble('city_utc_offset') ?? 2.0;
    useDeviceTimezone = p.getBool('use_device_timezone') ?? true;
    hijriAdjustDays = (p.getInt('hijri_adjust_days') ?? 0).clamp(-2, 2);

    notifyListeners();
    await _syncNotifications();
    await syncAzanSchedule();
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
    quranFontSize = value.clamp(17, 36);
    await _prefs?.setDouble('quran_font_size', quranFontSize);
    // عند تكبير الخط فوق المقاس القياسي يتحول العرض تلقائياً للطولي لوضوح أكبر بدون تصغير
    if (quranFontSize > 22 && mushafScrollMode != MushafScrollMode.vertical) {
      mushafScrollMode = MushafScrollMode.vertical;
      await _prefs?.setInt('mushaf_scroll_mode', mushafScrollMode.index);
    }
    notifyListeners();
  }

  Future<void> setGeneralFontSize(double value) async {
    generalFontSize = value.clamp(14, 28);
    await _prefs?.setDouble('general_font_size', generalFontSize);
    notifyListeners();
  }

  // --- تخصيص المصحف ---
  Future<void> setMushafFrame(String id) async {
    mushafFrameId = id;
    await _prefs?.setString('mushaf_frame_id', id);
    notifyListeners();
  }

  Future<void> setMushafPaper(String id) async {
    mushafPaperId = id;
    await _prefs?.setString('mushaf_paper_id', id);
    notifyListeners();
  }

  Future<void> setMushafScrollMode(MushafScrollMode mode) async {
    mushafScrollMode = mode;
    await _prefs?.setInt('mushaf_scroll_mode', mode.index);
    notifyListeners();
  }

  Future<void> setMushafFontFamily(String family) async {
    // تثبيت خط مصحف المدينة الرسمي QCF4 فقط بناءً على طلب المستخدم
    mushafFontFamily = 'UthmanicHafs';
    await _prefs?.setString('mushaf_font_family', mushafFontFamily);
    notifyListeners();
  }

  Future<void> setReciterInfo(ReciterInfo reciter) async {
    defaultReciterId = reciter.id;
    defaultReciterName = reciter.name;
    defaultReciterStyle = reciter.style;
    defaultReciterServer = reciter.server;
    await _prefs?.setString('default_reciter', reciter.id);
    await _prefs?.setString('default_reciter_name', reciter.name);
    await _prefs?.setString('default_reciter_style', reciter.style);
    await _prefs?.setString('default_reciter_server', reciter.server);
    notifyListeners();
  }

  Future<void> saveLastMushafPage(int page, {String? surahName, int? surahNumber, int? ayahNumber}) async {
    lastMushafPage = page.clamp(1, 604);
    await _prefs?.setInt('last_mushaf_page', lastMushafPage);
    if (surahName != null) {
      lastSurahName = surahName;
      await _prefs?.setString('last_surah_name', surahName);
    }
    if (surahNumber != null) {
      lastSurahNumber = surahNumber;
      await _prefs?.setInt('last_surah', surahNumber);
    }
    if (ayahNumber != null) {
      lastAyahNumber = ayahNumber;
      await _prefs?.setInt('last_ayah', ayahNumber);
    }
    notifyListeners();
  }

  // --- ختمة القرآن ---
  Future<void> startKhatmah(int days) async {
    khatmahTargetDays = days;
    khatmahCurrentPage = 1;
    khatmahStartDate = DateTime.now();
    await _prefs?.setInt('khatmah_target_days', days);
    await _prefs?.setInt('khatmah_current_page', 1);
    await _prefs?.setString(
      'khatmah_start_date',
      khatmahStartDate!.toIso8601String(),
    );
    notifyListeners();
  }

  Future<void> updateKhatmahPage(int page) async {
    khatmahCurrentPage = page.clamp(1, 604);
    khatmahStartDate ??= DateTime.now();
    await _prefs?.setInt('khatmah_current_page', khatmahCurrentPage);
    await _prefs?.setString(
      'khatmah_start_date',
      khatmahStartDate!.toIso8601String(),
    );
    notifyListeners();
  }

  // --- سجل البحث في القرآن ---
  Future<void> addRecentQuranSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    recentQuranSearches.remove(q);
    recentQuranSearches.insert(0, q);
    if (recentQuranSearches.length > 10) {
      recentQuranSearches = recentQuranSearches.take(10).toList();
    }
    await _prefs?.setStringList('recent_quran_searches', recentQuranSearches);
    notifyListeners();
  }

  Future<void> clearRecentQuranSearches() async {
    recentQuranSearches.clear();
    await _prefs?.setStringList('recent_quran_searches', []);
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

  // --- المفضلات وتقدم الأذكار اليومي ---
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

  Future<void> markAdhkarCompletedToday(String categoryId) async {
    final today = _todayKey();
    if (_adhkarDate != today) {
      completedAdhkarToday.clear();
      _adhkarDate = today;
      await _prefs?.setString('adhkar_date', today);
    }
    completedAdhkarToday.add(categoryId);
    await _prefs?.setStringList(
      'completed_adhkar_today',
      completedAdhkarToday.toList(),
    );
    notifyListeners();
  }

  // --- المسبحة الذكية ---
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

  // --- تنبيهات الأذكار العائمة والنغمات المخصصة ---
  Future<void> updateNotificationSettings({
    bool? enabled,
    int? intervalMinutes,
    List<String>? groups,
    bool? quietEnabled,
    int? quietStart,
    int? quietEnd,
    bool? sound,
    bool? vibrate,
    bool? lockScreenEnabled,
    bool? alsoShowNotification,
    String? toneId,
    String? overlayStyle,
    String? overlayPosition,
    int? overlayDurationSec,
    String? overlayFontSize,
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
    if (lockScreenEnabled != null) {
      lockScreenDhikrEnabled = lockScreenEnabled;
      await _prefs?.setBool('notif_lock_screen', lockScreenEnabled);
    }
    if (alsoShowNotification != null) {
      dhikrAlsoShowNotification = alsoShowNotification;
      await _prefs?.setBool('notif_also_notify', alsoShowNotification);
    }
    if (toneId != null) {
      dhikrToneId = toneId;
      await _prefs?.setString('notif_tone_id', toneId);
    }
    if (overlayStyle != null) {
      dhikrOverlayStyle = overlayStyle;
      await _prefs?.setString('notif_overlay_style', overlayStyle);
    }
    if (overlayPosition != null) {
      dhikrOverlayPosition = overlayPosition;
      await _prefs?.setString('notif_overlay_position', overlayPosition);
    }
    if (overlayDurationSec != null) {
      dhikrOverlayDurationSec = overlayDurationSec.clamp(6, 40);
      await _prefs?.setInt('notif_overlay_duration_sec', dhikrOverlayDurationSec);
    }
    if (overlayFontSize != null) {
      dhikrOverlayFontSize = overlayFontSize;
      await _prefs?.setString('notif_overlay_font_size', overlayFontSize);
    }
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> syncNotifications() => _syncNotifications();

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
      lockScreenEnabled: lockScreenDhikrEnabled,
      alsoShowNotification: dhikrAlsoShowNotification,
      toneId: dhikrToneId,
      overlayStyle: dhikrOverlayStyle,
      overlayPosition: dhikrOverlayPosition,
      overlayDurationSec: dhikrOverlayDurationSec,
      overlayFontSize: dhikrOverlayFontSize,
    );
  }

  // --- إعدادات المؤذن الكامل وجدولة الصلوات ---
  String modeForPrayer(String prayerKey) => prayerAzanModes[prayerKey] ?? 'full';

  Future<void> updateAzanSettings({
    bool? enabled,
    String? muezzinId,
    String? fajrVoiceId,
    bool? preEnabled,
    int? preMinutes,
    bool? respectSilent,
    bool? gradualFajr,
    bool? vibrate,
    bool? showScreen,
    String? prayerKeyMode,
    String? prayerModeValue,
  }) async {
    if (enabled != null) {
      azanEnabled = enabled;
      await _prefs?.setBool('azan_enabled', enabled);
    }
    if (muezzinId != null) {
      defaultMuezzinId = muezzinId;
      await _prefs?.setString('azan_default_muezzin', muezzinId);
    }
    if (fajrVoiceId != null) {
      fajrMuezzinId = fajrVoiceId;
      await _prefs?.setString('azan_fajr_muezzin', fajrVoiceId);
    }
    if (preEnabled != null) {
      preAzanEnabled = preEnabled;
      await _prefs?.setBool('azan_pre_enabled', preEnabled);
    }
    if (preMinutes != null) {
      preAzanMinutes = preMinutes.clamp(5, 30);
      await _prefs?.setInt('azan_pre_minutes', preAzanMinutes);
    }
    if (respectSilent != null) {
      respectSilentMode = respectSilent;
      await _prefs?.setBool('azan_respect_silent', respectSilent);
    }
    if (gradualFajr != null) {
      fajrGradualVolume = gradualFajr;
      await _prefs?.setBool('azan_fajr_gradual', gradualFajr);
    }
    if (vibrate != null) {
      azanVibrate = vibrate;
      await _prefs?.setBool('azan_vibrate', vibrate);
    }
    if (showScreen != null) {
      azanShowScreen = showScreen;
      await _prefs?.setBool('azan_show_screen', showScreen);
    }
    if (prayerKeyMode != null && prayerModeValue != null) {
      prayerAzanModes = Map<String, String>.from(prayerAzanModes)
        ..[prayerKeyMode] = prayerModeValue;
      await _prefs?.setString('azan_prayer_modes', jsonEncode(prayerAzanModes));
    }
    notifyListeners();
    await syncAzanSchedule();
  }

  Future<void> syncAzanSchedule() async {
    final defaultVoice = AzanCatalog.byId(defaultMuezzinId);
    final fajrVoice = AzanCatalog.byId(fajrMuezzinId);
    final defaultCustomPath = defaultVoice.isBundled
        ? null
        : await AzanCatalog.localFilePathFor(defaultVoice.id);
    final fajrCustomPath = fajrVoice.isBundled
        ? null
        : await AzanCatalog.localFilePathFor(fajrVoice.id);

    final now = DateTime.now();
    final alarms = <Map<String, dynamic>>[];

    // نجدول صلوات اليوم واليومين القادمين لضمان عدم تفويت أي أذان أبداً
    for (var dayOffset = 0; dayOffset < 3; dayOffset++) {
      final date = DateTime(now.year, now.month, now.day + dayOffset);
      final entries = PrayerTimesService.calculate(
        date: date,
        latitude: latitude,
        longitude: longitude,
        utcOffset: useDeviceTimezone ? null : utcOffsetHours,
      );
      for (final p in entries) {
        if (p.key == 'sunrise') continue;
        final mode = modeForPrayer(p.key);
        if (mode == 'silent') continue;

        final isFajr = p.key == 'fajr';
        final voice = isFajr ? fajrVoice : defaultVoice;
        final customPath = isFajr ? fajrCustomPath : defaultCustomPath;
        final h12 = p.time.hour == 0
            ? 12
            : (p.time.hour > 12 ? p.time.hour - 12 : p.time.hour);
        final suffix = p.time.hour >= 12 ? 'م' : 'ص';
        final timeStr =
            '${AppConstants.toArabicDigits(h12)}:${AppConstants.toArabicDigits(p.time.minute.toString().padLeft(2, '0'))} $suffix';

        if (p.time.isAfter(now)) {
          alarms.add({
            'kind': 'azan',
            'triggerMs': p.time.millisecondsSinceEpoch,
            'prayerKey': p.key,
            'prayerName': p.name,
            'prayerTime': timeStr,
            'cityName': cityName,
            'muezzinName': voice.name,
            'rawName': voice.rawName,
            'customPath': customPath ?? '',
            'mode': mode,
          });
        }

        if (preAzanEnabled) {
          final preTime = p.time.subtract(Duration(minutes: preAzanMinutes));
          if (preTime.isAfter(now)) {
            alarms.add({
              'kind': 'pre_azan',
              'triggerMs': preTime.millisecondsSinceEpoch,
              'prayerKey': p.key,
              'prayerName': p.name,
              'prayerTime': timeStr,
              'cityName': cityName,
              'preMinutes': preAzanMinutes,
            });
          }
        }
      }
    }

    await AzanBridge.instance.scheduleAzans(
      masterEnabled: azanEnabled,
      defaultRaw: defaultVoice.rawName,
      defaultMuezzinName: defaultVoice.name,
      respectSilent: respectSilentMode,
      fajrGradual: fajrGradualVolume,
      vibrate: azanVibrate,
      showScreen: azanShowScreen,
      alarms: alarms,
    );
  }

  // --- تتبّع الصلوات اليومية وسلسلة الالتزام ---
  Future<void> togglePrayedToday(String prayerKey) async {
    final today = _todayKey();
    if (_salahDate != today) {
      prayedToday.clear();
      _salahDate = today;
      await _prefs?.setString('salah_date', today);
    }
    final wasFull = prayedToday.length == 5;
    if (prayedToday.contains(prayerKey)) {
      prayedToday.remove(prayerKey);
    } else {
      prayedToday.add(prayerKey);
    }
    if (!wasFull && prayedToday.length == 5) {
      salahStreak++;
      await _prefs?.setInt('salah_streak', salahStreak);
    }
    await _prefs?.setStringList('prayed_today', prayedToday.toList());
    notifyListeners();
  }

  Future<void> setCity(
    String name,
    double lat,
    double lng,
    double utcOffset,
  ) async {
    cityName = name;
    latitude = lat;
    longitude = lng;
    utcOffsetHours = utcOffset;
    await _prefs?.setString('city_name', name);
    await _prefs?.setDouble('city_lat', lat);
    await _prefs?.setDouble('city_lng', lng);
    await _prefs?.setDouble('city_utc_offset', utcOffset);
    notifyListeners();
    await syncAzanSchedule();
  }

  Future<void> setUseDeviceTimezone(bool value) async {
    useDeviceTimezone = value;
    await _prefs?.setBool('use_device_timezone', value);
    notifyListeners();
    await syncAzanSchedule();
  }

  Future<void> setHijriAdjustDays(int days) async {
    hijriAdjustDays = days.clamp(-2, 2);
    await _prefs?.setInt('hijri_adjust_days', hijriAdjustDays);
    notifyListeners();
  }
}
