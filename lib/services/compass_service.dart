import 'package:flutter/services.dart';

/// قراءة من البوصلة: [heading] اتجاه أعلى الجهاز بالنسبة للشمال الحقيقي (0..360)،
/// و[accuracy] من 0 (غير موثوق) إلى 3 (عالٍ).
class CompassReading {
  const CompassReading(this.heading, this.accuracy);
  final double heading;
  final int accuracy;
}

/// بوصلة الجهاز عبر كود أندرويد أصلي (MainActivity، القناة quran/compass).
class CompassService {
  static const EventChannel _channel = EventChannel('quran/compass');

  /// بثّ مستمر للقراءات. يعطي خطأ بالرمز `unsupported` إن لم يتوفر الحسّاس.
  /// [lat]/[lng] لحساب الانحراف المغناطيسي وتحويله إلى الشمال الحقيقي.
  static Stream<CompassReading> readings(double lat, double lng) {
    return _channel
        .receiveBroadcastStream(<String, dynamic>{'lat': lat, 'lng': lng})
        .map((e) {
      final m = e as Map<Object?, Object?>;
      return CompassReading(
        ((m['heading'] as num).toDouble() % 360 + 360) % 360,
        (m['accuracy'] as num?)?.toInt() ?? 3,
      );
    });
  }
}
