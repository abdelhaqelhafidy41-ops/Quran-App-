import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import 'reader_page.dart';
import 'search_page.dart';

class SurahListPage extends StatefulWidget {
  const SurahListPage({super.key});

  @override
  State<SurahListPage> createState() => _SurahListPageState();
}

class _SurahListPageState extends State<SurahListPage> {
  String _query = '';

  /// يزيل التشكيل والهمزات للبحث المرن.
  static String _norm(String s) => s
      .replaceAll(RegExp('[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase();

  List<Surah> get _filtered {
    final q = _norm(_query.trim());
    if (q.isEmpty) return allSurahs;
    return allSurahs.where((s) {
      return _norm(s.arabic).contains(q) ||
          s.english.toLowerCase().contains(q) ||
          s.number.toString() == q;
    }).toList();
  }

  void _open(Surah s, {int? ayah}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReaderPage(surah: s, initialAyah: ayah),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final list = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('القرآن الكريم')),
        actions: [
          IconButton(
            tooltip: tr('بحث في الآيات'),
            icon: const Icon(Icons.manage_search),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SearchPage())),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: tr('ابحث عن سورة (بالاسم أو الرقم)'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const DownloadCard(),
          if (app.lastSurah != null && _query.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                color: cs.secondaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.auto_stories),
                  title: Text(tr('متابعة القراءة: سورة {n}',
                      {'n': allSurahs[app.lastSurah! - 1].arabic})),
                  subtitle: Text(tr('الآية {n}',
                      {'n': toArabicDigits(app.lastAyah ?? 1)})),
                  trailing: Icon(iconForward),
                  onTap: () => _open(allSurahs[app.lastSurah! - 1],
                      ayah: app.lastAyah),
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = list[i];
                final available = app.repo.hasSurah(s.number);
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cs.primaryContainer,
                    foregroundColor: cs.onPrimaryContainer,
                    child: Text(toArabicDigits(s.number)),
                  ),
                  title: Text(s.arabic,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '${s.english} • ${s.typeLabel} • ${tr('{n} آية', {'n': toArabicDigits(s.ayahCount)})}'),
                  trailing: available
                      ? Icon(iconForward)
                      : Icon(Icons.cloud_off_outlined,
                          color: cs.outline, size: 20),
                  onTap: () => _open(s),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
