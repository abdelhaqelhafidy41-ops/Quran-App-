import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

bool _initialized = false;

/// فرق التوقيت عن UTC عند اللحظة [instant] لمنطقة [tzId] (مثل Africa/Casablanca)
/// مع التوقيت الصيفي. إن كان [tzId] فارغًا أو غير معروف يُستخدم توقيت الجهاز.
Duration utcOffsetAt(String? tzId, DateTime instant) {
  if (tzId != null && tzId.isNotEmpty) {
    try {
      if (!_initialized) {
        tzdata.initializeTimeZones();
        _initialized = true;
      }
      final loc = tz.getLocation(tzId);
      return tz.TZDateTime.from(instant.toUtc(), loc).timeZoneOffset;
    } catch (_) {
      // معرّف غير موجود: نرجع لتوقيت الجهاز.
    }
  }
  return instant.toLocal().timeZoneOffset;
}
