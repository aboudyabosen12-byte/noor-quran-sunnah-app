import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_islamic_app/core/constants/app_constants.dart';
import 'package:noor_islamic_app/core/services/azan_catalog.dart';
import 'package:noor_islamic_app/core/services/hijri_date_service.dart';
import 'package:noor_islamic_app/core/services/islamic_api_service.dart';
import 'package:noor_islamic_app/core/services/notification_service.dart';
import 'package:noor_islamic_app/core/services/prayer_times_service.dart';
import 'package:noor_islamic_app/core/services/qcf4_service.dart';
import 'package:noor_islamic_app/core/services/radio_service.dart';
import 'package:noor_islamic_app/core/services/settings_controller.dart';
import 'package:noor_islamic_app/core/theme/mushaf_style.dart';
import 'package:noor_islamic_app/core/utils/arabic_text_utils.dart';
import 'package:noor_islamic_app/data/adhkar_data.dart';
import 'package:noor_islamic_app/data/asma_allah_data.dart';
import 'package:noor_islamic_app/data/bundled_hadith_data.dart';
import 'package:noor_islamic_app/data/ruqyah_data.dart';
import 'package:noor_islamic_app/data/tasbihat_data.dart';
import 'package:noor_islamic_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    NotificationService.instance.cancelInAppTimer();
  });

  test('Arabic digits, HTML stripping, and search normalizer work accurately', () {
    expect(AppConstants.toArabicDigits(604), '٦٠٤');
    expect(
      AppConstants.removeHtmlTags('<p>بسم <b>الله</b></p><p>الرحمن</p>'),
      'بسم الله\n\nالرحمن',
    );
    expect(
      ArabicTextUtils.normalize('ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ'),
      'الحمد لله رب العلمين',
    );
    expect(
      ArabicTextUtils.normalize('الصَّلَاةُ وَالزَّكَاةُ'),
      'الصلاه والزكاه',
    );
    expect(
      ArabicTextUtils.countOccurrences('الله رب الله العليم', 'الله'),
      2,
    );
    expect(ArabicTextUtils.juzTitle(15), 'الجزء الخامس عشر');
  });

  test('Developer info and v7.1.0 version match', () {
    expect(AppConstants.developerName, 'عبده هانى');
    expect(AppConstants.developerPhone, '01003454792');
    expect(AppConstants.appVersion, '7.1.0');
  });

  test('Verified MP3Quran catalog contains 200+ complete 114-surah reciters', () async {
    final reciters = await IslamicApiService.instance.loadAllReciters();
    expect(reciters.length, greaterThanOrEqualTo(200));
    expect(reciters.first.surahUrl(1).endsWith('/001.mp3'), isTrue);
    expect(reciters.first.surahUrl(114).endsWith('/114.mp3'), isTrue);
  });

  test('Official King Fahd Complex QCF4 1441H covers all 604 pages accurately', () async {
    final pages = await Qcf4Service.instance.loadAllPages();
    expect(pages.length, 604);

    final p293 = pages[293]!;
    expect(p293.lines.length, 15);
    expect(p293.surahs.map((s) => s.id).toList(), [17, 18]);

    final p593 = pages[593]!;
    expect(p593.lines.length, 15);
    expect(p593.surahs.map((s) => s.id).toList(), [88, 89]);

    final p604 = pages[604]!;
    expect(p604.lines.length, 15);
    expect(p604.surahs.map((s) => s.id).toList(), [112, 113, 114]);
  });

  test('Expanded Adhkar encyclopedia has 14 complete categories with zero truncated items', () {
    expect(AdhkarData.categories.length, greaterThanOrEqualTo(14));
    final totalItems = AdhkarData.categories.fold<int>(0, (sum, c) => sum + c.items.length);
    expect(totalItems, greaterThanOrEqualTo(100));
    for (final cat in AdhkarData.categories) {
      for (final item in cat.items) {
        expect(item.text.contains('...'), isFalse, reason: 'Truncated item: ${item.id}');
      }
    }
    expect(TasbihatData.allTasbihat.length, greaterThanOrEqualTo(35));
    expect(RuqyahData.quranRuqyah.isNotEmpty, isTrue);
    expect(RuqyahData.sunnahRuqyah.isNotEmpty, isTrue);
    expect(BundledHadithData.featuredExplained.length, greaterThanOrEqualTo(10));
    expect(AsmaAllahData.names.length, 99);
    expect(MushafThemes.frameStyles.length, greaterThanOrEqualTo(7));
    expect(MushafThemes.paperStyles.length, greaterThanOrEqualTo(7));
  });

  test('Prayer times match Egyptian General Authority of Survey for Cairo Dec 25 2026', () {
    final list = PrayerTimesService.calculate(
      date: DateTime(2026, 12, 25),
      latitude: 30.0444,
      longitude: 31.2357,
      utcOffset: 2.0,
    );
    expect(list.length, 6);
    String hhmm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    expect(hhmm(list[0].time), '05:16'); // الفجر
    expect(hhmm(list[1].time), '06:49'); // الشروق
    expect(hhmm(list[2].time), '11:55'); // الظهر
    expect(hhmm(list[3].time), '14:43'); // العصر (تم إصلاح الخطأ!)
    expect(hhmm(list[4].time), '17:01'); // المغرب
    expect(hhmm(list[5].time), '18:24'); // العشاء

    // التحقق من الترتيب الزمني الصحيح
    for (var i = 1; i < list.length; i++) {
      expect(list[i].time.isAfter(list[i - 1].time), isTrue);
    }

    // زاوية القبلة من القاهرة ~136° (جنوب شرق)
    final qibla = PrayerTimesService.qiblaBearing(30.0444, 31.2357);
    expect(qibla, inInclusiveRange(134, 138));
    expect(PrayerTimesService.cities.length, greaterThanOrEqualTo(35));
  });

  test('Hijri date matches official 16 Rajab 1448 AH for December 25 2026', () {
    final h = HijriDateService.fromGregorian(DateTime(2026, 12, 25));
    expect(h.year, 1448);
    expect(h.month, 7);
    expect(h.day, 16);
    expect(h.formatArabic(), 'الجمعة، ١٦ رجب ١٤٤٨ هـ');
    expect(
      HijriDate.formatGregorianArabic(DateTime(2026, 12, 25)),
      'الجمعة، ٢٥ ديسمبر ٢٠٢٦ م',
    );
  });

  test('Offline Quran maps all 604 pages including page 293 (Al-Isra + Al-Kahf)', () async {
    final surahs = await IslamicApiService.instance.loadAllSurahs();
    expect(surahs.length, 114);
    expect(surahs.fold<int>(0, (sum, s) => sum + s.ayahCount), 6236);

    final pages = <int>{};
    final page293Surahs = <int>{};
    for (final s in surahs) {
      for (final a in s.ayahs) {
        pages.add(a.page);
        if (a.page == 293) page293Surahs.add(s.number);
      }
    }
    expect(pages.length, 604);
    expect(page293Surahs, containsAll([17, 18]));
  });

  test('SettingsController persists Mushaf frame, paper, scroll mode, and Khatmah', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();

    await controller.setMushafFrame('sand_gold');
    await controller.setMushafPaper('pure_white');
    await controller.setMushafScrollMode(MushafScrollMode.vertical);
    await controller.startKhatmah(15);

    expect(controller.activeMushafFrame.id, 'sand_gold');
    expect(controller.activeMushafPaper.id, 'pure_white');
    expect(controller.mushafScrollMode, MushafScrollMode.vertical);
    expect(controller.mushafFontFamily, 'UthmanicHafs');
    expect(controller.khatmahTargetDays, 15);
    expect(controller.khatmahDailyPages, 41);

    await controller.setTargetCount(2);
    await controller.setAutoAdvanceTasbih(true);
    final done1 = await controller.incrementTasbih();
    final done2 = await controller.incrementTasbih();
    expect(done1, isFalse);
    expect(done2, isTrue);

    await controller.setUseDeviceTimezone(false);
    await controller.setHijriAdjustDays(1);
    expect(controller.useDeviceTimezone, isFalse);
    expect(controller.hijriAdjustDays, 1);

    await controller.setHijriAdjustDays(5);
    expect(controller.hijriAdjustDays, 2);

    await controller.updateNotificationSettings(lockScreenEnabled: false);
    expect(controller.lockScreenDhikrEnabled, isFalse);
    await controller.updateNotificationSettings(lockScreenEnabled: true);
    expect(controller.lockScreenDhikrEnabled, isTrue);

    expect(
      NotificationService.channelIdFor(sound: true, vibrate: true),
      isNot(NotificationService.channelIdFor(sound: false, vibrate: false)),
    );
    expect(
      NotificationService.channelIdFor(sound: true, vibrate: false),
      isNot(NotificationService.channelIdFor(sound: false, vibrate: true)),
    );
    expect(NotificationService.isWithinQuietHours(23, 23, 5), isTrue);
    expect(NotificationService.isWithinQuietHours(2, 23, 5), isTrue);
    expect(NotificationService.isWithinQuietHours(5, 23, 5), isFalse);
    expect(NotificationService.isWithinQuietHours(14, 23, 5), isFalse);
    expect(NotificationService.isWithinQuietHours(10, 9, 12), isTrue);
    expect(NotificationService.isWithinQuietHours(12, 9, 12), isFalse);
  });

  test('v7.1.0 enforces QCF4-only font and auto-switches to vertical mode above 22', () async {
    SharedPreferences.setMockInitialValues({
      'mushaf_font_family': 'ScheherazadeNew',
      'mushaf_scroll_mode': MushafScrollMode.horizontal.index,
    });
    final controller = SettingsController();
    await controller.load();

    // Fresh default stays in standard 15-line horizontal mode with QCF4 only
    expect(controller.quranFontSize, 20.0);
    expect(controller.mushafFontFamily, 'UthmanicHafs');
    expect(controller.mushafScrollMode, MushafScrollMode.horizontal);

    // Attempting to select removed legacy fonts stays on QCF4
    await controller.setMushafFontFamily('Amiri');
    expect(controller.mushafFontFamily, 'UthmanicHafs');
    await controller.setMushafFontFamily('ScheherazadeNew');
    expect(controller.mushafFontFamily, 'UthmanicHafs');

    // Enlarging font above 22 automatically switches to vertical mode
    await controller.setQuranFontSize(26);
    expect(controller.quranFontSize, 26.0);
    expect(controller.mushafScrollMode, MushafScrollMode.vertical);

    // Clamping bounds hold at 17..36
    await controller.setQuranFontSize(50);
    expect(controller.quranFontSize, 36.0);
    await controller.setQuranFontSize(10);
    expect(controller.quranFontSize, 17.0);
  });

  test('AzanCatalog, RadioService, and v7.x settings work accurately', () async {
    expect(AzanCatalog.bundledVoices.length, 7);
    expect(AzanCatalog.fajrVoices.length, 3);
    expect(AzanCatalog.downloadableVoices.length, greaterThanOrEqualTo(8));
    expect(AzanCatalog.dhikrTones.length, 6);
    expect(AzanCatalog.overlayStyles.length, 4);
    expect(RadioService.curatedStations.length, greaterThanOrEqualTo(15));
    expect(
      RadioService.curatedStations.first.url,
      startsWith('https://'),
    );

    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();
    await controller.updateAzanSettings(
      muezzinId: 'makkah',
      fajrVoiceId: 'fajr_cairo',
      preMinutes: 15,
      prayerKeyMode: 'asr',
      prayerModeValue: 'short',
    );
    expect(controller.defaultMuezzinId, 'makkah');
    expect(controller.fajrMuezzinId, 'fajr_cairo');
    expect(controller.preAzanMinutes, 15);
    expect(controller.modeForPrayer('asr'), 'short');

    await controller.updateNotificationSettings(
      toneId: 'fajr',
      overlayStyle: 'obsidian',
      overlayPosition: 'bottom',
      overlayDurationSec: 20,
      overlayFontSize: 'large',
      alsoShowNotification: true,
    );
    expect(controller.dhikrToneId, 'fajr');
    expect(controller.dhikrOverlayStyle, 'obsidian');
    expect(controller.dhikrOverlayPosition, 'bottom');
    expect(controller.dhikrOverlayDurationSec, 20);
    expect(controller.dhikrOverlayFontSize, 'large');
    expect(controller.dhikrAlsoShowNotification, isTrue);

    for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      await controller.togglePrayedToday(k);
    }
    expect(controller.prayedToday.length, 5);
    expect(controller.salahStreak, 1);
  });

  testWidgets('App launches in RTL Arabic with all 5 v7.1 navigation tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();
    await tester.runAsync(() => Qcf4Service.instance.ensureFontLoaded('QB'));

    await tester.pumpWidget(NoorIslamicApp(settings: controller));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('نور القرآن والمؤذن'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المؤذن'), findsOneWidget);
    expect(find.text('الراديو'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('المؤذن'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('المؤذن ومواقيت الصلاة'), findsOneWidget);

    NotificationService.instance.cancelInAppTimer();
  });
}
