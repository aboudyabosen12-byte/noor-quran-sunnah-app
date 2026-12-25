import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_islamic_app/core/constants/app_constants.dart';
import 'package:noor_islamic_app/core/services/islamic_api_service.dart';
import 'package:noor_islamic_app/core/services/notification_service.dart';
import 'package:noor_islamic_app/core/services/settings_controller.dart';
import 'package:noor_islamic_app/data/adhkar_data.dart';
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

  test('Arabic digits and HTML stripping helpers work accurately', () {
    expect(AppConstants.toArabicDigits(114), '١١٤');
    expect(AppConstants.toArabicDigits('2026'), '٢٠٢٦');
    expect(
      AppConstants.removeHtmlTags('<p>بسم <b>الله</b></p><p>الرحمن</p>'),
      'بسم الله\n\nالرحمن',
    );
  });

  test('Bundled developer info matches requested values', () {
    expect(AppConstants.developerName, 'عبده هانى');
    expect(AppConstants.developerPhone, '01003454792');
  });

  test('Rich offline datasets are populated completely', () {
    expect(TasbihatData.allTasbihat.length, greaterThanOrEqualTo(35));
    expect(AdhkarData.categories.length, greaterThanOrEqualTo(5));
    expect(RuqyahData.quranRuqyah.isNotEmpty, isTrue);
    expect(RuqyahData.sunnahRuqyah.isNotEmpty, isTrue);
    expect(BundledHadithData.featuredExplained.first.wordsMeanings.isNotEmpty, isTrue);
    expect(BundledHadithData.featuredExplained.first.explanation.isNotEmpty, isTrue);
  });

  test('Offline Quran JSON contains all 114 Surahs and 6236 Ayahs', () async {
    final surahs = await IslamicApiService.instance.loadAllSurahs();
    expect(surahs.length, 114);
    final totalAyahs = surahs.fold<int>(0, (sum, s) => sum + s.ayahCount);
    expect(totalAyahs, 6236);
    expect(surahs.first.cleanName, 'ٱلْفَاتِحَةِ');

    final tafsir = await IslamicApiService.instance.fetchAyahTafsir(
      edition: AppConstants.tafsirEditions.first,
      surahNumber: 1,
      ayahNumber: 1,
    );
    expect(tafsir.isNotEmpty, isTrue);
  });

  test('SettingsController Misbaha counter and auto-advance work', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();
    await controller.setTargetCount(2);
    await controller.setAutoAdvanceTasbih(true);

    final initialId = controller.activeTasbihId;
    final done1 = await controller.incrementTasbih();
    expect(done1, isFalse);
    expect(controller.currentCount, 1);

    final done2 = await controller.incrementTasbih();
    expect(done2, isTrue);
    expect(controller.currentCount, 0);
    expect(controller.activeTasbihId, isNot(initialId));
    expect(controller.todayTotal, 2);
    expect(controller.lifetimeTotal, 2);
  });

  testWidgets('App launches in RTL Arabic with all 5 navigation tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();

    await tester.pumpWidget(NoorIslamicApp(settings: controller));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('نور القرآن والسنة'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('القرآن'), findsOneWidget);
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
