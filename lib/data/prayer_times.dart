import 'dart:math' as math;

import '../l10n/l10n.dart';

/// طريقة حساب المواقيت: زاويتا الفجر والعشاء (أو عشاء بعد المغرب بدقائق).
class CalcMethod {
  const CalcMethod(this.id, this.name, this.fajr,
      {this.isha = 0, this.ishaMinutes = 0});

  final String id;
  final String name;
  final double fajr;

  /// زاوية العشاء بالدرجات (إن كانت 0 فيُستخدم [ishaMinutes]).
  final double isha;
  final int ishaMinutes;
}

const List<CalcMethod> calcMethods = [
  CalcMethod('mwl', 'رابطة العالم الإسلامي', 18, isha: 17),
  CalcMethod('egypt', 'الهيئة المصرية العامة للمساحة', 19.5, isha: 17.5),
  CalcMethod('makkah', 'أم القرى (مكة المكرمة)', 18.5, ishaMinutes: 90),
  CalcMethod('karachi', 'جامعة العلوم الإسلامية بكراتشي', 18, isha: 18),
  CalcMethod('isna', 'أمريكا الشمالية (ISNA)', 15, isha: 15),
  CalcMethod('kuwait', 'الكويت', 18, isha: 17.5),
  CalcMethod('qatar', 'قطر', 18, ishaMinutes: 90),
  CalcMethod('algeria', 'الجزائر', 18, isha: 17),
  CalcMethod('morocco', 'المغرب (الفجر ١٩° والعشاء ١٧°)', 19, isha: 17),
];

CalcMethod calcMethodById(String id) =>
    calcMethods.firstWhere((m) => m.id == id, orElse: () => calcMethods.first);

/// أسماء الصلوات بالترتيب (بلغة الواجهة)، وهو ترتيب [PrayerTimes.all] ومؤشرات التعديل اليدوي.
List<String> get prayerNames => [
      tr('الفجر'),
      tr('الشروق'),
      tr('الظهر'),
      tr('العصر'),
      tr('المغرب'),
      tr('العشاء'),
    ];

class PrayerTimes {
  const PrayerTimes({
    required this.offset,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  /// فرق توقيت المدينة عن UTC في هذا اليوم.
  final Duration offset;

  /// كل الأوقات لحظات حقيقية (UTC). للعرض استخدم [wall].
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  List<DateTime> get all => [fajr, sunrise, dhuhr, asr, maghrib, isha];

  /// ساعة الحائط في المدينة (الحقول hour/minute صالحة للعرض).
  DateTime wall(DateTime instant) => instant.toUtc().add(offset);
}

/// يحوّل كل الأرقام في النص إلى أرقام هندية (٠١٢...) في العربية، ويتركها كما هي في غيرها.
String arabicDigitsIn(String s) {
  if (!L10n.isAr) return s;
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

/// تنسيق ساعة الحائط: عربي «٥:١٢ ص»، إنجليزي «5:12 AM»، فرنسي «05:12».
String formatClock(DateTime wall) {
  final m = wall.minute.toString().padLeft(2, '0');
  if (L10n.lang == 'fr') {
    return '${wall.hour.toString().padLeft(2, '0')}:$m';
  }
  final h = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  if (L10n.lang == 'en') return '$h:$m ${wall.hour < 12 ? 'AM' : 'PM'}';
  return '${arabicDigitsIn('$h:$m')} ${wall.hour < 12 ? 'ص' : 'م'}';
}

/// حساب المواقيت فلكيًا دون إنترنت (خوارزمية PrayTimes المعروفة).
/// التوقيت المحلي هو توقيت الجهاز بما فيه التوقيت الصيفي.
class PrayerCalculator {
  static double _dtr(double d) => d * math.pi / 180;
  static double _rtd(double r) => r * 180 / math.pi;
  static double _sin(double d) => math.sin(_dtr(d));
  static double _cos(double d) => math.cos(_dtr(d));
  static double _tan(double d) => math.tan(_dtr(d));
  static double _arcsin(double x) => _rtd(math.asin(x));
  static double _arccos(double x) => _rtd(math.acos(x));
  static double _arctan2(double y, double x) => _rtd(math.atan2(y, x));
  static double _arccot(double x) => _rtd(math.atan(1 / x));

  static double _fix(double a, double b) {
    a = a - b * (a / b).floor();
    return a < 0 ? a + b : a;
  }

  static double _julian(int year, int month, int day) {
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    final a = (year / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (year + 4716)).floorToDouble() +
        (30.6001 * (month + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// (الميل الشمسي، معادلة الزمن)
  static (double, double) _sun(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(_arctan2(_cos(e) * _sin(l), _cos(l)), 360) / 15;
    final eqt = q / 15 - _fix(ra, 24);
    final decl = _arcsin(_sin(e) * _sin(l));
    return (decl, eqt);
  }

  /// يحسب مواقيت اليوم [year]-[month]-[day] (تاريخ المدينة) لمدينة بفرق توقيت
  /// [utcOffset] عن UTC. null عند تعذّر الحساب (مناطق قطبية).
  /// [adjustMinutes]: ست قيم (الفجر، الشروق، الظهر، العصر، المغرب، العشاء).
  static PrayerTimes? compute(
    int year,
    int month,
    int day,
    double lat,
    double lng,
    CalcMethod method, {
    required Duration utcOffset,
    bool hanafi = false,
    List<int>? adjustMinutes,
  }) {
    final tz = utcOffset.inMinutes / 60.0;
    final jd = _julian(year, month, day) - lng / (15 * 24);

    double midDay(double t) => _fix(12 - _sun(jd + t).$2, 24);

    double angleTime(double angle, double t, {required bool ccw}) {
      final decl = _sun(jd + t).$1;
      final noon = midDay(t);
      final v = (-_sin(angle) - _sin(decl) * _sin(lat)) /
          (_cos(decl) * _cos(lat));
      if (v > 1 || v < -1) return double.nan;
      final t2 = _arccos(v) / 15;
      return noon + (ccw ? -t2 : t2);
    }

    double asrTime(double factor, double t) {
      final decl = _sun(jd + t).$1;
      final angle = -_arccot(factor + _tan((lat - decl).abs()));
      return angleTime(angle, t, ccw: false);
    }

    const riseSet = 0.833;
    var fajr = angleTime(method.fajr, 5 / 24, ccw: true);
    var sunrise = angleTime(riseSet, 6 / 24, ccw: true);
    var dhuhr = midDay(12 / 24);
    var asr = asrTime(hanafi ? 2 : 1, 13 / 24);
    var sunset = angleTime(riseSet, 18 / 24, ccw: false);
    var maghrib = sunset;
    var isha = method.ishaMinutes > 0
        ? double.nan
        : angleTime(method.isha, 18 / 24, ccw: false);

    // التحويل إلى التوقيت المحلي.
    final shift = tz - lng / 15;
    fajr += shift;
    sunrise += shift;
    dhuhr += shift;
    asr += shift;
    sunset += shift;
    maghrib += shift;
    isha += shift;

    if (sunrise.isNaN || sunset.isNaN) return null;

    // خطوط العرض العالية: تقدير الفجر والعشاء بنسبة من الليل.
    final night = _fix(sunrise - sunset, 24);
    double diff(double a, double b) => _fix(b - a, 24);
    final fajrMax = method.fajr / 60 * night;
    if (fajr.isNaN || diff(fajr, sunrise) > fajrMax) {
      fajr = sunrise - fajrMax;
    }
    if (method.ishaMinutes > 0) {
      isha = maghrib + method.ishaMinutes / 60;
    } else {
      final ishaMax = method.isha / 60 * night;
      if (isha.isNaN || diff(sunset, isha) > ishaMax) {
        isha = sunset + ishaMax;
      }
    }
    if (isha < maghrib) isha += 24;

    final adj = adjustMinutes ?? const [0, 0, 0, 0, 0, 0];
    // ساعة حائط المدينة -> لحظة UTC حقيقية.
    DateTime toInstant(double hours, int extra) =>
        DateTime.utc(year, month, day, 0, (hours * 60).round() + extra)
            .subtract(utcOffset);

    return PrayerTimes(
      offset: utcOffset,
      fajr: toInstant(fajr, adj[0]),
      sunrise: toInstant(sunrise, adj[1]),
      dhuhr: toInstant(dhuhr, adj[2]),
      asr: toInstant(asr, adj[3]),
      maghrib: toInstant(maghrib, adj[4]),
      isha: toInstant(isha, adj[5]),
    );
  }

  // ------------------------------------------------------------ التاريخ الهجري

  static List<String> get hijriMonths => [
        tr('محرم'),
        tr('صفر'),
        tr('ربيع الأول'),
        tr('ربيع الآخر'),
        tr('جمادى الأولى'),
        tr('جمادى الآخرة'),
        tr('رجب'),
        tr('شعبان'),
        tr('رمضان'),
        tr('شوال'),
        tr('ذو القعدة'),
        tr('ذو الحجة'),
      ];

  /// تاريخ هجري تقريبي (الخوارزمية الحسابية)؛ قد يختلف يومًا عن الرؤية الرسمية.
  /// يعيد (السنة، الشهر 1..12، اليوم).
  static (int, int, int) hijri(DateTime date) {
    final jdn = (_julian(date.year, date.month, date.day) + 0.5).floor();
    var l = jdn - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final m = (24 * l) ~/ 709;
    final d = l - (709 * m) ~/ 24;
    final y = 30 * n + j - 30;
    return (y, m, d);
  }
}
