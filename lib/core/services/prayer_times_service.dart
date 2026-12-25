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

/// حاسبة مواقيت الصلاة الفلكية أوفلاين (وفق طريقة الهيئة المصرية العامة للمساحة افتراضياً)
class PrayerTimesService {
  PrayerTimesService._();

  static const List<CityCoordinate> cities = [
    CityCoordinate(name: 'القاهرة، مصر', latitude: 30.0444, longitude: 31.2357, utcOffset: 2),
    CityCoordinate(name: 'الإسكندرية، مصر', latitude: 31.2001, longitude: 29.9187, utcOffset: 2),
    CityCoordinate(name: 'الجيزة، مصر', latitude: 30.0131, longitude: 31.2089, utcOffset: 2),
    CityCoordinate(name: 'المنصورة، مصر', latitude: 31.0409, longitude: 31.3785, utcOffset: 2),
    CityCoordinate(name: 'طنطا، مصر', latitude: 30.7865, longitude: 31.0004, utcOffset: 2),
    CityCoordinate(name: 'الزقازيق، مصر', latitude: 30.5877, longitude: 31.5020, utcOffset: 2),
    CityCoordinate(name: 'أسيوط، مصر', latitude: 27.1809, longitude: 31.1837, utcOffset: 2),
    CityCoordinate(name: 'الأقصر، مصر', latitude: 25.6872, longitude: 32.6396, utcOffset: 2),
    CityCoordinate(name: 'أسوان، مصر', latitude: 24.0889, longitude: 32.8998, utcOffset: 2),
    CityCoordinate(name: 'مكة المكرمة', latitude: 21.3891, longitude: 39.8579, utcOffset: 3),
    CityCoordinate(name: 'المدينة المنورة', latitude: 24.5247, longitude: 39.5692, utcOffset: 3),
    CityCoordinate(name: 'الرياض، السعودية', latitude: 24.7136, longitude: 46.6753, utcOffset: 3),
    CityCoordinate(name: 'دبي، الإمارات', latitude: 25.2048, longitude: 55.2708, utcOffset: 4),
    CityCoordinate(name: 'الكويت', latitude: 29.3759, longitude: 47.9774, utcOffset: 3),
    CityCoordinate(name: 'عمّان، الأردن', latitude: 31.9454, longitude: 35.9284, utcOffset: 3),
    CityCoordinate(name: 'الرباط، المغرب', latitude: 34.0209, longitude: -6.8416, utcOffset: 1),
  ];

  static List<PrayerTimeEntry> calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    required double utcOffset,
    double fajrAngle = 19.5, // الهيئة المصرية العامة للمساحة
    double ishaAngle = 17.5,
  }) {
    final jd = _julianDay(date.year, date.month, date.day);
    final d = jd - 2451545.0;

    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g));
    final e = 23.439 - 0.00000036 * d;

    final ra = _atan2(_cos(e) * _sin(l), _cos(l)) / 15.0;
    final decl = _asin(_sin(e) * _sin(l));
    final eqt = q / 15.0 - _fixHour(ra);

    final dhuhr = 12.0 + utcOffset - longitude / 15.0 - eqt;
    final sunrise = dhuhr - _hourAngle(0.833, latitude, decl) / 15.0;
    final sunset = dhuhr + _hourAngle(0.833, latitude, decl) / 15.0;
    final fajr = dhuhr - _hourAngle(fajrAngle, latitude, decl) / 15.0;
    final isha = dhuhr + _hourAngle(ishaAngle, latitude, decl) / 15.0;

    final asrFactor = 1.0; // الشافعي / الجمهور (ومصر)
    final asrAngle = -_acot(asrFactor + _tan((latitude - decl).abs()));
    final asr = dhuhr + _hourAngle(-asrAngle, latitude, decl) / 15.0;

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

  static ({PrayerTimeEntry next, Duration remaining}) nextPrayer({
    required DateTime now,
    required double latitude,
    required double longitude,
    required double utcOffset,
  }) {
    final today = calculate(
      date: now,
      latitude: latitude,
      longitude: longitude,
      utcOffset: utcOffset,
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
      utcOffset: utcOffset,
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
