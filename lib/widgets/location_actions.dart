import 'package:flutter/material.dart';

import '../data/cities.dart';
import '../services/location_service.dart';
import '../services/place_resolver.dart';
import '../state/app_state.dart';

/// إجراءات تحديد الموقع المشتركة (القبلة ومواقيت الصلاة).
class LocationActions {
  /// يجلب الموقع من نظام تحديد المواقع ثم اسم المدينة. يعيد رسالة الخطأ أو null.
  /// الموقع يُحفظ فورًا، ويُحدَّث اسمه (ودولته لاختيار طريقة الحساب) عند وصوله.
  static Future<String?> autoLocate(AppState app) async {
    try {
      final p = await LocationService.current();
      app.setLocation(p.lat, p.lng, 'موقعي الحالي');
      final info = await PlaceResolver.resolve(p.lat, p.lng);
      // لا نكتب الاسم إن غيّر المستخدم الموقع أثناء الانتظار.
      if (app.lat == p.lat && app.lng == p.lng) {
        app.updatePlace(info.name, info.countryCode);
      }
      return null;
    } on LocationException catch (e) {
      return e.message;
    } catch (_) {
      return const LocationException('error').message;
    }
  }

  /// قائمة المدن مع خيار الإدخال اليدوي.
  static Future<void> pickCity(BuildContext context, AppState app) async {
    final choice = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_location_alt),
              title: const Text('إدخال الإحداثيات يدويًا'),
              onTap: () => Navigator.pop(ctx, 'manual'),
            ),
            const Divider(),
            for (final c in cities)
              ListTile(
                leading: const Icon(Icons.location_city),
                title: Text(c.name),
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice is City) {
      app.setLocation(choice.lat, choice.lng, choice.name,
          tz: choice.tz, cc: choice.cc);
    } else {
      await _manualDialog(context, app);
    }
  }

  static Future<void> _manualDialog(BuildContext context, AppState app) async {
    final latC = TextEditingController(text: app.lat?.toStringAsFixed(4) ?? '');
    final lngC = TextEditingController(text: app.lng?.toStringAsFixed(4) ?? '');
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('الإحداثيات'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: latC,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                decoration: const InputDecoration(
                    labelText: 'خط العرض (من -90 إلى 90)'),
              ),
              TextField(
                controller: lngC,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                decoration: const InputDecoration(
                    labelText: 'خط الطول (من -180 إلى 180)'),
              ),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(err!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final la = double.tryParse(latC.text.trim());
                final ln = double.tryParse(lngC.text.trim());
                if (la == null || ln == null || la.abs() > 90 || ln.abs() > 180) {
                  setS(() => err = 'أدخل أرقامًا صحيحة ضمن النطاق المسموح.');
                  return;
                }
                app.setLocation(la, ln, 'موقع مخصّص');
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
