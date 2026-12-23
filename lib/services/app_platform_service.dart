import 'package:flutter/services.dart';

/// خدمات Android التي لا تحتاج إلى حزمة Flutter إضافية.
class AppPlatformService {
  static const MethodChannel _channel = MethodChannel('quran/app_platform');

  static Future<String> currentLauncherIcon() async {
    try {
      return await _channel.invokeMethod<String>('getLauncherIcon') ?? 'green';
    } catch (_) {
      return 'green';
    }
  }

  static Future<bool> setLauncherIcon(String id) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setLauncherIcon',
            {'id': id},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openExternal(Uri uri) async {
    if (uri.scheme != 'https') return false;
    try {
      return await _channel.invokeMethod<bool>(
            'openExternal',
            {'url': uri.toString()},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
