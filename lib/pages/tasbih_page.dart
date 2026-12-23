import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const _adhkar = <String>[
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'لَا إِلَٰهَ إِلَّا اللَّهُ',
    'أَسْتَغْفِرُ اللَّهَ',
  ];
  static const _targets = <int>[33, 100, 1000];

  int _index = 0;
  int _count = 0;
  int _total = 0;
  int _targetIdx = 0;

  int get _target => _targets[_targetIdx];

  void _tap() {
    HapticFeedback.selectionClick();
    setState(() {
      _count++;
      _total++;
      if (_count >= _target) {
        HapticFeedback.heavyImpact();
        _count = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('المسبحة')),
        actions: [
          IconButton(
            tooltip: tr('تصفير'),
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _count = 0;
              _total = 0;
            }),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _adhkar.length; i++)
                  ChoiceChip(
                    label: Text(_adhkar[i]),
                    selected: _index == i,
                    onSelected: (_) => setState(() {
                      _index = i;
                      _count = 0;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                for (var i = 0; i < _targets.length; i++)
                  ButtonSegment(
                      value: i, label: Text(toArabicDigits(_targets[i]))),
              ],
              selected: {_targetIdx},
              onSelectionChanged: (s) => setState(() {
                _targetIdx = s.first;
                _count = 0;
              }),
            ),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _tap,
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.primaryContainer,
                      border: Border.all(color: cs.primary, width: 4),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _adhkar[_index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 24, color: cs.onPrimaryContainer),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          toArabicDigits(_count),
                          style: TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.bold,
                              color: cs.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Text('${tr('الإجمالي:')} ${toArabicDigits(_total)}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
          ],
        ),
      ),
      ),
    );
  }
}
