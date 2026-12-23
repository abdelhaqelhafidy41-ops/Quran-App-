import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import 'adhkar_page.dart';
import 'bookmarks_page.dart';
import 'hijri_page.dart';
import 'prayer_page.dart';
import 'reminders_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'tasbih_page.dart';
import 'wird_page.dart';
import 'zakat_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  void _open(BuildContext context, Widget page) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    Widget tile(IconData icon, String title, String subtitle, Widget page) =>
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          color: cs.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cs.outlineVariant.withOpacity(.45)),
          ),
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFFD6B66D).withOpacity(.65)),
              ),
              child: Icon(icon, color: cs.onPrimaryContainer, size: 21),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(subtitle),
            trailing: Icon(iconForward, color: cs.primary),
            onTap: () => _open(context, page),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(tr('المزيد'))),
      body: ListView(
        children: [
          tile(
            Icons.auto_stories,
            tr('الورد اليومي والختمة'),
            app.repo.fullQuran && app.khatmaActive
                ? tr('أتممت {a} من {b} صفحة', {
                    'a': toArabicDigits(app.khatmaPage),
                    'b': toArabicDigits(AppState.totalPages),
                  })
                : tr('خطة لختم القرآن بورد يومي'),
            const WirdPage(),
          ),
          tile(
            Icons.notifications_active_outlined,
            tr('التذكيرات'),
            app.remindWird ||
                    app.remindKahf ||
                    app.remindAyah ||
                    app.remindFast ||
                    app.remindWhite
                ? tr('مفعّلة')
                : tr('الورد اليومي وسورة الكهف وصيام النوافل'),
            const RemindersPage(),
          ),
          tile(Icons.access_time, tr('مواقيت الصلاة'),
              tr('تُحسب من موقعك دون إنترنت'), const PrayerPage()),
          tile(Icons.bookmark_outline, tr('العلامات'),
              tr('الآيات التي حفظتها'), const BookmarksPage()),
          tile(
            Icons.insights,
            tr('إحصاءات القراءة'),
            app.readStreak > 0
                ? tr('سلسلتك الحالية {n} يوم',
                    {'n': toArabicDigits(app.readStreak)})
                : tr('وقت قراءتك وسلسلة الأيام'),
            const StatsPage(),
          ),
          tile(Icons.wb_twilight, tr('الأذكار'),
              tr('الصباح والمساء والنوم وبعد الصلاة مع عدّاد'),
              const AdhkarPage()),
          tile(Icons.calendar_month, tr('التقويم الهجري'),
              tr('المناسبات وإمساكية رمضان'), const HijriPage()),
          tile(Icons.calculate_outlined, tr('حاسبة الزكاة'),
              tr('النصاب ومقدار زكاة المال'), const ZakatPage()),
          tile(Icons.radio_button_checked, tr('المسبحة'), tr('عدّاد الأذكار'),
              const TasbihPage()),
          tile(Icons.settings_outlined, tr('الإعدادات'),
              tr('القراءة والمظهر والتلاوة'), const SettingsPage()),
        ],
      ),
    );
  }
}
