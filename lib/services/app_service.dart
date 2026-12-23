import 'package:flutter/services.dart';

/// خدمات عامة من الجانب الأصلي (AppBridge.java): إبقاء الشاشة مضاءة، وتصدير/استيراد ملف.
class AppService {
  static const MethodChannel _ch = MethodChannel('quran/app');

  static Future<void> keepScreenOn(bool on) async {
    try {
      await _ch.invokeMethod<void>('keepScreenOn', {'on': on});
    } catch (_) {}
  }

  /// يفتح منتقي النظام لاختيار مكان حفظ [content] باسم [name].
  /// يعيد true عند الحفظ، وfalse إن ألغى المستخدم. يرمي استثناءً عند الفشل.
  static Future<bool> exportFile(String name, String content) async {
    return await _ch.invokeMethod<bool>(
            'exportFile', {'name': name, 'content': content}) ??
        false;
  }

  /// يدفع JSON الويدجتات (من buildWidgetJson) إلى الجانب الأصلي ويحدّث كل ويدجت موضوع.
  static Future<void> setWidgetData(String json) async {
    try {
      await _ch.invokeMethod<void>('setWidgetData', {'json': json});
    } catch (_) {}
  }

  /// يستلم وجهة آخر ويدجت تم النقر عليه، ويستهلكها مرة واحدة.
  static Future<Map<String, Object?>?> consumeWidgetAction() async {
    try {
      return await _ch.invokeMapMethod<String, Object?>('consumeWidgetAction');
    } catch (_) {
      return null;
    }
  }

  /// يفتح منتقي النظام لاختيار ملف نصي ويعيد محتواه، أو null إن ألغى المستخدم.
  static Future<String?> importFile() =>
      _ch.invokeMethod<String>('importFile');
}
