/// ثوابت تطبيق نور القرآن والسنة (الإصدار 3.0)
class AppConstants {
  AppConstants._();

  static const String appName = 'نور القرآن والسنة';
  static const String appTagline = 'المصحف الشريف المصوّر المطابق للمطبوع والتفسير والحديث والأذكار';
  static const String appVersion = '3.0.0';

  // بيانات مطور التطبيق
  static const String developerName = 'عبده هانى';
  static const String developerPhone = '01003454792';
  static const String developerPhoneIntl = '+201003454792';
  static const String developerWhatsapp = 'https://wa.me/201003454792';
  static const String developerRole = 'مطور ومصمم التطبيق';

  // روابط الـ APIs العالمية المجانية الموثوقة
  static const String alQuranBaseUrl = 'https://api.alquran.cloud/v1';
  static const String quranComBaseUrl = 'https://api.quran.com/api/v4';
  static const String hadeethEncBaseUrl = 'https://hadeethenc.com/api/v1';
  static const String fawazHadithCdn =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';
  static const String mushafPageCdn =
      'https://files.quran.app/hafs/madani/width_1260';
  static const String mp3QuranRecitersApi =
      'https://www.mp3quran.net/api/v3/reciters?language=ar';

  // التفاسير العربية المعتمدة
  static const List<TafsirEdition> tafsirEditions = [
    TafsirEdition(
      id: 'muyassar',
      quranComId: 16,
      alQuranId: 'ar.muyassar',
      name: 'التفسير الميسر',
      author: 'مجمع الملك فهد لطباعة المصحف الشريف',
      description: 'تفسير واضح ومختصر يعمل بدون إنترنت لجميع سور القرآن الكريم',
      isOfflineBundled: true,
    ),
    TafsirEdition(
      id: 'ibn_kathir',
      quranComId: 14,
      alQuranId: null,
      name: 'تفسير ابن كثير',
      author: 'الإمام إسماعيل بن عمر بن كثير',
      description: 'تفسير القرآن بالقرآن والسنة وأقوال الصحابة والتابعين',
    ),
    TafsirEdition(
      id: 'saadi',
      quranComId: 91,
      alQuranId: null,
      name: 'تفسير السعدي',
      author: 'العلامة عبد الرحمن بن ناصر السعدي',
      description: 'تيسير الكريم الرحمن بأسلوب سهل وعميق في التدبر والهداية',
    ),
    TafsirEdition(
      id: 'tabari',
      quranComId: 15,
      alQuranId: null,
      name: 'تفسير الطبري',
      author: 'الإمام أبو جعفر محمد بن جرير الطبري',
      description: 'جامع البيان في تأويل آي القرآن - أصل التفاسير بالمأثور',
    ),
    TafsirEdition(
      id: 'qurtubi',
      quranComId: 90,
      alQuranId: 'ar.qurtubi',
      name: 'تفسير القرطبي',
      author: 'الإمام أبو عبد الله محمد بن أحمد القرطبي',
      description: 'الجامع لأحكام القرآن الكريم والفقه والاستنباط',
    ),
    TafsirEdition(
      id: 'baghawi',
      quranComId: 94,
      alQuranId: 'ar.baghawi',
      name: 'تفسير البغوي',
      author: 'الإمام الحسين بن مسعود البغوي',
      description: 'معالم التنزيل - تفسير معتمد متوسط الحجم خالٍ من الإسرائيليات',
    ),
    TafsirEdition(
      id: 'waseet',
      quranComId: 93,
      alQuranId: 'ar.waseet',
      name: 'التفسير الوسيط',
      author: 'د. محمد سيد طنطاوي',
      description: 'تفسير معاصر جامع للبيان اللغوي والمعنى الإجمالي واللطائف',
    ),
  ];

  // القارئ الافتراضي الأول (يُحمَّل باقي الـ 215 قارئاً من assets/data/reciters_ar.json)
  static const List<ReciterInfo> reciters = [
    ReciterInfo(
      id: '123_124',
      name: 'مشاري العفاسي',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
    ),
    ReciterInfo(
      id: '118_119',
      name: 'محمود خليل الحصري',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/',
    ),
    ReciterInfo(
      id: '53_54',
      name: 'عبدالباسط عبدالصمد',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
    ),
    ReciterInfo(
      id: '112_113',
      name: 'محمد صديق المنشاوي',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/',
    ),
    ReciterInfo(
      id: '102_103',
      name: 'ماهر المعيقلي',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r1/',
    ),
    ReciterInfo(
      id: '54_55',
      name: 'عبدالرحمن السديس',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/',
    ),
    ReciterInfo(
      id: '31_32',
      name: 'سعود الشريم',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
    ),
    ReciterInfo(
      id: '92_93',
      name: 'ياسر الدوسري',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
    ),
    ReciterInfo(
      id: '86_87',
      name: 'ناصر القطامي',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
    ),
    ReciterInfo(
      id: '30_31',
      name: 'سعد الغامدي',
      style: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
    ),
  ];

  // دواوين السنة النبوية الكاملة
  static const List<HadithBookInfo> hadithBooks = [
    HadithBookInfo(
      id: 'nawawi',
      editionKey: 'ara-nawawi',
      name: 'الأربعون النووية',
      author: 'الإمام يحيى بن شرف النووي',
      countLabel: '42 حديثاً',
      isOfflineBundled: true,
    ),
    HadithBookInfo(
      id: 'qudsi',
      editionKey: 'ara-qudsi',
      name: 'الأحاديث القدسية',
      author: 'الأحاديث القدسية الأربعون',
      countLabel: '40 حديثاً',
      isOfflineBundled: true,
    ),
    HadithBookInfo(
      id: 'bukhari',
      editionKey: 'ara-bukhari',
      name: 'صحيح البخاري',
      author: 'الإمام محمد بن إسماعيل البخاري',
      countLabel: '7563 حديثاً',
    ),
    HadithBookInfo(
      id: 'muslim',
      editionKey: 'ara-muslim',
      name: 'صحيح مسلم',
      author: 'الإمام مسلم بن الحجاج القشيري',
      countLabel: '7563 حديثاً',
    ),
    HadithBookInfo(
      id: 'abudawud',
      editionKey: 'ara-abudawud',
      name: 'سنن أبي داود',
      author: 'الإمام سليمان بن الأشعث السجستاني',
      countLabel: '5274 حديثاً',
    ),
    HadithBookInfo(
      id: 'tirmidhi',
      editionKey: 'ara-tirmidhi',
      name: 'جامع الترمذي',
      author: 'الإمام محمد بن عيسى الترمذي',
      countLabel: '3956 حديثاً',
    ),
    HadithBookInfo(
      id: 'nasai',
      editionKey: 'ara-nasai',
      name: 'سنن النسائي',
      author: 'الإمام أحمد بن شعيب النسائي',
      countLabel: '5758 حديثاً',
    ),
    HadithBookInfo(
      id: 'ibnmajah',
      editionKey: 'ara-ibnmajah',
      name: 'سنن ابن ماجه',
      author: 'الإمام محمد بن يزيد بن ماجه',
      countLabel: '4341 حديثاً',
    ),
    HadithBookInfo(
      id: 'malik',
      editionKey: 'ara-malik',
      name: 'موطأ مالك',
      author: 'الإمام مالك بن أنس',
      countLabel: '1858 حديثاً',
    ),
  ];

  // فترات إشعارات الأذكار على الشاشة (بالدقائق)
  static const List<int> notificationIntervals = [1, 5, 10, 15, 30, 60, 120, 180];

  static String toArabicDigits(Object value) {
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var result = value.toString();
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(western[i], eastern[i]);
    }
    return result;
  }

  static String removeHtmlTags(String input) {
    return input
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}

class TafsirEdition {
  final String id;
  final int quranComId;
  final String? alQuranId;
  final String name;
  final String author;
  final String description;
  final bool isOfflineBundled;

  const TafsirEdition({
    required this.id,
    required this.quranComId,
    required this.alQuranId,
    required this.name,
    required this.author,
    required this.description,
    this.isOfflineBundled = false,
  });
}

class ReciterInfo {
  final String id;
  final String name;
  final String style;
  final String server;

  const ReciterInfo({
    required this.id,
    required this.name,
    required this.style,
    required this.server,
  });

  String surahUrl(int surahNumber) {
    final padded = surahNumber.toString().padLeft(3, '0');
    final s = server.endsWith('/') ? server : '$server/';
    return '$s$padded.mp3';
  }

  factory ReciterInfo.fromJson(Map<String, dynamic> json) => ReciterInfo(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        style: (json['style'] ?? 'حفص عن عاصم - مرتل').toString(),
        server: (json['server'] ?? '').toString(),
      );
}

class HadithBookInfo {
  final String id;
  final String editionKey;
  final String name;
  final String author;
  final String countLabel;
  final bool isOfflineBundled;

  const HadithBookInfo({
    required this.id,
    required this.editionKey,
    required this.name,
    required this.author,
    required this.countLabel,
    this.isOfflineBundled = false,
  });
}
