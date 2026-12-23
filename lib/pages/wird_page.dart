import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import 'reader_page.dart';

/// الورد اليومي والختمة: مدة الختمة → ورد كل يوم بالصفحات (مصحف المدينة ٦٠٤ صفحة).
class WirdPage extends StatefulWidget {
  const WirdPage({super.key});

  @override
  State<WirdPage> createState() => _WirdPageState();
}

class _WirdPageState extends State<WirdPage> {
  static const _presets = [30, 60, 90, 180, 365];
  int _days = 30;

  static String _n(int v) => toArabicDigits(v);

  static String _where((int, int)? at) => at == null
      ? '—'
      : 'سورة ${allSurahs[at.$1 - 1].arabic} • الآية ${_n(at.$2)}';

  void _open(AppState app, (int, int)? at) {
    if (at == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) =>
          ReaderPage(surah: allSurahs[at.$1 - 1], initialAyah: at.$2),
    ));
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<int?> _askNumber(
      String title, String label, int initial, int min, int max) async {
    final c = TextEditingController(text: '$initial');
    String? err;
    return showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label, errorText: err),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final v = int.tryParse(c.text.trim());
                if (v == null || v < min || v > max) {
                  setS(() => err = 'أدخل رقمًا من ${_n(min)} إلى ${_n(max)}');
                  return;
                }
                Navigator.pop(ctx, v);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final active = app.repo.fullQuran && app.khatmaActive;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الورد اليومي والختمة'),
        actions: [
          if (active)
            PopupMenuButton<String>(
              onSelected: (v) => _menu(app, v),
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: 'set', child: Text('ضبط الصفحات المكتملة')),
                PopupMenuItem(
                    value: 'sync', child: Text('اعتماد موضعي في المصحف')),
                PopupMenuItem(value: 'cancel', child: Text('إلغاء الخطة')),
              ],
            ),
        ],
      ),
      body: !app.repo.fullQuran
          ? SingleChildScrollView(
              child: Column(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'الورد اليومي يحتاج المصحف الكامل ليعرف صفحات كل سورة.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  DownloadCard(),
                ],
              ),
            )
          : active
              ? _activeView(app)
              : _setupView(app),
    );
  }

  Future<void> _menu(AppState app, String v) async {
    switch (v) {
      case 'set':
        final p = await _askNumber('الصفحات المكتملة', 'من ٠ إلى ٦٠٤',
            app.khatmaPage, 0, AppState.totalPages);
        if (p != null) app.setKhatmaPage(p);
      case 'sync':
        final s = app.lastSurah;
        final a = app.lastAyah;
        final page = (s == null || a == null) ? 0 : app.repo.pageOf(s, a);
        if (page == 0) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('لا يوجد موضع قراءة محفوظ بعد.')));
          }
          return;
        }
        final ok = await _confirm(
            'اعتماد موضعك',
            'أنت في الصفحة ${_n(page)}. ستُحتسب ${_n(page - 1)} صفحة مكتملة '
                '(الصفحة التي أنت فيها غير مكتملة بعد).',
            'اعتماد');
        if (ok) app.setKhatmaPage(page - 1);
      case 'cancel':
        final ok = await _confirm('إلغاء الخطة؟',
            'سيُحذف تقدّمك في هذه الختمة. لا يمكن التراجع.', 'إلغاء الخطة');
        if (ok) app.endKhatma(completed: false);
    }
  }

  // ----------------------------------------------------------- إنشاء ختمة

  Widget _setupView(AppState app) {
    final cs = Theme.of(context).colorScheme;
    final perDay = (AppState.totalPages / _days).ceil();
    final perPrayer = (perDay / 5).ceil();
    final custom = !_presets.contains(_days);

    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Icon(Icons.auto_stories, size: 56, color: cs.primary),
        const SizedBox(height: 12),
        Text('ابدأ ختمة جديدة',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('اختر المدة التي تريد أن تختم فيها القرآن',
            textAlign: TextAlign.center, style: TextStyle(color: cs.outline)),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final d in _presets)
              ChoiceChip(
                label: Text('${_n(d)} ${d == 30 ? 'يومًا (رمضان)' : 'يومًا'}'),
                selected: _days == d,
                onSelected: (_) => setState(() => _days = d),
              ),
            ChoiceChip(
              label: Text(custom ? '${_n(_days)} يومًا' : 'مدة أخرى…'),
              selected: custom,
              onSelected: (_) async {
                final v = await _askNumber('مدة الختمة', 'عدد الأيام (١ – ٧٣٠)',
                    _days, 1, 730);
                if (v != null) setState(() => _days = v);
              },
            ),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          color: cs.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('${_n(perDay)} صفحة يوميًا',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: cs.onPrimaryContainer)),
                const SizedBox(height: 4),
                Text(
                  perDay <= 1
                      ? 'أقل من صفحة في اليوم'
                      : 'تقريبًا ${_n(perPrayer)} ${perPrayer <= 10 ? 'صفحات' : 'صفحة'} بعد كل صلاة',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => app.startKhatma(_days),
          icon: const Icon(Icons.play_arrow),
          label: const Text('ابدأ الختمة'),
        ),
        if (app.khatmaCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              'ختمات أتممتها: ${_n(app.khatmaCount)}',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }

  // ----------------------------------------------------------- ختمة جارية

  Widget _activeView(AppState app) {
    final cs = Theme.of(context).colorScheme;
    final pointer = app.khatmaPage;
    final total = AppState.totalPages;
    final end = app.khatmaTodayEnd;
    final dayNo = app.khatmaDayIndex + 1;
    final over = dayNo - app.khatmaDays;
    final done = pointer >= total;
    final todayDone = pointer >= end;
    final behind = (app.khatmaYesterdayEnd - pointer).clamp(0, total).toInt();
    final ahead = (pointer - end).clamp(0, total).toInt();
    final from = pointer + 1;
    final pages = end - pointer;
    final percent = (pointer * 100 / total).floor();

    String status;
    Color statusColor = cs.onSurface;
    if (done) {
      status = 'ختمت المصحف كاملًا';
      statusColor = Colors.green;
    } else if (todayDone) {
      status = ahead > 0
          ? 'أنجزت ورد اليوم، وأنت متقدّم ${_n(ahead)} صفحة'
          : 'أنجزت ورد اليوم ✓';
      statusColor = Colors.green;
    } else if (behind > 0) {
      status = 'متأخر ${_n(behind)} صفحة عن الخطة';
      statusColor = cs.error;
    } else {
      status = 'على المسار';
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        over > 0
                            ? 'تجاوزت المدة بـ ${_n(over)} يوم'
                            : 'اليوم ${_n(dayNo)} من ${_n(app.khatmaDays)}',
                        style: TextStyle(color: cs.outline),
                      ),
                    ),
                    Text('${_n(percent)}٪',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: cs.primary)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: pointer / total,
                    minHeight: 10,
                  ),
                ),
                const SizedBox(height: 8),
                Text('أتممت ${_n(pointer)} من ${_n(total)} صفحة'),
                const SizedBox(height: 4),
                Text(status,
                    style: TextStyle(
                        color: statusColor, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (done)
          Card(
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.celebration, size: 48, color: cs.primary),
                  const SizedBox(height: 8),
                  Text('تقبّل الله منك ختمتك',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimaryContainer)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => app.endKhatma(completed: true),
                    child: const Text('إنهاء الختمة وبدء جديدة'),
                  ),
                ],
              ),
            ),
          )
        else if (!todayDone)
          Card(
            color: cs.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ورد اليوم',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cs.onSecondaryContainer)),
                  const SizedBox(height: 4),
                  Text(
                    'من صفحة ${_n(from)} إلى ${_n(end)} (${_n(pages)} '
                    '${pages <= 10 ? 'صفحات' : 'صفحة'})',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: cs.onSecondaryContainer),
                  ),
                  const SizedBox(height: 4),
                  Text('من ${_where(app.repo.pageStart(from))}',
                      style: TextStyle(color: cs.onSecondaryContainer)),
                  Text('إلى ${_where(app.repo.pageEnd(end))}',
                      style: TextStyle(color: cs.onSecondaryContainer)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              _open(app, app.repo.pageStart(from)),
                          icon: const Icon(Icons.menu_book),
                          label: const Text('ابدأ القراءة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => app.markWirdDone(end),
                          icon: const Icon(Icons.check),
                          label: const Text('تم الورد'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('أنجزت ورد اليوم'),
              subtitle: const Text('يمكنك المتابعة من موضعك متى شئت'),
              trailing: TextButton(
                onPressed: () => _open(app, app.repo.pageStart(pointer + 1)),
                child: const Text('تابع'),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            _stat(cs, Icons.local_fire_department, 'سلسلة الأيام',
                _n(app.wirdStreak)),
            _stat(cs, Icons.event_available, 'أيام الإنجاز',
                _n(app.wirdDays.length)),
            _stat(cs, Icons.workspace_premium, 'ختمات', _n(app.khatmaCount)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'تُحسب الصفحات بمصحف المدينة (٦٠٤ صفحة). اضغط «تم الورد» بعد '
          'قراءتك، أو اعتمد موضعك الحالي من القائمة أعلاه.',
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.outline, fontSize: 12),
        ),
      ],
    );
  }

  Widget _stat(ColorScheme cs, IconData icon, String label, String value) {
    return Expanded(
      child: Card(
        elevation: 0,
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Icon(icon, color: cs.primary),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.outline, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
