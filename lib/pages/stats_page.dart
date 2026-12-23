import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../state/app_state.dart';

/// إحصاءات القراءة: وقت اليوم، وآخر ٧ أيام، وسلسلة الأيام المتتالية.
/// الوقت يُحتسب أثناء فتح صفحة القراءة والتطبيق أمامك (يتوقف عند الخمول الطويل).
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  static const _days = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];

  static String _dur(int seconds) {
    final m = (seconds / 60).round();
    if (m < 60) return '${toArabicDigits(m)} د';
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0
        ? '${toArabicDigits(h)} س'
        : '${toArabicDigits(h)} س ${toArabicDigits(r)} د';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final week = [
      for (var i = 6; i >= 0; i--)
        DateTime(now.year, now.month, now.day - i),
    ];
    final secs = [for (final d in week) app.secondsOn(d)];
    final maxSecs = secs.fold<int>(60, (a, b) => b > a ? b : a);
    final weekTotal = secs.fold<int>(0, (a, b) => a + b);

    Widget stat(IconData icon, String value, String label) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Column(
                children: [
                  Icon(icon, color: cs.primary),
                  const SizedBox(height: 6),
                  Text(value,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.outline, fontSize: 12)),
                ],
              ),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('إحصاءات القراءة')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            12, 8, 12, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Row(
            children: [
              stat(Icons.local_fire_department,
                  '${toArabicDigits(app.readStreak)} يوم', 'السلسلة الحالية'),
              stat(Icons.emoji_events_outlined,
                  '${toArabicDigits(app.bestReadStreak)} يوم', 'أطول سلسلة'),
            ],
          ),
          Row(
            children: [
              stat(Icons.today, _dur(app.secondsOn(now)), 'اليوم'),
              stat(Icons.date_range, _dur(weekTotal), 'آخر ٧ أيام'),
              stat(Icons.all_inclusive, _dur(app.totalReadSeconds), 'الإجمالي'),
            ],
          ),
          const SizedBox(height: 12),
          Text('آخر ٧ أيام', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(secs[i] == 0 ? '' : _dur(secs[i]),
                            style: const TextStyle(fontSize: 10)),
                        const SizedBox(height: 4),
                        Container(
                          height: 6 + 90 * (secs[i] / maxSecs),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: secs[i] >= AppState.readStreakMinSeconds
                                ? cs.primary
                                : cs.outlineVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(_days[week[i].weekday - 1],
                            style: TextStyle(color: cs.outline)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'يُحتسب اليوم في السلسلة إذا قرأتَ فيه دقيقة على الأقل. '
            'لا يُحتسب الوقت عند الاستماع فقط أو عند ترك الصفحة دون لمس أكثر من ٥ دقائق.',
            style: TextStyle(color: cs.outline, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
