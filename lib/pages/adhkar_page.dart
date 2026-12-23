import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/surahs.dart';
import '../services/adhkar_service.dart';

/// الأذكار: الصباح والمساء، النوم، الاستيقاظ، بعد الصلاة وغيرها، مع عدّاد لكل ذكر.
class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  List<DhikrCategory>? _cats;
  bool _busy = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AdhkarService.load();
    if (mounted) setState(() => _cats = c);
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AdhkarService.download();
      await _load();
    } catch (_) {
      _error = 'تعذّر التحميل. تحقق من الاتصال وحاول مجددًا.';
    }
    if (mounted) setState(() => _busy = false);
  }

  static bool _pinned(String n) =>
      n.contains('الصباح') ||
      n.contains('بعد السلام') ||
      n.startsWith('أذكار النوم') ||
      n.startsWith('أذكار الاستيقاظ');

  void _open(DhikrCategory c) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => _DhikrListPage(category: c)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cats = _cats;

    Widget body;
    if (cats == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (cats.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.auto_stories_outlined, size: 56),
              const SizedBox(height: 12),
              Text('أذكار حصن المسلم',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                'تُحمَّل مرة واحدة (نص فقط، حجمه صغير) ثم تعمل بلا إنترنت.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: cs.error)),
                ),
              FilledButton.icon(
                onPressed: _busy ? null : _download,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.download),
                label: Text(_busy ? 'جارٍ التحميل…' : 'تحميل الأذكار'),
              ),
            ],
          ),
        ),
      );
    } else {
      final pinned = cats.where((c) => _pinned(c.name)).toList();
      final q = _query.trim();
      final filtered = q.isEmpty
          ? cats
          : cats.where((c) => c.name.contains(q)).toList();
      body = ListView(
        padding: EdgeInsets.fromLTRB(
            12, 8, 12, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (q.isEmpty && pinned.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('الأكثر استعمالًا',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final c in pinned)
              Card(
                color: cs.primaryContainer,
                child: ListTile(
                  leading: Icon(Icons.wb_twilight, color: cs.primary),
                  title: Text(c.name),
                  subtitle: Text('${toArabicDigits(c.items.length)} ذكر'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _open(c),
                ),
              ),
            const SizedBox(height: 8),
          ],
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'ابحث في الأذكار',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          for (final c in filtered)
            ListTile(
              title: Text(c.name),
              subtitle: Text('${toArabicDigits(c.items.length)} ذكر'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _open(c),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
      body: body,
    );
  }
}

/// أذكار فئة واحدة؛ اضغط على الذكر لتنقص عدّاده حتى يكتمل.
class _DhikrListPage extends StatefulWidget {
  const _DhikrListPage({required this.category});
  final DhikrCategory category;

  @override
  State<_DhikrListPage> createState() => _DhikrListPageState();
}

class _DhikrListPageState extends State<_DhikrListPage> {
  late List<int> _left;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _left = widget.category.items.map((d) => d.count).toList();
  }

  void _tap(int i) {
    if (_left[i] <= 0) return;
    setState(() => _left[i]--);
    if (_left[i] == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = widget.category.items;
    final done = _left.where((n) => n == 0).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.name, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'إعادة العدّادات',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => setState(_reset),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: done / items.length),
        ),
      ),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(
            12, 8, 12, 24 + MediaQuery.paddingOf(context).bottom),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final d = items[i];
          final finished = _left[i] == 0;
          return Card(
            color: finished ? cs.surfaceContainerHighest : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _tap(i),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Opacity(
                  opacity: finished ? 0.55 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        d.text,
                        textAlign: TextAlign.justify,
                        style: const TextStyle(fontSize: 20, height: 1.9),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Chip(
                            avatar: Icon(
                                finished ? Icons.check_circle : Icons.touch_app,
                                size: 18,
                                color: finished ? cs.primary : null),
                            label: Text(finished
                                ? 'تمّ'
                                : 'المتبقي ${toArabicDigits(_left[i])} من ${toArabicDigits(d.count)}'),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'نسخ',
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: d.text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('تم النسخ')));
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
