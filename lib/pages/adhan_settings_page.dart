import 'package:flutter/material.dart';

import '../data/muezzins.dart';
import '../data/prayer_times.dart';
import '../services/adhan_service.dart';
import '../state/app_state.dart';
import 'muezzins_page.dart';

/// إعدادات الأذان والتذكير: الصوت، الشدّة، الصلوات، التذكير قبل الأذان، والتجربة.
class AdhanSettingsPage extends StatefulWidget {
  const AdhanSettingsPage({super.key});

  @override
  State<AdhanSettingsPage> createState() => _AdhanSettingsPageState();
}

class _AdhanSettingsPageState extends State<AdhanSettingsPage>
    with WidgetsBindingObserver {
  bool _notifications = true;
  bool _exact = true;
  bool _customSound = false;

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
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final n = await AdhanService.notificationsGranted();
    final e = await AdhanService.canExact();
    final c = await AdhanService.hasCustomSound();
    if (!mounted) return;
    setState(() {
      _notifications = n;
      _exact = e;
      _customSound = c;
    });
  }

  Future<void> _testAdhan(AppState app) async {
    await AdhanService.requestNotifications();
    final next = app.nextPrayer();
    final i = next?.index ?? 2;
    final m = app.adhanMessage(i, next?.at ?? DateTime.now());
    await AdhanService.testAdhan(title: m.title, body: m.body);
  }

  Future<void> _testReminder(AppState app) async {
    await AdhanService.requestNotifications();
    final next = app.nextPrayer();
    final i = next?.index ?? 2;
    final at =
        DateTime.now().add(Duration(minutes: app.reminderMinutes));
    final m = app.reminderMessage(i, next?.at ?? at);
    await AdhanService.testReminder(
        title: m.title, body: m.body, prayerAt: at);
  }

  Widget _header(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final fullAvailable = _customSound || app.adhanVoice.isNotEmpty;
    final effectiveSound =
        (!fullAvailable && app.adhanSound == AdhanSound.full)
            ? AdhanSound.tone
            : app.adhanSound;

    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات الأذان')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تفعيل تنبيهات الصلاة'),
            subtitle: const Text('الأذان والتذكير، حتى والتطبيق مغلق'),
            value: app.adhanEnabled,
            onChanged: (v) async {
              app.setAdhanEnabled(v);
              if (v) {
                await AdhanService.requestNotifications();
                await _refresh();
              }
            },
          ),
          if (!_notifications)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.notifications_off, color: cs.error),
              title: const Text('الإشعارات غير مسموحة'),
              subtitle: const Text(
                  'فعّلها من إعدادات التطبيق في النظام حتى تصلك التنبيهات'),
              trailing: TextButton(
                onPressed: () async {
                  await AdhanService.requestNotifications();
                  await _refresh();
                },
                child: const Text('السماح'),
              ),
            ),
          if (!_exact)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.alarm_off, color: cs.error),
              title: const Text('المنبّهات الدقيقة غير مسموحة'),
              subtitle: const Text(
                  'قد يتأخر التنبيه دقائق. اسمح بـ«المنبّهات والتذكيرات» للتطبيق'),
              trailing: TextButton(
                onPressed: AdhanService.openExactSettings,
                child: const Text('فتح'),
              ),
            ),
          _header(context, 'صوت التنبيه'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AdhanSound>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                    value: AdhanSound.full,
                    enabled: fullAvailable,
                    label: const Text('أذان كامل')),
                const ButtonSegment(
                    value: AdhanSound.twoTakbirs,
                    label: Text('تكبيرتان')),
                const ButtonSegment(
                    value: AdhanSound.tone, label: Text('نغمة')),
                const ButtonSegment(
                    value: AdhanSound.silent, label: Text('صامت')),
              ],
              selected: {effectiveSound},
              onSelectionChanged: (s) => app.setAdhanSound(s.first),
            ),
          ),
          if (!fullAvailable && effectiveSound != AdhanSound.twoTakbirs)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  'لم يُعثر على ملف الأذان (res/raw/adhan.mp3) في التطبيق.',
                  style: TextStyle(color: cs.error, fontSize: 12)),
            ),
          if (effectiveSound == AdhanSound.full) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.record_voice_over_outlined),
              title: const Text('المؤذّن'),
              subtitle: Text(muezzinById(app.adhanVoice)?.name ??
                  'الأذان الافتراضي (المضمّن)'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const MuezzinsPage()));
                _refresh();
              },
            ),
          ],
          if (effectiveSound == AdhanSound.full ||
              effectiveSound == AdhanSound.twoTakbirs) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.volume_down),
                Expanded(
                  child: Slider(
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    label: arabicDigitsIn(
                        '${(app.adhanVolume * 100).round()}%'),
                    value: app.adhanVolume,
                    onChanged: app.setAdhanVolume,
                  ),
                ),
                const Icon(Icons.volume_up),
              ],
            ),
            Text(
              'الشدّة نسبةٌ من مستوى صوت المنبّه/الإشعارات في هاتفك.',
              style: TextStyle(color: cs.outline, fontSize: 12),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('التشغيل عبر مجرى المنبّه'),
              subtitle: const Text(
                  'يُسمع الأذان حتى في الوضع الصامت. أوقفه ليتبع صوت الإشعارات'),
              value: app.adhanAlarmStream,
              onChanged: app.setAdhanAlarmStream,
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('الاهتزاز'),
            value: app.adhanVibrate,
            onChanged: app.setAdhanVibrate,
          ),
          _header(context, 'الصلوات'),
          Row(
            children: [
              const Expanded(child: SizedBox()),
              SizedBox(
                  width: 64,
                  child: Text('الأذان',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.outline, fontSize: 12))),
              SizedBox(
                  width: 64,
                  child: Text('التذكير',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.outline, fontSize: 12))),
            ],
          ),
          for (var i = 0; i < prayerNames.length; i++)
            Row(
              children: [
                Expanded(
                    child: Text(prayerNames[i],
                        style: const TextStyle(fontSize: 16))),
                SizedBox(
                  width: 64,
                  child: Checkbox(
                    value: app.adhanPrayers[i],
                    onChanged: (v) => app.setAdhanPrayer(i, v ?? false),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Checkbox(
                    value: app.reminderPrayers[i],
                    onChanged: app.reminderEnabled
                        ? (v) => app.setReminderPrayer(i, v ?? false)
                        : null,
                  ),
                ),
              ],
            ),
          _header(context, 'التذكير قبل الأذان'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تفعيل التذكير'),
            subtitle: const Text('إشعار بعدّاد تنازلي قبل دخول الوقت'),
            value: app.reminderEnabled,
            onChanged: app.setReminderEnabled,
          ),
          if (app.reminderEnabled) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('قبل الأذان بـ'),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final m in const [5, 10, 15, 20, 30, 45])
                  ChoiceChip(
                    label: Text(arabicDigitsIn('$m د')),
                    selected: app.reminderMinutes == m,
                    onSelected: (_) => app.setReminderMinutes(m),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('نغمة مع التذكير'),
              value: app.reminderSound,
              onChanged: app.setReminderSound,
            ),
          ],
          _header(context, 'تجربة'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _testAdhan(app),
                icon: const Icon(Icons.play_arrow),
                label: const Text('تجربة الأذان'),
              ),
              OutlinedButton.icon(
                onPressed: AdhanService.stop,
                icon: const Icon(Icons.stop),
                label: const Text('إيقاف'),
              ),
              OutlinedButton.icon(
                onPressed: () => _testReminder(app),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('تجربة التذكير'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
