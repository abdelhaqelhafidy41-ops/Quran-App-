import 'dart:convert';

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

String _d(int n) => toArabicDigits(n);

/// أقرب مناسبة هجرية ثابتة (من [hijriOccasions]) من تاريخ [date]، نصًّا للعرض.
String _nextOccasion(DateTime date) {
  final today = DateTime.utc(date.year, date.month, date.day);
  final (hy, _, _) = PrayerCalculator.hijri(date);
  HijriOccasion? best;
  var bestLeft = 1 << 30;
  for (final y in [hy, hy + 1]) {
    for (final o in hijriOccasions) {
      final left = gregorianOfHijri(y, o.month, o.day).difference(today).inDays;
      if (left >= 0 && left < bestLeft) {
        bestLeft = left;
        best = o;
      }
    }
  }
  if (best == null) return '';
  return bestLeft == 0
      ? 'اليوم: ${best.name}'
      : '${best.name} بعد ${_d(bestLeft)} يوم';
}

/// يبني JSON ويدجتات الشاشة الرئيسية من حالة التطبيق. كل النصوص منسَّقة وجاهزة؛
/// الأقسام اليومية (مواقيت، هجري، آية) تغطي عدة أيام ليبقى الويدجت صحيحًا
/// بعد منتصف الليل حتى لو لم يُفتح التطبيق. يقرأه WidgetHub في الجانب الأصلي.
String buildWidgetJson(AppState app) {
  final now = DateTime.now();
  final out = <String, Object?>{};

  // الصلاة القادمة ومواقيت اليوم
  if (app.lat != null && app.lng != null) {
    final base = app.locationToday();
    final prayers = <Map<String, Object>>[];
    final today = <Map<String, Object>>[];
    for (var i = 0; i < 3; i++) {
      final date = base.add(Duration(days: i));
      final t = app.prayerTimesFor(date);
      if (t == null) continue;
      final items = <Map<String, String>>[];
      for (var k = 0; k < prayerNames.length; k++) {
        final at = t.all[k];
        final clock = formatClock(t.wall(at));
        prayers.add({
          'name': prayerNames[k],
          'time': at.millisecondsSinceEpoch,
          'clock': clock,
        });
        items.add({'name': prayerNames[k], 'clock': clock});
      }
      today.add({
        'day': AppState.dayKey(date),
        'title': 'مواقيت اليوم • ${app.placeName ?? ''}',
        'items': items,
      });
    }
    out['prayers'] = prayers;
    out['today'] = today;
    out['place'] = app.placeName ?? '';
  }

  // الورد والختمة
  if (app.khatmaActive) {
    final end = app.khatmaTodayEnd;
    final start = app.khatmaYesterdayEnd + 1;
    final done = app.wirdDays.contains(AppState.dayKey(now));
    out['wird'] = {
      'title': 'الورد اليومي',
      'big': start >= end
          ? 'صفحة ${_d(end)}'
          : 'صفحات ${_d(start)}–${_d(end)}',
      'sub': '${done ? 'أنجزتَ ورد اليوم • ' : ''}'
          '${_d(app.khatmaPage)} من ${_d(AppState.totalPages)} صفحة'
          '${app.wirdStreak > 0 ? ' • سلسلة ${_d(app.wirdStreak)}' : ''}',
    };
  } else {
    out['wird'] = {
      'title': 'الورد اليومي',
      'big': 'ابدأ ختمة',
      'sub': 'اختر مدّتها من التطبيق',
    };
  }

  // متابعة القراءة
  final s = app.lastSurah;
  out['last'] = s == null
      ? {'title': 'متابعة القراءة', 'big': 'ابدأ القراءة', 'sub': 'افتح التطبيق'}
      : {
          'title': 'متابعة القراءة',
          'big': 'سورة ${allSurahs[s - 1].arabic}',
          'sub': 'الآية ${_d(app.lastAyah ?? 1)}',
        };

  // إحصاءات القراءة
  final mins = (app.secondsOn(now) / 60).round();
  out['stats'] = {
    'title': 'إحصاءات القراءة',
    'big': app.readStreak == 0 ? 'ابدأ سلسلتك' : 'سلسلة ${_d(app.readStreak)} يوم',
    'sub': 'اليوم ${_d(mins)} د • أطول سلسلة ${_d(app.bestReadStreak)}',
  };

  // التاريخ الهجري (٧ أيام) وآية اليوم (٧ أيام)
  final hijri = <Map<String, Object>>[];
  final ayah = <Map<String, Object>>[];
  for (var i = 0; i < 7; i++) {
    final date = DateTime(now.year, now.month, now.day + i);
    final (hy, hm, hd) = PrayerCalculator.hijri(date);
    hijri.add({
      'day': AppState.dayKey(date),
      'title':
          '${_weekdays[date.weekday - 1]} ${_d(date.day)}/${_d(date.month)}/${_d(date.year)} م',
      'big': '${_d(hd)} ${PrayerCalculator.hijriMonths[hm - 1]} ${_d(hy)}',
      'sub': _nextOccasion(date),
    });
    final v = app.ayahOfDay(date);
    if (v != null) {
      ayah.add({
        'day': AppState.dayKey(date),
        'title': 'آية اليوم',
        'big': '﴿${v.text}﴾',
        'sub': 'سورة ${allSurahs[v.surah - 1].arabic} • الآية ${_d(v.ayah)}',
      });
    }
  }
  out['hijri'] = hijri;
  if (ayah.isNotEmpty) out['ayah'] = ayah;

  return jsonEncode(out);
}
