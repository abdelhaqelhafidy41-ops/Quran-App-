import 'package:flutter/material.dart';

import '../audio/audio_controller.dart';
import '../data/surahs.dart';
import '../l10n/l10n.dart';

/// «١٢:٣٠» أو «٤٥ ثانية» للمدة المتبقية على المؤقّت.
String sleepLabel(Duration d) {
  if (d.inSeconds < 60) return '${toArabicDigits(d.inSeconds)} ث';
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  final mm = L10n.formatDigits(m.toString().padLeft(2, '0'));
  final ss = L10n.formatDigits(s.toString().padLeft(2, '0'));
  return h > 0 ? '${toArabicDigits(h)}:$mm:$ss' : '$mm:$ss';
}

/// ورقة اختيار مؤقّت النوم: مدة محددة، أو عند نهاية السورة، أو إلغاء المؤقّت.
Future<void> showSleepTimerSheet(BuildContext context, AudioController audio) {
  const minutes = [5, 10, 15, 30, 45, 60, 90];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListenableBuilder(
        listenable: audio,
        builder: (ctx, _) {
          final remaining = audio.sleepRemaining;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مؤقّت النوم',
                    style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  remaining != null
                      ? 'ستتوقف التلاوة بعد ${sleepLabel(remaining)}'
                      : audio.sleepAfterSurah
                          ? 'ستتوقف التلاوة عند نهاية السورة'
                          : 'أوقف التلاوة تلقائيًا بعد مدة تختارها',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.outline),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in minutes)
                      ActionChip(
                        label: Text('${toArabicDigits(m)} د'),
                        onPressed: () {
                          audio.setSleepTimer(Duration(minutes: m));
                          Navigator.pop(ctx);
                        },
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.last_page, size: 18),
                      label: const Text('نهاية السورة'),
                      onPressed: () {
                        audio.sleepAtEndOfSurah();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                if (audio.sleepActive) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      audio.cancelSleep();
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.timer_off_outlined),
                    label: const Text('إلغاء المؤقّت'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
