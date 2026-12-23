import 'prayer_times.dart';

/// أدوات التقويم الهجري فوق [PrayerCalculator.hijri] (الحسابي الجدولي).
/// قد يختلف يومًا واحدًا عن الرؤية الرسمية في بلدك.

int _key(int y, int m, int d) => y * 10000 + m * 100 + d;

/// التاريخ الميلادي (UTC منتصف الليل) الموافق [y]-[m]-[d] هجري.
DateTime gregorianOfHijri(int y, int m, int d) {
  final now = DateTime.now();
  final (ty, tm, td) = PrayerCalculator.hijri(now);
  final approx = (y - ty) * 354.367 + (m - tm) * 29.5306 + (d - td);
  var g = DateTime.utc(now.year, now.month, now.day)
      .add(Duration(days: approx.round()));
  final target = _key(y, m, d);
  for (var i = 0; i < 20; i++) {
    final (hy, hm, hd) = PrayerCalculator.hijri(g);
    final k = _key(hy, hm, hd);
    if (k == target) return g;
    g = g.add(Duration(days: k < target ? 1 : -1));
  }
  return g;
}

/// عدد أيام الشهر الهجري (٢٩ أو ٣٠).
int hijriMonthLength(int y, int m) {
  final ny = m == 12 ? y + 1 : y;
  final nm = m == 12 ? 1 : m + 1;
  return gregorianOfHijri(ny, nm, 1)
      .difference(gregorianOfHijri(y, m, 1))
      .inDays;
}

class HijriOccasion {
  const HijriOccasion(this.month, this.day, this.name, [this.note]);
  final int month;
  final int day;
  final String name;
  final String? note;
}

/// مناسبات ثابتة متفق عليها فقط (دون ما اختُلف في تاريخه).
const List<HijriOccasion> hijriOccasions = [
  HijriOccasion(1, 1, 'رأس السنة الهجرية'),
  HijriOccasion(1, 10, 'يوم عاشوراء', 'يُسنّ صيامه مع التاسع أو الحادي عشر'),
  HijriOccasion(9, 1, 'أول رمضان'),
  HijriOccasion(9, 21, 'بداية العشر الأواخر من رمضان',
      'تُلتمس فيها ليلة القدر'),
  HijriOccasion(10, 1, 'عيد الفطر', 'يحرم صيامه'),
  HijriOccasion(12, 1, 'بداية عشر ذي الحجة'),
  HijriOccasion(12, 9, 'يوم عرفة', 'يُسنّ صيامه لغير الحاج'),
  HijriOccasion(12, 10, 'عيد الأضحى', 'يحرم صيامه'),
  HijriOccasion(12, 11, 'أيام التشريق', 'أيام أكل وشرب وذكر لله (١١–١٣)'),
];

/// مناسبات الشهر [month] مرتبة باليوم.
List<HijriOccasion> occasionsOfMonth(int month) =>
    hijriOccasions.where((o) => o.month == month).toList()
      ..sort((a, b) => a.day.compareTo(b.day));

/// الأيام البيض: ١٣ و١٤ و١٥ من كل شهر هجري.
bool isWhiteDay(int hijriDay) => hijriDay >= 13 && hijriDay <= 15;
