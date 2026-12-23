import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/cities.dart';
import '../data/surahs.dart';
import '../services/compass_service.dart';
import '../state/app_state.dart';
import '../widgets/location_actions.dart';

/// القبلة: حساب الاتجاه من موقعك (تلقائيًا من GPS أو يدويًا)
/// مع بوصلة حيّة تدور مع الهاتف.
class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  bool _locating = false;
  String? _error;

  static const _points = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];

  static String _pointName(double bearing) =>
      _points[((bearing + 22.5) % 360 ~/ 45)];

  Future<void> _autoLocate(AppState app) async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _error = null;
    });
    _error = await LocationActions.autoLocate(app);
    if (mounted) setState(() => _locating = false);
  }

  Future<void> _pickCity(AppState app) async {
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
    if (!mounted || choice == null) return;
    if (choice is City) {
      setState(() => _error = null);
      app.setLocation(choice.lat, choice.lng, choice.name,
          tz: choice.tz, cc: choice.cc);
    } else {
      await _manualDialog(app);
    }
  }

  Future<void> _manualDialog(AppState app) async {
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

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final lat = app.lat;
    final lng = app.lng;

    return Scaffold(
      appBar: AppBar(
        title: const Text('القبلة'),
        actions: [
          IconButton(
            tooltip: 'تحديد موقعي تلقائيًا',
            icon: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location),
            onPressed: _locating ? null : () => _autoLocate(app),
          ),
          IconButton(
            tooltip: 'اختيار مدينة',
            icon: const Icon(Icons.location_city),
            onPressed: () => _pickCity(app),
          ),
        ],
      ),
      body: lat == null || lng == null
          ? _empty(app, cs)
          : _result(app, cs, lat, lng),
    );
  }

  Widget _empty(AppState app, ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_outlined, size: 64),
            const SizedBox(height: 16),
            Text('حدّد موقعك لحساب اتجاه القبلة',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _locating ? null : () => _autoLocate(app),
              icon: _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location),
              label: const Text('تحديد موقعي تلقائيًا'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _pickCity(app),
              icon: const Icon(Icons.location_city),
              label: const Text('اختيار مدينة'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.error)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _result(AppState app, ColorScheme cs, double lat, double lng) {
    final bearing = qiblaBearing(lat, lng);
    final km = distanceToKaaba(lat, lng);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_on),
            title: Text(app.placeName ?? 'موقعي'),
            subtitle: Text('${lat.toStringAsFixed(4)}، ${lng.toStringAsFixed(4)}'),
            trailing: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : IconButton(
                    tooltip: 'تحديث الموقع',
                    icon: const Icon(Icons.my_location),
                    onPressed: () => _autoLocate(app),
                  ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(_error!, style: TextStyle(color: cs.error)),
          ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '${toArabicDigits(bearing.round())}°',
            style: TextStyle(
                fontSize: 56, fontWeight: FontWeight.bold, color: cs.primary),
          ),
        ),
        Center(
          child: Text('باتجاه ${_pointName(bearing)} (من الشمال مع عقارب الساعة)',
              style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 16),
        Center(
          child: _LiveCompass(lat: lat, lng: lng, qibla: bearing),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text('المسافة إلى الكعبة: ${toArabicDigits(km.round())} كم',
              style: Theme.of(context).textTheme.titleSmall),
        ),
        const SizedBox(height: 12),
        Text(
          'ضع الهاتف أفقيًا (أو قائمًا) بعيدًا عن المعادن والمغناطيس. حين تتجه '
          'الكعبة إلى أعلى الشاشة ويتحول اللون إلى الأخضر فأنت نحو القبلة.',
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.outline, fontSize: 13),
        ),
      ],
    );
  }
}

/// قرص البوصلة: يدور بعكس اتجاه الجهاز فيبقى الشمال نحو الشمال الحقيقي،
/// وإبرة القبلة بزاويتها، ومؤشر الجهاز ثابت نحو الأعلى.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.heading,
    required this.aligned,
    required this.qibla,
    required this.primary,
    required this.onSurface,
    required this.surface,
  });

  final double heading;
  final bool aligned;
  final double qibla;
  final Color primary;
  final Color onSurface;
  final Color surface;

  double _rad(double d) => d * math.pi / 180;

  void _text(Canvas c, String t, Offset at, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              fontSize: size, color: color, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 6;

    canvas.drawCircle(center, r, Paint()..color = surface);
    canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = aligned ? Colors.green : primary);

    // كل ما بعد هذا يدور مع القرص.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_rad(-heading));
    canvas.translate(-center.dx, -center.dy);

    final tick = Paint()
      ..color = onSurface.withValues(alpha: 0.6)
      ..strokeWidth = 1.5;
    for (var a = 0; a < 360; a += 10) {
      final len = a % 90 == 0 ? 14.0 : 7.0;
      final dir = Offset(math.sin(_rad(a.toDouble())), -math.cos(_rad(a.toDouble())));
      canvas.drawLine(center + dir * (r - len), center + dir * r, tick);
    }
    const labels = {0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    labels.forEach((a, t) {
      final dir = Offset(math.sin(_rad(a.toDouble())), -math.cos(_rad(a.toDouble())));
      _text(canvas, t, center + dir * (r - 32), 18,
          a == 0 ? Colors.red : onSurface);
    });

    // إبرة القبلة وعليها الكعبة.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_rad(qibla));
    canvas.drawLine(
        Offset.zero,
        Offset(0, -(r - 52)),
        Paint()
          ..color = aligned ? Colors.green : primary
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
    final kaaba =
        Rect.fromCenter(center: Offset(0, -(r - 40)), width: 28, height: 28);
    canvas.drawRRect(RRect.fromRectAndRadius(kaaba, const Radius.circular(4)),
        Paint()..color = Colors.black);
    canvas.drawRect(Rect.fromLTWH(kaaba.left, kaaba.top + 7, kaaba.width, 4),
        Paint()..color = const Color(0xFFE8C66A));
    canvas.restore();

    // نهاية الجزء الدوّار، ثم مؤشر اتجاه الجهاز (ثابت نحو الأعلى).
    canvas.restore();
    final tri = Path()
      ..moveTo(center.dx, center.dy - r - 4)
      ..lineTo(center.dx - 9, center.dy - r + 14)
      ..lineTo(center.dx + 9, center.dy - r + 14)
      ..close();
    canvas.drawPath(tri, Paint()..color = onSurface);
    canvas.drawCircle(center, 6, Paint()..color = onSurface);
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.heading != heading ||
      old.aligned != aligned ||
      old.qibla != qibla ||
      old.primary != primary;
}

/// بوصلة حيّة: تقرأ حسّاسات الجهاز وتدور مع الهاتف.
class _LiveCompass extends StatefulWidget {
  const _LiveCompass({
    required this.lat,
    required this.lng,
    required this.qibla,
  });

  final double lat;
  final double lng;
  final double qibla;

  @override
  State<_LiveCompass> createState() => _LiveCompassState();
}

class _LiveCompassState extends State<_LiveCompass> {
  late Stream<CompassReading> _stream =
      CompassService.readings(widget.lat, widget.lng);
  bool _wasAligned = false;

  @override
  void didUpdateWidget(covariant _LiveCompass old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) {
      _stream = CompassService.readings(widget.lat, widget.lng);
    }
  }

  Widget _dial(ColorScheme cs, double heading, bool aligned) => SizedBox(
        width: 280,
        height: 280,
        child: CustomPaint(
          painter: _DialPainter(
            heading: heading,
            aligned: aligned,
            qibla: widget.qibla,
            primary: cs.primary,
            onSurface: cs.onSurface,
            surface: cs.surfaceContainerHighest,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<CompassReading>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Column(
            children: [
              _dial(cs, 0, false),
              const SizedBox(height: 12),
              Text(
                'لا يتوفر حسّاس البوصلة في هذا الجهاز، فيُعرض اتجاه القبلة '
                'بالدرجات من الشمال فقط.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.error),
              ),
            ],
          );
        }
        final r = snap.data;
        if (r == null) {
          return const SizedBox(
              height: 280, child: Center(child: CircularProgressIndicator()));
        }
        final diff = (widget.qibla - r.heading + 540) % 360 - 180;
        final aligned = diff.abs() < 4;
        if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
        _wasAligned = aligned;

        return Column(
          children: [
            Text(
              aligned
                  ? 'أنت باتجاه القبلة ✓'
                  : (diff > 0
                      ? 'استدر يمينًا ${toArabicDigits(diff.abs().round())}°'
                      : 'استدر يسارًا ${toArabicDigits(diff.abs().round())}°'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: aligned ? Colors.green : cs.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            _dial(cs, r.heading, aligned),
            if (r.accuracy < 2)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'دقة البوصلة منخفضة. حرّك الهاتف على شكل الرقم ٨ لمعايرتها.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.error, fontSize: 13),
                ),
              ),
          ],
        );
      },
    );
  }
}
