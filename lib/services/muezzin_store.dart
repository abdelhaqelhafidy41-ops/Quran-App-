import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/muezzins.dart';

/// تحميل ملفات الأذان إلى مساحة التطبيق الخاصة، حيث تقرؤها خدمة الأذان وقت الصلاة.
class MuezzinStore {
  /// أصغر حجم مقبول؛ ما دونه غالبًا صفحة خطأ وليس صوتًا.
  static const _minBytes = 20 * 1024;

  static Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/adhans');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<String> pathFor(String id) async =>
      '${(await _dir()).path}/$id.mp3';

  /// المعرّفات المحمَّلة فعلًا (ملف موجود وغير فارغ).
  static Future<Set<String>> downloadedIds() async {
    final out = <String>{};
    for (final m in muezzins) {
      final f = File(await pathFor(m.id));
      if (await f.exists() && await f.length() >= _minBytes) out.add(m.id);
    }
    return out;
  }

  /// يحمّل ملف [m] ويعيد مساره. يرمي استثناءً عند الفشل ولا يترك ملفًا ناقصًا.
  static Future<String> download(Muezzin m,
      {void Function(double progress)? onProgress}) async {
    final path = await pathFor(m.id);
    final tmp = File('$path.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(m.url);
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final total = res.contentLength;
      var got = 0;
      final sink = tmp.openWrite();
      try {
        await for (final chunk in res.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) onProgress?.call(got / total);
        }
      } finally {
        await sink.close();
      }
      if (got < _minBytes) throw const FormatException('ملف غير صالح');
      final dest = File(path);
      if (await dest.exists()) await dest.delete();
      await tmp.rename(path);
      return path;
    } catch (_) {
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> delete(String id) async {
    final f = File(await pathFor(id));
    if (await f.exists()) await f.delete();
  }
}
