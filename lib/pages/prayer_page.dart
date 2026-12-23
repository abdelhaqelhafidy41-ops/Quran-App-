import 'dart:async';

import 'package:flutter/material.dart';

import '../data/prayer_times.dart';
import '../l10n/l10n.dart';
import '../services/adhan_service.dart';
import '../state/app_state.dart';
import '../widgets/location_actions.dart';
import 'adhan_settings_page.dart';

/// مواقيت الصلاة: تُحسب فلكيًا من موقعك دون إنترنت، بتوقيت المدينة نفسها.
class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  static const _weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const _months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const _icons = [
    Icons.nightlight_round,
    Icons.wb_twilight,
    Icons.wb_sunny,
    Icons.light_mode_outlined,
    Icons.wb_twilight,
    Icons.bedtime,
  ];

  /// عدد الأيام عن اليوم الحالي في تاريخ الموقع.
  int _shift = 0;
  Timer? _ticker;
  bool _locating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ----------------------------------------------------------------- تنسيق

  static String _countdown(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return arabicDigitsIn('$h:$m:$s');
  }

  // ----------------------------------------------------------------- إجراءات

  Future<void> _autoLocate(AppState app) async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _error = null;
    });
    final err = await LocationActions.autoLocate(app);
    if (mounted) {
      setState(() {
        _locating = false;
        _error = err;
      });
    }
  }

  Future<void> _selectPrayerMethod(BuildContext context, AppState app) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final cs = Theme.of(sheetContext).colorScheme;
        final height = MediaQuery.sizeOf(sheetContext).height * 0.72;
        return SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              16 + MediaQuery.paddingOf(sheetContext).bottom,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.calculate_outlined,
                          color: cs.onPrimaryContainer),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('طريقة حساب المواقيت',
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text('اختر الطريقة المعتمدة في بلدك',
                              style: TextStyle(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView.separated(
                    itemCount: calcMethods.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final method = calcMethods[index];
                      final isSelected = method.id == app.prayerMethod;
                      final ishaDescription = method.isha > 0
                          ? 'العشاء ${method.isha}°'
                          : 'العشاء بعد المغرب بـ${method.ishaMinutes} دقيقة';
                      return Material(
                        color: isSelected
                            ? cs.primaryContainer
                            : cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.of(context).pop(method.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? cs.primary.withValues(alpha: 0.12)
                                        : cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.access_time_rounded,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        L10n.formatDigits(method.name),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? cs.onPrimaryContainer
                                              : cs.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        L10n.formatDigits(
                                          'الفجر ${method.fajr}°  •  $ishaDescription',
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isSelected
                                              ? cs.onPrimaryContainer
                                                  .withValues(alpha: 0.78)
                                              : cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: isSelected
                                      ? cs.primary
                                      : cs.outlineVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) app.setPrayerMethod(selected);
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (ctx, scroll) {
          final app = AppScope.of(ctx);
          final cs = Theme.of(ctx).colorScheme;
          return ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
                16, 0, 16, 24 + MediaQuery.paddingOf(ctx).bottom),
            children: [
              Text('تنبيه الأذان', style: Theme.of(ctx).textTheme.titleMedium),
              const _AdhanSection(),
              const Divider(height: 32),
              Text('طريقة الحساب',
                  style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              Builder(
                builder: (methodContext) {
                  final method = calcMethodById(app.prayerMethod);
                  final methodCs = Theme.of(methodContext).colorScheme;
                  return Material(
                    color: methodCs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _selectPrayerMethod(methodContext, app),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: methodCs.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: methodCs.primaryContainer,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Icon(Icons.calculate_outlined,
                                  color: methodCs.onPrimaryContainer),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.formatDigits(method.name),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'اضغط لتغيير طريقة الحساب',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: methodCs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded,
                                color: methodCs.primary),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('اختيار الطريقة تلقائيًا حسب البلد'),
                subtitle: const Text('يتوقف عند اختيارك طريقة يدويًا'),
                value: app.prayerMethodAuto,
                onChanged: app.setPrayerMethodAuto,
              ),
              const SizedBox(height: 12),
              Text('وقت العصر', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('الجمهور')),
                  ButtonSegment(value: true, label: Text('الحنفي')),
                ],
                selected: {app.hanafi},
                onSelectionChanged: (s) => app.setHanafi(s.first),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text('تعديل يدوي بالدقائق',
                        style: Theme.of(ctx).textTheme.titleMedium),
                  ),
                  TextButton(
                      onPressed: app.resetPrayerAdj,
                      child: const Text('تصفير')),
                ],
              ),
              Text(
                'لمطابقة تقويم مسجدك أو وزارتك الرسمية (احتياط أو فروق الحساب).',
                style: TextStyle(color: cs.outline, fontSize: 13),
              ),
              for (var i = 0; i < prayerNames.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(prayerNames[i]),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () =>
                            app.setPrayerAdj(i, app.prayerAdj[i] - 1),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          app.prayerAdj[i] == 0
                              ? '٠'
                              : arabicDigitsIn(
                                  '${app.prayerAdj[i] > 0 ? '+' : '-'}'
                                  '${app.prayerAdj[i].abs()}'),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () =>
                            app.setPrayerAdj(i, app.prayerAdj[i] + 1),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'قد تختلف الأوقات بدقائق عن التقويم الرسمي لبلدك، فاستخدم '
                'التعديل اليدوي لمطابقته.',
                style: TextStyle(color: cs.outline, fontSize: 13),
              ),
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------------ واجهة

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final hasLocation = app.lat != null && app.lng != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مواقيت الصلاة'),
        actions: [
          if (hasLocation) ...[
            IconButton(
              tooltip: 'تحديد موقعي تلقائيًا',
              icon: _locating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
              onPressed: _locating ? null : () => _autoLocate(app),
            ),
            IconButton(
              tooltip: 'إعدادات المواقيت والأذان',
              icon: Icon(app.adhanEnabled
                  ? Icons.notifications_active
                  : Icons.tune),
              onPressed: _openSettings,
            ),
          ],
        ],
      ),
      body: hasLocation ? _content(app, cs) : _noLocation(app, cs),
    );
  }

  Widget _noLocation(AppState app, ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.access_time, size: 64),
            const SizedBox(height: 16),
            Text('حدّد موقعك لحساب مواقيت الصلاة',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _locating ? null : () => _autoLocate(app),
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
              label: const Text('تحديد موقعي تلقائيًا'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => LocationActions.pickCity(context, app),
              icon: const Icon(Icons.location_city),
              label: const Text('اختيار مدينة'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.error)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(AppState app, ColorScheme cs) {
    final date = app.locationToday().add(Duration(days: _shift));
    final times = app.prayerTimesFor(date);
    final now = DateTime.now();
    final isToday = _shift == 0;
    final (hy, hm, hd) = PrayerCalculator.hijri(date);
    final method = calcMethodById(app.prayerMethod);

    // الصلاة القادمة (عند عرض اليوم الحالي).
    int? nextIdx;
    DateTime? nextTime;
    var nextIsToday = true;
    if (isToday && times != null) {
      for (final i in const [0, 2, 3, 4, 5]) {
        if (times.all[i].isAfter(now)) {
          nextIdx = i;
          nextTime = times.all[i];
          break;
        }
      }
      if (nextIdx == null) {
        final tomorrow = app.prayerTimesFor(date.add(const Duration(days: 1)));
        if (tomorrow != null) {
          nextIdx = 0;
          nextTime = tomorrow.fajr;
          nextIsToday = false;
        }
      }
    }

    final zoneNote = app.tzId != null
        ? 'بتوقيت ${app.placeName ?? 'المدينة'}'
        : 'بتوقيت جهازك';

    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_on),
            title: Text(app.placeName ?? 'موقعي'),
            subtitle: Text('${L10n.formatDigits(method.name)} • $zoneNote'),
            trailing: const Icon(Icons.edit_location_alt_outlined),
            onTap: () => LocationActions.pickCity(context, app),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(_error!, style: TextStyle(color: cs.error)),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            IconButton(
              tooltip: 'اليوم السابق',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _shift--),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _shift = 0),
                child: Column(
                  children: [
                    Text(
                      '${_weekdays[date.weekday - 1]}، '
                      '${arabicDigitsIn('${date.day}')} '
                      '${_months[date.month - 1]} '
                      '${arabicDigitsIn('${date.year}')}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${arabicDigitsIn('$hd')} '
                      '${PrayerCalculator.hijriMonths[hm - 1]} '
                      '${arabicDigitsIn('$hy')} هـ (تقريبي)',
                      style: TextStyle(color: cs.outline, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'اليوم التالي',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _shift++),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (times == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر حساب المواقيت لهذا الموقع (منطقة قطبية). جرّب موقعًا آخر.',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.error),
            ),
          )
        else ...[
          if (nextIdx != null && nextTime != null)
            Card(
              color: cs.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'الصلاة القادمة: ${prayerNames[nextIdx]}',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _countdown(nextTime.difference(now)),
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer,
                          fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    Text(
                      'عند ${formatClock(times.wall(nextTime))}',
                      style: TextStyle(color: cs.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          for (var i = 0; i < prayerNames.length; i++)
            Card(
              elevation: 0,
              color: (isToday && nextIsToday && nextIdx == i)
                  ? cs.secondaryContainer
                  : cs.surfaceContainerHighest.withValues(alpha: 0.5),
              child: ListTile(
                leading: Icon(_icons[i], color: cs.primary),
                title: Text(prayerNames[i],
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: i == 1 ? FontWeight.normal : FontWeight.w600,
                        color: i == 1 ? cs.outline : null)),
                trailing: Text(
                  formatClock(times.wall(times.all[i])),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'الأوقات محسوبة فلكيًا $zoneNote وقد تختلف بدقائق عن تقويم بلدك '
            'الرسمي. اضبطها من زر الإعدادات أعلاه.',
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.outline, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// قسم تنبيه الأذان داخل ورقة الإعدادات: التفعيل والصلوات وحالة الأذونات.
class _AdhanSection extends StatefulWidget {
  const _AdhanSection();

  @override
  State<_AdhanSection> createState() => _AdhanSectionState();
}

class _AdhanSectionState extends State<_AdhanSection>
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
    // عودة من إعدادات النظام: نعيد قراءة حالة الأذونات.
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

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تفعيل تنبيه الأذان'),
          subtitle: const Text(
              'إشعار بصوت عند دخول وقت كل صلاة، حتى والتطبيق مغلق'),
          value: app.adhanEnabled,
          onChanged: (v) async {
            app.setAdhanEnabled(v);
            if (v) {
              await AdhanService.requestNotifications();
              await _refresh();
            }
          },
        ),
        if (app.adhanEnabled) ...[
          for (var i = 0; i < prayerNames.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(prayerNames[i]),
              value: app.adhanPrayers[i],
              onChanged: (v) => app.setAdhanPrayer(i, v ?? false),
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
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.volume_up),
            title: const Text('تجربة التنبيه الآن'),
            subtitle: Text(_customSound
                ? 'يستخدم صوت الأذان المضمّن في التطبيق'
                : 'يستخدم صوت إشعارات النظام'),
            onTap: () => AdhanService.testAdhan(),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.tune),
            title: const Text('إعدادات الأذان المتقدمة'),
            subtitle: const Text('الصوت والشدّة والتذكير قبل الأذان'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const AdhanSettingsPage()));
            },
          ),
        ],
      ],
    );
  }
}
