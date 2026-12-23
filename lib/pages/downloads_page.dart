import 'package:flutter/material.dart';

import '../audio/audio_controller.dart';
import '../data/reciters.dart';
import '../data/surahs.dart';
import '../state/app_state.dart';

/// إدارة التلاوات المحمّلة: ما نزّلته لكل قارئ وحجمه، وحذفه، ومتابعة التنزيل الجاري.
class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  Map<String, ({int count, int bytes})>? _usage;
  bool _wasBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await AppScope.of(context).audio.usageByReciter();
    if (mounted) setState(() => _usage = u);
  }

  static String _size(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb >= 1024) {
      return '${toArabicDigits((mb / 1024 * 10).round() ~/ 10)}٫${toArabicDigits((mb / 1024 * 10).round() % 10)} غيغابايت';
    }
    return '${toArabicDigits(mb.round())} ميغابايت';
  }

  Future<bool> _confirm(String title, String body) async {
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف')),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _deleteReciter(AudioController audio, Reciter r) async {
    if (!await _confirm('حذف تلاوات ${r.name}؟',
        'ستُحذف كل السور المحمّلة بصوت هذا القارئ.')) {
      return;
    }
    await audio.deleteReciter(r.id);
    await _load();
  }

  Future<void> _deleteAll(AudioController audio) async {
    if (!await _confirm('حذف كل التلاوات المحمّلة؟',
        'سيُحذف ما نزّلته لجميع القرّاء.')) {
      return;
    }
    await audio.clearAll();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final audio = AppScope.of(context).audio;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('إدارة التنزيلات')),
      body: ListenableBuilder(
        listenable: audio,
        builder: (context, _) {
          final busy = audio.bulkRunning || audio.downloading.isNotEmpty;
          // عند انتهاء تنزيل جارٍ نحدّث الأحجام.
          if (_wasBusy && !busy) WidgetsBinding.instance.addPostFrameCallback((_) => _load());
          _wasBusy = busy;

          final usage = _usage;
          if (usage == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = [
            for (final r in reciters)
              if (usage.containsKey(r.id)) (r, usage[r.id]!),
          ];
          final total = rows.fold<int>(0, (s, e) => s + e.$2.bytes);

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: EdgeInsets.only(
                  bottom: 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (busy) _ActiveDownload(audio: audio),
                ListTile(
                  leading: const Icon(Icons.sd_storage_outlined),
                  title: Text('المجموع: ${_size(total)}'),
                  subtitle: Text(rows.isEmpty
                      ? 'لا توجد تلاوات محمّلة'
                      : 'اسحب للأسفل لتحديث الأحجام'),
                  trailing: TextButton(
                    onPressed: rows.isEmpty ? null : () => _deleteAll(audio),
                    child: const Text('حذف الكل'),
                  ),
                ),
                const Divider(height: 1),
                for (final (r, u) in rows)
                  ListTile(
                    leading: Icon(
                      r.id == audio.reciter.id
                          ? Icons.record_voice_over
                          : Icons.person_outline,
                      color: r.id == audio.reciter.id ? cs.primary : null,
                    ),
                    title: Text(r.name),
                    subtitle: Text(
                        '${toArabicDigits(u.count)} من ${toArabicDigits(114)} سورة • ${_size(u.bytes)}'
                        '${r.id == audio.reciter.id ? ' • القارئ الحالي' : ''}'),
                    trailing: IconButton(
                      tooltip: 'حذف تلاوات ${r.name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteReciter(audio, r),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// بطاقة التنزيل الجاري للقارئ الحالي مع زر الإيقاف.
class _ActiveDownload extends StatelessWidget {
  const _ActiveDownload({required this.audio});
  final AudioController audio;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = audio.downloading.entries.isEmpty
        ? null
        : audio.downloading.entries.first;
    return Card(
      margin: const EdgeInsets.all(12),
      color: cs.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('جارٍ تنزيل تلاوات ${audio.reciter.name}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              current == null
                  ? 'تم تنزيل ${toArabicDigits(audio.downloadedCount)} من ${toArabicDigits(114)} سورة'
                  : 'سورة ${allSurahs[current.key - 1].arabic} • '
                      'تم ${toArabicDigits(audio.downloadedCount)} من ${toArabicDigits(114)}',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: current != null && current.value >= 0
                  ? current.value
                  : audio.downloadedCount / 114,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: audio.cancelDownloads,
                icon: const Icon(Icons.stop),
                label: const Text('إيقاف التنزيل'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
