import 'package:flutter/material.dart';

import '../data/surah_info.dart';
import '../data/surahs.dart';
import '../l10n/l10n.dart';

class SurahInfoPage extends StatelessWidget {
  const SurahInfoPage({super.key, required this.surah});
  final Surah surah;

  @override
  Widget build(BuildContext context) {
    final info = surahInfoFor(surah.number);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget section(String title, Widget child, IconData icon) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(icon, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(title, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                ]),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(tr('معلومات سورة {name}', {'name': surah.arabic}))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            color: colors.primaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: Text(toArabicDigits(surah.number), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(surah.arabic, style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: colors.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text(surah.english, style: textTheme.bodyMedium?.copyWith(color: colors.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text(tr(surah.typeLabel), style: textTheme.bodySmall?.copyWith(color: colors.onPrimaryContainer)),
                ])),
              ]),
            ),
          ),
          section(tr('عدد الآيات'), Text(toArabicDigits(surah.ayahCount), style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), Icons.format_list_numbered_rounded),
          section(tr('سبب التسمية'), Text(info.nameReason.localized, style: textTheme.bodyLarge?.copyWith(height: 1.7)), Icons.auto_awesome_outlined),
        ],
      ),
    );
  }
}
