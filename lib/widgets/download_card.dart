import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';

/// بطاقة تنزيل المصحف الكامل والتفسير. تختفي بعد اكتمال التنزيل.
class DownloadCard extends StatelessWidget {
  const DownloadCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.repo.fullQuran && app.repo.hasTafsir && !app.downloading) {
      return const SizedBox.shrink();
    }
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.tertiaryContainer,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.repo.fullQuran
                  ? 'التفسير غير محمّل'
                  : 'المصحف الكامل غير محمّل',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: cs.onTertiaryContainer),
            ),
            const SizedBox(height: 4),
            Text(
              L10n.formatDigits(
                'حمّل نص المصحف (١١٤ سورة) مع التفسير الميسر وبيانات الأجزاء '
                'والأحزاب مرة واحدة، ثم يعمل التطبيق دون إنترنت.',
              ),
              style: TextStyle(color: cs.onTertiaryContainer),
            ),
            const SizedBox(height: 12),
            if (app.downloading) ...[
              LinearProgressIndicator(value: app.progress),
              const SizedBox(height: 6),
              Text(app.stage, style: TextStyle(color: cs.onTertiaryContainer)),
            ] else ...[
              if (app.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(app.error!, style: TextStyle(color: cs.error)),
                ),
              FilledButton.icon(
                onPressed: app.downloadAll,
                icon: const Icon(Icons.download),
                label: Text(app.error != null ? 'إعادة المحاولة' : 'تنزيل الآن'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
