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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Card(
                color: cs.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(color: const Color(0xFFD6B66D).withOpacity(.75)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFD6B66D),
                    foregroundColor: cs.primary,
                    child: const Icon(Icons.auto_stories),
                  ),
                  title: Text(
                    tr('متابعة القراءة: سورة {n}',
                        {'n': allSurahs[app.lastSurah! - 1].arabic}),
                    style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    tr('الآية {n}', {'n': toArabicDigits(app.lastAyah ?? 1)}),
                    style: TextStyle(color: cs.onPrimary.withOpacity(.82)),
                  ),
                  trailing: Icon(iconForward, color: const Color(0xFFD6B66D)),
                  onTap: () => _open(allSurahs[app.lastSurah! - 1],
                      ayah: app.lastAyah),
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(top: 5, bottom: 12),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 5),
              itemBuilder: (context, i) {
                final s = list[i];
                final available = app.repo.hasSurah(s.number);
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: cs.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: cs.outlineVariant.withOpacity(.4)),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFD6B66D).withOpacity(.7)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        toArabicDigits(s.number),
                        style: TextStyle(
                          color: cs.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(s.arabic,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${s.english} • ${s.typeLabel} • ${tr('{n} آية', {'n': toArabicDigits(s.ayahCount)})}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: s.typeLabel,
                          child: Icon(
                            s.meccan
                                ? Icons.landscape_outlined
                                : Icons.location_city_outlined,
                            color: cs.secondary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        available
                            ? Icon(iconForward, color: cs.primary)
                            : Icon(
                                Icons.cloud_off_outlined,
                                color: cs.outline,
                                size: 20,
                              ),
                      ],
                    ),
                    onTap: () => _open(s),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
