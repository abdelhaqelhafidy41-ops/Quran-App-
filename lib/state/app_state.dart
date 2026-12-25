import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/audio_controller.dart';
import '../data/cities.dart';
import '../data/prayer_times.dart';
import '../data/quran_font.dart';
import '../data/quran_repository.dart';
import '../data/reciters.dart';
import '../data/surahs.dart';
import '../data/timezones.dart' as tzs;
import '../l10n/l10n.dart';
import '../services/adhan_service.dart';
import '../services/app_service.dart';
import '../services/widget_data.dart';

/// حالة التطبيق: المظهر، القراءة، العلامات، التلاوة، الموقع.
/// تُحفظ تلقائيًا في SharedPreferences وتُستعاد عند بدء التطبيق.
class AppState extends ChangeNotifier {
  AppState(this.repo) : audio = AudioController();

  final QuranRepository repo;
  final AudioController audio;

  /// معرّفات القراء المفضّلين، تُحفظ محليًا وتظهر أولًا في منتقي القراء.
  final Set<String> favoriteReciterIds = <String>{};

  static const _kFavoriteReciters = 'favoriteReciters';
  static const _kReciter = 'reciter';
  static const _kAutoNext = 'autoNext';
  static const _kSpeed = 'speed';
  static const _kTheme = 'themeMode';
  static const _kFont = 'fontSize';
  static const _kLine = 'lineHeight';
  static const _kNoTashkeel = 'hideTashkeel';
  static const _kSepia = 'sepia';
  static const _kLang = 'lang';
  static const _kArabicDigits = 'arabicDigits';
  static const _kKeepAwake = 'keepAwake';
  static const _kReadStats = 'readStats';
  static const _kQuranFont = 'quranFont';
  static const _kPrayerMethod = 'prayerMethod';
  static const _kHanafi = 'hanafi';
  static const _kPrayerAdj = 'prayerAdj';
  static const _kBookmarks = 'bookmarks';
  static const _kLastSurah = 'lastSurah';
  static const _kLastAyah = 'lastAyah';
  static const _kLat = 'lat';
  static const _kLng = 'lng';
  static const _kPlace = 'place';
  static const _kTz = 'tzId';
  static const _kCc = 'countryCode';
  static const _kMethodAuto = 'prayerMethodAuto';
  static const _kAdhan = 'adhanEnabled';
  static const _kAdhanPrayers = 'adhanPrayers';
  static const _kKhatmaDays = 'khatmaDays';
  static const _kKhatmaStart = 'khatmaStart';
  static const _kKhatmaPage = 'khatmaPage';
  static const _kKhatmaCount = 'khatmaCount';
  static const _kWirdDays = 'wirdDays';
  static const _kRemindWird = 'remindWird';
  static const _kRemindWirdMin = 'remindWirdMin';
  static const _kRemindAyah = 'remindAyah';
  static const _kRemindAyahMin = 'remindAyahMin';
  static const _kRemindKahf = 'remindKahf';
  static const _kRemindKahfMin = 'remindKahfMin';
  static const _kRemindFast = 'remindFast';
  static const _kRemindWhite = 'remindWhite';
  static const _kRemindFastMin = 'remindFastMin';
  static const _kAdhanSound = 'adhanSound';
  static const _kAdhanVoice = 'adhanVoice';
  static const _kAdhanVoicePath = 'adhanVoicePath';
  static const _kAdhanVolume = 'adhanVolume';
  static const _kAdhanAlarm = 'adhanAlarmStream';
  static const _kAdhanVibrate = 'adhanVibrate';
  static const _kAdhanFsEnabled = 'adhanFsEnabled';
  static const _kAdhanFsStyle = 'adhanFsStyle';
  static const _kAdhanFsEffects = 'adhanFsEffects';
  static const _kAdhanDuaEnabled = 'adhanDuaAfterEnabled';
  static const _kAdhanDuaSound = 'adhanDuaSound';
  static const _kAdhanDuaContent = 'adhanDuaContent';
  static const _kAdhanRepeatEnabled = 'adhanRepeatEnabled';
  static const _kAdhanRepeatMinutes = 'adhanRepeatMinutes';
  static const _kAdhanRepeatCount = 'adhanRepeatCount';
  static const _kRemind = 'reminderEnabled';
  static const _kRemindMin = 'reminderMinutes';
  static const _kRemindSound = 'reminderSound';
  static const _kRemindPrayers = 'reminderPrayers';
  static const _kTafsir = 'preferredTafsir';

  SharedPreferences? _prefs;
  Timer? _saveTimer;

  // --- القراءة والمظهر ---
  ThemeMode themeMode = ThemeMode.system;
  double fontSize = 28;
  double lineHeight = 2.0;
  bool hideTashkeel = false;
  bool sepia = false;
  bool useQuranFont = true;

  /// عائلة الخط المستخدمة لنص الآيات (null = خط النظام).
  String? get quranFont => useQuranFont ? kQuranFontFamily : null;

  // --- العلامات وآخر قراءة ---
  final Set<String> _bookmarks = <String>{};
  int? lastSurah;
  int? lastAyah;

  // --- الموقع (للقبلة والمواقيت) ---
  double? lat;
  double? lng;
  String? placeName;

  /// المنطقة الزمنية للموقع (IANA)، أو null لاستخدام توقيت الجهاز (موقع GPS).
  String? tzId;
  String? countryCode;

  // --- مواقيت الصلاة ---
  String prayerMethod = 'mwl';

  /// عند true تُختار الطريقة تلقائيًا حسب دولة الموقع، وتتوقف بعد اختيارك يدويًا.
  bool prayerMethodAuto = true;
  bool hanafi = false;

  /// تعديل يدوي بالدقائق: الفجر، الشروق، الظهر، العصر، المغرب، العشاء.
  List<int> prayerAdj = [0, 0, 0, 0, 0, 0];

  // --- تنبيه الأذان ---
  bool adhanEnabled = false;

  /// أي الصلوات تُنبَّه (بترتيب [prayerNames]؛ الشروق مغلق افتراضيًا).
  List<bool> adhanPrayers = [true, false, true, true, true, true];

  /// نوع الصوت وقت الصلاة: الأذان كاملًا، نغمة قصيرة، أو صامت.
  AdhanSound adhanSound = AdhanSound.full;

  /// معرّف المؤذّن المفضّل المحمَّل (من muezzins)؛ فارغ = الأذان المضمّن في التطبيق.
  String adhanVoice = '';

  /// مسار ملف المؤذّن المفضّل على الجهاز (يقرؤه الجانب الأصلي وقت الأذان).
  String adhanVoicePath = '';

  /// شدة صوت الأذان (نسبةً لمستوى صوت الهاتف)، بين ٠٫١ و١.
  double adhanVolume = 1.0;

  /// true: يُشغَّل عبر مجرى المنبّه فيُسمع حتى في الوضع الصامت.
  bool adhanAlarmStream = true;
  bool adhanVibrate = true;

  /// إشعار ملء الشاشة عند الأذان (شاشة القفل). مفعّل افتراضيًا كما كان سابقًا.
  bool adhanFsEnabled = true;

  /// تصميم ملء الشاشة: ٠ = الصورة الأصلية، ١–٥ = المشاهد الخمسة (AdhanSceneView).
  int adhanFsStyle = 0;

  /// تأثيرات ملء الشاشة: اهتزاز مخصص + نغمة قصيرة متناسبة مع التصميم.
  bool adhanFsEffects = true;

  /// إظهار دعاء ما بعد الأذان في إشعار عند انتهاء الأذان. مفعّل افتراضيًا.
  bool adhanDuaAfterEnabled = true;

  /// صوت إشعار ما بعد الأذان: ٠ صامت، ١ نغمة نظام.
  int adhanDuaSound = 0;

  /// محتوى ما بعد الأذان: ٠ الدعاء فقط، ١ الدعاء مع أذكار، ٢ أذكار فقط.
  int adhanDuaContent = 0;

  /// تكرار التذكير بعد الأذان إن لم تُؤكَّد الصلاة. مفعّل افتراضيًا.
  bool adhanRepeatEnabled = true;

  /// الفاصل بين التكرارات بالدقائق (٥–٦٠).
  int adhanRepeatMinutes = 15;

  /// عدد مرات التكرار (١–٦).
  int adhanRepeatCount = 2;

  // --- التذكير قبل الأذان ---
  bool reminderEnabled = true;

  /// عدد الدقائق قبل دخول الوقت.
  int reminderMinutes = 10;

  /// صوت (نغمة) مع إشعار التذكير.
  bool reminderSound = true;

  /// أي الصلوات يسبقها تذكير (الشروق مفعّل لتنبيهك بقرب نهاية وقت الفجر).
  List<bool> reminderPrayers = [true, true, true, true, true, true];
  Timer? _adhanTimer;

  // --- الورد اليومي والختمة (تُحسب بصفحات مصحف المدينة: ٦٠٤ صفحة) ---
  static const int totalPages = 604;

  /// مدة الختمة بالأيام (٠ = لا توجد ختمة جارية).
  int khatmaDays = 0;
  DateTime? khatmaStart;

  /// عدد الصفحات التي أتممتها في الختمة الحالية.
  int khatmaPage = 0;
  int khatmaCount = 0;

  /// أيام أنجزتَ فيها وردك (بصيغة yyyy-MM-dd بتوقيت الجهاز).
  final Set<String> wirdDays = <String>{};

  // --- التذكيرات العامة (بتوقيت الجهاز؛ الوقت بالدقائق منذ منتصف الليل) ---
  bool remindWird = false;
  int remindWirdMin = 20 * 60;

  /// تذكير «آية اليوم»: آية من المصحف الكامل كل يوم في الوقت المختار.
  bool remindAyah = false;
  int remindAyahMin = 8 * 60;
  bool remindKahf = false;
  int remindKahfMin = 8 * 60;

  /// صيام الاثنين والخميس (يُنبَّه مساء اليوم السابق).
  bool remindFast = false;

  /// الأيام البيض (١٣ و١٤ و١٥ من كل شهر هجري).
  bool remindWhite = false;
  int remindFastMin = 21 * 60;

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ------------------------------------------------------ لغة الواجهة

  /// ar | en | fr. تُطبَّق فورًا وتُعاد رسم الواجهة كلها.
  String lang = 'ar';

  bool get useArabicIndicDigits => L10n.useArabicIndicDigits;

  void setUseArabicIndicDigits(bool value) {
    if (L10n.arabicDigitsOverride == value) return;
    L10n.arabicDigitsOverride = value;
    _persist();
    notifyListeners();
  }

  void setLang(String code) {
    if (!L10n.supported.containsKey(code) || code == lang) return;
    lang = code;
    L10n.lang = code;
    _persist();
    // إشعارات الأذان والتذكيرات والويدجتات نصوصها مبنية بلغة الواجهة: نعيد بناءها.
    _queueAdhan();
    notifyListeners();
  }

  // ------------------------------------------------------ إبقاء الشاشة مضاءة

  /// تبقى الشاشة مضاءة أثناء فتح صفحة القراءة فقط.
  bool keepAwake = true;

  void setKeepAwake(bool v) {
    keepAwake = v;
    _persist();
    notifyListeners();
  }

  // ------------------------------------------------------ إحصاءات القراءة

  /// ثواني القراءة لكل يوم (مفتاح اليوم ← ثوانٍ)، تُحتسب أثناء فتح صفحة القراءة.
  final Map<String, int> readSeconds = {};

  /// أقل مدة في اليوم (ثوانٍ) ليُحسب يوم قراءة في السلسلة.
  static const readStreakMinSeconds = 60;

  void addReadingSeconds(int s) {
    if (s <= 0) return;
    final k = dayKey(DateTime.now());
    readSeconds[k] = (readSeconds[k] ?? 0) + s;
    _persist();
  }

  int secondsOn(DateTime d) => readSeconds[dayKey(d)] ?? 0;

  int get totalReadSeconds => readSeconds.values.fold(0, (a, b) => a + b);

  /// أيام متتالية بلغت فيها القراءة دقيقة على الأقل (حتى اليوم أو أمس).
  int get readStreak {
    var d = DateTime.now();
    if (secondsOn(d) < readStreakMinSeconds) {
      d = DateTime(d.year, d.month, d.day - 1);
    }
    var n = 0;
    while (secondsOn(d) >= readStreakMinSeconds) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  /// أطول سلسلة أيام متتالية في كل السجل.
  int get bestReadStreak {
    final days = readSeconds.entries
        .where((e) => e.value >= readStreakMinSeconds)
        .map((e) => DateTime.tryParse(e.key))
        .whereType<DateTime>()
        .toList()
      ..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days) {
      if (prev != null && d.difference(prev).inHours.abs() <= 36) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  // ------------------------------------------------------ نسخ احتياطي

  /// مفاتيح خاصة بالجهاز لا تُصدَّر (مسار ملف الأذان المحمَّل).
  static const _backupExclude = {'adhanVoice', 'adhanVoicePath'};

  /// يحوّل كل الإعدادات والتقدّم المحفوظ إلى نص JSON.
  Future<String> exportBackup() async {
    await _flush();
    final p = await SharedPreferences.getInstance();
    final prefs = <String, Object?>{};
    for (final k in p.getKeys()) {
      if (_backupExclude.contains(k)) continue;
      prefs[k] = p.get(k);
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'alkarim-quran',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefs,
    });
  }

  /// يستعيد نسخة احتياطية. يعيد null عند النجاح أو رسالة الخطأ.
  Future<String?> restoreBackup(String text) async {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return 'الملف ليس نسخة احتياطية صالحة';
    }
    if (decoded is! Map ||
        decoded['app'] != 'alkarim-quran' ||
        decoded['prefs'] is! Map) {
      return 'هذا ليس ملف نسخة احتياطية من هذا التطبيق';
    }
    final p = await SharedPreferences.getInstance();
    // نمنع حفظًا معلّقًا من الذاكرة من أن يطمس ما نستعيده.
    _saveTimer?.cancel();
    for (final e in (decoded['prefs'] as Map).entries) {
      final k = e.key.toString();
      if (_backupExclude.contains(k)) continue;
      final v = e.value;
      if (v is bool) {
        await p.setBool(k, v);
      } else if (v is int) {
        await p.setInt(k, v);
      } else if (v is double) {
        await p.setDouble(k, v);
      } else if (v is String) {
        await p.setString(k, v);
      } else if (v is List) {
        await p.setStringList(k, v.map((x) => x.toString()).toList());
      }
    }
    await load();
    notifyListeners();
    return null;
  }

  bool get khatmaActive => khatmaDays > 0 && khatmaStart != null;

  /// ترتيب اليوم في الختمة (٠ = يوم البدء).
  int get khatmaDayIndex {
    if (!khatmaActive) return 0;
    final s = khatmaStart!;
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(s.year, s.month, s.day))
        .inDays;
  }

  /// آخر صفحة مطلوب إتمامها بنهاية اليوم حسب الخطة.
  int get khatmaTodayEnd {
    if (!khatmaActive) return 0;
    final d = khatmaDayIndex.clamp(0, khatmaDays - 1) + 1;
    return ((totalPages * d) / khatmaDays).ceil().clamp(1, totalPages);
  }

  /// آخر صفحة مطلوب إتمامها بنهاية أمس (أين يجب أن تكون الآن لو التزمت).
  int get khatmaYesterdayEnd {
    if (!khatmaActive) return 0;
    final d = khatmaDayIndex.clamp(0, khatmaDays);
    return ((totalPages * d) / khatmaDays).ceil().clamp(0, totalPages);
  }

  /// عدد الأيام المتتالية التي أنجزت فيها الورد (حتى اليوم أو أمس).
  int get wirdStreak {
    var d = DateTime.now();
    if (!wirdDays.contains(dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (wirdDays.contains(dayKey(d))) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  void startKhatma(int days) {
    khatmaDays = days.clamp(1, 730).toInt();
    khatmaStart = DateTime.now();
    khatmaPage = 0;
    _persist();
    if (remindWird) _queueAdhan();
    notifyListeners();
  }

  void setKhatmaPage(int pages) {
    khatmaPage = pages.clamp(0, totalPages).toInt();
    _persist();
    notifyListeners();
  }

  /// يسجّل إتمام الورد حتى الصفحة [toPage] ويحتسب اليوم منجزًا.
  void markWirdDone(int toPage) {
    if (toPage > khatmaPage) khatmaPage = toPage.clamp(0, totalPages).toInt();
    wirdDays.add(dayKey(DateTime.now()));
    _persist();
    if (remindWird) _queueAdhan();
    notifyListeners();
  }

  /// يُغلق الختمة المكتملة (يزيد العدّاد) أو يلغي الجارية (إن كان [completed] false).
  void endKhatma({required bool completed}) {
    if (completed) khatmaCount++;
    khatmaDays = 0;
    khatmaStart = null;
    khatmaPage = 0;
    _persist();
    if (remindWird) _queueAdhan();
    notifyListeners();
  }

  static String key(int surah, int ayah) => '$surah:$ayah';

  Set<String> get bookmarks => _bookmarks;

  // --- حالة تنزيل المصحف والتفسير ---
  bool downloading = false;
  double progress = 0;
  String stage = '';
  String? error;
  String tafsirId = 'ar.muyassar';

  void setPreferredTafsir(String id) {
    if (!repo.hasTafsirFor(id)) return;
    tafsirId = id;
    repo.selectTafsir(id);
    _persist();
    notifyListeners();
  }

  Future<void> downloadTafsir(String id) async {
    if (downloading) return;
    downloading = true;
    error = null;
    progress = 0;
    notifyListeners();
    try {
      await repo.downloadTafsir(id, report: (p, s) {
        progress = p;
        stage = s;
        notifyListeners();
      });
    } on SocketException {
      error = 'تعذّر الاتصال بالإنترنت. تحقق من الاتصال وحاول مرة أخرى.';
    } on TimeoutException {
      error = 'انتهت مهلة التنزيل. حاول مرة أخرى.';
    } catch (e) {
      error = 'فشل التنزيل: $e';
    }
    downloading = false;
    notifyListeners();
  }

  Future<void> downloadAll() async {
    if (downloading) return;
    downloading = true;
    error = null;
    progress = 0;
    notifyListeners();
    try {
      await repo.download((p, s) {
        progress = p;
        stage = s;
        notifyListeners();
      });
    } on SocketException {
      error = 'تعذّر الاتصال بالإنترنت. تحقق من الاتصال وحاول مرة أخرى.';
    } on TimeoutException {
      error = 'انتهت مهلة التنزيل. حاول مرة أخرى.';
    } catch (e) {
      error = 'فشل التنزيل: $e';
    }
    downloading = false;
    notifyListeners();
  }

  /// يستعيد البيانات المحفوظة. يُستدعى مرة واحدة قبل runApp.
  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;
      favoriteReciterIds
        ..clear()
        ..addAll(p.getStringList(_kFavoriteReciters) ?? const <String>[]);
      final t = p.getInt(_kTheme);
      if (t != null && t >= 0 && t < ThemeMode.values.length) {
        themeMode = ThemeMode.values[t];
      }
      fontSize = (p.getDouble(_kFont) ?? 28).clamp(20, 48).toDouble();
      lineHeight = (p.getDouble(_kLine) ?? 2.0).clamp(1.5, 3.0).toDouble();
      hideTashkeel = p.getBool(_kNoTashkeel) ?? false;
      sepia = p.getBool(_kSepia) ?? false;
      final savedLang = p.getString(_kLang) ?? 'ar';
      lang = L10n.supported.containsKey(savedLang) ? savedLang : 'ar';
      L10n.lang = lang;
      L10n.arabicDigitsOverride = p.getBool(_kArabicDigits);
      tafsirId = p.getString(_kTafsir) ?? 'ar.muyassar';
      repo.selectTafsir(tafsirId);
      keepAwake = p.getBool(_kKeepAwake) ?? true;
      readSeconds.clear();
      try {
        final raw = p.getString(_kReadStats);
        if (raw != null && raw.isNotEmpty) {
          for (final e in (jsonDecode(raw) as Map).entries) {
            final n = int.tryParse('${e.value}');
            if (n != null && n > 0) readSeconds[e.key.toString()] = n;
          }
        }
      } catch (_) {}
      useQuranFont = p.getBool(_kQuranFont) ?? true;
      _bookmarks
        ..clear()
        ..addAll(p.getStringList(_kBookmarks) ?? const <String>[]);
      lastSurah = p.getInt(_kLastSurah);
      lastAyah = p.getInt(_kLastAyah);
      lat = p.getDouble(_kLat);
      lng = p.getDouble(_kLng);
      placeName = p.getString(_kPlace);
      prayerMethod = p.getString(_kPrayerMethod) ?? 'mwl';
      hanafi = p.getBool(_kHanafi) ?? false;
      final adj = (p.getString(_kPrayerAdj) ?? '')
          .split(',')
          .map((e) => int.tryParse(e) ?? 0)
          .toList();
      if (adj.length == 6) prayerAdj = adj;
      tzId = p.getString(_kTz);
      if (tzId != null && tzId!.isEmpty) tzId = null;
      countryCode = p.getString(_kCc);
      if (countryCode != null && countryCode!.isEmpty) countryCode = null;
      prayerMethodAuto = p.getBool(_kMethodAuto) ?? true;
      adhanEnabled = p.getBool(_kAdhan) ?? false;
      final ap = p.getString(_kAdhanPrayers) ?? '';
      if (ap.length == 6) {
        adhanPrayers = ap.split('').map((c) => c == '1').toList();
      }
      khatmaDays = p.getInt(_kKhatmaDays) ?? 0;
      khatmaStart = DateTime.tryParse(p.getString(_kKhatmaStart) ?? '');
      khatmaPage = (p.getInt(_kKhatmaPage) ?? 0).clamp(0, totalPages).toInt();
      khatmaCount = p.getInt(_kKhatmaCount) ?? 0;
      wirdDays
        ..clear()
        ..addAll(p.getStringList(_kWirdDays) ?? const <String>[]);
      remindWird = p.getBool(_kRemindWird) ?? false;
      remindWirdMin = p.getInt(_kRemindWirdMin) ?? 20 * 60;
      remindAyah = p.getBool(_kRemindAyah) ?? false;
      remindAyahMin = p.getInt(_kRemindAyahMin) ?? 8 * 60;
      remindKahf = p.getBool(_kRemindKahf) ?? false;
      remindKahfMin = p.getInt(_kRemindKahfMin) ?? 8 * 60;
      remindFast = p.getBool(_kRemindFast) ?? false;
      remindWhite = p.getBool(_kRemindWhite) ?? false;
      remindFastMin = p.getInt(_kRemindFastMin) ?? 21 * 60;
      final si = p.getInt(_kAdhanSound) ?? 0;
      adhanSound = AdhanSound.values[si.clamp(0, AdhanSound.values.length - 1)];
      adhanVoice = p.getString(_kAdhanVoice) ?? '';
      adhanVoicePath = p.getString(_kAdhanVoicePath) ?? '';
      // إن حُذف الملف (مسح بيانات مثلًا) نعود للأذان المضمّن.
      if (adhanVoice.isNotEmpty &&
          (adhanVoicePath.isEmpty || !File(adhanVoicePath).existsSync())) {
        adhanVoice = '';
        adhanVoicePath = '';
      }
      adhanVolume = (p.getDouble(_kAdhanVolume) ?? 1.0).clamp(0.1, 1.0).toDouble();
      adhanAlarmStream = p.getBool(_kAdhanAlarm) ?? true;
      adhanVibrate = p.getBool(_kAdhanVibrate) ?? true;
      adhanFsEnabled = p.getBool(_kAdhanFsEnabled) ?? true;
      adhanFsStyle = (p.getInt(_kAdhanFsStyle) ?? 0).clamp(0, 5).toInt();
      adhanFsEffects = p.getBool(_kAdhanFsEffects) ?? true;
      adhanDuaAfterEnabled = p.getBool(_kAdhanDuaEnabled) ?? true;
      adhanDuaSound = (p.getInt(_kAdhanDuaSound) ?? 0).clamp(0, 1).toInt();
      adhanDuaContent = (p.getInt(_kAdhanDuaContent) ?? 0).clamp(0, 2).toInt();
      adhanRepeatEnabled = p.getBool(_kAdhanRepeatEnabled) ?? true;
      adhanRepeatMinutes =
          (p.getInt(_kAdhanRepeatMinutes) ?? 15).clamp(5, 60).toInt();
      adhanRepeatCount = (p.getInt(_kAdhanRepeatCount) ?? 2).clamp(1, 6).toInt();
      reminderEnabled = p.getBool(_kRemind) ?? true;
      reminderMinutes = (p.getInt(_kRemindMin) ?? 10).clamp(1, 60).toInt();
      reminderSound = p.getBool(_kRemindSound) ?? true;
      final rp = p.getString(_kRemindPrayers) ?? '';
      if (rp.length == 6) {
        reminderPrayers = rp.split('').map((c) => c == '1').toList();
      }
      audio.reciter = reciterById(p.getString(_kReciter) ?? reciters.first.id);
      audio.autoNext = p.getBool(_kAutoNext) ?? true;
      audio.speed = (p.getDouble(_kSpeed) ?? 1.0).clamp(0.5, 2.0).toDouble();
    } catch (_) {
      // في حال تعذّر القراءة نبدأ بالقيم الافتراضية.
    }
    await audio.refreshDownloads();
    // يُحدَّث جدول الأذان (والويدجت) مع كل فتح للتطبيق ليبقى أسبوعين قدّام.
    if (_alarmsNeeded || lat != null) _queueAdhan();
  }

  bool isBookmarked(int surah, int ayah) =>
      _bookmarks.contains(key(surah, ayah));

  void toggleBookmark(int surah, int ayah) {
    final k = key(surah, ayah);
    if (!_bookmarks.remove(k)) _bookmarks.add(k);
    _persist();
    notifyListeners();
  }

  void clearBookmarks() {
    _bookmarks.clear();
    _persist();
    notifyListeners();
  }

  void setLastRead(int surah, int ayah) {
    if (lastSurah == surah && lastAyah == ayah) return;
    lastSurah = surah;
    lastAyah = ayah;
    _persist();
    notifyListeners();
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _persist();
    notifyListeners();
  }

  void setFontSize(double v) {
    fontSize = v.clamp(20, 48).toDouble();
    _persist();
    notifyListeners();
  }

  void setLineHeight(double v) {
    lineHeight = v.clamp(1.5, 3.0).toDouble();
    _persist();
    notifyListeners();
  }

  void setHideTashkeel(bool v) {
    hideTashkeel = v;
    _persist();
    notifyListeners();
  }

  void setSepia(bool v) {
    sepia = v;
    _persist();
    notifyListeners();
  }

  void setPrayerMethod(String id) {
    prayerMethod = id;
    prayerMethodAuto = false; // اختيارك اليدوي يُوقف الاختيار التلقائي
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setPrayerMethodAuto(bool v) {
    prayerMethodAuto = v;
    _applyAutoMethod();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setHanafi(bool v) {
    hanafi = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  /// تعديل دقائق صلاة واحدة (بين -30 و+30).
  void setPrayerAdj(int index, int minutes) {
    prayerAdj = List<int>.of(prayerAdj)
      ..[index] = minutes.clamp(-30, 30).toInt();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void resetPrayerAdj() {
    prayerAdj = [0, 0, 0, 0, 0, 0];
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setUseQuranFont(bool v) {
    useQuranFont = v;
    _persist();
    notifyListeners();
  }

  /// يضبط الموقع. [tz] معرّف المنطقة الزمنية (IANA) للمدن المعروفة، وإلا يُستخدم
  /// توقيت الجهاز. [cc] رمز الدولة لاختيار طريقة الحساب تلقائيًا.
  void setLocation(double la, double ln, String name, {String? tz, String? cc}) {
    lat = la;
    lng = ln;
    placeName = name;
    tzId = tz;
    countryCode = cc;
    _applyAutoMethod();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  /// يحدّث الاسم والدولة بعد معرفتهما (دون تغيير الإحداثيات).
  void updatePlace(String? name, String? cc) {
    if (name != null) placeName = name;
    if (cc != null) countryCode = cc;
    _applyAutoMethod();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void _applyAutoMethod() {
    if (!prayerMethodAuto) return;
    final m = methodForCountry(countryCode);
    if (m != null) prayerMethod = m;
  }

  /// فرق توقيت الموقع عن UTC عند اللحظة [instant] (مع التوقيت الصيفي).
  Duration utcOffsetAt(DateTime instant) => tzs.utcOffsetAt(tzId, instant);

  /// تاريخ اليوم الحالي في الموقع (حقول UTC تمثّل التاريخ فقط).
  DateTime locationToday() {
    final now = DateTime.now().toUtc();
    final w = now.add(utcOffsetAt(now));
    return DateTime.utc(w.year, w.month, w.day);
  }

  /// مواقيت يوم [date] (تاريخ الموقع) بإعدادات المستخدم الحالية.
  PrayerTimes? prayerTimesFor(DateTime date) {
    if (lat == null || lng == null) return null;
    // لحظة منتصف النهار المحلي تقريبًا لتحديد الفرق (التبديل الصيفي ليلي).
    final offset = utcOffsetAt(DateTime.utc(date.year, date.month, date.day, 12));
    return PrayerCalculator.compute(
      date.year,
      date.month,
      date.day,
      lat!,
      lng!,
      calcMethodById(prayerMethod),
      utcOffset: offset,
      hanafi: hanafi,
      adjustMinutes: prayerAdj,
    );
  }

  // --------------------------------------------------------------- الأذان

  void setAdhanEnabled(bool v) {
    adhanEnabled = v;
    _persist();
    _queueAdhan(); // يعيد بناء القائمة: بإيقاف الأذان تبقى التذكيرات العامة
    notifyListeners();
  }

  // ------------------------------------------------------- التذكيرات العامة

  void setRemindWird(bool v) {
    remindWird = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindAyah(bool v) {
    remindAyah = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindAyahMin(int minuteOfDay) {
    remindAyahMin = minuteOfDay.clamp(0, 1439).toInt();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindWirdMin(int minuteOfDay) {
    remindWirdMin = minuteOfDay.clamp(0, 1439).toInt();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindKahf(bool v) {
    remindKahf = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindKahfMin(int minuteOfDay) {
    remindKahfMin = minuteOfDay.clamp(0, 1439).toInt();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindFast(bool v) {
    remindFast = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindWhite(bool v) {
    remindWhite = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setRemindFastMin(int minuteOfDay) {
    remindFastMin = minuteOfDay.clamp(0, 1439).toInt();
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  void setAdhanPrayer(int index, bool v) {
    adhanPrayers = List<bool>.of(adhanPrayers)..[index] = v;
    _persist();
    _queueAdhan();
    notifyListeners();
  }

  /// يحفظ ويدفع إعدادات الصوت للجانب الأصلي فورًا (ويعيد الجدولة إن لزم).
  void _adhanSettingsChanged({bool reschedule = false}) {
    _persist();
    _pushAdhanSettings();
    if (reschedule) _queueAdhan();
    notifyListeners();
  }

  Future<void> _pushAdhanSettings() => AdhanService.saveSettings(
        sound: adhanSound,
        volume: adhanVolume,
        alarmStream: adhanAlarmStream,
        vibrate: adhanVibrate,
        reminderSound: reminderSound,
        voicePath: adhanVoicePath,
        fsEnabled: adhanFsEnabled,
        fsStyle: adhanFsStyle,
        fsEffects: adhanFsEffects,
        duaAfterAdhan: adhanDuaAfterEnabled,
        duaSound: adhanDuaSound,
        duaContent: adhanDuaContent,
        repeatEnabled: adhanRepeatEnabled,
        repeatMinutes: adhanRepeatMinutes,
        repeatCount: adhanRepeatCount,
      );

  /// يجعل المؤذّن [id] (محمَّلًا في [path]) هو المفضّل؛ id فارغ يعيد الأذان المضمّن.
  void setAdhanVoice(String id, String path) {
    adhanVoice = id;
    adhanVoicePath = id.isEmpty ? '' : path;
    _adhanSettingsChanged();
  }

  /// يُستدعى بعد حذف ملف مؤذّن محمَّل: إن كان هو المفضّل نعود للمضمّن.
  void adhanVoiceDeleted(String id) {
    if (adhanVoice == id) setAdhanVoice('', '');
  }

  void setAdhanSound(AdhanSound v) {
    adhanSound = v;
    _adhanSettingsChanged();
  }

  void setAdhanVolume(double v) {
    adhanVolume = v.clamp(0.1, 1.0).toDouble();
    _adhanSettingsChanged();
  }

  void setAdhanAlarmStream(bool v) {
    adhanAlarmStream = v;
    _adhanSettingsChanged();
  }

  void setAdhanVibrate(bool v) {
    adhanVibrate = v;
    _adhanSettingsChanged();
  }

  void setAdhanFsEnabled(bool v) {
    adhanFsEnabled = v;
    _adhanSettingsChanged();
  }

  void setAdhanFsStyle(int v) {
    adhanFsStyle = v.clamp(0, 5).toInt();
    _adhanSettingsChanged();
  }

  void setAdhanFsEffects(bool v) {
    adhanFsEffects = v;
    _adhanSettingsChanged();
  }

  void setAdhanDuaAfterEnabled(bool v) {
    adhanDuaAfterEnabled = v;
    _adhanSettingsChanged();
  }

  void setAdhanDuaSound(int v) {
    adhanDuaSound = v.clamp(0, 1).toInt();
    _adhanSettingsChanged();
  }

  void setAdhanDuaContent(int v) {
    adhanDuaContent = v.clamp(0, 2).toInt();
    _adhanSettingsChanged();
  }

  void setAdhanRepeatEnabled(bool v) {
    adhanRepeatEnabled = v;
    _adhanSettingsChanged();
  }

  void setAdhanRepeatMinutes(int v) {
    adhanRepeatMinutes = v.clamp(5, 60).toInt();
    _adhanSettingsChanged();
  }

  void setAdhanRepeatCount(int v) {
    adhanRepeatCount = v.clamp(1, 6).toInt();
    _adhanSettingsChanged();
  }

  void setReminderEnabled(bool v) {
    reminderEnabled = v;
    _adhanSettingsChanged(reschedule: true);
  }

  void setReminderMinutes(int v) {
    reminderMinutes = v.clamp(1, 60).toInt();
    _adhanSettingsChanged(reschedule: true);
  }

  void setReminderSound(bool v) {
    reminderSound = v;
    _adhanSettingsChanged();
  }

  void setReminderPrayer(int index, bool v) {
    reminderPrayers = List<bool>.of(reminderPrayers)..[index] = v;
    _adhanSettingsChanged(reschedule: true);
  }

  /// نص إشعار الأذان للصلاة [i] التي وقتها [at].
  ({String title, String body}) adhanMessage(int i, DateTime at) {
    final place = placeName ?? 'القرآن الكريم';
    final clock = formatClock(_wallOf(at));
    return (
      title: i == 1 ? 'وقت الشروق' : 'حان الآن موعد أذان ${prayerNames[i]}',
      body: '$place • $clock\n'
          '${i == 1 ? 'انتهى وقت صلاة الفجر' : 'ردّد مع المؤذن وصلِّ على النبي ﷺ'}',
    );
  }

  /// نص إشعار التذكير قبل الصلاة [i] التي وقتها [at].
  ({String title, String body}) reminderMessage(int i, DateTime at) {
    final place = placeName ?? 'القرآن الكريم';
    final clock = formatClock(_wallOf(at));
    return (
      title: i == 1
          ? 'تبقّى ${adhanMinutesLabel(reminderMinutes)} على الشروق'
          : 'تبقّى ${adhanMinutesLabel(reminderMinutes)} على أذان ${prayerNames[i]}',
      body: '${prayerNames[i]} عند $clock • $place\nتهيّأ للصلاة',
    );
  }

  DateTime _wallOf(DateTime instant) =>
      instant.toUtc().add(utcOffsetAt(instant.toUtc()));

  /// الصلاة القادمة (دون الشروق) ولحظتها، أو null بلا موقع.
  ({int index, DateTime at})? nextPrayer() {
    final base = locationToday();
    final now = DateTime.now();
    for (var d = 0; d < 2; d++) {
      final t = prayerTimesFor(base.add(Duration(days: d)));
      if (t == null) continue;
      for (final i in const [0, 2, 3, 4, 5]) {
        if (t.all[i].isAfter(now)) return (index: i, at: t.all[i]);
      }
    }
    return null;
  }

  /// يجدول الأذان بعد مهلة قصيرة لتجميع التغييرات المتتالية.
  void _queueAdhan() {
    _adhanTimer?.cancel();
    _adhanTimer = Timer(const Duration(seconds: 2), rescheduleAdhan);
  }

  bool get _alarmsNeeded =>
      adhanEnabled ||
      remindWird ||
      remindAyah ||
      remindKahf ||
      remindFast ||
      remindWhite;

  /// آية اليوم: تُختار برقم اليوم (ثابتة لليوم نفسه) من السور المتوفر نصّها.
  /// النص يؤخذ كما هو من المصحف دون أي تغيير.
  ({int surah, int ayah, String text})? ayahOfDay(DateTime day) {
    final n = DateTime(day.year, day.month, day.day)
        .difference(DateTime(2000))
        .inDays;
    for (var k = 0; k < 114; k++) {
      final s = ((n * 37 + k) % 114) + 1;
      final list = repo.ayahs(s);
      if (list == null || list.isEmpty) continue;
      final i = (n * 13) % list.length;
      return (surah: s, ayah: i + 1, text: list[i].text);
    }
    return null;
  }

  /// يدفع بيانات كل ويدجتات الشاشة الرئيسية (المواقيت، الورد، القراءة، الهجري، الآية).
  Future<void> _pushWidget() async {
    await AppService.setWidgetData(buildWidgetJson(this));
  }

  /// يجدول الأذان والتذكيرات للأيام الـ ١٤ القادمة (يحدَّث مع كل فتح للتطبيق).
  /// القائمة كلها تُستبدل دفعة واحدة، فتُجمع هنا تنبيهات الصلاة والتذكيرات العامة.
  Future<void> rescheduleAdhan() async {
    await _pushWidget();
    if (!_alarmsNeeded) {
      await AdhanService.cancelAll();
      return;
    }
    await _pushAdhanSettings();
    final items = <AdhanItem>[];
    final now = DateTime.now();
    final soon = now.add(const Duration(seconds: 30));
    if (adhanEnabled && lat != null && lng != null) {
      _addPrayerItems(items, soon);
    }
    _addNoteItems(items, now, soon);
    await AdhanService.schedule(items);
  }

  void _addPrayerItems(List<AdhanItem> items, DateTime soon) {
    final base = locationToday();
    for (var d = 0; d < 14; d++) {
      final date = base.add(Duration(days: d));
      final t = prayerTimesFor(date);
      if (t == null) continue;
      for (var i = 0; i < prayerNames.length; i++) {
        final at = t.all[i];
        if (adhanPrayers[i] && at.isAfter(soon)) {
          final m = adhanMessage(i, at);
          items.add(AdhanItem(at.millisecondsSinceEpoch, m.title, m.body));
        }
        if (reminderEnabled && reminderPrayers[i]) {
          final rt = at.subtract(Duration(minutes: reminderMinutes));
          if (rt.isAfter(soon)) {
            final m = reminderMessage(i, at);
            items.add(AdhanItem(rt.millisecondsSinceEpoch, m.title, m.body,
                kind: 'reminder', whenMs: at.millisecondsSinceEpoch));
          }
        }
      }
    }
  }

  /// أيام يصحّ فيها تنبيه صيام النافلة (تاريخ هجري تقريبي): ليس رمضان ولا يوم
  /// عيد الفطر ولا العيد وأيام التشريق (١٠–١٣ ذو الحجة).
  static bool _fastingAllowed(int hijriMonth, int hijriDay) {
    if (hijriMonth == 9) return false;
    if (hijriMonth == 10 && hijriDay == 1) return false;
    if (hijriMonth == 12 && hijriDay >= 10 && hijriDay <= 13) return false;
    return true;
  }

  /// تذكيرات الورد والكهف والصيام للأيام الـ ١٤ القادمة (بتوقيت الجهاز).
  void _addNoteItems(List<AdhanItem> items, DateTime now, DateTime soon) {
    DateTime at(DateTime day, int minuteOfDay) => DateTime(
        day.year, day.month, day.day, minuteOfDay ~/ 60, minuteOfDay % 60);

    for (var d = 0; d < 14; d++) {
      final day = DateTime(now.year, now.month, now.day + d);
      final tomorrow = DateTime(day.year, day.month, day.day + 1);

      if (remindWird && khatmaActive && khatmaPage < totalPages) {
        final t = at(day, remindWirdMin);
        // إن أنجزت ورد اليوم قبل الموعد فلا داعي لتذكير اليوم.
        final doneToday = d == 0 && wirdDays.contains(dayKey(day));
        if (!doneToday && t.isAfter(soon)) {
          items.add(AdhanItem(t.millisecondsSinceEpoch, 'وردك اليومي',
              'حان وقت قراءتك من القرآن الكريم\nلا تدع وردك يفوتك',
              kind: 'note', sub: 1));
        }
      }

      if (remindAyah) {
        final t = at(day, remindAyahMin);
        final v = ayahOfDay(day);
        if (v != null && t.isAfter(soon)) {
          items.add(AdhanItem(
              t.millisecondsSinceEpoch,
              'آية اليوم',
              '﴿${v.text}﴾\nسورة ${allSurahs[v.surah - 1].arabic} • الآية ${arabicDigitsIn('${v.ayah}')}',
              kind: 'note',
              sub: 5));
        }
      }

      if (remindKahf && day.weekday == DateTime.friday) {
        final t = at(day, remindKahfMin);
        if (t.isAfter(soon)) {
          items.add(AdhanItem(t.millisecondsSinceEpoch, 'سورة الكهف',
              'اليوم الجمعة: لا تنسَ قراءة سورة الكهف\nوأكثر من الصلاة على النبي ﷺ',
              kind: 'note', sub: 2));
        }
      }

      if (remindFast || remindWhite) {
        final h = PrayerCalculator.hijri(tomorrow);
        final allowed = _fastingAllowed(h.$2, h.$3);
        final t = at(day, remindFastMin);
        if (allowed && t.isAfter(soon)) {
          final wd = tomorrow.weekday;
          if (remindFast && (wd == DateTime.monday || wd == DateTime.thursday)) {
            items.add(AdhanItem(
                t.millisecondsSinceEpoch,
                'صيام غدًا',
                'غدًا ${wd == DateTime.monday ? 'الاثنين' : 'الخميس'} '
                    'يُستحب صيامه\nانوِ الصيام من الليلة',
                kind: 'note',
                sub: 3));
          }
          if (remindWhite && h.$3 >= 13 && h.$3 <= 15 && h.$2 != 12) {
            items.add(AdhanItem(
                t.millisecondsSinceEpoch,
                'الأيام البيض',
                'غدًا من الأيام البيض (${arabicDigitsIn('${h.$3}')} '
                    '${PrayerCalculator.hijriMonths[h.$2 - 1]})\n'
                    'يُستحب صيام ثلاثة أيام من كل شهر',
                kind: 'note',
                sub: 4));
          }
        }
      }
    }
  }

  Future<void> setReciter(Reciter r) async {
    await audio.setReciter(r);
    _persist();
    notifyListeners();
  }

  void toggleFavoriteReciter(String id) {
    if (!favoriteReciterIds.remove(id)) favoriteReciterIds.add(id);
    _persist();
    notifyListeners();
  }

  void setAutoNext(bool v) {
    audio.setAutoNext(v);
    _persist();
    notifyListeners();
  }

  Future<void> setSpeed(double v) async {
    await audio.setSpeed(v);
    _persist();
    notifyListeners();
  }

  /// يعيد القراءة والمظهر إلى القيم الافتراضية (لا يمس العلامات).
  void resetReadingSettings() {
    themeMode = ThemeMode.system;
    fontSize = 28;
    lineHeight = 2.0;
    hideTashkeel = false;
    sepia = false;
    useQuranFont = true;
    _persist();
    notifyListeners();
  }

  /// حفظ مؤجّل (300ms) لتجميع التغييرات المتتالية كالتمرير والسلايدر.
  void _persist() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _flush);
    // الويدجتات تعكس الورد وآخر قراءة والإحصاءات، فنحدّثها بعد هدوء التغييرات.
    _widgetTimer?.cancel();
    _widgetTimer = Timer(const Duration(seconds: 4), _pushWidget);
  }

  Timer? _widgetTimer;

  Future<void> _flush() async {
    final p = _prefs;
    if (p == null) return;
    try {
      await p.setInt(_kTheme, themeMode.index);
      await p.setDouble(_kFont, fontSize);
      await p.setDouble(_kLine, lineHeight);
      await p.setBool(_kNoTashkeel, hideTashkeel);
      await p.setBool(_kSepia, sepia);
      await p.setString(_kLang, lang);
      final digitOverride = L10n.arabicDigitsOverride;
      if (digitOverride == null) {
        await p.remove(_kArabicDigits);
      } else {
        await p.setBool(_kArabicDigits, digitOverride);
      }
      await p.setString(_kTafsir, tafsirId);
      await p.setBool(_kKeepAwake, keepAwake);
      await p.setString(_kReadStats, jsonEncode(readSeconds));
      await p.setBool(_kQuranFont, useQuranFont);
      await p.setStringList(_kBookmarks, _bookmarks.toList());
      if (lastSurah != null && lastAyah != null) {
        await p.setInt(_kLastSurah, lastSurah!);
        await p.setInt(_kLastAyah, lastAyah!);
      }
      if (lat != null && lng != null) {
        await p.setDouble(_kLat, lat!);
        await p.setDouble(_kLng, lng!);
        await p.setString(_kPlace, placeName ?? '');
      }
      await p.setString(_kReciter, audio.reciter.id);
      await p.setStringList(_kFavoriteReciters, favoriteReciterIds.toList());
      await p.setString(_kPrayerMethod, prayerMethod);
      await p.setBool(_kHanafi, hanafi);
      await p.setString(_kPrayerAdj, prayerAdj.join(','));
      await p.setBool(_kMethodAuto, prayerMethodAuto);
      await p.setBool(_kAdhan, adhanEnabled);
      await p.setString(
          _kAdhanPrayers, adhanPrayers.map((b) => b ? '1' : '0').join());
      await p.setInt(_kAdhanSound, adhanSound.index);
      await p.setString(_kAdhanVoice, adhanVoice);
      await p.setString(_kAdhanVoicePath, adhanVoicePath);
      await p.setDouble(_kAdhanVolume, adhanVolume);
      await p.setBool(_kAdhanAlarm, adhanAlarmStream);
      await p.setBool(_kAdhanVibrate, adhanVibrate);
      await p.setBool(_kAdhanFsEnabled, adhanFsEnabled);
      await p.setInt(_kAdhanFsStyle, adhanFsStyle);
      await p.setBool(_kAdhanFsEffects, adhanFsEffects);
      await p.setBool(_kAdhanDuaEnabled, adhanDuaAfterEnabled);
      await p.setInt(_kAdhanDuaSound, adhanDuaSound);
      await p.setInt(_kAdhanDuaContent, adhanDuaContent);
      await p.setBool(_kAdhanRepeatEnabled, adhanRepeatEnabled);
      await p.setInt(_kAdhanRepeatMinutes, adhanRepeatMinutes);
      await p.setInt(_kAdhanRepeatCount, adhanRepeatCount);
      await p.setBool(_kRemind, reminderEnabled);
      await p.setInt(_kRemindMin, reminderMinutes);
      await p.setBool(_kRemindSound, reminderSound);
      await p.setString(
          _kRemindPrayers, reminderPrayers.map((b) => b ? '1' : '0').join());
      await p.setString(_kTz, tzId ?? '');
      await p.setString(_kCc, countryCode ?? '');
      await p.setInt(_kKhatmaDays, khatmaDays);
      await p.setString(_kKhatmaStart, khatmaStart?.toIso8601String() ?? '');
      await p.setInt(_kKhatmaPage, khatmaPage);
      await p.setInt(_kKhatmaCount, khatmaCount);
      await p.setStringList(_kWirdDays, wirdDays.toList());
      await p.setBool(_kRemindWird, remindWird);
      await p.setInt(_kRemindWirdMin, remindWirdMin);
      await p.setBool(_kRemindAyah, remindAyah);
      await p.setInt(_kRemindAyahMin, remindAyahMin);
      await p.setBool(_kRemindKahf, remindKahf);
      await p.setInt(_kRemindKahfMin, remindKahfMin);
      await p.setBool(_kRemindFast, remindFast);
      await p.setBool(_kRemindWhite, remindWhite);
      await p.setInt(_kRemindFastMin, remindFastMin);
      await p.setBool(_kAutoNext, audio.autoNext);
      await p.setDouble(_kSpeed, audio.speed);
    } catch (_) {
      // فشل الحفظ لا يجب أن يوقف التطبيق.
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _adhanTimer?.cancel();
    audio.dispose();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
