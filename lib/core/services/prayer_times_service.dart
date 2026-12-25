import 'dart:math' as math;

class CityCoordinate {
  final String name;
  final double latitude;
  final double longitude;
  final double utcOffset;

  const CityCoordinate({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.utcOffset,
  });
}

class PrayerTimeEntry {
  final String key;
  final String name;
  final DateTime time;

  const PrayerTimeEntry({
    required this.key,
    required this.name,
    required this.time,
  });
}

/// حاسبة مواقيت الصلاة الفلكية أوفلاين (الهيئة المصرية العامة للمساحة افتراضياً)
/// مزامنة تلقائياً مع توقيت الهاتف الحالي (بما في ذلك التوقيت الصيفي والشتوي)
class PrayerTimesService {
  PrayerTimesService._();

  /// إزاحة المنطقة الزمنية الحالية للجهاز بالساعات (تشمل التوقيت الصيفي تلقائياً)
  static double deviceUtcOffset([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    return now.timeZoneOffset.inMinutes / 60.0;
  }

  /// نص المنطقة الزمنية للجهاز (مثال: UTC+2 أو UTC+3)
  static String deviceTimezoneLabel([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final mins = now.timeZoneOffset.inMinutes;
    final sign = mins >= 0 ? '+' : '-';
    final absMins = mins.abs();
    final h = absMins ~/ 60;
    final m = absMins % 60;
    if (m == 0) return 'UTC$sign$h';
    return 'UTC$sign$h:${m.toString().padLeft(2, '0')}';
  }

  /// جميع محافظات مصر الرئيسية وأهم المدن العربية
  static const List<CityCoordinate> cities = [
    CityCoordinate(name: 'القاهرة، مصر', latitude: 30.0444, longitude: 31.2357, utcOffset: 2),
    CityCoordinate(name: 'الجيزة، مصر', latitude: 30.0131, longitude: 31.2089, utcOffset: 2),
    CityCoordinate(name: 'الإسكندرية، مصر', latitude: 31.2001, longitude: 29.9187, utcOffset: 2),
    CityCoordinate(name: 'القليوبية (بنها)، مصر', latitude: 30.4660, longitude: 31.1848, utcOffset: 2),
    CityCoordinate(name: 'الدقهلية (المنصورة)، مصر', latitude: 31.0409, longitude: 31.3785, utcOffset: 2),
    CityCoordinate(name: 'الشرقية (الزقازيق)، مصر', latitude: 30.5877, longitude: 31.5020, utcOffset: 2),
    CityCoordinate(name: 'الغربية (طنطا)، مصر', latitude: 30.7865, longitude: 31.0004, utcOffset: 2),
    CityCoordinate(name: 'المنوفية (شبين الكوم)، مصر', latitude: 30.5586, longitude: 31.0128, utcOffset: 2),
    CityCoordinate(name: 'البحيرة (دمنهور)، مصر', latitude: 31.0341, longitude: 30.4682, utcOffset: 2),
    CityCoordinate(name: 'كفر الشيخ، مصر', latitude: 31.1107, longitude: 30.9388, utcOffset: 2),
    CityCoordinate(name: 'دمياط، مصر', latitude: 31.4165, longitude: 31.8133, utcOffset: 2),
    CityCoordinate(name: 'بورسعيد، مصر', latitude: 31.2653, longitude: 32.3019, utcOffset: 2),
    CityCoordinate(name: 'الإسماعيلية، مصر', latitude: 30.5965, longitude: 32.2715, utcOffset: 2),
    CityCoordinate(name: 'السويس، مصر', latitude: 29.9668, longitude: 32.5498, utcOffset: 2),
    CityCoordinate(name: 'الفيوم، مصر', latitude: 29.3084, longitude: 30.8428, utcOffset: 2),
    CityCoordinate(name: 'بني سويف، مصر', latitude: 29.0661, longitude: 31.0994, utcOffset: 2),
    CityCoordinate(name: 'المنيا، مصر', latitude: 28.0871, longitude: 30.7618, utcOffset: 2),
    CityCoordinate(name: 'أسيوط، مصر', latitude: 27.1809, longitude: 31.1837, utcOffset: 2),
    CityCoordinate(name: 'سوهاج، مصر', latitude: 26.5569, longitude: 31.6948, utcOffset: 2),
    CityCoordinate(name: 'قنا، مصر', latitude: 26.1551, longitude: 32.7160, utcOffset: 2),
    CityCoordinate(name: 'الأقصر، مصر', latitude: 25.6872, longitude: 32.6396, utcOffset: 2),
    CityCoordinate(name: 'أسوان، مصر', latitude: 24.0889, longitude: 32.8998, utcOffset: 2),
    CityCoordinate(name: 'الغردقة (البحر الأحمر)، مصر', latitude: 27.2579, longitude: 33.8116, utcOffset: 2),
    CityCoordinate(name: 'شرم الشيخ (جنوب سيناء)، مصر', latitude: 27.9158, longitude: 34.3300, utcOffset: 2),
    CityCoordinate(name: 'مرسى مطروح، مصر', latitude: 31.3543, longitude: 27.2373, utcOffset: 2),
    CityCoordinate(name: 'العريش (شمال سيناء)، مصر', latitude: 31.1321, longitude: 33.8033, utcOffset: 2),
    CityCoordinate(name: 'مكة المكرمة', latitude: 21.3891, longitude: 39.8579, utcOffset: 3),
    CityCoordinate(name: 'المدينة المنورة', latitude: 24.5247, longitude: 39.5692, utcOffset: 3),
    CityCoordinate(name: 'الرياض، السعودية', latitude: 24.7136, longitude: 46.6753, utcOffset: 3),
    CityCoordinate(name: 'جدة، السعودية', latitude: 21.4858, longitude: 39.1925, utcOffset: 3),
    CityCoordinate(name: 'دبي، الإمارات', latitude: 25.2048, longitude: 55.2708, utcOffset: 4),
    CityCoordinate(name: 'الكويت', latitude: 29.3759, longitude: 47.9774, utcOffset: 3),
    CityCoordinate(name: 'الدوحة، قطر', latitude: 25.2854, longitude: 51.5310, utcOffset: 3),
    CityCoordinate(name: 'عمّان، الأردن', latitude: 31.9454, longitude: 35.9284, utcOffset: 3),
    CityCoordinate(name: 'القدس، فلسطين', latitude: 31.7683, longitude: 35.2137, utcOffset: 2),
    CityCoordinate(name: 'الرباط، المغرب', latitude: 34.0209, longitude: -6.8416, utcOffset: 1),
    CityCoordinate(name: 'الجزائر', latitude: 36.7538, longitude: 3.0588, utcOffset: 1),
    CityCoordinate(name: 'تونس', latitude: 36.8065, longitude: 10.1815, utcOffset: 1),
  ];

  /// حساب المواقيت الفلكية الدقيقة لليوم المحدد
  /// تم التحقق مقابل الهيئة المصرية العامة للمساحة (القاهرة 25 ديسمبر 2026):
  /// الفجر 5:16 • الشروق 6:49 • الظهر 11:55 • العصر 2:43 • المغرب 5:01 • العشاء 6:24
  static List<PrayerTimeEntry> calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    double? utcOffset,
    double fajrAngle = 19.5, // الهيئة المصرية العامة للمساحة
    double ishaAngle = 17.5,
  }) {
    final effectiveOffset = utcOffset ?? deviceUtcOffset(date);
    final jd = _julianDay(date.year, date.month, date.day);
    final d = jd - 2451545.0;

    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g));
    final e = 23.439 - 0.00000036 * d;

    final ra = _atan2(_cos(e) * _sin(l), _cos(l)) / 15.0;
    final decl = _asin(_sin(e) * _sin(l));
    var eqt = q / 15.0 - _fixHour(ra);
    if (eqt > 12.0) eqt -= 24.0;
    if (eqt < -12.0) eqt += 24.0;

    final dhuhr = 12.0 + effectiveOffset - longitude / 15.0 - eqt;
    final sunrise = dhuhr - _hourAngle(0.833, latitude, decl) / 15.0;
    final sunset = dhuhr + _hourAngle(0.833, latitude, decl) / 15.0;
    final fajr = dhuhr - _hourAngle(fajrAngle, latitude, decl) / 15.0;
    final isha = dhuhr + _hourAngle(ishaAngle, latitude, decl) / 15.0;

    // المذهب الشافعي والجمهور (المعتمد في مصر): ظل الشيء مثله + ظل الزوال
    // تصحيح هام: تمرير asrAngle مباشرة بدون إشارة سالب مزدوجة!
    const asrFactor = 1.0;
    final asrAngle = -_acot(asrFactor + _tan((latitude - decl).abs()));
    final asr = dhuhr + _hourAngle(asrAngle, latitude, decl) / 15.0;

    DateTime toDateTime(double hours) {
      final norm = _fixHour(hours);
      final h = norm.floor();
      final m = ((norm - h) * 60).round();
      if (m >= 60) {
        return DateTime(date.year, date.month, date.day, (h + 1) % 24, 0);
      }
      return DateTime(date.year, date.month, date.day, h, m);
    }

    return [
      PrayerTimeEntry(key: 'fajr', name: 'الفجر', time: toDateTime(fajr)),
      PrayerTimeEntry(key: 'sunrise', name: 'الشروق', time: toDateTime(sunrise)),
      PrayerTimeEntry(key: 'dhuhr', name: 'الظهر', time: toDateTime(dhuhr)),
      PrayerTimeEntry(key: 'asr', name: 'العصر', time: toDateTime(asr)),
      PrayerTimeEntry(key: 'maghrib', name: 'المغرب', time: toDateTime(sunset)),
      PrayerTimeEntry(key: 'isha', name: 'العشاء', time: toDateTime(isha)),
    ];
  }

  /// حساب زاوية القبلة بالدرجات من الشمال الجغرافي باتجاه الكعبة المشرفة
  static double qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.4225;
    const kaabaLng = 39.8262;
    final dLng = _deg2rad(kaabaLng - longitude);
    final lat1 = _deg2rad(latitude);
    final lat2 = _deg2rad(kaabaLat);
    final y = math.sin(dLng);
    final x = math.cos(lat1) * math.tan(lat2) - math.sin(lat1) * math.cos(dLng);
    final deg = _rad2deg(math.atan2(y, x));
    return _fixAngle(deg);
  }

  static ({PrayerTimeEntry next, Duration remaining}) nextPrayer({
    required DateTime now,
    required double latitude,
    required double longitude,
    double? utcOffset,
  }) {
    final effectiveOffset = utcOffset ?? deviceUtcOffset(now);
    final today = calculate(
      date: now,
      latitude: latitude,
      longitude: longitude,
      utcOffset: effectiveOffset,
    );
    for (final p in today) {
      if (p.key == 'sunrise') continue;
      if (p.time.isAfter(now)) {
        return (next: p, remaining: p.time.difference(now));
      }
    }
    final tomorrow = calculate(
      date: now.add(const Duration(days: 1)),
      latitude: latitude,
      longitude: longitude,
      utcOffset: effectiveOffset,
    );
    final fajr = tomorrow.first;
    return (next: fajr, remaining: fajr.time.difference(now));
  }

  static double _julianDay(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d +
        b -
        1524.5;
  }

  static double _hourAngle(double angle, double lat, double decl) {
    final num = -_sin(angle) - _sin(lat) * _sin(decl);
    final den = _cos(lat) * _cos(decl);
    final cosH = (num / den).clamp(-1.0, 1.0);
    return _acos(cosH);
  }

  static double _deg2rad(double d) => d * math.pi / 180.0;
  static double _rad2deg(double r) => r * 180.0 / math.pi;
  static double _sin(double d) => math.sin(_deg2rad(d));
  static double _cos(double d) => math.cos(_deg2rad(d));
  static double _tan(double d) => math.tan(_deg2rad(d));
  static double _asin(double x) => _rad2deg(math.asin(x.clamp(-1.0, 1.0)));
  static double _acos(double x) => _rad2deg(math.acos(x.clamp(-1.0, 1.0)));
  static double _atan2(double y, double x) => _rad2deg(math.atan2(y, x));
  static double _acot(double x) => _rad2deg(math.atan(1.0 / x));
  static double _fixAngle(double a) => a - 360.0 * (a / 360.0).floor();
  static double _fixHour(double h) => h - 24.0 * (h / 24.0).floor();
}
