import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import 'reader_page.dart';

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = app.bookmarks.map((k) {
      final p = k.split(':');
      return (surah: int.parse(p[0]), ayah: int.parse(p[1]));
    }).toList()
      ..sort((a, b) => a.surah != b.surah
          ? a.surah.compareTo(b.surah)
          : a.ayah.compareTo(b.ayah));

    return Scaffold(
      appBar: AppBar(title: Text(tr('العلامات'))),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  tr('لا توجد علامات بعد.\nاضغط على أي آية أثناء القراءة لإضافة علامة.'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final it = items[i];
                final s = allSurahs[it.surah - 1];
                final list = app.repo.ayahs(it.surah);
                final text = (list != null && it.ayah <= list.length)
                    ? list[it.ayah - 1].text
                    : '';
                return ListTile(
                  leading: const Icon(Icons.bookmark),
                  title: Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: app.quranFont, fontSize: 20),
                  ),
                  subtitle: Text(
                      '${tr('سورة')} ${s.arabic} • ${tr('الآية')} ${toArabicDigits(it.ayah)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => app.toggleBookmark(it.surah, it.ayah),
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ReaderPage(surah: s, initialAyah: it.ayah),
                  )),
                );
              },
            ),
    );
  }
}
