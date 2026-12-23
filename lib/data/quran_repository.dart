import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;
import 'package:path_provider/path_provider.dart';

import '../l10n/l10n.dart';
import 'surahs.dart';
import 'tafsir_edition.dart';

const String basmala = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

final RegExp _allMarks =
    RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]');

/// يزيل التشكيل وعلامات الضبط (لخيار «إخفاء التشكيل»).
String stripDiacritics(String s) => s.replaceAll(_allMarks, '');

/// تطبيع للنص العربي لأجل البحث: يزيل التشكيل والتطويل، يوحّد الهمزات
/// والألف المقصورة والتاء المربوطة، ويحذف الألف تمامًا ليتسامح مع الفروق
/// بين الرسم العثماني والإملائي (إبراهيم/إبرٰهيم، العالمين/العٰلمين).
String normalizeArabic(String s) {
  var t = s.replaceAll(_allMarks, '').replaceAll('\u0640', '');
  t = t
      .replaceAll(RegExp('[\u0622\u0623\u0625\u0671]'), '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0629', '\u0647')
      .replaceAll('\u0627', '');
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// موضع آية.
class SearchHit {
  const SearchHit(this.surah, this.ayah);
  final int surah;
  final int ayah;
}

/// نتيجة بحث: أول [hits] نتيجة، و[total] العدد الكلي للمطابقات.
class SearchResult {
  const SearchResult(this.hits, this.total);
  final List<SearchHit> hits;
  final int total;
}

/// آية واحدة مع بيانات التقسيم.
class Ayah {
  const Ayah(
    this.text, {
    this.juz = 0,
    this.hizbQuarter = 0,
    this.page = 0,
    this.manzil = 0,
    this.sajda = false,
  });

  final String text;
  final int juz;
  final int hizbQuarter;
  final int page;
  final int manzil;
  final bool sajda;
}

enum SectionKind { juz, hizb, manzil, sajda }

/// نقطة بداية قسم (جزء/حزب/منزل/سجدة). العنوان يُترجم عند العرض فيتبع لغة الواجهة.
class Section {
  const Section(this._key, this.surah, this.ayah, [this._number]);
  final String _key;
  final int? _number;
  final int surah;
  final int ayah;

  String get title =>
      tr(_key, _number == null ? null : {'n': toArabicDigits(_number)});
}

/// مصدر نص القرآن والتفسير.
///
/// - النص والتفسير يُنزَّلان مرة واحدة من api.alquran.cloud ويُخزَّنان
///   في مجلد التطبيق، ثم يعملان دون إنترنت.
/// - النص: القرآن بالرسم العثماني. التفسير: «التفسير الميسر».
/// - قبل التنزيل تُستخدم نماذج قصيرة مضمّنة.
class QuranRepository {
  static const _quranUrl = 'https://api.alquran.cloud/v1/quran/quran-uthmani';
  static const _quranFile = 'quran_v1.json';
  static const _legacyTafsirFile = 'tafsir_muyassar_v1.json';

  Map<int, List<Ayah>> _quran = _bundledAyahs();
  final Map<String, Map<int, List<String>>> _tafsirs = {};
  String selectedTafsirId = defaultTafsirId;
  bool _full = false;
  final Map<SectionKind, List<Section>> _sections = {};

  /// هل المصحف الكامل (٦٢٣٦ آية) محمّل؟
  bool get fullQuran => _full;

  /// هل التفسير المختار محمّل؟
  bool get hasTafsir => hasTafsirFor(selectedTafsirId);

  Set<String> get downloadedTafsirIds => Set.unmodifiable(_tafsirs.keys);

  bool hasTafsirFor(String id) => _tafsirs[id]?.length == 114;

  void selectTafsir(String id) {
    if (availableTafsirs.any((edition) => edition.id == id)) {
      selectedTafsirId = id;
      _tIndex = null;
    }
  }

  List<Ayah>? ayahs(int surah) => _quran[surah];

  bool hasSurah(int surah) => _quran.containsKey(surah);

  String? tafsir(int surah, int ayah) {
    final l = _tafsirs[selectedTafsirId]?[surah];
    if (l == null || ayah < 1 || ayah > l.length) return null;
    return l[ayah - 1];
  }

  Future<File> _file(String name) async {
    final d = await getApplicationSupportDirectory();
    return File('${d.path}/$name');
  }

  /// يقرأ البيانات المخزّنة إن وُجدت.
  Future<void> load() async {
    try {
      final qf = await _file(_quranFile);
      if (await qf.exists()) {
        final m = await compute(_decodeQuranCache, await qf.readAsString());
        if (_validQuran(m)) {
          _quran = _toAyahs(m);
          _full = true;
        }
      }
      for (final edition in availableTafsirs) {
        try {
          final filename = edition.id == defaultTafsirId
              ? _legacyTafsirFile
              : 'tafsir_${edition.id.replaceAll('.', '_')}_v1.json';
          final tf = await _file(filename);
          if (!await tf.exists()) continue;
          final m = await compute(_decodeTafsirCache, await tf.readAsString());
          if (_validTafsir(m)) _tafsirs[edition.id] = _toTafsir(m);
        } catch (_) {
          // تجاهل ملف تفسير تالف، مع إبقاء بقية التفاسير المتاحة.
        }
      }
      _sections.clear();
      _qIndex = null;
      _pageStarts = null;
      _tIndex = null;
    } catch (_) {
      // نكتفي بالنماذج المضمّنة.
    }
  }

  /// ينزّل المصحف ثم التفسير. يرمي استثناء عند الفشل.
  Future<void> download(void Function(double progress, String stage) report) async {
    report(0.02, 'تنزيل نص المصحف…');
    final qBody = await _get(_quranUrl);
    report(0.35, 'معالجة النص…');
    final qm = await compute(_parseApiQuran, qBody);
    if (!_validQuran(qm)) {
      throw const FormatException('بيانات المصحف غير مكتملة');
    }
    await _write(_quranFile, jsonEncode(qm));
    _quran = _toAyahs(qm);
    _full = true;
    _sections.clear();
      _qIndex = null;
      _pageStarts = null;
      _tIndex = null;

    await downloadTafsir(defaultTafsirId,
        report: (p, stage) => report(0.5 + p * 0.5, stage));
    report(1, 'اكتمل التنزيل');
  }

  /// ينزّل تفسيرًا واحدًا ويحفظه مستقلاً ليعمل دون اتصال.
  Future<void> downloadTafsir(String id,
      {void Function(double progress, String stage)? report}) async {
    if (!availableTafsirs.any((edition) => edition.id == id)) {
      throw ArgumentError.value(id, 'id', 'إصدار تفسير غير مدعوم');
    }
    report?.call(0.05, 'تنزيل ${tafsirEditionById(id).name}…');
    final body = await _get('https://api.alquran.cloud/v1/quran/$id');
    report?.call(0.6, 'معالجة ${tafsirEditionById(id).name}…');
    final parsed = await compute(_parseApiTafsir, body);
    if (!_validTafsir(parsed)) {
      throw const FormatException('بيانات التفسير غير مكتملة');
    }
    final filename = id == defaultTafsirId
        ? _legacyTafsirFile
        : 'tafsir_${id.replaceAll('.', '_')}_v1.json';
    await _write(filename, jsonEncode(parsed));
    _tafsirs[id] = _toTafsir(parsed);
    _tIndex = null;
    report?.call(1, 'اكتمل تنزيل ${tafsirEditionById(id).name}');
  }

  Future<String> _get(String url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final resp = await req.close();
      if (resp.statusCode != 200) {
        throw HttpException('HTTP ${resp.statusCode}');
      }
      return await resp
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 120));
    } finally {
      client.close();
    }
  }

  Future<void> _write(String name, String content) async {
    final f = await _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    await tmp.rename(f.path);
  }

  // ---------------------------------------------------------------- الأقسام

  // ------------------------------------------------------------- الصفحات

  List<(int, int)?>? _pageStarts;

  List<(int, int)?> _buildPageStarts() {
    final out = List<(int, int)?>.filled(606, null);
    for (var s = 1; s <= 114; s++) {
      final list = _quran[s];
      if (list == null) continue;
      for (var i = 0; i < list.length; i++) {
        final p = list[i].page;
        if (p > 0 && p <= 604 && out[p] == null) out[p] = (s, i + 1);
      }
    }
    return out;
  }

  /// أول آية في صفحة المصحف [page] (١..٦٠٤) كزوج (سورة، آية)، أو null.
  (int, int)? pageStart(int page) {
    if (!_full || page < 1 || page > 604) return null;
    return (_pageStarts ??= _buildPageStarts())[page];
  }

  /// آخر آية في الصفحة [page].
  (int, int)? pageEnd(int page) {
    if (page >= 604) return (114, 6);
    final next = pageStart(page + 1);
    if (next == null) return null;
    final (s, a) = next;
    if (a > 1) return (s, a - 1);
    if (s > 1) return (s - 1, allSurahs[s - 2].ayahCount);
    return null;
  }

  /// رقم صفحة الآية، أو 0 إن لم تتوفر البيانات.
  int pageOf(int surah, int ayah) {
    final l = _quran[surah];
    if (!_full || l == null || ayah < 1 || ayah > l.length) return 0;
    return l[ayah - 1].page;
  }

  // ----------------------------------------------------------------- البحث

  List<(int, int, String)>? _qIndex;
  List<(int, int, String)>? _tIndex;

  List<(int, int, String)> _buildQuranIndex() {
    final out = <(int, int, String)>[];
    for (var s = 1; s <= 114; s++) {
      final list = _quran[s];
      if (list == null) continue;
      for (var i = 0; i < list.length; i++) {
        out.add((s, i + 1, normalizeArabic(list[i].text)));
      }
    }
    return out;
  }

  List<(int, int, String)> _buildTafsirIndex() {
    final out = <(int, int, String)>[];
    for (var s = 1; s <= 114; s++) {
      final list = _tafsirs[selectedTafsirId]?[s];
      if (list == null) continue;
      for (var i = 0; i < list.length; i++) {
        out.add((s, i + 1, normalizeArabic(list[i])));
      }
    }
    return out;
  }

  /// بحث في نص الآيات (أو التفسير إن [inTafsir]). كل كلمات الاستعلام يجب أن
  /// تظهر في الآية (بأي ترتيب). يعيد أول [limit] نتيجة مع العدد الكلي.
  SearchResult search(String query, {bool inTafsir = false, int limit = 200}) {
    final norm = normalizeArabic(query);
    if (norm.length < 2) return const SearchResult([], 0);
    final terms = norm.split(' ').where((t) => t.isNotEmpty).toList();
    final index = inTafsir
        ? (_tIndex ??= _buildTafsirIndex())
        : (_qIndex ??= _buildQuranIndex());
    final hits = <SearchHit>[];
    var total = 0;
    for (final e in index) {
      if (terms.every(e.$3.contains)) {
        total++;
        if (hits.length < limit) hits.add(SearchHit(e.$1, e.$2));
      }
    }
    return SearchResult(hits, total);
  }

  // ---------------------------------------------------------------- الأقسام

  List<Section> sections(SectionKind kind) =>
      _sections.putIfAbsent(kind, () => _buildSections(kind));

  List<Section> _buildSections(SectionKind kind) {
    final out = <Section>[];
    var prev = 0;
    for (var s = 1; s <= 114; s++) {
      final list = _quran[s];
      if (list == null) continue;
      for (var i = 0; i < list.length; i++) {
        final a = list[i];
        switch (kind) {
          case SectionKind.juz:
            if (a.juz > 0 && a.juz != prev) {
              prev = a.juz;
              out.add(Section('الجزء {n}', s, i + 1, a.juz));
            }
          case SectionKind.manzil:
            if (a.manzil > 0 && a.manzil != prev) {
              prev = a.manzil;
              out.add(Section('المنزل {n}', s, i + 1, a.manzil));
            }
          case SectionKind.hizb:
            if (a.hizbQuarter > 0 && a.hizbQuarter != prev) {
              prev = a.hizbQuarter;
              final h = (a.hizbQuarter - 1) ~/ 4 + 1;
              const keys = [
                'الحزب {n}',
                'الحزب {n} • الربع',
                'الحزب {n} • النصف',
                'الحزب {n} • ثلاثة أرباع',
              ];
              out.add(Section(keys[(a.hizbQuarter - 1) % 4], s, i + 1, h));
            }
          case SectionKind.sajda:
            if (a.sajda) out.add(Section('سجدة تلاوة', s, i + 1));
        }
      }
    }
    return out;
  }
}

// ------------------------------------------------------- دوال مساعدة (عليا)

bool _validQuran(Map<String, List<List<Object>>> m) {
  for (var i = 1; i <= 114; i++) {
    if (m['$i']?.length != allSurahs[i - 1].ayahCount) return false;
  }
  return true;
}

bool _validTafsir(Map<String, List<String>> m) {
  for (var i = 1; i <= 114; i++) {
    if (m['$i']?.length != allSurahs[i - 1].ayahCount) return false;
  }
  return true;
}

Map<int, List<Ayah>> _toAyahs(Map<String, List<List<Object>>> m) {
  return m.map((k, v) => MapEntry(
        int.parse(k),
        v
            .map((r) => Ayah(
                  r[0] as String,
                  juz: r[1] as int,
                  hizbQuarter: r[2] as int,
                  page: r[3] as int,
                  manzil: r[4] as int,
                  sajda: r[5] == 1,
                ))
            .toList(),
      ));
}

Map<int, List<String>> _toTafsir(Map<String, List<String>> m) =>
    m.map((k, v) => MapEntry(int.parse(k), v));

/// يقرأ ملف تخزين المصحف.
Map<String, List<List<Object>>> _decodeQuranCache(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return j.map((k, v) => MapEntry(
      k, (v as List).map((e) => (e as List).cast<Object>().toList()).toList()));
}

/// يقرأ ملف تخزين التفسير.
Map<String, List<String>> _decodeTafsirCache(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return j.map((k, v) => MapEntry(k, (v as List).cast<String>().toList()));
}

Map<String, List<List<Object>>> _parseApiQuran(String body) {
  final j = jsonDecode(body) as Map<String, dynamic>;
  final surahs = (j['data'] as Map<String, dynamic>)['surahs'] as List;
  final out = <String, List<List<Object>>>{};
  for (final s in surahs) {
    final n = s['number'] as int;
    final list = <List<Object>>[];
    for (final a in s['ayahs'] as List) {
      var t = (a['text'] as String).replaceAll('\uFEFF', '').trim();
      if (a['numberInSurah'] == 1 && n != 1 && n != 9) t = _stripBasmala(t);
      final sj = a['sajda'];
      list.add([
        t,
        a['juz'] as int,
        a['hizbQuarter'] as int,
        a['page'] as int,
        a['manzil'] as int,
        (sj != null && sj != false) ? 1 : 0,
      ]);
    }
    out['$n'] = list;
  }
  return out;
}

Map<String, List<String>> _parseApiTafsir(String body) {
  final j = jsonDecode(body) as Map<String, dynamic>;
  final surahs = (j['data'] as Map<String, dynamic>)['surahs'] as List;
  final out = <String, List<String>>{};
  for (final s in surahs) {
    out['${s['number']}'] = [
      for (final a in s['ayahs'] as List)
        (a['text'] as String).replaceAll('\uFEFF', '').trim(),
    ];
  }
  return out;
}

final RegExp _marks =
    RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]');

String _plain(String s) =>
    s.replaceAll(_marks, '').replaceAll('\u0671', '\u0627');

/// يحذف البسملة الملتصقة بأول آية في السور (عدا الفاتحة والتوبة).
String _stripBasmala(String t) {
  final words = t.split(' ');
  if (words.length < 4) return t;
  final head = words.take(4).map(_plain).join(' ');
  if (head == 'بسم الله الرحمن الرحيم') {
    return words.skip(4).join(' ').trim();
  }
  return t;
}

// ---------------------------------------------------- النماذج المضمّنة مؤقتًا

Map<int, List<Ayah>> _bundledAyahs() =>
    _bundled.map((k, v) => MapEntry(k, v.map(Ayah.new).toList()));

const Map<int, List<String>> _bundled = {
  1: [
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'الرَّحْمَٰنِ الرَّحِيمِ',
    'مَالِكِ يَوْمِ الدِّينِ',
    'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
    'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
    'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
  ],
  103: [
    'وَالْعَصْرِ',
    'إِنَّ الْإِنسَانَ لَفِي خُسْرٍ',
    'إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ',
  ],
  108: [
    'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
    'فَصَلِّ لِرَبِّكَ وَانْحَرْ',
    'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ',
  ],
  112: [
    'قُلْ هُوَ اللَّهُ أَحَدٌ',
    'اللَّهُ الصَّمَدُ',
    'لَمْ يَلِدْ وَلَمْ يُولَدْ',
    'وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
  ],
  113: [
    'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
    'مِنْ شَرِّ مَا خَلَقَ',
    'وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ',
    'وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
    'وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ',
  ],
  114: [
    'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
    'مَلِكِ النَّاسِ',
    'إِلَٰهِ النَّاسِ',
    'مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
    'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ',
    'مِنَ الْجِنَّةِ وَالنَّاسِ',
  ],
};
