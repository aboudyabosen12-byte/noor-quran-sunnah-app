import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// نموذج صوت المؤذن (مدمج أوفلاين أو قابل للتحميل داخل التطبيق)
class MuezzinVoice {
  final String id;
  final String name;
  final String origin;
  final String rawName; // اسم الملف داخل res/raw بدون الامتداد
  final bool isFajr;
  final bool isBundled;
  final String? downloadUrl;
  final int sizeKb;

  const MuezzinVoice({
    required this.id,
    required this.name,
    required this.origin,
    required this.rawName,
    this.isFajr = false,
    this.isBundled = true,
    this.downloadUrl,
    this.sizeKb = 450,
  });
}

/// نموذج نغمة إشعار الأذكار المخصصة
class DhikrToneOption {
  final String id;
  final String name;
  final String subtitle;

  const DhikrToneOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });
}

/// نموذج شكل بطاقة الذكر العائمة
class OverlayStyleOption {
  final String id;
  final String name;
  final int primaryHex;
  final int secondaryHex;
  final int borderHex;
  final int textHex;

  const OverlayStyleOption({
    required this.id,
    required this.name,
    required this.primaryHex,
    required this.secondaryHex,
    required this.borderHex,
    required this.textHex,
  });
}

class AzanCatalog {
  AzanCatalog._();

  static const String _ghBase = 'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/';

  /// 10 أصوات مؤذنين حقيقية مدمجة بالكامل أوفلاين داخل التطبيق
  static const List<MuezzinVoice> bundledVoices = [
    MuezzinVoice(
      id: 'abdelbaset',
      name: 'الشيخ عبد الباسط عبد الصمد',
      origin: 'مصر — القاهرة (مدمج أوفلاين)',
      rawName: 'azan_abdelbaset',
      sizeKb: 396,
    ),
    MuezzinVoice(
      id: 'minshawi',
      name: 'الشيخ محمد صديق المنشاوي',
      origin: 'مصر — نبرة خاشعة (مدمج أوفلاين)',
      rawName: 'azan_minshawi',
      sizeKb: 491,
    ),
    MuezzinVoice(
      id: 'makkah',
      name: 'علي أحمد ملا — الحرم المكي',
      origin: 'مكة المكرمة (مدمج أوفلاين)',
      rawName: 'azan_makkah',
      sizeKb: 481,
    ),
    MuezzinVoice(
      id: 'madinah',
      name: 'أذان المسجد النبوي الشريف',
      origin: 'المدينة المنورة (مدمج أوفلاين)',
      rawName: 'azan_madinah',
      sizeKb: 464,
    ),
    MuezzinVoice(
      id: 'afasy',
      name: 'الشيخ مشاري راشد العفاسي',
      origin: 'الكويت — صوت ندي (مدمج أوفلاين)',
      rawName: 'azan_afasy',
      sizeKb: 607,
    ),
    MuezzinVoice(
      id: 'qatami',
      name: 'الشيخ ناصر القطامي',
      origin: 'السعودية (مدمج أوفلاين)',
      rawName: 'azan_qatami',
      sizeKb: 518,
    ),
    MuezzinVoice(
      id: 'aqsa',
      name: 'ناجي قزاز — المسجد الأقصى',
      origin: 'القدس الشريف (مدمج أوفلاين)',
      rawName: 'azan_aqsa',
      sizeKb: 442,
    ),
  ];

  /// 3 أصوات فجر مدمجة بـ «الصلاة خير من النوم»
  static const List<MuezzinVoice> fajrVoices = [
    MuezzinVoice(
      id: 'fajr_makkah',
      name: 'أذان الفجر — الحرم المكي',
      origin: 'مكة المكرمة • الصلاة خير من النوم',
      rawName: 'azan_fajr_makkah',
      isFajr: true,
      sizeKb: 439,
    ),
    MuezzinVoice(
      id: 'fajr_cairo',
      name: 'أذان الفجر — القاهرة، مصر',
      origin: 'مصر • الصلاة خير من النوم',
      rawName: 'azan_fajr_cairo',
      isFajr: true,
      sizeKb: 483,
    ),
    MuezzinVoice(
      id: 'fajr_madinah',
      name: 'أذان الفجر — المسجد النبوي',
      origin: 'المدينة المنورة • الصلاة خير من النوم',
      rawName: 'azan_fajr_madinah',
      isFajr: true,
      sizeKb: 548,
    ),
  ];

  /// أصوات إضافية قابلة للتحميل داخل التطبيق وحفظها أوفلاين
  static final List<MuezzinVoice> downloadableVoices = [
    MuezzinVoice(
      id: 'dl_mustafa_ismail',
      name: 'الشيخ مصطفى إسماعيل',
      origin: 'مصر — مقام أصيل',
      rawName: 'azan_abdelbaset',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Mustafa_Ismail_-_Egypt_(مصطفى_إسماعيل_-_مصر).mp3')}',
      sizeKb: 722,
    ),
    MuezzinVoice(
      id: 'dl_nuinaa',
      name: 'الشيخ أحمد نعينع',
      origin: 'مصر — تلاوة وأذان مميز',
      rawName: 'azan_abdelbaset',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Ahmed_Nuinaa_1_-_Egypt_(أحمد_نعينع_-_مصر).mp3')}',
      sizeKb: 399,
    ),
    MuezzinVoice(
      id: 'dl_hadrawi',
      name: 'فاروق حضراوي — الحرم المكي',
      origin: 'مكة المكرمة',
      rawName: 'azan_makkah',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Faruq_Abdul_Rahman_Hadrawe_-_Al_Haram_Al_Maki_(فاروق_عبدالرحمن_حضراوي_-_الحرم_المكي).mp3')}',
      sizeKb: 546,
    ),
    MuezzinVoice(
      id: 'dl_naqshbandi',
      name: 'الشيخ سيد النقشبندي',
      origin: 'مصر — صوت روحاني نادر',
      rawName: 'azan_abdelbaset',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Sheikh_Al_Naqshbandi_(الشيخ_النقشبندى).mp3')}',
      sizeKb: 2167,
    ),
    MuezzinVoice(
      id: 'dl_naif_feda',
      name: 'نايف فيدة — الحرم المكي',
      origin: 'مكة المكرمة',
      rawName: 'azan_makkah',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Nayf_Fedah_-_Al_Haram_Al_Maki_(نايف_فداح_-_الحرم_المكي).mp3')}',
      sizeKb: 411,
    ),
    MuezzinVoice(
      id: 'dl_raml',
      name: 'محمد خليل رمل — الحرم المكي',
      origin: 'مكة المكرمة',
      rawName: 'azan_makkah',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Muhammad_Khaleel_Raml_-_Al_Haram_Al_Maki_(محمد_خليل_رمل_-_الحرم_المكي).mp3')}',
      sizeKb: 374,
    ),
    MuezzinVoice(
      id: 'dl_albani',
      name: 'الشيخ ناصر الدين الألباني',
      origin: 'الأردن — أداء هادئ',
      rawName: 'azan_madinah',
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Muhammad_Nasser_Al_Dine_Al_Albane_-_Jordan_(محمد_ناصر_الدين_الألباني_-_الأردن).mp3')}',
      sizeKb: 1246,
    ),
    MuezzinVoice(
      id: 'dl_fajr_kuwait',
      name: 'أذان الفجر — الكويت',
      origin: 'فجر الكويت • الصلاة خير من النوم',
      rawName: 'azan_fajr_makkah',
      isFajr: true,
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Adhan_Fajr_Kuwait_1_(أذان_الفجر_الكويت).mp3')}',
      sizeKb: 413,
    ),
    MuezzinVoice(
      id: 'dl_fajr_algeria',
      name: 'أذان الفجر — الجزائر',
      origin: 'فجر الجزائر • الصلاة خير من النوم',
      rawName: 'azan_fajr_cairo',
      isFajr: true,
      isBundled: false,
      downloadUrl: '$_ghBase${Uri.encodeComponent('Adhan_Fajr_Algeria_(أذان_الفجر_الجزائر).mp3')}',
      sizeKb: 350,
    ),
  ];

  static List<MuezzinVoice> get allVoices => [
        ...bundledVoices,
        ...fajrVoices,
        ...downloadableVoices,
      ];

  static MuezzinVoice byId(String id) {
    return allVoices.firstWhere(
      (v) => v.id == id,
      orElse: () => bundledVoices.first,
    );
  }

  /// نغمات تنبيه الأذكار العائمة والإشعارات
  static const List<DhikrToneOption> dhikrTones = [
    DhikrToneOption(
      id: 'breeze',
      name: 'نسمة إيمانية',
      subtitle: 'جرس توافقي دافئ ومريح للأذن',
    ),
    DhikrToneOption(
      id: 'fajr',
      name: 'رنين الفجر',
      subtitle: 'نغمة صاعدة هادئة بنمط مشرق',
    ),
    DhikrToneOption(
      id: 'serenity',
      name: 'قطرة سكينة',
      subtitle: 'رنين قصير ناعم وغير مزعج',
    ),
    DhikrToneOption(
      id: 'soft',
      name: 'وتر هادئ',
      subtitle: 'تدرج دافئ لطيف في الخلفية',
    ),
    DhikrToneOption(
      id: 'system',
      name: 'نغمة النظام الافتراضية',
      subtitle: 'استخدام نغمة إشعارات الهاتف',
    ),
    DhikrToneOption(
      id: 'none',
      name: 'صامت تماماً',
      subtitle: 'إظهار الذكر بصمت بدون صوت',
    ),
  ];

  /// 4 تصميمات فاخرة لبطاقة الذكر العائمة فوق التطبيقات
  static const List<OverlayStyleOption> overlayStyles = [
    OverlayStyleOption(
      id: 'emerald',
      name: 'زمردي ملكي',
      primaryHex: 0xFF0E6E54,
      secondaryHex: 0xFF04261D,
      borderHex: 0xFFE5C467,
      textHex: 0xFFFFFFFF,
    ),
    OverlayStyleOption(
      id: 'obsidian',
      name: 'أوبسيديان ليلي',
      primaryHex: 0xFF1B1E21,
      secondaryHex: 0xFF08090A,
      borderHex: 0xFFD4AF5A,
      textHex: 0xFFFAF8F2,
    ),
    OverlayStyleOption(
      id: 'ivory',
      name: 'عاجي مصحفي',
      primaryHex: 0xFFFFFDF7,
      secondaryHex: 0xFFEFE4C9,
      borderHex: 0xFF0D614A,
      textHex: 0xFF132A22,
    ),
    OverlayStyleOption(
      id: 'midnight',
      name: 'أزرق لازوردي',
      primaryHex: 0xFF142C56,
      secondaryHex: 0xFF071124,
      borderHex: 0xFFDEC068,
      textHex: 0xFFF4F8FF,
    ),
  ];

  static Future<Directory> _adhansDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/adhans');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<String?> localFilePathFor(String voiceId) async {
    if (kIsWeb) return null;
    try {
      final dir = await _adhansDir();
      final f = File('${dir.path}/$voiceId.mp3');
      if (await f.exists() && await f.length() > 10000) {
        return f.path;
      }
    } catch (_) {}
    return null;
  }

  static Future<Set<String>> getDownloadedVoiceIds() async {
    if (kIsWeb) return {};
    try {
      final dir = await _adhansDir();
      final out = <String>{};
      for (final entity in dir.listSync()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          final name = entity.uri.pathSegments.last.replaceAll('.mp3', '');
          if (entity.lengthSync() > 10000) out.add(name);
        }
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  static Future<String> downloadVoice(MuezzinVoice voice) async {
    final url = voice.downloadUrl;
    if (url == null || url.isEmpty) {
      throw Exception('هذا الصوت مدمج بالفعل ولا يحتاج تحميلاً');
    }
    final res = await http
        .get(Uri.parse(url), headers: {'User-Agent': 'NoorIslamicApp/7.0'})
        .timeout(const Duration(seconds: 40));
    if (res.statusCode != 200 || res.bodyBytes.length < 10000) {
      throw Exception('تعذر تحميل الصوت (${res.statusCode})');
    }
    final dir = await _adhansDir();
    final f = File('${dir.path}/${voice.id}.mp3');
    await f.writeAsBytes(res.bodyBytes, flush: true);
    return f.path;
  }

  static Future<void> deleteDownloadedVoice(String voiceId) async {
    if (kIsWeb) return;
    try {
      final dir = await _adhansDir();
      final f = File('${dir.path}/$voiceId.mp3');
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
