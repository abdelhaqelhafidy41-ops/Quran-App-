import 'package:flutter/material.dart';

import '../data/quran_repository.dart';
import '../widgets/reciter_picker.dart';
import '../data/surahs.dart';
import '../data/tafsir_edition.dart';
import '../l10n/l10n.dart';
import '../services/app_service.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import '../widgets/launcher_icon_picker.dart';
import 'downloads_page.dart';
import 'legal_info_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<bool> _confirm(
      BuildContext context, String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _export(BuildContext context, AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final text = await app.exportBackup();
      final ok = await AppService.exportFile(
          'alkarim-backup-${AppState.dayKey(DateTime.now())}.json', text);
      if (ok) {
        messenger.showSnackBar(
            SnackBar(content: Text(tr('تم حفظ النسخة الاحتياطية'))));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(tr('تعذّر حفظ الملف'))));
    }
  }

  Future<void> _import(BuildContext context, AppState app) async {
    final messenger = ScaffoldMessenger.of(context);
    final go = await _confirm(
        context,
        tr('استيراد نسخة احتياطية؟'),
        tr('ستحلّ بيانات النسخة (العلامات والتقدّم والإعدادات) محلّ ما يقابلها '
            'في بياناتك الحالية.'),
        tr('استيراد'));
    if (!go) return;
    try {
      final text = await AppService.importFile();
      if (text == null) return;
      final err = await app.restoreBackup(text);
      messenger.showSnackBar(
          SnackBar(content: Text(err ?? tr('تمت استعادة النسخة'))));
    } catch (_) {
      messenger
          .showSnackBar(SnackBar(content: Text(tr('تعذّرت قراءة الملف'))));
    }
  }

  Widget _header(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(t,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Theme.of(context).colorScheme.primary)),
      );

  /// «٠٫٧٥×» في العربية و«0.75×» في غيرها.
  static String _speed(double v) {
    final s = v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';
    return '${L10n.formatDigits(s.replaceAll('.', L10n.isAr ? '٫' : '.'))}×';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final light = Theme.of(context).brightness == Brightness.light;
    final paper = app.sepia && light;
    const sample = 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ';

    return Scaffold(
      appBar: AppBar(title: Text(tr('الإعدادات'))),
      body: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          _header(context, tr('اللغة')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final e in L10n.supported.entries)
                  ButtonSegment(value: e.key, label: Text(e.value)),
              ],
              selected: {app.lang},
              onSelectionChanged: (s) => app.setLang(s.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
              tr('تُترجم واجهة التطبيق فقط؛ القرآن والأذكار ونصوص التسبيح وأسماء السور والقرّاء تبقى كما هي.'),
              style: TextStyle(
                  fontSize: 12, color: Theme.of(context).colorScheme.outline),
            ),
          ),

          _header(context, tr('شكل الأرقام')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: true,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('أرقام عربية')),
                      const SizedBox(width: 6),
                      const Text('١٢٣'),
                    ],
                  ),
                ),
                ButtonSegment(
                  value: false,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('أرقام إنجليزية')),
                      const SizedBox(width: 6),
                      const Text('123'),
                    ],
                  ),
                ),
              ],
              selected: {app.useArabicIndicDigits},
              onSelectionChanged: (s) => app.setUseArabicIndicDigits(s.first),
            ),
          ),

          _header(context, tr('المظهر')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode),
                    label: Text(tr('فاتح'))),
                ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode),
                    label: Text(tr('داكن'))),
                ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.settings_suggest),
                    label: Text(tr('النظام'))),
              ],
              selected: {app.themeMode},
              onSelectionChanged: (s) => app.setThemeMode(s.first),
            ),
          ),
          SwitchListTile(
            title: Text(tr('خلفية ورقية للقراءة')),
            subtitle: Text(tr('لون دافئ مريح للعين (في المظهر الفاتح)')),
            value: app.sepia,
            onChanged: app.setSepia,
          ),
          _header(context, tr('تخصيص التطبيق')),
          const LauncherIconPicker(),

          _header(context, tr('القراءة')),
          ListTile(
            title: Text(tr('حجم الخط: {n}',
                {'n': toArabicDigits(app.fontSize.round())})),
            subtitle: Slider(
              value: app.fontSize,
              min: 20,
              max: 48,
              divisions: 14,
              onChanged: app.setFontSize,
            ),
          ),
          ListTile(
            title: Text(tr('تباعد الأسطر: {n}',
                {'n': toArabicDigits((app.lineHeight * 10).round())})),
            subtitle: Slider(
              value: app.lineHeight,
              min: 1.5,
              max: 3.0,
              divisions: 15,
              onChanged: app.setLineHeight,
            ),
          ),
          SwitchListTile(
            title: Text(tr('خط المصحف (أميري قرآن)')),
            subtitle: Text(tr(
                'يعرض علامات الرسم العثماني بدقة. أوقفه لاستخدام خط النظام')),
            value: app.useQuranFont,
            onChanged: app.setUseQuranFont,
          ),
          SwitchListTile(
            title: Text(tr('إخفاء التشكيل')),
            subtitle: Text(tr('عرض الآيات بدون حركات')),
            value: app.hideTashkeel,
            onChanged: app.setHideTashkeel,
          ),
          SwitchListTile(
            title: Text(tr('إبقاء الشاشة مضاءة أثناء القراءة')),
            subtitle:
                Text(tr('تمنع انطفاء الشاشة وأنت في صفحة القراءة فقط')),
            value: app.keepAwake,
            onChanged: app.setKeepAwake,
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: paper
                  ? const Color(0xFFF4ECD8)
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: Text(
              app.hideTashkeel ? stripDiacritics(sample) : sample,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: app.fontSize,
                fontFamily: app.quranFont,
                height: app.lineHeight,
                color: paper ? const Color(0xFF3B2F1E) : null,
              ),
            ),
          ),

          _header(context, tr('النسخ الاحتياطي')),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: Text(tr('تصدير نسخة احتياطية')),
            subtitle: Text(tr(
                'العلامات والتقدّم والإحصاءات والإعدادات في ملف تحفظه حيث تشاء')),
            onTap: () => _export(context, app),
          ),
          ListTile(
            leading: const Icon(Icons.download_for_offline_outlined),
            title: Text(tr('استيراد نسخة احتياطية')),
            subtitle: Text(tr('اختر ملفًا سبق تصديره من هذا التطبيق')),
            onTap: () => _import(context, app),
          ),

          _header(context, tr('التلاوة')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ReciterPicker(
              selectedReciter: app.audio.reciter,
              favoriteReciterIds: app.favoriteReciterIds,
              onToggleFavorite: app.toggleFavoriteReciter,
              onSelected: app.setReciter,
            ),
          ),
          SwitchListTile(
            title: Text(tr('تشغيل السورة التالية تلقائيًا')),
            value: app.audio.autoNext,
            onChanged: app.setAutoNext,
          ),
          ListTile(
            title: Text(tr('سرعة التلاوة')),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<double>(
                showSelectedIcon: false,
                segments: [
                  for (final v in const [0.75, 1.0, 1.25, 1.5])
                    ButtonSegment(value: v, label: Text(_speed(v))),
                ],
                selected: {
                  const [0.75, 1.0, 1.25, 1.5].contains(app.audio.speed)
                      ? app.audio.speed
                      : 1.0
                },
                onSelectionChanged: (s) => app.setSpeed(s.first),
              ),
            ),
          ),
          const _AudioStorageTile(),

          _header(context, tr('البيانات')),
          const DownloadCard(),
          ListTile(
            leading: Icon(app.repo.fullQuran
                ? Icons.check_circle_outline
                : Icons.info_outline),
            title: Text(app.repo.fullQuran
                ? tr('المصحف الكامل محمّل')
                : tr('المصحف الكامل غير محمّل')),
            subtitle: Text(app.repo.fullQuran
                ? tr('الرسم العثماني • ١١٤ سورة • ٦٢٣٦ آية')
                : tr('المتوفر حاليًا نماذج من السور القصيرة فقط.')),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('التفاسير المتاحة'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(tr('نزّل تفسيرًا ثم اختره مفضلًا. يعمل بعد التنزيل دون إنترنت.'),
                    style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                if (app.downloading) ...[
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: app.progress),
                  const SizedBox(height: 4),
                  Text(app.stage),
                ],
                if (app.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(app.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                for (final edition in availableTafsirs)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: edition.id,
                    groupValue: app.tafsirId,
                    onChanged: app.repo.hasTafsirFor(edition.id)
                        ? (id) => app.setPreferredTafsir(id!)
                        : null,
                    title: Text(edition.name),
                    subtitle: Text(app.repo.hasTafsirFor(edition.id)
                        ? tr('محمّل • {author}', {'author': edition.author})
                        : edition.author),
                    secondary: IconButton(
                      tooltip: tr('تنزيل التفسير'),
                      icon: Icon(app.repo.hasTafsirFor(edition.id)
                          ? Icons.download_done
                          : Icons.download_outlined),
                      onPressed: app.downloading || app.repo.hasTafsirFor(edition.id)
                          ? null
                          : () => app.downloadTafsir(edition.id),
                    ),
                  ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_remove_outlined),
            title: Text(tr('مسح كل العلامات')),
            subtitle: Text(tr('عدد العلامات: {n}',
                {'n': toArabicDigits(app.bookmarks.length)})),
            enabled: app.bookmarks.isNotEmpty,
            onTap: () async {
              final ok = await _confirm(
                  context,
                  tr('مسح كل العلامات؟'),
                  tr('لا يمكن التراجع عن هذا الإجراء.'),
                  tr('مسح'));
              if (ok) app.clearBookmarks();
            },
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: Text(tr('استعادة إعدادات القراءة الافتراضية')),
            onTap: () async {
              final ok = await _confirm(
                  context,
                  tr('استعادة الإعدادات؟'),
                  tr('ستعود إعدادات المظهر والخط إلى قيمها الأولى.'),
                  tr('استعادة'));
              if (ok) app.resetReadingSettings();
            },
          ),

          _header(context, tr('عن التطبيق')),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(tr('القرآن الكريم')),
            subtitle: Text(tr(
                'الإصدار 1.0.0\nنص المصحف والتفسير: api.alquran.cloud')),
            isThreeLine: true,
          ),
          _header(context, tr('الخصوصية والدعم')),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(tr('سياسة الخصوصية')),
            subtitle: Text(tr('تعرّف على البيانات التي يستخدمها التطبيق وكيفية التحكم بها')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const LegalInfoPage(kind: LegalInfoKind.privacy),
            )),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(tr('شروط الاستخدام')),
            subtitle: Text(tr('معلومات مهمة حول استخدام التطبيق ومواقيت الصلاة')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const LegalInfoPage(kind: LegalInfoKind.terms),
            )),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: Text(tr('الدعم الفني')),
            subtitle: Text(tr('تواصل معنا عبر واتساب أو زر صفحة فيسبوك')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const LegalInfoPage(kind: LegalInfoKind.support),
            )),
          ),
        ],
      ),
    );
  }
}

/// حجم التلاوات المحمّلة مع زر حذفها.
class _AudioStorageTile extends StatefulWidget {
  const _AudioStorageTile();

  @override
  State<_AudioStorageTile> createState() => _AudioStorageTileState();
}

class _AudioStorageTileState extends State<_AudioStorageTile> {
  Future<int>? _bytes;

  static String _mb(int bytes) => tr('{n} ميغابايت',
      {'n': toArabicDigits((bytes / (1024 * 1024)).round())});

  @override
  Widget build(BuildContext context) {
    final audio = AppScope.of(context).audio;
    _bytes ??= audio.storageBytes();
    return FutureBuilder<int>(
      future: _bytes,
      builder: (context, snap) => ListTile(
        leading: const Icon(Icons.sd_storage_outlined),
        title: Text(tr('التلاوات المحمّلة')),
        subtitle: Text(snap.hasData
            ? '${_mb(snap.data!)} • ${tr('اضغط لإدارة التنزيلات')}'
            : '…'),
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const DownloadsPage()));
          if (mounted) setState(() => _bytes = audio.storageBytes());
        },
        trailing: TextButton(
          onPressed: (snap.data ?? 0) == 0
              ? null
              : () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(tr('حذف كل التلاوات المحمّلة؟')),
                      content: Text(tr(
                          'سيُحذف كل ما نزّلته من تلاوات لجميع القرّاء.')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(tr('إلغاء'))),
                        FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(tr('حذف'))),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await audio.clearAll();
                    if (mounted) setState(() => _bytes = audio.storageBytes());
                  }
                },
          child: Text(tr('حذف الكل')),
        ),
      ),
    );
  }
}
