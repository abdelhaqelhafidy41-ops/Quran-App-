import 'package:flutter/material.dart';

import '../data/quran_repository.dart';
import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import 'reader_page.dart';

/// الأقسام: الأجزاء، الأحزاب، المنازل، سجدات التلاوة.
class SectionsPage extends StatelessWidget {
  const SectionsPage({super.key});

  static const _tabs = <(String, SectionKind)>[
    ('الأجزاء', SectionKind.juz),
    ('الأحزاب', SectionKind.hizb),
    ('المنازل', SectionKind.manzil),
    ('السجدات', SectionKind.sajda),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('الأقسام')),
          bottom: TabBar(
            tabs: [for (final t in _tabs) Tab(text: tr(t.$1))],
          ),
        ),
        body: !app.repo.fullQuran
            ? const SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: DownloadCard(),
                ),
              )
            : TabBarView(
                children: [
                  for (final t in _tabs) _SectionList(kind: t.$2),
                ],
              ),
      ),
    );
  }
}

class _SectionList extends StatelessWidget {
  const _SectionList({required this.kind});
  final SectionKind kind;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = app.repo.sections(kind);
    final cs = Theme.of(context).colorScheme;
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final it = items[i];
        final s = allSurahs[it.surah - 1];
        final text = app.repo.ayahs(it.surah)![it.ayah - 1].text;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            foregroundColor: cs.onPrimaryContainer,
            child: Text(toArabicDigits(i + 1),
                style: const TextStyle(fontSize: 13)),
          ),
          title: Text(it.title,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${tr('سورة')} ${s.arabic} • ${tr('الآية')} ${toArabicDigits(it.ayah)}\n$text',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: true,
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ReaderPage(surah: s, initialAyah: it.ayah),
          )),
        );
      },
    );
  }
}
