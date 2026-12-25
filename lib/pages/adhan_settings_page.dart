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

  /// يشغّل الأذان كنموذج اختبار فيظهر إشعار ملء الشاشة بالتصميم المختار.
  Future<void> _testFs(AppState app) async {
    await AdhanService.requestNotifications();
    await AdhanService.saveSettings(
      sound: app.adhanSound,
      volume: app.adhanVolume,
      alarmStream: app.adhanAlarmStream,
      vibrate: app.adhanVibrate,
      reminderSound: app.reminderSound,
      voicePath: app.adhanVoicePath,
      fsEnabled: true,
      fsStyle: app.adhanFsStyle,
      fsEffects: app.adhanFsEffects,
      duaAfterAdhan: app.adhanDuaAfterEnabled,
      duaSound: app.adhanDuaSound,
      duaContent: app.adhanDuaContent,
      repeatEnabled: app.adhanRepeatEnabled,
      repeatMinutes: app.adhanRepeatMinutes,
      repeatCount: app.adhanRepeatCount,
    );
    final next = app.nextPrayer();
    final i = next?.index ?? 2;
    final m = app.adhanMessage(i, next?.at ?? DateTime.now());
    await AdhanService.testAdhan(title: m.title, body: m.body);
  }

  /// بطاقة اختيار تصميم ملء الشاشة مع معاينة مصغّرة مرسومة.
  Widget _fsCard(BuildContext context, AppState app, int style, String name,
      String desc, _FsPainter painter) {
    final selected = app.adhanFsStyle == style;
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => app.setAdhanFsStyle(style),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? cs.primary : cs.outlineVariant,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: CustomPaint(painter: _FsPreviewPainter(painter))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            Text(desc,
                                style: TextStyle(
                                    fontSize: 12, color: cs.outline)),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check_circle, color: cs.primary, size: 22),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
          _header(context, 'إشعار ملء الشاشة'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('عرض إشعار ملء الشاشة عند الأذان'),
            subtitle: const Text('يظهر المشهد على شاشة القفل وقت الأذان'),
            value: app.adhanFsEnabled,
            onChanged: app.setAdhanFsEnabled,
          ),
          if (app.adhanFsEnabled) ...[
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 8),
              child: Text('اختر التصميم المفضّل:'),
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
              children: [
                _fsCard(context, app, 0, 'الأصلي', 'صورة المسجد الحالية',
                    _FsPainter.original),
                _fsCard(context, app, 1, 'غروب ذهبي', 'شمس الغروب والقباب',
                    _FsPainter.sunset),
                _fsCard(context, app, 2, 'ليل مكة', 'مآذن مضيئة ونجوم',
                    _FsPainter.makkah),
                _fsCard(context, app, 3, 'فجر فيروزي', 'نور الفجر البارد',
                    _FsPainter.fajr),
                _fsCard(context, app, 4, 'هلال بنفسجي', 'هلال ذهبي ومآذن رفيعة',
                    _FsPainter.crescent),
                _fsCard(context, app, 5, 'نهار سماوي', 'أعمدة مدببة وغيوم نهارًا',
                    _FsPainter.day),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تأثيرات ملء الشاشة (صوت واهتزاز)'),
              subtitle: const Text(
                  'اهتزاز مخصص ونغمة قصيرة متناسبة مع التصميم عند ظهوره'),
              value: app.adhanFsEffects,
              onChanged: app.setAdhanFsEffects,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _testFs(app),
                icon: const Icon(Icons.fullscreen),
                label: const Text('اختبار إشعار ملء الشاشة'),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'ملاحظة: يعمل ملء الشاشة الكامل على شاشة القفل. جرّب الاختبار مع إغلاق الشاشة (زر التشغيل) لترى التصميم كما سيظهر وقت الأذان، وقد يقيّد النظام ظهوره إن كان التطبيق في المقدمة.',
                  style: TextStyle(fontSize: 12)),
            ),
          ],
          _header(context, 'بعد الأذان'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('دعاء بعد الأذان'),
            subtitle: const Text('إشعار بالدعاء عند انتهاء الأذان'),
            value: app.adhanDuaAfterEnabled,
            onChanged: app.setAdhanDuaAfterEnabled,
          ),
          if (app.adhanDuaAfterEnabled) ...[
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 6),
              child: Text('صوت إشعار الدعاء'),
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('صامت')),
                ButtonSegment(value: 1, label: Text('نغمة')),
              ],
              selected: {app.adhanDuaSound},
              onSelectionChanged: (s) => app.setAdhanDuaSound(s.first),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 6),
              child: Text('محتوى ما بعد الأذان'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('الدعاء فقط'),
                  selected: app.adhanDuaContent == 0,
                  onSelected: (_) => app.setAdhanDuaContent(0),
                ),
                ChoiceChip(
                  label: const Text('الدعاء مع أذكار'),
                  selected: app.adhanDuaContent == 1,
                  onSelected: (_) => app.setAdhanDuaContent(1),
                ),
                ChoiceChip(
                  label: const Text('أذكار فقط'),
                  selected: app.adhanDuaContent == 2,
                  onSelected: (_) => app.setAdhanDuaContent(2),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'الأذكار تشمل الاستغفار، و«اللهم أنت السلام»، والتسبيح والتحميد والتكبير ٣٣ مرة، والتهليل.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
          _header(context, 'تكرار التذكير بعد الأذان'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تكرار التذكير إن لم تُصلِّ بعد'),
            subtitle: const Text(
                'يُذكّرك بالصلاة بعد الأذان حتى تضغط «صلّيت» في الإشعار'),
            value: app.adhanRepeatEnabled,
            onChanged: app.setAdhanRepeatEnabled,
          ),
          if (app.adhanRepeatEnabled) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('كل كم دقيقة؟'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [5, 10, 15, 20, 30, 45, 60])
                  ChoiceChip(
                    label: Text(arabicDigitsIn('$m دقيقة')),
                    selected: app.adhanRepeatMinutes == m,
                    onSelected: (_) => app.setAdhanRepeatMinutes(m),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 6),
              child: Text('عدد مرات التكرار'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in const [1, 2, 3, 4, 6])
                  ChoiceChip(
                    label: Text(arabicDigitsIn('$n مرة')),
                    selected: app.adhanRepeatCount == n,
                    onSelected: (_) => app.setAdhanRepeatCount(n),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'عند ظهور إشعار التكرار اضغط «صلّيت» لإيقاف بقية التكرارات لهذه الصلاة.',
                style: TextStyle(fontSize: 12),
              ),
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

/// أنواع المعاينات المصغّرة لتصاميم ملء الشاشة.
enum _FsPainter { original, sunset, makkah, fajr, crescent, day }

/// يرسم معاينة مصغّرة لكل تصميم بألوانه ومسجده، دون أي أصل خارجي.
class _FsPreviewPainter extends CustomPainter {
  const _FsPreviewPainter(this.kind);

  final _FsPainter kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final p = Paint()..isAntiAlias = true;
    switch (kind) {
      case _FsPainter.original:
        _sky(canvas, size, const [Color(0xFF07182B), Color(0xFF12314F)]);
        _mosque(canvas, size, p, const Color(0xFF2A4A6B), const Color(0xFFFFE3A3));
        break;
      case _FsPainter.sunset:
        _sky(canvas, size, const [Color(0xFF2B1B4D), Color(0xFFD95D39), Color(0xFFF7B733)]);
        _sun(canvas, size, Offset(w * 0.5, h * 0.62), w * 0.17);
        _mosque(canvas, size, p, const Color(0xFF241430), const Color(0xFFFFE3A3));
        break;
      case _FsPainter.makkah:
        _sky(canvas, size, const [Color(0xFF050A1E), Color(0xFF0B1D3A), Color(0xFF14304F)]);
        _stars(canvas, size, p);
        _mosque(canvas, size, p, const Color(0xFF0A1428), const Color(0xFFFFD166));
        break;
      case _FsPainter.fajr:
        _sky(canvas, size, const [Color(0xFF062A3A), Color(0xFF3FA7A0), Color(0xFFF2E6B8)]);
        _sun(canvas, size, Offset(w * 0.34, h * 0.6), w * 0.09);
        _mosque(canvas, size, p, const Color(0xFF08303E), const Color(0xFF7FE0D4));
        break;
      case _FsPainter.crescent:
        _sky(canvas, size, const [Color(0xFF160A33), Color(0xFF7B2CBF), Color(0xFFC77DFF)]);
        _stars(canvas, size, p);
        _crescent(canvas, size, Offset(w * 0.5, h * 0.3), w * 0.14, p, const Color(0xFFFFE9A8));
        _mosque(canvas, size, p, const Color(0xFF1D0B38), const Color(0xFFFFB703));
        break;
      case _FsPainter.day:
        _sky(canvas, size, const [Color(0xFF2E7FC2), Color(0xFF6FB7E8), Color(0xFFBDE3F7)]);
        _cloud(canvas, size, Offset(w * 0.25, h * 0.22), w * 0.1, p);
        _cloud(canvas, size, Offset(w * 0.75, h * 0.16), w * 0.08, p);
        _mosque(canvas, size, p, const Color(0xFF12406B), const Color(0xFFFFFFFF));
        break;
    }
  }

  void _sky(Canvas canvas, Size size, List<Color> colors) {
    final paint = Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  void _stars(Canvas canvas, Size size, Paint p) {
    p.color = const Color(0xD9FFFFFF);
    final pts = <Offset>[Offset(size.width * 0.12, size.height * 0.12), Offset(size.width * 0.3, size.height * 0.22), Offset(size.width * 0.55, size.height * 0.1), Offset(size.width * 0.72, size.height * 0.2), Offset(size.width * 0.88, size.height * 0.14), Offset(size.width * 0.2, size.height * 0.34), Offset(size.width * 0.84, size.height * 0.32)];
    for (final o in pts) {
      canvas.drawCircle(o, size.width * 0.012, p);
    }
  }

  void _sun(Canvas canvas, Size size, Offset c, double r) {
    final glow = Paint()..shader = RadialGradient(colors: [const Color(0xFFF9C74F), const Color(0x00F9C74F)]).createShader(Rect.fromCircle(center: c, radius: r * 3));
    canvas.drawCircle(c, r * 3, glow);
    final disc = Paint()..color = const Color(0xFFFFE3A3);
    canvas.drawCircle(c, r, disc);
  }

  void _crescent(Canvas canvas, Size size, Offset c, double r, Paint p, Color color) {
    p.color = color;
    canvas.drawCircle(c, r, p);
    p.blendMode = BlendMode.clear;
    canvas.drawCircle(c + Offset(r * 0.45, -r * 0.2), r * 0.82, p);
    p.blendMode = BlendMode.srcOver;
  }

  void _cloud(Canvas canvas, Size size, Offset c, double r, Paint p) {
    p.color = const Color(0xE6FFFFFF);
    canvas.drawCircle(c, r * 0.55, p);
    canvas.drawCircle(c + Offset(-r * 0.6, r * 0.12), r * 0.4, p);
    canvas.drawCircle(c + Offset(r * 0.6, r * 0.12), r * 0.42, p);
  }

  void _mosque(Canvas canvas, Size size, Paint p, Color sil, Color accent) {
    final w = size.width;
    final h = size.height;
    final base = h * 0.92;
    p.color = sil;
    canvas.drawRect(Rect.fromLTRB(w * 0.3, base - h * 0.12, w * 0.7, base), p);
    final domePath = Path()..moveTo(w * 0.38, base - h * 0.1)..cubicTo(w * 0.4, base - h * 0.24, w * 0.45, base - h * 0.3, w * 0.5, base - h * 0.33)..cubicTo(w * 0.55, base - h * 0.3, w * 0.6, base - h * 0.24, w * 0.62, base - h * 0.1)..close();
    canvas.drawPath(domePath, p);
    _minaret(canvas, size, p, w * 0.24, base, h * 0.42, w * 0.045, sil);
    _minaret(canvas, size, p, w * 0.76, base, h * 0.42, w * 0.045, sil);
    p.color = sil;
    final groundPath = Path()..moveTo(0, h)..lineTo(0, base)..quadraticBezierTo(w * 0.5, base - h * 0.015, w, base)..lineTo(w, h)..close();
    canvas.drawPath(groundPath, p);
    p.color = accent;
    for (var i = 0; i < 4; i++) {
      final x = w * (0.38 + i * 0.07);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x, base - h * 0.07, x + w * 0.028, base - h * 0.035), Radius.circular(w * 0.012)), p);
    }
  }

  void _minaret(Canvas canvas, Size size, Paint p, double cx, double baseY, double height, double width, Color sil) {
    p.color = sil;
    final topY = baseY - height;
    final shaft = Path()..moveTo(cx - width * 0.62, baseY)..lineTo(cx - width * 0.4, topY + height * 0.16)..lineTo(cx + width * 0.4, topY + height * 0.16)..lineTo(cx + width * 0.62, baseY)..close();
    canvas.drawPath(shaft, p);
    canvas.drawRect(Rect.fromLTRB(cx - width * 0.85, topY + height * 0.12, cx + width * 0.85, topY + height * 0.18), p);
    final cone = Path()..moveTo(cx - width * 0.62, topY + height * 0.05)..lineTo(cx, topY - height * 0.1)..lineTo(cx + width * 0.62, topY + height * 0.05)..close();
    canvas.drawPath(cone, p);
  }

  @override
  bool shouldRepaint(covariant _FsPreviewPainter oldDelegate) => oldDelegate.kind != kind;
}
