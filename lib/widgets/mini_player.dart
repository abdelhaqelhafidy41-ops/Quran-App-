import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../state/app_state.dart';
import 'sleep_timer_sheet.dart';

/// مشغّل مصغّر يظهر أسفل التطبيق عند تشغيل تلاوة.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  static String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final audio = AppScope.of(context).audio;
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final surah = audio.currentSurah;
        // بلا تلاوة: نحجز ارتفاع شريط التنقل فقط (صفر داخل واجهة التبويبات).
        if (surah == null) {
          return SizedBox(height: MediaQuery.paddingOf(context).bottom);
        }
        final cs = Theme.of(context).colorScheme;
        final total = audio.duration.inMilliseconds;
        final pos = audio.position.inMilliseconds.clamp(0, total > 0 ? total : 1);

        return Material(
          color: cs.secondaryContainer,
          elevation: 3,
          child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                audio.ayahMode && audio.currentAyah != null
                                    ? 'سورة ${allSurahs[surah - 1].arabic} • الآية ${toArabicDigits(audio.currentAyah!)}'
                                    : 'سورة ${allSurahs[surah - 1].arabic}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(
                              audio.error ??
                                  (audio.loading
                                      ? 'جارٍ التحميل…'
                                      : audio.sleepRemaining != null
                                          ? '${audio.reciter.name} • نوم بعد ${sleepLabel(audio.sleepRemaining!)}'
                                          : audio.sleepAfterSurah
                                              ? '${audio.reciter.name} • نوم عند نهاية السورة'
                                              : audio.reciter.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: audio.error != null
                                      ? cs.error
                                      : cs.onSecondaryContainer),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: audio.ayahMode ? 'الآية السابقة' : 'السورة السابقة',
                      icon: const Icon(Icons.skip_previous),
                      onPressed:
                          (audio.ayahMode || surah > 1) ? audio.previous : null,
                    ),
                    audio.loading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.5)),
                          )
                        : IconButton.filled(
                            icon: Icon(
                                audio.playing ? Icons.pause : Icons.play_arrow),
                            onPressed: audio.toggle,
                          ),
                    IconButton(
                      tooltip: audio.ayahMode ? 'الآية التالية' : 'السورة التالية',
                      icon: const Icon(Icons.skip_next),
                      onPressed: (audio.ayahMode || surah < 114) ? audio.next : null,
                    ),
                    IconButton(
                      tooltip: 'مؤقّت النوم',
                      icon: Icon(audio.sleepActive
                          ? Icons.bedtime
                          : Icons.bedtime_outlined),
                      onPressed: () => showSleepTimerSheet(context, audio),
                    ),
                    IconButton(
                      tooltip: 'إيقاف',
                      icon: const Icon(Icons.close),
                      onPressed: audio.stop,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(_fmt(audio.position),
                        style: const TextStyle(fontSize: 11)),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6),
                      ),
                      child: Slider(
                        value: pos.toDouble(),
                        max: (total > 0 ? total : 1).toDouble(),
                        onChanged: total > 0
                            ? (v) => audio.seek(Duration(milliseconds: v.round()))
                            : null,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(_fmt(audio.duration),
                        style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}
