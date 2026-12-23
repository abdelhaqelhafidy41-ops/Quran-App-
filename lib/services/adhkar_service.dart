import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class Dhikr {
  const Dhikr(this.text, this.count);
  final String text;

  /// عدد مرات التكرار المطلوبة (١ إن لم يُذكر).
  final int count;
}

class DhikrCategory {
  const DhikrCategory(this.id, this.name, this.items);
  final int id;
  final String name;
  final List<Dhikr> items;
}

/// أذكار حصن المسلم. النص يُحمَّل كما هو من مستودع rn0x/Adhkar-json (المأخوذ من
/// كتاب حصن المسلم) ويُحفظ في التطبيق فيعمل بعدها دون إنترنت.
class AdhkarService {
  static final Uri _url = Uri.https(
      'raw.githubusercontent.com', '/rn0x/Adhkar-json/main/adhkar.json');

  static Future<File> _file() async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}/adhkar.json');
  }

  static Future<bool> isDownloaded() async {
    final f = await _file();
    return await f.exists() && await f.length() > 1024;
  }

  /// يحمّل الملف ويحفظه. يرمي استثناءً عند الفشل ولا يترك ملفًا ناقصًا.
  static Future<void> download() async {
    final f = await _file();
    final tmp = File('${f.path}.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(_url);
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final bytes = await res
          .fold<List<int>>(<int>[], (a, b) => a..addAll(b))
          .timeout(const Duration(seconds: 60));
      // نتأكد أنه JSON صالح قبل الحفظ.
      final parsed = _parse(utf8.decode(bytes));
      if (parsed.isEmpty) throw const FormatException('empty');
      await tmp.writeAsBytes(bytes, flush: true);
      if (await f.exists()) await f.delete();
      await tmp.rename(f.path);
    } catch (_) {
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// يقرأ المحفوظ؛ قائمة فارغة إن لم يُنزَّل بعد.
  static Future<List<DhikrCategory>> load() async {
    final f = await _file();
    if (!await f.exists()) return const [];
    try {
      return _parse(await f.readAsString());
    } catch (_) {
      return const [];
    }
  }

  static List<DhikrCategory> _parse(String source) {
    final data = jsonDecode(source);
    final list = data is List
        ? data
        : data is Map
            ? data.values.whereType<Map>().toList()
            : const [];
    final out = <DhikrCategory>[];
    var i = 0;
    for (final c in list) {
      if (c is! Map) continue;
      final name = (c['category'] ?? c['name'] ?? '').toString().trim();
      final raw = c['array'] ?? c['items'] ?? const [];
      if (name.isEmpty || raw is! List) continue;
      final items = <Dhikr>[];
      for (final d in raw) {
        if (d is! Map) continue;
        final text = (d['text'] ?? '').toString().trim();
        if (text.isEmpty) continue;
        final n = int.tryParse('${d['count'] ?? 1}') ?? 1;
        items.add(Dhikr(text, n < 1 ? 1 : n));
      }
      if (items.isEmpty) continue;
      final id = int.tryParse('${c['id'] ?? ''}') ?? i;
      out.add(DhikrCategory(id, name, items));
      i++;
    }
    return out;
  }
}
