import 'dart:async';

import 'package:flutter/material.dart';

import '../data/quran_repository.dart';
import '../data/surahs.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import 'reader_page.dart';

/// بحث في نص الآيات أو التفسير (يتجاهل التشكيل والفروق الإملائية البسيطة).
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  bool _inTafsir = false;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final ready = _inTafsir ? app.repo.hasTafsir : app.repo.fullQuran;

    SearchResult? result;
    if (ready && normalizeArabic(_query).length >= 2) {
      result = app.repo.search(_query, inTafsir: _inTafsir);
    }

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: tr(_inTafsir ? 'ابحث في التفسير…' : 'ابحث في آيات القرآن…'),
            border: InputBorder.none,
          ),
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: tr('مسح'),
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _controller.clear();
                _query = '';
              }),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(tr('الآيات'))),
                ButtonSegment(value: true, label: Text(tr('التفسير'))),
              ],
              selected: {_inTafsir},
              onSelectionChanged: (s) => setState(() => _inTafsir = s.first),
            ),
          ),
          Expanded(
            child: !ready
                ? SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            tr(_inTafsir
                                ? 'التفسير غير محمّل بعد، ولا يمكن البحث فيه.'
                                : 'البحث يحتاج المصحف الكامل، وهو غير محمّل بعد.'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const DownloadCard(),
                      ],
                    ),
                  )
                : result == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            tr('اكتب كلمة أو أكثر (حرفان على الأقل).\n'
                                'يُتجاهل التشكيل، ويجب أن تظهر كل الكلمات في الآية.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: cs.outline),
                          ),
                        ),
                      )
                    : _results(app, cs, result),
          ),
        ],
      ),
    );
  }

  Widget _results(AppState app, ColorScheme cs, SearchResult result) {
    if (result.total == 0) {
      return Center(child: Text(tr('لا توجد نتائج')));
    }
    final shown = result.hits.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              shown < result.total
                  ? tr('عرض أول {shown} من {total} نتيجة', {
                      'shown': toArabicDigits(shown),
                      'total': toArabicDigits(result.total),
                    })
                  : tr('{n} نتيجة', {'n': toArabicDigits(result.total)}),
              style: TextStyle(color: cs.outline),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            itemCount: shown,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final h = result.hits[i];
              final s = allSurahs[h.surah - 1];
              final verse = app.repo.ayahs(h.surah)![h.ayah - 1].text;
              final tafsir =
                  _inTafsir ? app.repo.tafsir(h.surah, h.ayah) : null;
              return ListTile(
                title: Text(
                  app.hideTashkeel ? stripDiacritics(verse) : verse,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: app.quranFont, fontSize: 20, height: 1.8),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('سورة {surah} • الآية {n}', {
                      'surah': s.arabic,
                      'n': toArabicDigits(h.ayah),
                    }),
                        style: TextStyle(
                            color: cs.primary, fontWeight: FontWeight.w600)),
                    if (tafsir != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(tafsir,
                            maxLines: 3, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ReaderPage(surah: s, initialAyah: h.ayah),
                )),
              );
            },
          ),
        ),
      ],
    );
  }
}
