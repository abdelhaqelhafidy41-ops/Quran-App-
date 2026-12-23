import 'dart:math' as math;

class City {
  const City(this.name, this.lat, this.lng, this.tz, this.cc);

  final String name;
  final double lat;
  final double lng;

  /// معرّف المنطقة الزمنية (IANA) لحساب توقيت المدينة والتوقيت الصيفي.
  final String tz;

  /// رمز الدولة (ISO) لاختيار طريقة حساب المواقيت المناسبة.
  final String cc;
}

const List<City> cities = [
  City('مكة المكرمة', 21.4225, 39.8262, 'Asia/Riyadh', 'SA'),
  City('المدينة المنورة', 24.4672, 39.6111, 'Asia/Riyadh', 'SA'),
  City('الرياض', 24.7136, 46.6753, 'Asia/Riyadh', 'SA'),
  City('جدة', 21.4858, 39.1925, 'Asia/Riyadh', 'SA'),
  City('القاهرة', 30.0444, 31.2357, 'Africa/Cairo', 'EG'),
  City('الإسكندرية', 31.2001, 29.9187, 'Africa/Cairo', 'EG'),
  City('عمّان', 31.9454, 35.9284, 'Asia/Amman', 'JO'),
  City('دمشق', 33.5138, 36.2765, 'Asia/Damascus', 'SY'),
  City('بغداد', 33.3152, 44.3661, 'Asia/Baghdad', 'IQ'),
  City('بيروت', 33.8938, 35.5018, 'Asia/Beirut', 'LB'),
  City('القدس', 31.7683, 35.2137, 'Asia/Jerusalem', 'PS'),
  City('الكويت', 29.3759, 47.9774, 'Asia/Kuwait', 'KW'),
  City('الدوحة', 25.2854, 51.5310, 'Asia/Qatar', 'QA'),
  City('المنامة', 26.2285, 50.5860, 'Asia/Bahrain', 'BH'),
  City('أبوظبي', 24.4539, 54.3773, 'Asia/Dubai', 'AE'),
  City('دبي', 25.2048, 55.2708, 'Asia/Dubai', 'AE'),
  City('مسقط', 23.5880, 58.3829, 'Asia/Muscat', 'OM'),
  City('صنعاء', 15.3694, 44.1910, 'Asia/Aden', 'YE'),
  City('الخرطوم', 15.5007, 32.5599, 'Africa/Khartoum', 'SD'),
  City('طرابلس', 32.8872, 13.1913, 'Africa/Tripoli', 'LY'),
  City('تونس', 36.8065, 10.1815, 'Africa/Tunis', 'TN'),
  City('الجزائر', 36.7538, 3.0588, 'Africa/Algiers', 'DZ'),
  City('الرباط', 34.0209, -6.8416, 'Africa/Casablanca', 'MA'),
  City('الدار البيضاء', 33.5731, -7.5898, 'Africa/Casablanca', 'MA'),
  City('نواكشوط', 18.0735, -15.9582, 'Africa/Nouakchott', 'MR'),
  City('إسطنبول', 41.0082, 28.9784, 'Europe/Istanbul', 'TR'),
  City('أنقرة', 39.9334, 32.8597, 'Europe/Istanbul', 'TR'),
  City('طهران', 35.6892, 51.3890, 'Asia/Tehran', 'IR'),
  City('إسلام آباد', 33.6844, 73.0479, 'Asia/Karachi', 'PK'),
  City('كراتشي', 24.8607, 67.0011, 'Asia/Karachi', 'PK'),
  City('دكا', 23.8103, 90.4125, 'Asia/Dhaka', 'BD'),
  City('جاكرتا', -6.2088, 106.8456, 'Asia/Jakarta', 'ID'),
  City('كوالالمبور', 3.1390, 101.6869, 'Asia/Kuala_Lumpur', 'MY'),
  City('لندن', 51.5074, -0.1278, 'Europe/London', 'GB'),
  City('باريس', 48.8566, 2.3522, 'Europe/Paris', 'FR'),
  City('برلين', 52.5200, 13.4050, 'Europe/Berlin', 'DE'),
  City('نيويورك', 40.7128, -74.0060, 'America/New_York', 'US'),
  City('تورونتو', 43.6532, -79.3832, 'America/Toronto', 'CA'),
  City('سيدني', -33.8688, 151.2093, 'Australia/Sydney', 'AU'),
];

/// أقرب مدينة من القائمة ضمن [maxKm] كيلومتر، أو null.
City? nearestCity(double lat, double lng, {double maxKm = 50}) {
  City? best;
  var bestKm = maxKm;
  for (final c in cities) {
    final km = distanceKm(lat, lng, c.lat, c.lng);
    if (km <= bestKm) {
      best = c;
      bestKm = km;
    }
  }
  return best;
}

/// طريقة حساب المواقيت المناسبة لدولة (رمز ISO)، أو null لاستخدام الافتراضية.
String? methodForCountry(String? cc) {
  switch (cc?.toUpperCase()) {
    case 'MA':
      return 'morocco';
    case 'DZ':
      return 'algeria';
    case 'EG':
      return 'egypt';
    case 'SA':
      return 'makkah';
    case 'KW':
      return 'kuwait';
    case 'QA':
      return 'qatar';
    case 'PK':
    case 'BD':
    case 'IN':
      return 'karachi';
    case 'US':
    case 'CA':
      return 'isna';
    default:
      return null;
  }
}

/// موقع الكعبة المشرفة.
const double kaabaLat = 21.422487;
const double kaabaLng = 39.826206;

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;

/// اتجاه القبلة بالدرجات من الشمال الحقيقي (0..360).
double qiblaBearing(double lat, double lng) {
  final p1 = _rad(lat);
  final p2 = _rad(kaabaLat);
  final dl = _rad(kaabaLng - lng);
  final y = math.sin(dl) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) -
      math.sin(p1) * math.cos(p2) * math.cos(dl);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}

/// المسافة بين نقطتين بالكيلومتر (هافرساين).
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a.toDouble()));
}

/// المسافة إلى الكعبة بالكيلومترات.
double distanceToKaaba(double lat, double lng) =>
    distanceKm(lat, lng, kaabaLat, kaabaLng);
