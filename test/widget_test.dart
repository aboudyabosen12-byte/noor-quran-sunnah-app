import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_islamic_app/core/constants/app_constants.dart';
import 'package:noor_islamic_app/core/services/islamic_api_service.dart';
import 'package:noor_islamic_app/core/services/notification_service.dart';
import 'package:noor_islamic_app/core/services/prayer_times_service.dart';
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

  test('Developer info and v4.0.0 version match', () {
    expect(AppConstants.developerName, 'عبده هانى');
    expect(AppConstants.developerPhone, '01003454792');
    expect(AppConstants.appVersion, '4.0.0');
  });

  test('Verified MP3Quran catalog contains 200+ complete 114-surah reciters', () async {
    final reciters = await IslamicApiService.instance.loadAllReciters();
    expect(reciters.length, greaterThanOrEqualTo(200));
    expect(reciters.first.surahUrl(1).endsWith('/001.mp3'), isTrue);
    expect(reciters.first.surahUrl(114).endsWith('/114.mp3'), isTrue);
  });

  test('Offline 15-line Madinah Mushaf layout covers all 604 pages accurately', () async {
    final layouts = await IslamicApiService.instance.loadMushafPageLayouts();
    expect(layouts.length, 604);

    final page293 = layouts[293]!;
    expect(page293.surahStarts.length, 1);
    expect(page293.surahStarts.first.surahNumber, 18);
    expect(page293.surahStarts.first.firstTextLine, 12);
    expect(page293.lines.containsKey(10), isFalse);
    expect(page293.lines.containsKey(11), isFalse);
    expect(page293.lines.containsKey(12), isTrue);

    final page604 = layouts[604]!;
    expect(page604.surahStarts.map((s) => s.surahNumber).toList(), [112, 113, 114]);
  });

  test('Rich offline datasets and v4.0.0 themes are complete', () {
    expect(TasbihatData.allTasbihat.length, greaterThanOrEqualTo(35));
    expect(AdhkarData.categories.length, greaterThanOrEqualTo(8));
    expect(RuqyahData.quranRuqyah.isNotEmpty, isTrue);
    expect(RuqyahData.sunnahRuqyah.isNotEmpty, isTrue);
    expect(BundledHadithData.featuredExplained.length, greaterThanOrEqualTo(10));
    expect(AsmaAllahData.names.length, 99);
    expect(MushafThemes.frameStyles.length, greaterThanOrEqualTo(7));
    expect(MushafThemes.paperStyles.length, greaterThanOrEqualTo(7));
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

  test('Prayer times calculator produces 6 ordered daily entries', () {
    final list = PrayerTimesService.calculate(
      date: DateTime(2026, 12, 25),
      latitude: 30.0444,
      longitude: 31.2357,
      utcOffset: 2.0,
    );
    expect(list.length, 6);
    expect(list.first.name, 'الفجر');
    expect(list.last.name, 'العشاء');
    expect(list.last.time.isAfter(list.first.time), isTrue);
  });

  test('SettingsController persists Mushaf frame, paper, scroll mode, and Khatmah', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();

    await controller.setMushafFrame('royal_emerald');
    await controller.setMushafPaper('ivory_classic');
    await controller.setMushafScrollMode(MushafScrollMode.vertical);
    await controller.startKhatmah(15);

    expect(controller.activeMushafFrame.id, 'royal_emerald');
    expect(controller.activeMushafPaper.id, 'ivory_classic');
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
  });

  testWidgets('App launches in RTL Arabic with all 5 navigation tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();

    await tester.pumpWidget(NoorIslamicApp(settings: controller));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('نور القرآن والسنة'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('الأحاديث'), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
    expect(find.text('المسبحة'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('المسبحة'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('المسبحة الذكية الشاملة'), findsOneWidget);

    NotificationService.instance.cancelInAppTimer();
  });
}
