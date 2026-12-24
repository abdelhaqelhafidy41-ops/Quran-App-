import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/surahs.dart';
import '../l10n/l10n.dart';

class _TasbihEntry {
  const _TasbihEntry({
    required this.id,
    required this.text,
    this.custom = false,
  });

  final String id;
  final String text;
  final bool custom;

  Map<String, Object> toJson() => {'id': id, 'text': text};

  static _TasbihEntry? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final text = value['text'];
    if (id is! String || text is! String || id.isEmpty || text.trim().isEmpty) {
      return null;
    }
    return _TasbihEntry(id: id, text: text.trim(), custom: true);
  }
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  static const _builtIn = <_TasbihEntry>[
    _TasbihEntry(id: 'subhanallah', text: 'سُبْحَانَ اللَّهِ'),
    _TasbihEntry(id: 'alhamdulillah', text: 'الْحَمْدُ لِلَّهِ'),
    _TasbihEntry(id: 'allahuakbar', text: 'اللَّهُ أَكْبَرُ'),
    _TasbihEntry(id: 'tahlil', text: 'لَا إِلَٰهَ إِلَّا اللَّهُ'),
    _TasbihEntry(id: 'istighfar', text: 'أَسْتَغْفِرُ اللَّهَ'),
  ];
  static const _presets = <int>[33, 100, 1000];
  static const _customKey = 'tasbihCustomDhikr';
  static const _favoritesKey = 'tasbihFavoriteIds';
  static const _targetsKey = 'tasbihTargets';
  static const _selectedKey = 'tasbihSelectedId';

  final List<_TasbihEntry> _custom = [];
  final Set<String> _favorites = {};
  final Map<String, int> _targets = {};
  String _selectedId = 'subhanallah';
  int _count = 0;
  int _total = 0;

  String _t(String ar, String en, String fr) => L10n.formatDigits(switch (L10n.lang) {
        'en' => en,
        'fr' => fr,
        _ => ar,
      });

  List<_TasbihEntry> get _entries => [..._builtIn, ..._custom];

  _TasbihEntry get _current => _entries.firstWhere(
        (entry) => entry.id == _selectedId,
        orElse: () => _builtIn.first,
      );

  int get _target => _targets[_current.id] ?? 33;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final decoded = prefs.getString(_customKey);
      final custom = decoded == null
          ? <_TasbihEntry>[]
          : (jsonDecode(decoded) as List)
              .map(_TasbihEntry.fromJson)
              .whereType<_TasbihEntry>()
              .toList();
      final rawTargets = prefs.getString(_targetsKey);
      final targets = <String, int>{};
      if (rawTargets != null) {
        final map = jsonDecode(rawTargets);
        if (map is Map) {
          for (final entry in map.entries) {
            final value = entry.value;
            if (entry.key is String && value is int && value > 0) {
              targets[entry.key as String] = value;
            }
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _custom
          ..clear()
          ..addAll(custom);
        _favorites
          ..clear()
          ..addAll(prefs.getStringList(_favoritesKey) ?? const []);
        _targets
          ..clear()
          ..addAll(targets);
        final savedId = prefs.getString(_selectedKey);
        if (savedId != null && [..._builtIn, ...custom].any((e) => e.id == savedId)) {
          _selectedId = savedId;
        }
      });
    } catch (_) {
      // تبقى المسبحة جاهزة بالأذكار الافتراضية إن تعذّر تحميل التفضيلات.
    }
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customKey,
      jsonEncode(_custom.map((entry) => entry.toJson()).toList()),
    );
    await prefs.setStringList(_favoritesKey, _favorites.toList());
    await prefs.setString(_targetsKey, jsonEncode(_targets));
    await prefs.setString(_selectedKey, _selectedId);
  }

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

  void _select(String id) {
    if (id == _selectedId) return;
    setState(() {
      _selectedId = id;
      _count = 0;
    });
    _savePreferences();
  }

  Future<void> _toggleFavorite(String id) async {
    setState(() {
      if (!_favorites.add(id)) _favorites.remove(id);
    });
    await _savePreferences();
  }

  Future<void> _setTarget(int value) async {
    setState(() {
      _targets[_current.id] = value;
      _count = 0;
    });
    await _savePreferences();
  }

  Future<void> _customizeTarget() async {
    final controller = TextEditingController(text: '$_target');
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t('تخصيص العدد', 'Set a custom count', 'Personnaliser le nombre')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: _t('العدد المطلوب', 'Target count', 'Nombre cible'),
            helperText: _t('أدخل عددًا أكبر من صفر', 'Enter a number greater than zero', 'Saisissez un nombre supérieur à zéro'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_t('إلغاء', 'Cancel', 'Annuler')),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(controller.text.trim());
              if (n != null && n > 0 && n <= 1000000) {
                Navigator.pop(dialogContext, n);
              }
            },
            child: Text(_t('حفظ', 'Save', 'Enregistrer')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) await _setTarget(value);
  }

  Future<void> _addDhikr() async {
    final textController = TextEditingController();
    final targetController = TextEditingController(text: '33');
    var favorite = true;
    final result = await showDialog<Map<String, Object>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(_t('إضافة ذكر', 'Add a dhikr', 'Ajouter un dhikr')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: textController,
                  autofocus: true,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: _t('الذكر', 'Dhikr', 'Dhikr'),
                    hintText: _t('اكتب الذكر الذي تريد تكراره', 'Enter the text to repeat', 'Saisissez le texte à répéter'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: targetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _t('العدد المستهدف', 'Target count', 'Nombre cible'),
                  ),
                ),
                const SizedBox(height: 4),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: favorite,
                  title: Text(_t('إضافة إلى المفضلة', 'Add to favorites', 'Ajouter aux favoris')),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) => setDialogState(() => favorite = value ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_t('إلغاء', 'Cancel', 'Annuler')),
            ),
            FilledButton(
              onPressed: () {
                final text = textController.text.trim();
                final target = int.tryParse(targetController.text.trim());
                if (text.isEmpty || target == null || target < 1 || target > 1000000) return;
                Navigator.pop(dialogContext, {
                  'text': text,
                  'target': target,
                  'favorite': favorite,
                });
              },
              child: Text(_t('إضافة', 'Add', 'Ajouter')),
            ),
          ],
        ),
      ),
    );
    textController.dispose();
    targetController.dispose();
    if (result == null) return;

    final id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    final entry = _TasbihEntry(
      id: id,
      text: result['text']! as String,
      custom: true,
    );
    setState(() {
      _custom.add(entry);
      _selectedId = id;
      _targets[id] = result['target']! as int;
      if (result['favorite']! as bool) _favorites.add(id);
      _count = 0;
    });
    await _savePreferences();
  }

  Future<void> _chooseDhikr() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(12, 0, 12, 20 + MediaQuery.paddingOf(context).bottom),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              child: Text(_t('اختر الذكر', 'Choose a dhikr', 'Choisir un dhikr'),
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final entry in _entries)
              Card(
                elevation: 0,
                color: entry.id == _selectedId
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerLow,
                child: ListTile(
                  leading: Icon(
                    _favorites.contains(entry.id) ? Icons.star_rounded : Icons.circle_outlined,
                    color: _favorites.contains(entry.id)
                        ? const Color(0xFFD6A63D)
                        : Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(entry.text, textDirection: TextDirection.rtl),
                  subtitle: entry.custom
                      ? Text(_t('ذكر مخصص', 'Custom dhikr', 'Dhikr personnalisé'))
                      : null,
                  trailing: entry.id == _selectedId
                      ? const Icon(Icons.check_circle_rounded)
                      : null,
                  onTap: () => Navigator.pop(sheetContext, entry.id),
                ),
              ),
          ],
        ),
      ),
    );
    if (id != null) _select(id);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = _current;
    final favorites = _entries.where((entry) => _favorites.contains(entry.id)).toList();
    final progress = (_count / _target).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('المسبحة', 'Tasbih', 'Tasbih')),
        actions: [
          IconButton(
            tooltip: _t('إضافة ذكر', 'Add a dhikr', 'Ajouter un dhikr'),
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _addDhikr,
          ),
          IconButton(
            tooltip: _t('تصفير', 'Reset', 'Réinitialiser'),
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              elevation: 0,
              color: cs.surfaceContainerLow,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                onTap: _chooseDhikr,
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(15)),
                  child: Icon(Icons.auto_awesome_rounded, color: cs.onPrimaryContainer),
                ),
                title: Text(_t('الذكر المختار', 'Selected dhikr', 'Dhikr choisi')),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(current.text, textDirection: TextDirection.rtl,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _favorites.contains(current.id)
                          ? _t('إزالة من المفضلة', 'Remove from favorites', 'Retirer des favoris')
                          : _t('إضافة إلى المفضلة', 'Add to favorites', 'Ajouter aux favoris'),
                      icon: Icon(
                        _favorites.contains(current.id) ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: _favorites.contains(current.id) ? const Color(0xFFD6A63D) : cs.outline,
                      ),
                      onPressed: () => _toggleFavorite(current.id),
                    ),
                    Icon(Icons.expand_more_rounded, color: cs.primary),
                  ],
                ),
              ),
            ),
            if (favorites.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(_t('الأذكار المفضلة', 'Favorite adhkar', 'Adhkar favoris'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in favorites)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          avatar: const Icon(Icons.star_rounded, size: 17, color: Color(0xFFD6A63D)),
                          label: Text(entry.text, textDirection: TextDirection.rtl),
                          selected: entry.id == _selectedId,
                          onSelected: (_) => _select(entry.id),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(_t('العدد المستهدف', 'Target count', 'Nombre cible'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                ),
                Text(_t('لكل ذكر', 'Per dhikr', 'Par dhikr'),
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final target in _presets)
                  ChoiceChip(
                    label: Text(toArabicDigits(target)),
                    selected: _target == target,
                    onSelected: (_) => _setTarget(target),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(_t('تخصيص: ${toArabicDigits(_target)}', 'Custom: ${toArabicDigits(_target)}', 'Personnalisé : ${toArabicDigits(_target)}')),
                  onPressed: _customizeTarget,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 252,
                height: 252,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 252,
                      height: 252,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: cs.surfaceContainerHighest,
                        color: cs.primary,
                      ),
                    ),
                    GestureDetector(
                      onTap: _tap,
                      child: Container(
                        width: 226,
                        height: 226,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cs.primaryContainer,
                          border: Border.all(color: cs.primary.withValues(alpha: 0.35), width: 2),
                          boxShadow: [
                            BoxShadow(color: cs.primary.withValues(alpha: 0.12), blurRadius: 18, spreadRadius: 2),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Text(current.text,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 19, color: cs.onPrimaryContainer, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(toArabicDigits(_count),
                              style: TextStyle(fontSize: 64, height: 1.05, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer),
                            ),
                            Text(
                              _t('من ${toArabicDigits(_target)}', 'of ${toArabicDigits(_target)}', 'sur ${toArabicDigits(_target)}'),
                              style: TextStyle(color: cs.onPrimaryContainer.withValues(alpha: 0.8)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(_t('اضغط على الدائرة للتسبيح', 'Tap the circle to count', 'Touchez le cercle pour compter'),
                  style: TextStyle(color: cs.onSurfaceVariant)),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text('${_t('الإجمالي:', 'Total:', 'Total :')} ${toArabicDigits(_total)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
