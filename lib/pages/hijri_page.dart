import 'package:flutter/material.dart';

import '../data/hijri.dart';
import '../data/prayer_times.dart';
import '../data/surahs.dart';
import '../state/app_state.dart';

const _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// التقويم الهجري والمناسبات وإمساكية رمضان.
class HijriPage extends StatelessWidget {
  const HijriPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('التقويم الهجري'),
          bottom: const TabBar(tabs: [
            Tab(text: 'التقويم والمناسبات'),
            Tab(text: 'إمساكية رمضان'),
          ]),
        ),
        body: const TabBarView(children: [_CalendarTab(), _RamadanTab()]),
      ),
    );
  }
}

// ------------------------------------------------------------------ التقويم

class _CalendarTab extends StatefulWidget {
  const _CalendarTab();

  @override
  State<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<_CalendarTab> {
  late int _y;
  late int _m;

  @override
  void initState() {
    super.initState();
    final (y, m, _) = PrayerCalculator.hijri(DateTime.now());
    _y = y;
    _m = m;
  }

  void _shift(int delta) {
    var m = _m + delta;
    var y = _y;
    while (m > 12) {
      m -= 12;
      y++;
    }
    while (m < 1) {
      m += 12;
      y--;
    }
    setState(() {
      _y = y;
      _m = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final (ty, tm, td) = PrayerCalculator.hijri(now);
    final first = gregorianOfHijri(_y, _m, 1);
    final len = hijriMonthLength(_y, _m);
    final lead = (first.weekday + 1) % 7; // السبت = 0
    final monthOccasions = occasionsOfMonth(_m);
    final occasionDays = {for (final o in monthOccasions) o.day};
    final upcoming = _upcoming(now);

    const heads = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];

    return ListView(
      padding: EdgeInsets.fromLTRB(
          12, 8, 12, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.today),
            title: Text(
                '${toArabicDigits(td)} ${PrayerCalculator.hijriMonths[tm - 1]} ${toArabicDigits(ty)} هـ'),
            subtitle: Text(
                '${_weekdays[now.weekday - 1]} ${toArabicDigits(now.day)}/${toArabicDigits(now.month)}/${toArabicDigits(now.year)} م'),
          ),
        ),
        Row(
          children: [
            IconButton(
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_right)),
            Expanded(
              child: Text(
                '${PrayerCalculator.hijriMonths[_m - 1]} ${toArabicDigits(_y)} هـ',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_left)),
          ],
        ),
        Row(
          children: [
            for (final h in heads)
              Expanded(
                child: Center(
                  child: Text(h,
                      style: TextStyle(
                          color: cs.outline, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.95,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (var d = 1; d <= len; d++)
              _dayCell(cs, d, first.add(Duration(days: d - 1)),
                  today: _y == ty && _m == tm && d == td,
                  occasion: occasionDays.contains(d)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 12, children: [
          _legend(cs.primary, 'اليوم'),
          _legend(cs.tertiary, 'مناسبة'),
          _legend(cs.secondaryContainer, 'الأيام البيض'),
        ]),
        if (monthOccasions.isNotEmpty) ...[
          const Divider(height: 28),
          Text('مناسبات هذا الشهر',
              style: Theme.of(context).textTheme.titleMedium),
          for (final o in monthOccasions)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                  radius: 16, child: Text(toArabicDigits(o.day))),
              title: Text(o.name),
              subtitle: o.note == null ? null : Text(o.note!),
            ),
        ],
        const Divider(height: 28),
        Text('المناسبات القادمة',
            style: Theme.of(context).textTheme.titleMedium),
        for (final u in upcoming)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(u.$1.name),
            subtitle: Text(
                '${toArabicDigits(u.$1.day)} ${PrayerCalculator.hijriMonths[u.$1.month - 1]} • '
                '${toArabicDigits(u.$2.day)}/${toArabicDigits(u.$2.month)}/${toArabicDigits(u.$2.year)} م'),
            trailing: Text(u.$3 == 0
                ? 'اليوم'
                : 'بعد ${toArabicDigits(u.$3)} يوم'),
          ),
        const SizedBox(height: 12),
        Text(
          'التقويم حسابي (جدولي) وقد يختلف يومًا عن الرؤية الرسمية في بلدك. '
          'الأيام البيض: ${toArabicDigits(13)} و${toArabicDigits(14)} و${toArabicDigits(15)} من كل شهر هجري.',
          style: TextStyle(color: cs.outline, fontSize: 12),
        ),
      ],
    );
  }

  Widget _legend(Color c, String t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 12)),
        ],
      );

  Widget _dayCell(ColorScheme cs, int d, DateTime g,
      {required bool today, required bool occasion}) {
    final white = isWhiteDay(d);
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: today
            ? cs.primary
            : white
                ? cs.secondaryContainer
                : null,
        borderRadius: BorderRadius.circular(10),
        border: occasion ? Border.all(color: cs.tertiary, width: 2) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(toArabicDigits(d),
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: today ? cs.onPrimary : null)),
          Text(toArabicDigits(g.day),
              style: TextStyle(
                  fontSize: 10,
                  color: today ? cs.onPrimary : cs.outline)),
        ],
      ),
    );
  }

  /// أقرب خمس مناسبات قادمة: (المناسبة، تاريخها الميلادي، الأيام المتبقية).
  List<(HijriOccasion, DateTime, int)> _upcoming(DateTime now) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final (hy, _, _) = PrayerCalculator.hijri(now);
    final out = <(HijriOccasion, DateTime, int)>[];
    for (final y in [hy, hy + 1]) {
      for (final o in hijriOccasions) {
        final g = gregorianOfHijri(y, o.month, o.day);
        final left = g.difference(today).inDays;
        if (left >= 0) out.add((o, g, left));
      }
    }
    out.sort((a, b) => a.$3.compareTo(b.$3));
    return out.take(5).toList();
  }
}

// ------------------------------------------------------------------ رمضان

class _RamadanTab extends StatelessWidget {
  const _RamadanTab();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;

    if (app.lat == null || app.lng == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('حدّد موقعك من «مواقيت الصلاة» ليُحسب جدول الإمساك والإفطار.',
              textAlign: TextAlign.center),
        ),
      );
    }

    final (y, m, d) = PrayerCalculator.hijri(DateTime.now());
    // بعد رمضان نعرض إمساكية العام القادم.
    final ry = (m > 9 || (m == 9 && d >= 30)) ? y + 1 : y;
    final start = gregorianOfHijri(ry, 9, 1);
    final len = hijriMonthLength(ry, 9);
    final today = app.locationToday();

    final rows = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(
          'رمضان ${toArabicDigits(ry)} هـ • ${app.placeName ?? ''}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'الإمساك عند أذان الفجر والإفطار عند المغرب بحسب إعدادات مواقيتك. '
          'قد يتأخر بدء الشهر أو يتقدم يومًا عن الرؤية الرسمية.',
          style: TextStyle(color: cs.outline, fontSize: 12),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        color: cs.primaryContainer,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: const Row(
          children: [
            SizedBox(width: 30, child: Text('اليوم')),
            Expanded(flex: 3, child: Text('التاريخ')),
            Expanded(flex: 2, child: Text('الإمساك')),
            Expanded(flex: 2, child: Text('الإفطار')),
          ],
        ),
      ),
    ];

    for (var i = 0; i < len; i++) {
      final date = start.add(Duration(days: i));
      final t = app.prayerTimesFor(date);
      final isToday = date == today;
      rows.add(Container(
        color: isToday ? cs.secondaryContainer : null,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Row(
          children: [
            SizedBox(
                width: 30,
                child: Text(toArabicDigits(i + 1),
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(
              flex: 3,
              child: Text(
                  '${_weekdays[date.weekday - 1]} ${toArabicDigits(date.day)}/${toArabicDigits(date.month)}',
                  style: const TextStyle(fontSize: 13)),
            ),
            Expanded(
                flex: 2,
                child: Text(t == null ? '—' : formatClock(t.wall(t.fajr)))),
            Expanded(
                flex: 2,
                child: Text(t == null ? '—' : formatClock(t.wall(t.maghrib)))),
          ],
        ),
      ));
    }

    return ListView(
      padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: rows,
    );
  }
}
