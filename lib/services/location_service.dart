import 'package:flutter/services.dart';

/// فشل جلب الموقع. [code]: denied | disabled | timeout | unsupported | busy | error
class LocationException implements Exception {
  const LocationException(this.code);
  final String code;

  String get message {
    switch (code) {
      case 'denied':
        return 'لم يُمنح إذن الموقع. فعّله من إعدادات التطبيق في النظام، '
            'أو اختر مدينتك يدويًا.';
      case 'disabled':
        return 'خدمة الموقع (GPS) مغلقة. فعّلها من إعدادات الجهاز ثم أعد المحاولة.';
      case 'timeout':
        return 'تعذّر تحديد موقعك في الوقت المحدد. جرّب في مكان مفتوح أو اختر مدينتك.';
      case 'busy':
        return 'يجري تحديد الموقع الآن…';
      default:
        return 'تعذّر جلب الموقع. اختر مدينتك يدويًا.';
    }
  }
}

class GeoPoint {
  const GeoPoint(this.lat, this.lng, this.accuracy);
  final double lat;
  final double lng;
  final double accuracy;
}

/// يجلب الموقع الحالي من نظام تحديد المواقع عبر كود أندرويد أصلي
/// (MainActivity، القناة quran/location).
class LocationService {
  static const MethodChannel _channel = MethodChannel('quran/location');

  static Future<GeoPoint> current() async {
    try {
      final m = await _channel.invokeMapMethod<String, dynamic>('getLocation');
      if (m == null) throw const LocationException('error');
      return GeoPoint(
        (m['lat'] as num).toDouble(),
        (m['lng'] as num).toDouble(),
        (m['accuracy'] as num?)?.toDouble() ?? 0,
      );
    } on PlatformException catch (e) {
      throw LocationException(e.code);
    } on MissingPluginException {
      throw const LocationException('unsupported');
    }
  }
}
