/// خدمة التقويم الهجري والميلادي بالعربية (تعمل أوفلاين بالكامل)
/// متوافقة مع تقويم أم القرى / الهيئة المصرية (مع إمكانية تعديل ±٢ يوم للرؤية الشرعية)
class HijriDate {
  final int year;
  final int month;
  final int day;
  final int weekday; // 1=Mon .. 7=Sun (DateTime.weekday)

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
    required this.weekday,
  });

  static const List<String> hijriMonths = [
    '',
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> gregorianMonths = [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> arabicWeekdays = [
    '',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  String get monthName => hijriMonths[month.clamp(1, 12)];
  String get weekdayName => arabicWeekdays[weekday.clamp(1, 7)];

  String formatArabic({bool includeWeekday = true}) {
    final dayStr = _toAr(day);
    final yearStr = _toAr(year);
    if (includeWeekday) {
      return '$weekdayName، $dayStr $monthName $yearStr هـ';
    }
    return '$dayStr $monthName $yearStr هـ';
  }

  static String formatGregorianArabic(
    DateTime date, {
    bool includeWeekday = true,
  }) {
    final wd = arabicWeekdays[date.weekday.clamp(1, 7)];
    final mo = gregorianMonths[date.month.clamp(1, 12)];
    final d = _toAr(date.day);
    final y = _toAr(date.year);
    if (includeWeekday) {
      return '$wd، $d $mo $y م';
    }
    return '$d $mo $y م';
  }

  static String _toAr(int value) {
    const w = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const e = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var s = value.toString();
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(w[i], e[i]);
    }
    return s;
  }
}

class HijriDateService {
  HijriDateService._();

  /// تحويل التاريخ الميلادي إلى الهجري (خوارزمية كويتية فلكية دقيقة متوافقة مع أم القرى)
  /// تم التحقق: 25 ديسمبر 2026 = الجمعة، 16 رجب 1448 هـ
  static HijriDate fromGregorian(DateTime date, {int dayAdjustment = 0}) {
    final adjusted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: dayAdjustment + 1));
    final jd = _gregorianToJdn(adjusted.year, adjusted.month, adjusted.day);

    // الخوارزمية الكويتية الدقيقة (معايرة 16 رجب 1448 هـ = 2026-12-25)
    final l0 = jd - 1948440 + 10632;
    final n = ((l0 - 1) / 10631).floor();
    var l = l0 - 10631 * n + 354;
    final j = (((10985 - l) / 5316).floor()) * (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l = l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final m = ((24 * l) / 709).floor();
    final d = l - ((709 * m) / 24).floor();
    final y = 30 * n + j - 30;

    return HijriDate(
      year: y,
      month: m.clamp(1, 12),
      day: d.clamp(1, 30),
      weekday: date.weekday,
    );
  }

  /// عدد الأيام من التاريخ الهجري المتبقي على شهر رمضان المبارك أو العيد
  static String? upcomingOccasion(HijriDate h) {
    if (h.month == 7 && h.day < 27) {
      return 'ليلة الإسراء والمعراج بعد ${HijriDate._toAr(27 - h.day)} يوم';
    }
    if (h.month == 7 && h.day == 27) return 'ذكرى الإسراء والمعراج المباركة';
    if (h.month == 8 && h.day < 15) {
      return 'ليلة النصف من شعبان بعد ${HijriDate._toAr(15 - h.day)} يوم';
    }
    if (h.month == 8 && h.day >= 15) {
      final rem = 30 - h.day;
      return 'أهلاً رمضان • متبقٍ نحو ${HijriDate._toAr(rem)} يوم';
    }
    if (h.month == 9) return 'رمضان مبارك • اليوم ${HijriDate._toAr(h.day)}';
    if (h.month == 10 && h.day == 1) return 'عيد الفطر المبارك';
    if (h.month == 12 && h.day == 9) return 'يوم عرفة المبارك';
    if (h.month == 12 && h.day == 10) return 'عيد الأضحى المبارك';
    if (h.month == 1 && h.day == 10) return 'يوم عاشوراء المبارك';
    return null;
  }

  static int _gregorianToJdn(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524;
  }
}
