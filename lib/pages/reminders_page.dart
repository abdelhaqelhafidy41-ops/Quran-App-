import 'package:flutter/material.dart';

import '../data/prayer_times.dart' show formatClock;
import '../data/surahs.dart' show toArabicDigits;
import '../services/adhan_service.dart';
import '../state/app_state.dart';

/// التذكيرات العامة: الورد اليومي، سورة الكهف يوم الجمعة، وصيام النوافل.
/// (تنبيه الأذان والتذكير قبله في إعدادات صفحة مواقيت الصلاة.)
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  static String _clock(int minuteOfDay) =>
      formatClock(DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60));

  Future<void> _pickTime(
      BuildContext context, int current, void Function(int) onPicked) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (t != null) onPicked(t.hour * 60 + t.minute);
  }

  Widget _timeTile(BuildContext context, String label, int minuteOfDay,
      void Function(int) onPicked) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.schedule),
      title: Text(label),
      trailing: Text(_clock(minuteOfDay),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      onTap: () => _pickTime(context, minuteOfDay, onPicked),
    );
  }

  Widget _section(BuildContext context,
      {required IconData icon,
      required String title,
      required List<Widget> children}) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: cs.primary),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final needsKhatma = app.remindWird && !app.khatmaActive;

    return Scaffold(
      appBar: AppBar(title: const Text('التذكيرات')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          const _PermissionBanner(),
          _section(
            context,
            icon: Icons.auto_stories,
            title: 'الورد اليومي',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تذكيري بوردي اليومي'),
                subtitle: const Text('إن أنجزت الورد قبل الموعد لا يصلك تذكير اليوم'),
                value: app.remindWird,
                onChanged: app.setRemindWird,
              ),
              if (app.remindWird)
                _timeTile(context, 'وقت التذكير', app.remindWirdMin,
                    app.setRemindWirdMin),
              if (needsKhatma)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'لا توجد ختمة جارية. ابدأ ختمة من «الورد اليومي والختمة» '
                    'ليصلك التذكير.',
                    style: TextStyle(color: cs.error, fontSize: 13),
                  ),
                ),
            ],
          ),
          _section(
            context,
            icon: Icons.lightbulb_outline,
            title: 'آية اليوم',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('آية كل يوم'),
                subtitle: const Text(
                    'إشعار بآية من القرآن (تتطلب المصحف الكامل ليتنوّع الاختيار)'),
                value: app.remindAyah,
                onChanged: app.setRemindAyah,
              ),
              if (app.remindAyah)
                _timeTile(context, 'وقت التذكير', app.remindAyahMin,
                    app.setRemindAyahMin),
            ],
          ),
          _section(
            context,
            icon: Icons.menu_book,
            title: 'سورة الكهف',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تذكير يوم الجمعة'),
                subtitle: const Text('بقراءة سورة الكهف والصلاة على النبي ﷺ'),
                value: app.remindKahf,
                onChanged: app.setRemindKahf,
              ),
              if (app.remindKahf)
                _timeTile(context, 'وقت التذكير', app.remindKahfMin,
                    app.setRemindKahfMin),
            ],
          ),
          _section(
            context,
            icon: Icons.nightlight_round,
            title: 'صيام النوافل',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('الاثنين والخميس'),
                subtitle: const Text('تنبيه مساء اليوم السابق'),
                value: app.remindFast,
                onChanged: app.setRemindFast,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('الأيام البيض'),
                subtitle: Text(
                    '${toArabicDigits(13)} و${toArabicDigits(14)} و${toArabicDigits(15)} من كل شهر هجري'),
                value: app.remindWhite,
                onChanged: app.setRemindWhite,
              ),
              if (app.remindFast || app.remindWhite) ...[
                _timeTile(context, 'وقت التنبيه (مساء اليوم السابق)',
                    app.remindFastMin, app.setRemindFastMin),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'لا يُنبَّه في رمضان ولا قبل العيدين وأيام التشريق. '
                    'التاريخ الهجري تقريبي وقد يخالف الرؤية بيوم.',
                    style: TextStyle(color: cs.outline, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => AdhanService.testNote(
              title: 'وردك اليومي',
              body: 'هكذا سيظهر التذكير\nلا تدع وردك يفوتك',
            ),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('تجربة تذكير الآن'),
          ),
          const SizedBox(height: 8),
          Text(
            'الأوقات بحسب ساعة جهازك. تُجدوَل التذكيرات لأسبوعين قادمين وتتجدد '
            'كلما فتحت التطبيق.',
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.outline, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// تنبيه بحالة الأذونات اللازمة للتذكيرات (الإشعارات والمنبّهات الدقيقة).
class _PermissionBanner extends StatefulWidget {
  const _PermissionBanner();

  @override
  State<_PermissionBanner> createState() => _PermissionBannerState();
}

class _PermissionBannerState extends State<_PermissionBanner>
    with WidgetsBindingObserver {
  bool _notifications = true;
  bool _exact = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // عودة من إعدادات النظام: نعيد قراءة الحالة.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final n = await AdhanService.notificationsGranted();
    final e = await AdhanService.canExact();
    if (!mounted) return;
    setState(() {
      _notifications = n;
      _exact = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        if (!_notifications)
          Card(
            color: cs.errorContainer,
            child: ListTile(
              leading: Icon(Icons.notifications_off, color: cs.onErrorContainer),
              title: Text('الإشعارات غير مسموحة',
                  style: TextStyle(color: cs.onErrorContainer)),
              subtitle: Text('لن تصلك التذكيرات حتى تسمح بها',
                  style: TextStyle(color: cs.onErrorContainer)),
              trailing: TextButton(
                onPressed: () async {
                  await AdhanService.requestNotifications();
                  await _refresh();
                },
                child: const Text('السماح'),
              ),
            ),
          ),
        if (!_exact)
          Card(
            color: cs.errorContainer,
            child: ListTile(
              leading: Icon(Icons.alarm_off, color: cs.onErrorContainer),
              title: Text('المنبّهات الدقيقة غير مسموحة',
                  style: TextStyle(color: cs.onErrorContainer)),
              subtitle: Text('قد تتأخر التذكيرات دقائق',
                  style: TextStyle(color: cs.onErrorContainer)),
              trailing: TextButton(
                onPressed: AdhanService.openExactSettings,
                child: const Text('فتح'),
              ),
            ),
          ),
      ],
    );
  }
}
