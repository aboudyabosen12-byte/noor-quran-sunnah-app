/// أدوات تطبيع والبحث في النصوص العربية والقرآنية بدقة وسرعة عالية
class ArabicTextUtils {
  ArabicTextUtils._();

  static final RegExp _diacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640\u08D3-\u08FF\uFE70-\uFEFF]',
  );

  /// إزالة التشكيل وتوحيد الألف والهمزات والتاء المربوطة والياء للبحث الدقيق
  static String normalize(String input) {
    return input
        .replaceAll(_diacritics, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ٲ', 'ا')
        .replaceAll('ٳ', 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ء', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
  }

  /// عدد تكرار عبارة أو كلمة بعد التطبيع
  static int countOccurrences(String normalizedText, String normalizedQuery) {
    if (normalizedQuery.isEmpty) return 0;
    var count = 0;
    var index = 0;
    while (true) {
      final found = normalizedText.indexOf(normalizedQuery, index);
      if (found == -1) break;
      count++;
      index = found + normalizedQuery.length;
    }
    return count;
  }

  /// عدد كلمات الآية أو النص
  static int wordCount(String input) {
    final clean = input.trim();
    if (clean.isEmpty) return 0;
    return clean.split(RegExp(r'\s+')).length;
  }

  /// أسماء الأجزاء الثلاثين باللغة العربية الفصحى كما في المصحف المطبوع
  static const List<String> juzNames = [
    'الجزء الأول',
    'الجزء الثاني',
    'الجزء الثالث',
    'الجزء الرابع',
    'الجزء الخامس',
    'الجزء السادس',
    'الجزء السابع',
    'الجزء الثامن',
    'الجزء التاسع',
    'الجزء العاشر',
    'الجزء الحادي عشر',
    'الجزء الثاني عشر',
    'الجزء الثالث عشر',
    'الجزء الرابع عشر',
    'الجزء الخامس عشر',
    'الجزء السادس عشر',
    'الجزء السابع عشر',
    'الجزء الثامن عشر',
    'الجزء التاسع عشر',
    'الجزء العشرون',
    'الجزء الحادي والعشرون',
    'الجزء الثاني والعشرون',
    'الجزء الثالث والعشرون',
    'الجزء الرابع والعشرون',
    'الجزء الخامس والعشرون',
    'الجزء السادس والعشرون',
    'الجزء السابع والعشرون',
    'الجزء الثامن والعشرون',
    'الجزء التاسع والعشرون',
    'الجزء الثلاثون',
  ];

  static String juzTitle(int juzNumber) {
    final idx = (juzNumber - 1).clamp(0, 29);
    return juzNames[idx];
  }

  /// تسمية موضع ربع الحزب
  static String hizbLabel(int hizbQuarter) {
    final hizb = ((hizbQuarter - 1) ~/ 4) + 1;
    final rem = (hizbQuarter - 1) % 4;
    if (rem == 0) return 'الحزب $hizb';
    if (rem == 1) return 'ربع الحزب $hizb';
    if (rem == 2) return 'نصف الحزب $hizb';
    return 'ثلاثة أرباع الحزب $hizb';
  }
}
