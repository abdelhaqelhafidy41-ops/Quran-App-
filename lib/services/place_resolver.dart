import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/cities.dart';

/// اسم المكان ورمز الدولة المستخرجان من الإحداثيات.
class PlaceInfo {
  const PlaceInfo(this.name, this.countryCode);
  final String? name;
  final String? countryCode;
}

/// يحوّل الإحداثيات إلى اسم مدينة عبر خدمة BigDataCloud (بالعربية)،
/// وعند فشل الاتصال يستعين بأقرب مدينة من القائمة المضمّنة ضمن ٥٠ كم.
class PlaceResolver {
  static Future<PlaceInfo> resolve(double lat, double lng) async {
    final online = await _online(lat, lng);
    if (online?.name != null) return online!;

    final near = nearestCity(lat, lng);
    if (near != null) return PlaceInfo(near.name, near.cc);
    return PlaceInfo(null, online?.countryCode);
  }

  static Future<PlaceInfo?> _online(double lat, double lng) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse(
          'https://api.bigdatacloud.net/data/reverse-geocode-client'
          '?latitude=$lat&longitude=$lng&localityLanguage=ar');
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final body = await resp
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 8));
      final j = jsonDecode(body) as Map<String, dynamic>;

      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = j[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
        return null;
      }

      final city = pick(['city', 'locality', 'principalSubdivision']);
      final country = pick(['countryName']);
      final cc = pick(['countryCode']);
      final name = city == null
          ? country
          : (country == null || country == city ? city : '$city، $country');
      return PlaceInfo(name, cc);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
