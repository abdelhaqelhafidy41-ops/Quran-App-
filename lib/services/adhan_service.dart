import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart';

import '../data/prayer_times.dart' show arabicDigitsIn;

/// «دقيقة واحدة» / «دقيقتان» / «٥ دقائق» / «١٥ دقيقة».
String adhanMinutesLabel(int m) {
  if (m == 1) return 'دقيقة واحدة';
  if (m == 2) return 'دقيقتان';
  if (m <= 10) return arabicDigitsIn('$m دقائق');
  return arabicDigitsIn('$m دقيقة');
}

/// تنبيه واحد مجدول. [timeMs] لحظة إطلاقه (UTC بالميلي ثانية). النوع `adhan` يشغّل
/// الأذان، و`reminder` تذكير قبله؛ وللتذكير يمثّل [whenMs] وقت الصلاة نفسها.
class AdhanItem {
  const AdhanItem(this.timeMs, this.title, this.body,
      {this.kind = 'adhan', int? whenMs, this.sub = 0})
      : whenMs = whenMs ?? timeMs;
  final int timeMs;
  final String title;
  final String body;

  /// `adhan` | `reminder` (قبل الأذان) | `note` (تذكير عام: ورد/كهف/صيام).
  final String kind;
  final int whenMs;

  /// يميّز تذكيرات `note` المتزامنة في الدقيقة نفسها (٠–٧).
  final int sub;

  Map<String, Object> toMap() => {
        'time': timeMs,
        'title': title,
        'body': body,
        'kind': kind,
        'when': whenMs,
        'sub': sub,
      };
}

/// نوع صوت التنبيه وقت الصلاة.
enum AdhanSound {
  /// الأذان كاملًا (res/raw/adhan).
  full,

  /// نغمة إشعار قصيرة من النظام.
  tone,

  /// إشعار بلا صوت.
  silent,

  /// تسجيل مستقل للتكبيرتين فقط؛ أضيف في نهاية القائمة للحفاظ على القيم المحفوظة سابقًا.
  twoTakbirs,
}

/// جدولة تنبيهات الأذان والتذكير عبر AlarmManager في أندرويد (AdhanBridge.java).
class AdhanService {
  static const MethodChannel _ch = MethodChannel('quran/adhan');

  /// يستبدل كل التنبيهات المجدولة بهذه القائمة.
  static Future<void> schedule(List<AdhanItem> items) async {
    try {
      await _ch.invokeMethod<void>(
          'schedule', {'items': items.map((e) => e.toMap()).toList()});
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    try {
      await _ch.invokeMethod<void>('cancelAll');
    } catch (_) {}
  }

  /// يحفظ إعدادات الصوت عند الجانب الأصلي ليقرأها وقت التنبيه والتطبيق مغلق.
  static Future<void> saveSettings({
    required AdhanSound sound,
    required double volume,
    required bool alarmStream,
    required bool vibrate,
    required bool reminderSound,
    String voicePath = '',
    bool fsEnabled = true,
    int fsStyle = 0,
    bool fsEffects = true,
    bool duaAfterAdhan = true,
    int duaSound = 0,
    int duaContent = 0,
    bool repeatEnabled = true,
    int repeatMinutes = 15,
    int repeatCount = 2,
  }) async {
    try {
      await _ch.invokeMethod<void>('saveSettings', {
        'sound': sound.index,
        'volume': volume,
        'alarmStream': alarmStream,
        'vibrate': vibrate,
        'reminderSound': reminderSound,
        'voicePath': voicePath,
        'fsEnabled': fsEnabled,
        'fsStyle': fsStyle,
        'fsEffects': fsEffects,
        'duaAfterAdhan': duaAfterAdhan,
        'duaSound': duaSound,
        'duaContent': duaContent,
        'repeatEnabled': repeatEnabled,
        'repeatMinutes': repeatMinutes,
        'repeatCount': repeatCount,
      });
    } catch (_) {}
  }

  /// معرّف المؤذّن الجاري معاينته (null = لا معاينة). تحدّثه القناة عند الانتهاء.
  static final ValueNotifier<String?> previewing = ValueNotifier<String?>(null);

  /// يُستدعى عند فشل المعاينة (رابط لا يعمل أو لا إنترنت).
  static void Function(String id)? onPreviewFailed;

  static bool _handlerSet = false;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _ch.setMethodCallHandler((call) async {
      final id = call.arguments as String?;
      if (call.method == 'previewEnded' && previewing.value == id) {
        previewing.value = null;
      } else if (call.method == 'previewFailed') {
        if (previewing.value == id) previewing.value = null;
        if (id != null) onPreviewFailed?.call(id);
      }
    });
  }

  /// يعاين [source] (رابط https أو مسار ملف محلي) قبل التحميل أو بعده.
  static Future<void> preview(String id, String source,
      {double volume = 1.0}) async {
    _ensureHandler();
    previewing.value = id;
    try {
      await _ch.invokeMethod<void>(
          'preview', {'id': id, 'source': source, 'volume': volume});
    } catch (_) {
      if (previewing.value == id) previewing.value = null;
      onPreviewFailed?.call(id);
    }
  }

  static Future<void> stopPreview() async {
    previewing.value = null;
    try {
      await _ch.invokeMethod<void>('stopPreview');
    } catch (_) {}
  }

  /// يطلب إذن الإشعارات (أندرويد ١٣+). يعيد true إن كان ممنوحًا.
  static Future<bool> requestNotifications() async {
    try {
      return await _ch.invokeMethod<bool>('requestNotifications') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> notificationsGranted() async {
    try {
      return await _ch.invokeMethod<bool>('notificationsGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// هل يسمح النظام بمنبّهات دقيقة بدون أيقونة منبّه؟
  static Future<bool> canExact() async {
    try {
      return await _ch.invokeMethod<bool>('canExact') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openExactSettings() async {
    try {
      await _ch.invokeMethod<void>('openExactSettings');
    } catch (_) {}
  }

  /// هل وُضع ملف صوت أذان مخصّص (res/raw/adhan)؟
  static Future<bool> hasCustomSound() async {
    try {
      return await _ch.invokeMethod<bool>('hasCustomSound') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// يشغّل تنبيه الأذان فورًا كما سيحدث وقت الصلاة (بحسب الإعدادات المحفوظة).
  static Future<void> testAdhan({String? title, String? body}) async {
    try {
      await _ch.invokeMethod<void>('test', {
        'kind': 'adhan',
        'title': title,
        'body': body,
        'when': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (_) {}
  }

  /// يعرض إشعار التذكير فورًا؛ [prayerAt] لحظة الصلاة التي يعدّ العدّاد حتى حلولها.
  static Future<void> testReminder(
      {String? title, String? body, required DateTime prayerAt}) async {
    try {
      await _ch.invokeMethod<void>('test', {
        'kind': 'reminder',
        'title': title,
        'body': body,
        'when': prayerAt.millisecondsSinceEpoch,
      });
    } catch (_) {}
  }

  /// يعرض تذكيرًا عامًا (ورد/كهف/صيام) فورًا.
  static Future<void> testNote({String? title, String? body}) async {
    try {
      await _ch.invokeMethod<void>('test', {
        'kind': 'note',
        'title': title,
        'body': body,
        'when': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (_) {}
  }

  /// يوقف الأذان الجاري تشغيله.
  static Future<void> stop() async {
    try {
      await _ch.invokeMethod<void>('stop');
    } catch (_) {}
  }
}
