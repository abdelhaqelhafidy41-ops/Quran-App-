import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/reciters.dart';
import '../data/surahs.dart';

/// تشغيل التلاوة (بث مباشر أو من ملف محمّل) وإدارة التنزيلات.
/// التشغيل نفسه عبر MediaPlayer في أندرويد (QuranAudio.java).
class AudioController extends ChangeNotifier {
  AudioController() {
    _events = _eventChannel.receiveBroadcastStream().listen(
      _onEvent,
      onError: (Object _) => _fail('تعذّر تشغيل التلاوة.'),
    );
  }

  static const MethodChannel _method = MethodChannel('quran/audio');
  static const EventChannel _eventChannel = EventChannel('quran/audio_events');
  late final StreamSubscription<dynamic> _events;

  Reciter reciter = reciters.first;
  int? currentSurah;
  bool playing = false;
  bool loading = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  String? error;

  double speed = 1.0;
  bool autoNext = true;

  // ------------------------------------------------------------ مؤقّت النوم

  Timer? _sleepTimer;

  /// لحظة إيقاف التلاوة تلقائيًا (null = لا مؤقّت زمني).
  DateTime? sleepEnd;

  /// يوقف التلاوة عند نهاية السورة الجارية (أو آخر آية فيها في وضع آية آية).
  bool sleepAfterSurah = false;

  bool get sleepActive => sleepEnd != null || sleepAfterSurah;

  Duration? get sleepRemaining {
    final e = sleepEnd;
    if (e == null) return null;
    final d = e.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  void setSleepTimer(Duration d) {
    cancelSleep(notify: false);
    final end = DateTime.now().add(d);
    sleepEnd = end;
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!DateTime.now().isBefore(end)) {
        _sleepExpired();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void sleepAtEndOfSurah() {
    cancelSleep(notify: false);
    sleepAfterSurah = true;
    notifyListeners();
  }

  void cancelSleep({bool notify = true}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepEnd = null;
    sleepAfterSurah = false;
    if (notify) notifyListeners();
  }

  void _sleepExpired() {
    cancelSleep(notify: false);
    stop();
  }

  // ----------------------------------------------------------- آية آية

  /// وضع التلاوة آية آية: كل آية ملف مستقل، والتي تُتلى حاليًا هي [currentAyah].
  bool ayahMode = false;
  int? currentAyah;

  /// عدد مرات تكرار كل آية (٠ = بلا نهاية).
  int repeatCount = 1;
  int _repeatLeft = 0;

  /// الآية الجارية مشفّرة (رقم السورة × ١٠٠٠ + رقم الآية)، أو null. يتغيّر عند
  /// انتقال الآية فقط، فيُحدّث القارئ التمييز دون إعادة بناء كل ثانية.
  final ValueNotifier<int?> ayahCursor = ValueNotifier<int?>(null);

  void setRepeatCount(int n) {
    repeatCount = n < 0 ? 1 : n;
    // يسري على الآية الجارية أيضًا.
    _repeatLeft = repeatCount == 0 ? -1 : repeatCount - 1;
    notifyListeners();
  }

  void _leaveAyahMode() {
    ayahMode = false;
    currentAyah = null;
    ayahCursor.value = null;
  }

  /// تقدّم التنزيل لكل سورة (0..1)، وقيمة -1 إن كان الحجم مجهولًا.
  final Map<int, double> downloading = {};
  final Set<int> _have = {};
  final Set<int> _cancel = {};
  bool bulkRunning = false;
  bool _cancelBulk = false;
  bool _paused = false;

  bool isDownloaded(int surah) => _have.contains(surah);
  int get downloadedCount => _have.length;

  // ------------------------------------------------------------ أحداث المشغّل

  void _onEvent(dynamic e) {
    final m = e as Map<Object?, Object?>;
    final state = m['state'] as String? ?? '';
    final pos = (m['position'] as num?)?.toInt() ?? 0;
    final dur = (m['duration'] as num?)?.toInt() ?? 0;

    switch (state) {
      case 'buffering':
        loading = true;
        playing = false;
      case 'playing':
        loading = false;
        playing = true;
        _paused = false;
        position = Duration(milliseconds: pos);
        if (dur > 0) duration = Duration(milliseconds: dur);
      case 'paused':
        playing = false;
        _paused = true;
        position = Duration(milliseconds: pos);
      case 'completed':
        _onComplete();
        return;
      case 'command':
        // أزرار «التالية/السابقة» من إشعار التحكم أو السماعات.
        if (m['command'] == 'next') {
          next();
        } else if (m['command'] == 'previous') {
          previous();
        }
        return;
      case 'stopped':
        // أوقفه المستخدم من الإشعار (أو من التطبيق).
        playing = false;
        loading = false;
        _paused = false;
        currentSurah = null;
        position = Duration.zero;
        duration = Duration.zero;
        _leaveAyahMode();
      case 'error':
        _fail('تعذّر تشغيل التلاوة. تحقق من الاتصال أو نزّل السورة.');
        return;
    }
    notifyListeners();
  }

  void _fail(String msg) {
    loading = false;
    playing = false;
    error = msg;
    notifyListeners();
  }

  // ------------------------------------------------------------------ ملفات

  Future<Directory> _dir(Reciter r) async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}/audio/${r.id}');
  }

  Future<File> _file(Reciter r, int surah) async {
    final d = await _dir(r);
    return File('${d.path}/${surah.toString().padLeft(3, '0')}.mp3');
  }

  Future<void> refreshDownloads() async {
    _have.clear();
    try {
      final d = await _dir(reciter);
      if (await d.exists()) {
        await for (final e in d.list()) {
          if (e is File && e.path.endsWith('.mp3')) {
            final name = e.uri.pathSegments.last.replaceAll('.mp3', '');
            final n = int.tryParse(name);
            if (n != null) _have.add(n);
          }
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  /// الحجم الكلي للتلاوات المحمّلة بالبايت.
  Future<int> storageBytes() async {
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}/audio');
      if (!await d.exists()) return 0;
      var total = 0;
      await for (final e in d.list(recursive: true)) {
        if (e is File) total += await e.length();
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<void> clearAll() async {
    await stop();
    cancelDownloads();
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}/audio');
      if (await d.exists()) await d.delete(recursive: true);
    } catch (_) {}
    _have.clear();
    notifyListeners();
  }

  Future<void> deleteSurah(int surah) async {
    try {
      final f = await _file(reciter, surah);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    _have.remove(surah);
    notifyListeners();
  }

  /// المحمَّل لكل قارئ: عدد السور وحجمها بالبايت، مفتاحه معرّف القارئ.
  Future<Map<String, ({int count, int bytes})>> usageByReciter() async {
    final out = <String, ({int count, int bytes})>{};
    try {
      final base = await getApplicationSupportDirectory();
      final root = Directory('${base.path}/audio');
      if (!await root.exists()) return out;
      await for (final d in root.list()) {
        if (d is! Directory) continue;
        var count = 0, bytes = 0;
        await for (final f in d.list()) {
          if (f is File && f.path.endsWith('.mp3')) {
            count++;
            bytes += await f.length();
          }
        }
        if (count > 0) {
          final id = d.uri.pathSegments.where((s) => s.isNotEmpty).last;
          out[id] = (count: count, bytes: bytes);
        }
      }
    } catch (_) {}
    return out;
  }

  /// يحذف كل تلاوات القارئ [id] المحمَّلة.
  Future<void> deleteReciter(String id) async {
    if (reciter.id == id) {
      cancelDownloads();
      if (currentSurah != null) await stop();
    }
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}/audio/$id');
      if (await d.exists()) await d.delete(recursive: true);
    } catch (_) {}
    if (reciter.id == id) _have.clear();
    notifyListeners();
  }

  // ------------------------------------------------------------------ تشغيل

  Future<void> setReciter(Reciter r) async {
    if (r.id == reciter.id) return;
    final wasPlaying = playing;
    final surah = currentSurah;
    final ayah = currentAyah;
    final wasAyahMode = ayahMode;
    cancelDownloads();
    reciter = r;
    await refreshDownloads();
    final playableSurah = surah == null
        ? null
        : r.supportsSurah(surah)
        ? surah
        : r.supportedSurahs?.first;
    if (wasPlaying && playableSurah != null) {
      if (wasAyahMode && r.hasAyahMode) {
        await _playAyah(playableSurah, playableSurah == surah ? ayah ?? 1 : 1);
      } else {
        await play(playableSurah);
      }
    } else if (wasAyahMode && !r.hasAyahMode) {
      _leaveAyahMode();
      notifyListeners();
    }
  }

  Future<void> setSpeed(double v) async {
    speed = v;
    try {
      await _method.invokeMethod<void>('setRate', {'rate': v});
    } catch (_) {}
    notifyListeners();
  }

  void setAutoNext(bool v) {
    autoNext = v;
    notifyListeners();
  }

  int? _findSupportedSurah(int current, int direction) {
    for (
      var surah = current + direction;
      surah >= 1 && surah <= allSurahs.length;
      surah += direction
    ) {
      if (reciter.supportsSurah(surah)) return surah;
    }
    return null;
  }

  Future<void> play(int surah) async {
    if (surah < 1 ||
        surah > allSurahs.length ||
        !reciter.supportsSurah(surah)) {
      _fail('هذه السورة غير متاحة بصوت ${reciter.name}.');
      return;
    }
    _leaveAyahMode();
    await _start(
      surah,
      source: null,
      title: 'سورة ${allSurahs[surah - 1].arabic}',
    );
  }

  /// يتلو السورة [surah] آية آية بدءًا من [ayah]، بحسب [repeatCount].
  /// يتطلب قارئًا له تسجيل مقسّم ([Reciter.hasAyahMode]).
  Future<void> playAyahs(int surah, int ayah) async {
    if (!reciter.hasAyahMode) return;
    ayahMode = true;
    await _playAyah(surah, ayah);
  }

  Future<void> _playAyah(int surah, int ayah, {bool resetRepeat = true}) async {
    ayahMode = true;
    currentAyah = ayah;
    ayahCursor.value = surah * 1000 + ayah;
    if (resetRepeat) _repeatLeft = repeatCount == 0 ? -1 : repeatCount - 1;
    await _start(
      surah,
      source: reciter.ayahUrl(surah, ayah),
      title: 'سورة ${allSurahs[surah - 1].arabic} • الآية $ayah',
    );
  }

  /// يبدأ التشغيل. [source] null = ملف السورة (المحمّل إن وُجد وإلا البث).
  Future<void> _start(
    int surah, {
    required String? source,
    required String title,
  }) async {
    currentSurah = surah;
    loading = true;
    playing = false;
    _paused = false;
    error = null;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
    try {
      var src = source;
      if (src == null) {
        final f = await _file(reciter, surah);
        src = await f.exists() ? f.path : reciter.url(surah);
      }
      await _method.invokeMethod<void>('play', {
        'source': src,
        'rate': speed,
        'title': title,
        'subtitle': reciter.name,
      });
    } catch (_) {
      _fail('تعذّر تشغيل التلاوة. تحقق من الاتصال أو نزّل السورة.');
    }
  }

  Future<void> toggle() async {
    if (currentSurah == null) return;
    try {
      if (playing) {
        await _method.invokeMethod<void>('pause');
      } else if (_paused) {
        await _method.invokeMethod<void>('resume');
      } else if (ayahMode && currentAyah != null) {
        await _playAyah(currentSurah!, currentAyah!, resetRepeat: false);
      } else {
        await play(currentSurah!);
      }
    } catch (_) {
      _fail('تعذّر التحكم بالتشغيل.');
    }
  }

  Future<void> next() async {
    final s = currentSurah;
    if (s == null) return;
    final a = currentAyah;
    if (ayahMode && a != null) {
      if (a < allSurahs[s - 1].ayahCount) {
        await _playAyah(s, a + 1);
      } else {
        final nextSurah = _findSupportedSurah(s, 1);
        if (nextSurah != null) await _playAyah(nextSurah, 1);
      }
      return;
    }
    final nextSurah = _findSupportedSurah(s, 1);
    if (nextSurah != null) await play(nextSurah);
  }

  Future<void> previous() async {
    final s = currentSurah;
    if (s == null) return;
    final a = currentAyah;
    if (ayahMode && a != null) {
      if (a > 1) {
        await _playAyah(s, a - 1);
      } else {
        final previousSurah = _findSupportedSurah(s, -1);
        if (previousSurah != null) {
          await _playAyah(
            previousSurah,
            allSurahs[previousSurah - 1].ayahCount,
          );
        }
      }
      return;
    }
    final previousSurah = _findSupportedSurah(s, -1);
    if (previousSurah != null) await play(previousSurah);
  }

  Future<void> seek(Duration d) async {
    position = d;
    notifyListeners();
    try {
      await _method.invokeMethod<void>('seek', {'ms': d.inMilliseconds});
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _method.invokeMethod<void>('stop');
    } catch (_) {}
    playing = false;
    loading = false;
    _paused = false;
    currentSurah = null;
    position = Duration.zero;
    duration = Duration.zero;
    _leaveAyahMode();
    notifyListeners();
  }

  void _onComplete() {
    position = Duration.zero;
    playing = false;
    _paused = false;
    final s = currentSurah;
    final a = currentAyah;
    if (ayahMode && s != null && a != null) {
      _onAyahComplete(s, a);
      return;
    }
    if (sleepAfterSurah) {
      _sleepExpired();
      return;
    }
    final nextSurah = s == null ? null : _findSupportedSurah(s, 1);
    if (autoNext && nextSurah != null) {
      play(nextSurah);
    } else {
      notifyListeners();
    }
  }

  void _onAyahComplete(int s, int a) {
    // تكرار الآية: ‎-١‎ = بلا نهاية.
    if (_repeatLeft != 0) {
      if (_repeatLeft > 0) _repeatLeft--;
      _playAyah(s, a, resetRepeat: false);
      return;
    }
    if (a < allSurahs[s - 1].ayahCount) {
      _playAyah(s, a + 1);
      return;
    }
    // نهاية السورة.
    if (sleepAfterSurah) {
      _sleepExpired();
    } else if (autoNext) {
      final nextSurah = _findSupportedSurah(s, 1);
      if (nextSurah != null) {
        _playAyah(nextSurah, 1);
      } else {
        _leaveAyahMode();
        notifyListeners();
      }
    } else {
      _leaveAyahMode();
      notifyListeners();
    }
  }

  // --------------------------------------------------------------- تنزيل

  Future<void> download(int surah) async {
    if (!reciter.supportsSurah(surah) ||
        _have.contains(surah) ||
        downloading.containsKey(surah))
      return;
    final r = reciter;
    final target = await _file(r, surah);
    await target.parent.create(recursive: true);
    final tmp = File('${target.path}.part');
    downloading[surah] = 0;
    _cancel.remove(surah);
    error = null;
    notifyListeners();

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(r.url(surah)));
      final resp = await req.close();
      if (resp.statusCode != 200)
        throw HttpException('HTTP ${resp.statusCode}');
      final total = resp.contentLength;
      final sink = tmp.openWrite();
      var got = 0;
      var lastShown = 0.0;
      try {
        await for (final chunk in resp) {
          if (_cancel.contains(surah)) throw const _Cancelled();
          sink.add(chunk);
          got += chunk.length;
          final p = total > 0 ? got / total : -1.0;
          if (p < 0 || p - lastShown >= 0.01) {
            lastShown = p;
            downloading[surah] = p;
            notifyListeners();
          }
        }
      } finally {
        await sink.close();
      }
      if (r.id != reciter.id) throw const _Cancelled();
      await tmp.rename(target.path);
      _have.add(surah);
    } on _Cancelled {
      // أُلغي التنزيل.
    } on SocketException {
      error = 'تعذّر الاتصال بالإنترنت أثناء التنزيل.';
    } catch (e) {
      error = 'فشل تنزيل السورة: $e';
    } finally {
      client.close(force: true);
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      downloading.remove(surah);
      _cancel.remove(surah);
      notifyListeners();
    }
  }

  /// تنزيل كل السور غير المحمّلة بالتتابع.
  Future<void> downloadAll() async {
    if (bulkRunning) return;
    bulkRunning = true;
    _cancelBulk = false;
    notifyListeners();
    for (var s = 1; s <= 114 && !_cancelBulk; s++) {
      if (!reciter.supportsSurah(s) || _have.contains(s)) continue;
      await download(s);
      if (error != null) break;
    }
    bulkRunning = false;
    notifyListeners();
  }

  void cancelDownloads() {
    _cancelBulk = true;
    _cancel.addAll(downloading.keys);
  }

  void cancelSurah(int surah) => _cancel.add(surah);

  @override
  void dispose() {
    _sleepTimer?.cancel();
    ayahCursor.dispose();
    _events.cancel();
    super.dispose();
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}
