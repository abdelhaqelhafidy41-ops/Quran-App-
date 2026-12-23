import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../widgets/reciter_picker.dart';

/// التلاوة: بث مباشر أو تنزيل للاستماع دون إنترنت.
class AudioPage extends StatefulWidget {
  const AudioPage({super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  bool _onlyDownloaded = false;

  Future<void> _confirmDownloadAll(AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('تنزيل كل السور؟')),
        content: Text(
          app.audio.reciter.surahCount == 114
              ? tr(
                  'سيُنزَّل المصحف كاملًا بصوت {name}، وقد يتجاوز حجمه عدة مئات من الميغابايت. يُفضّل استخدام شبكة Wi‑Fi.',
                  {'name': app.audio.reciter.name},
                )
              : tr('سيُنزَّل المتاح من تلاوات {name} وعددها {count} سورة.', {
                  'name': app.audio.reciter.name,
                  'count': toArabicDigits(app.audio.reciter.surahCount),
                }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('تنزيل')),
          ),
        ],
      ),
    );
    if (ok == true) app.audio.downloadAll();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final audio = app.audio;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final list = allSurahs
            .where(
              (s) =>
                  audio.reciter.supportsSurah(s.number) &&
                  (!_onlyDownloaded || audio.isDownloaded(s.number)),
            )
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(tr('التلاوة')),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'all') _confirmDownloadAll(app);
                  if (v == 'cancel') audio.cancelDownloads();
                },
                itemBuilder: (_) => [
                  if (!audio.bulkRunning)
                    PopupMenuItem(
                      value: 'all',
                      child: Text(tr('تنزيل كل السور')),
                    ),
                  if (audio.bulkRunning || audio.downloading.isNotEmpty)
                    PopupMenuItem(
                      value: 'cancel',
                      child: Text(tr('إيقاف التنزيلات')),
                    ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: ReciterPicker(
                  selectedReciter: audio.reciter,
                  favoriteReciterIds: app.favoriteReciterIds,
                  onToggleFavorite: app.toggleFavoriteReciter,
                  onSelected: app.setReciter,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('المحمّل: {n} من {total}', {
                          'n': toArabicDigits(audio.downloadedCount),
                          'total': toArabicDigits(audio.reciter.surahCount),
                        }),
                        style: TextStyle(color: cs.outline),
                      ),
                    ),
                    FilterChip(
                      label: Text(tr('المحمّلة فقط')),
                      selected: _onlyDownloaded,
                      onSelected: (v) => setState(() => _onlyDownloaded = v),
                    ),
                  ],
                ),
              ),
              if (audio.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(audio.error!, style: TextStyle(color: cs.error)),
                ),
              Expanded(
                child: list.isEmpty
                    ? Center(child: Text(tr('لا توجد سور محمّلة بعد')))
                    : ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final s = list[i];
                          final isCurrent = audio.currentSurah == s.number;
                          final prog = audio.downloading[s.number];
                          final have = audio.isDownloaded(s.number);
                          return ListTile(
                            selected: isCurrent,
                            leading: CircleAvatar(
                              backgroundColor: isCurrent
                                  ? cs.primary
                                  : cs.primaryContainer,
                              foregroundColor: isCurrent
                                  ? cs.onPrimary
                                  : cs.onPrimaryContainer,
                              child: isCurrent && audio.loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      isCurrent && audio.playing
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                    ),
                            ),
                            title: Text(
                              s.arabic,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${toArabicDigits(s.number)} • ${toArabicDigits(s.ayahCount)} آية'
                              '${have ? ' • محمّلة' : ''}',
                            ),
                            trailing: _trailing(app, s.number, prog, have),
                            onTap: () {
                              if (isCurrent) {
                                audio.toggle();
                              } else {
                                audio.play(s.number);
                              }
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _trailing(AppState app, int surah, double? prog, bool have) {
    final audio = app.audio;
    if (prog != null) {
      return IconButton(
        tooltip: 'إلغاء التنزيل',
        onPressed: () => audio.cancelSurah(surah),
        icon: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                value: prog >= 0 ? prog : null,
                strokeWidth: 2.5,
              ),
            ),
            const Icon(Icons.close, size: 14),
          ],
        ),
      );
    }
    if (have) {
      return IconButton(
        tooltip: 'حذف التنزيل',
        icon: const Icon(Icons.download_done),
        onPressed: () => audio.deleteSurah(surah),
      );
    }
    return IconButton(
      tooltip: 'تنزيل للاستماع دون إنترنت',
      icon: const Icon(Icons.download_outlined),
      onPressed: () => audio.download(surah),
    );
  }
}
