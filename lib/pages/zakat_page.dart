import 'package:flutter/material.dart';

/// حاسبة زكاة المال: النصاب بالذهب (٨٥ غ) أو الفضة (٥٩٥ غ) والمقدار ٢٫٥٪.
/// الأسعار يدخلها المستخدم لتبقى الحاسبة دون إنترنت.
class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});

  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

enum _Basis { gold, silver }

class _ZakatPageState extends State<ZakatPage> {
  static const _goldNisabGrams = 85.0;
  static const _silverNisabGrams = 595.0;
  static const _rate = 0.025;

  final _cash = TextEditingController();
  final _goldGrams = TextEditingController();
  final _goldPrice = TextEditingController();
  final _silverGrams = TextEditingController();
  final _silverPrice = TextEditingController();
  final _trade = TextEditingController();
  final _receivable = TextEditingController();
  final _debts = TextEditingController();
  _Basis _basis = _Basis.gold;

  @override
  void dispose() {
    for (final c in [
      _cash, _goldGrams, _goldPrice, _silverGrams, _silverPrice, _trade,
      _receivable, _debts
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// يقبل الأرقام العربية والهندية والفاصلة العشرية العربية.
  static double _num(TextEditingController c) {
    var s = c.text.trim();
    if (s.isEmpty) return 0;
    const ar = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(ar[i], '$i');
    }
    s = s.replaceAll('٫', '.').replaceAll('،', '.').replaceAll(',', '.');
    return double.tryParse(s) ?? 0;
  }

  static String _fmt(double v) {
    final fixed = v.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0].replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '٬');
    final frac = parts[1] == '00' ? '' : '٫${parts[1]}';
    return toArabicDigitsString('$whole$frac');
  }

  static String toArabicDigitsString(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    return s.replaceAllMapped(
        RegExp(r'\d'), (m) => ar[int.parse(m.group(0)!)]);
  }

  Widget _field(TextEditingController c, String label, {String? helper}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: label,
              helperText: helper,
              border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final goldPrice = _num(_goldPrice);
    final silverPrice = _num(_silverPrice);

    final goldValue = _num(_goldGrams) * goldPrice;
    final silverValue = _num(_silverGrams) * silverPrice;
    final assets = _num(_cash) +
        goldValue +
        silverValue +
        _num(_trade) +
        _num(_receivable);
    final net = assets - _num(_debts);

    final nisabPrice = _basis == _Basis.gold ? goldPrice : silverPrice;
    final nisabGrams =
        _basis == _Basis.gold ? _goldNisabGrams : _silverNisabGrams;
    final nisab = nisabGrams * nisabPrice;
    final needPrice = nisabPrice <= 0;
    final due = !needPrice && net >= nisab;
    final zakat = due ? net * _rate : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة الزكاة')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text('أدخل المبالغ بعملتك. اترك الخانة فارغة إن لم تنطبق عليك.',
              style: TextStyle(color: cs.outline)),
          const SizedBox(height: 12),
          Text('الأسعار الحالية', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _field(_goldPrice, 'سعر غرام الذهب (عيار ٢٤)'),
          _field(_silverPrice, 'سعر غرام الفضة'),
          Text('النصاب يُحسب بـ', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Basis>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Basis.gold, label: Text('الذهب (٨٥ غ)')),
                ButtonSegment(value: _Basis.silver, label: Text('الفضة (٥٩٥ غ)')),
              ],
              selected: {_basis},
              onSelectionChanged: (s) => setState(() => _basis = s.first),
            ),
          ),
          const SizedBox(height: 16),
          Text('أموالك', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _field(_cash, 'النقد والمدخرات والأرصدة'),
          _field(_goldGrams, 'الذهب (غرامات)',
              helper: 'حلي الاستعمال الشخصي فيها خلاف بين العلماء'),
          _field(_silverGrams, 'الفضة (غرامات)'),
          _field(_trade, 'عروض التجارة (قيمة البضاعة الآن)'),
          _field(_receivable, 'ديون لك على غيرك (المرجوّ سدادها)'),
          _field(_debts, 'ديون عليك حالّة'),
          const SizedBox(height: 4),
          Card(
            color: due ? cs.primaryContainer : cs.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _row('صافي المال', _fmt(net)),
                  _row(
                      'النصاب',
                      needPrice
                          ? 'أدخل سعر ${_basis == _Basis.gold ? 'الذهب' : 'الفضة'}'
                          : _fmt(nisab)),
                  const Divider(height: 24),
                  if (needPrice)
                    const Text('أدخل السعر ليُحسب النصاب.')
                  else if (!due)
                    const Text('لم يبلغ مالك النصاب، فلا زكاة عليك فيه.')
                  else ...[
                    const Text('الزكاة الواجبة (٢٫٥٪)'),
                    const SizedBox(height: 4),
                    Text(_fmt(zakat),
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: cs.onPrimaryContainer)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'تجب الزكاة إذا بلغ المال النصاب ومرّ عليه حول هجري كامل. هذه الحاسبة '
            'للتقدير فقط؛ تختلف بعض المسائل بين المذاهب، فاسأل أهل العلم عند الحاجة.',
            style: TextStyle(color: cs.outline, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(k)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
