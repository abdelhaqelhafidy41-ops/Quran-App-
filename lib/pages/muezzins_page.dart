import 'package:flutter/material.dart';

import '../data/muezzins.dart';
import '../services/adhan_service.dart';
import '../services/muezzin_store.dart';
import '../state/app_state.dart';

/// اختيار المؤذّن: معاينة أي أذان قبل تحميله، ثم تحميله وجعله المفضّل.
class MuezzinsPage extends StatefulWidget {
  const MuezzinsPage({super.key});

  @override
  State<MuezzinsPage> createState() => _MuezzinsPageState();
}

class _MuezzinsPageState extends State<MuezzinsPage> {
  Set<String> _downloaded = {};
  final Map<String, double> _progress = {};

  @override
  void initState() {
    super.initState();
    AdhanService.onPreviewFailed = _previewFailed;
    _loadDownloaded();
  }

  @override
  void dispose() {
    AdhanService.onPreviewFailed = null;
    AdhanService.stopPreview();
    super.dispose();
  }

  Future<void> _loadDownloaded() async {
    final ids = await MuezzinStore.downloadedIds();
    if (mounted) setState(() => _downloaded = ids);
  }

  void _toast(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  void _previewFailed(String id) {
    if (!mounted) return;
    _toast(_downloaded.contains(id)
        ? 'تعذّر تشغيل الملف المحمَّل'
        : 'تعذّرت المعاينة. تحقق من اتصال الإنترنت');
  }

  Future<void> _togglePreview(AppState app, Muezzin m) async {
    if (AdhanService.previewing.value == m.id) {
      await AdhanService.stopPreview();
      return;
    }
    final source = _downloaded.contains(m.id)
        ? await MuezzinStore.pathFor(m.id)
        : m.url.toString();
    await AdhanService.preview(m.id, source, volume: app.adhanVolume);
  }

  Future<void> _download(AppState app, Muezzin m) async {
    if (_progress.containsKey(m.id)) return;
    setState(() => _progress[m.id] = 0);
    try {
      final path = await MuezzinStore.download(m, onProgress: (p) {
        if (mounted) setState(() => _progress[m.id] = p);
      });
      if (!mounted) return;
      setState(() {
        _progress.remove(m.id);
        _downloaded = {..._downloaded, m.id};
      });
      _toast(
        'تم تحميل أذان ${m.name}',
        action: SnackBarAction(
          label: 'اجعله المفضّل',
          onPressed: () => app.setAdhanVoice(m.id, path),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _progress.remove(m.id));
      _toast('تعذّر التحميل. تحقق من الاتصال وحاول مجددًا');
    }
  }

  Future<void> _setFavorite(AppState app, Muezzin m) async {
    final path = await MuezzinStore.pathFor(m.id);
    app.setAdhanVoice(m.id, path);
    if (mounted) _toast('أصبح أذان ${m.name} هو المفضّل');
  }

  Future<void> _delete(AppState app, Muezzin m) async {
    if (AdhanService.previewing.value == m.id) await AdhanService.stopPreview();
    await MuezzinStore.delete(m.id);
    app.adhanVoiceDeleted(m.id);
    if (!mounted) return;
    setState(() => _downloaded = {..._downloaded}..remove(m.id));
    _toast('حُذف أذان ${m.name}');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('المؤذّن')),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'جرّب أي أذان قبل تحميله. المحمَّل يعمل بلا إنترنت، '
              'والنجمة تحدّد المؤذّن الذي يُرفع به الأذان وقت الصلاة.',
              style: TextStyle(color: cs.outline, fontSize: 13),
            ),
          ),
          ListTile(
            leading: Icon(
              app.adhanVoice.isEmpty ? Icons.star : Icons.star_border,
              color: app.adhanVoice.isEmpty ? cs.primary : null,
            ),
            title: const Text('الأذان الافتراضي'),
            subtitle: const Text('المضمّن في التطبيق'),
            onTap: () => app.setAdhanVoice('', ''),
          ),
          const Divider(height: 1),
          for (final m in muezzins) _row(app, cs, m),
        ],
      ),
    );
  }

  Widget _row(AppState app, ColorScheme cs, Muezzin m) {
    final downloaded = _downloaded.contains(m.id);
    final progress = _progress[m.id];
    final favorite = app.adhanVoice == m.id;

    return ListTile(
      leading: ValueListenableBuilder<String?>(
        valueListenable: AdhanService.previewing,
        builder: (context, playing, _) {
          final on = playing == m.id;
          return IconButton.filledTonal(
            tooltip: on ? 'إيقاف المعاينة' : 'معاينة',
            onPressed: () => _togglePreview(app, m),
            icon: Icon(on ? Icons.stop : Icons.play_arrow),
          );
        },
      ),
      title: Text(m.name),
      subtitle: Text(downloaded ? '${m.place} • محمَّل' : m.place),
      trailing: progress != null
          ? SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                value: progress > 0 ? progress : null,
              ),
            )
          : downloaded
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: favorite ? 'المفضّل' : 'اجعله المفضّل',
                      onPressed: favorite ? null : () => _setFavorite(app, m),
                      icon: Icon(
                        favorite ? Icons.star : Icons.star_border,
                        color: favorite ? cs.primary : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: () => _delete(app, m),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                )
              : IconButton(
                  tooltip: 'تحميل',
                  onPressed: () => _download(app, m),
                  icon: const Icon(Icons.download),
                ),
    );
  }
}
