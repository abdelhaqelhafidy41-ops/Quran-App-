import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/audio_controller.dart';
import '../data/quran_repository.dart';
import '../data/surahs.dart';
import '../data/tafsir_edition.dart';
import '../l10n/l10n.dart';
import '../services/app_service.dart';
import '../state/app_state.dart';
import '../widgets/download_card.dart';
import '../widgets/mini_player.dart';

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.surah, this.initialAyah});

  final Surah surah;
  final int? initialAyah;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver {
  /// أقصى خمول (بلا لمس ولا تمرير) يُحتسب بعده الوقت قراءة.
  static const _idleLimit = Duration(minutes: 5);
  static const _tick = Duration(seconds: 15);

  Timer? _readTimer;
  DateTime _lastActivity = DateTime.now();
  bool _foreground = true;
  AppState? _appState;
  /// أقصى عدد حروف في الفقرة الواحدة. الآيات تتتابع في سطر واحد كالمصحف؛ نقسم
  /// السورة الطويلة إلى فقرات كبيرة فقط ليبقى التمرير سلسًا (يُبنى المرئي منها فقط).
  static const _chunkChars = 2500;

  final ScrollController _controller = ScrollController();

  /// مفتاح علامة نهاية كل آية (رقم الآية → مفتاح). نستعملها لمعرفة موضع الآية
  /// داخل الفقرة المتصلة: بداية الآية N هي نهاية الآية N-1.
  final Map<int, GlobalKey> _keys = {};
  bool _restoring = false;
  AudioController? _audio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _readTimer = Timer.periodic(_tick, (_) {
      if (!_foreground) return;
      if (DateTime.now().difference(_lastActivity) > _idleLimit) return;
      _appState?.addReadingSeconds(_tick.inSeconds);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _appState = AppScope.of(context);
      if (_appState!.keepAwake) AppService.keepScreenOn(true);
      _audio = AppScope.of(context).audio..ayahCursor.addListener(_onCursor);
      final a = widget.initialAyah;
      if (a == null || a <= 1) {
        AppScope.of(context).setLastRead(widget.surah.number, 1);
      } else {
        _restoreTo(a);
      }
    });
  }

  /// أثناء التلاوة آية آية: نُبقي الآية الجارية ظاهرة. إن كانت ظاهرة أصلًا في
  /// النصف العلوي لا نحرّك الشاشة؛ وإن لم تُبنَ بعد (فقرة بعيدة) ننتقل إليها.
  void _onCursor() {
    final c = _audio?.ayahCursor.value;
    if (!mounted || c == null || c ~/ 1000 != widget.surah.number || _restoring) {
      return;
    }
    final ayah = c % 1000;
    final ctx = _keys[ayah]?.currentContext;
    if (ctx != null) {
      final box = ctx.findRenderObject();
      if (box is RenderBox && box.attached) {
        final dy = box.localToGlobal(Offset.zero).dy;
        final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
        if (dy > top && dy < MediaQuery.sizeOf(context).height * 0.7) return;
      }
      Scrollable.ensureVisible(ctx,
          alignment: 0.3,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut);
    } else if (ayah > 1) {
      _restoreTo(ayah);
    }
  }

  /// ينتقل إلى الآية المطلوبة. نقدّر الموضع بنسبة الحروف السابقة لها، ثم نقترب
  /// تدريجيًا (للأعلى أو الأسفل) حتى تُبنى علامة الآية السابقة فنثبّتها بـ ensureVisible.
  void _restoreTo(int ayah) {
    _restoring = true;
    final ayahs = AppScope.of(context).repo.ayahs(widget.surah.number);
    var fraction = 0.0;
    if (ayahs != null && ayahs.isNotEmpty) {
      var before = 0, total = 0;
      for (var i = 0; i < ayahs.length; i++) {
        final n = ayahs[i].text.length + 4;
        if (i < ayah - 1) before += n;
        total += n;
      }
      fraction = before / total;
    }
    final anchor = ayah - 1;

    void attempt(int n) {
      if (!mounted) return;
      final ctx = _keys[anchor]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.05, duration: Duration.zero);
        _restoring = false;
        AppScope.of(context).setLastRead(widget.surah.number, ayah);
        return;
      }
      if (n >= 30 || !_controller.hasClients) {
        _restoring = false;
        return;
      }
      final pos = _controller.position;
      double target;
      if (n == 0) {
        target = fraction * pos.maxScrollExtent;
      } else {
        // أصغر آية مبنية الآن تحدّد الاتجاه: إن كانت بعد الهدف نصعد، وإلا ننزل.
        int? lowest;
        for (final e in _keys.entries) {
          if (e.value.currentContext == null) continue;
          if (lowest == null || e.key < lowest) lowest = e.key;
        }
        final up = lowest != null && lowest > anchor;
        target = _controller.offset +
            (up ? -1 : 1) * pos.viewportDimension * 0.8;
      }
      _controller.jumpTo(target.clamp(0.0, pos.maxScrollExtent).toDouble());
      WidgetsBinding.instance.addPostFrameCallback((_) => attempt(n + 1));
    }

    attempt(0);
  }

  /// بعد توقف التمرير: نحفظ أول آية ظاهرة كآخر موضع قراءة.
  void _updateLastRead() {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight + 8;
    final ayahs = _keys.keys.toList()..sort();
    for (final a in ayahs) {
      final ctx = _keys[a]?.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final dy = box.localToGlobal(Offset.zero).dy;
      if (dy + box.size.height > top) {
        AppScope.of(context).setLastRead(widget.surah.number, a);
        return;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _lastActivity = DateTime.now();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _readTimer?.cancel();
    AppService.keepScreenOn(false);
    _audio?.ayahCursor.removeListener(_onCursor);
    _controller.dispose();
    super.dispose();
  }

  void _showTafsir(AppState app, int ayah, String text) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.35,
        maxChildSize: 0.95,
        builder: (ctx, scroll) {
          final cs = Theme.of(ctx).colorScheme;
          final tafsir = app.repo.tafsir(widget.surah.number, ayah);
          return ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(
                20, 0, 20, 32 + MediaQuery.paddingOf(ctx).bottom),
            children: [
              Text(
                tr('سورة {surah} • الآية {n}', {
                  'surah': widget.surah.arabic,
                  'n': toArabicDigits(ayah),
                }),
                style: TextStyle(
                    color: cs.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                      fontFamily: app.quranFont,
                      fontSize: app.fontSize * 0.85,
                      height: 2)),
              const Divider(height: 32),
              if (tafsir == null) ...[
                Text(tr('التفسير غير محمّل بعد.')),
                const DownloadCard(),
              ] else ...[
                Text(tafsirEditionById(app.tafsirId).name,
                    style: Theme.of(ctx).textTheme.titleSmall),
                const SizedBox(height: 8),
                SelectableText(
                  tafsir,
                  textAlign: TextAlign.justify,
                  style: const TextStyle(fontSize: 20, height: 1.9),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openAyahSheet(AppState app, int ayah, String text) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(tr('التفسير')),
              onTap: () {
                Navigator.pop(ctx);
                _showTafsir(app, ayah, text);
              },
            ),
            ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: Text(tr('استماع من هذه الآية')),
              subtitle: app.audio.reciter.hasAyahMode
                  ? null
                  : const Text(
                      'غير متاح لقارئك الحالي. اختر قارئًا له تلاوة آية آية'),
              enabled: app.audio.reciter.hasAyahMode,
              onTap: () {
                Navigator.pop(ctx);
                app.audio.playAyahs(widget.surah.number, ayah);
              },
            ),
            ListTile(
              leading: Icon(app.isBookmarked(widget.surah.number, ayah)
                  ? Icons.bookmark_remove
                  : Icons.bookmark_add_outlined),
              title: Text(app.isBookmarked(widget.surah.number, ayah)
                  ? 'إزالة العلامة'
                  : 'إضافة علامة'),
              onTap: () {
                app.toggleBookmark(widget.surah.number, ayah);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: Text(tr('نسخ الآية')),
              onTap: () {
                Clipboard.setData(ClipboardData(
                    text:
                        '$text ﴿${toArabicDigits(ayah)}﴾ — سورة ${widget.surah.arabic}'));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr('تم نسخ الآية'))));
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(tr('تعيين كآخر موضع قراءة')),
              onTap: () {
                app.setLastRead(widget.surah.number, ayah);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// يقسّم الآيات إلى فقرات متصلة: فقرة جديدة عند بداية جزء جديد (حيث نعرض شارة
  /// الجزء) أو عند بلوغ [_chunkChars]. كل عنصر (بداية، نهاية) بفهرس صفري.
  List<(int, int)> _chunks(List<Ayah> ayahs) {
    final out = <(int, int)>[];
    var start = 0;
    var chars = 0;
    for (var i = 0; i < ayahs.length; i++) {
      final a = ayahs[i];
      final juzBreak = i > start && a.juz > 0 && ayahs[i - 1].juz != a.juz;
      if (i > start && (juzBreak || chars >= _chunkChars)) {
        out.add((start, i));
        start = i;
        chars = 0;
      }
      chars += a.text.length + 4;
    }
    if (start < ayahs.length) out.add((start, ayahs.length));
    return out;
  }

  /// ضبط التلاوة آية آية: تكرار كل آية، وبيان من يدعمها من القرّاء.
  void _openAyahAudioSheet(AppState app) {
    final audio = app.audio;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListenableBuilder(
          listenable: audio,
          builder: (ctx, _) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('التلاوة آية آية'),
                    style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  tr(audio.reciter.hasAyahMode
                      ? 'اضغط على أي آية ثم «استماع من هذه الآية». تُميَّز الآية الجارية وتُكرَّر بحسب اختيارك.'
                      : 'قارئك الحالي ({reciter}) لا يتوفر له تسجيل آية آية. اختر العفاسي أو الحصري أو المنشاوي أو عبدالباسط أو الطبلاوي.',
                      {'reciter': audio.reciter.name}),
                  style: TextStyle(color: Theme.of(ctx).colorScheme.outline),
                ),
                const SizedBox(height: 12),
                Text(tr('تكرار كل آية')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in const [1, 2, 3, 5, 10, 0])
                      ChoiceChip(
                        label: Text(n == 0 ? tr('بلا نهاية') : '${toArabicDigits(n)}×'),
                        selected: audio.repeatCount == n,
                        onSelected: (_) => audio.setRepeatCount(n),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'التسجيلات من everyayah.com',
                  style: TextStyle(
                      fontSize: 11, color: Theme.of(ctx).colorScheme.outline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = widget.surah;
    final ayahs = app.repo.ayahs(s.number);
    final cs = Theme.of(context).colorScheme;
    final paper = app.sepia && Theme.of(context).brightness == Brightness.light;
    final textColor = paper ? const Color(0xFF3B2F1E) : cs.onSurface;
    final chunks = ayahs == null ? const <(int, int)>[] : _chunks(ayahs);

    return Scaffold(
      backgroundColor: paper ? const Color(0xFFF4ECD8) : null,
      bottomNavigationBar: const MiniPlayer(),
      appBar: AppBar(
        title: Text(tr('سورة {name}', {'name': s.arabic})),
        actions: [
          ListenableBuilder(
            listenable: app.audio,
            builder: (context, _) {
              final isThis = app.audio.currentSurah == s.number;
              return IconButton(
                tooltip: 'استماع إلى السورة',
                icon: Icon(isThis && app.audio.playing
                    ? Icons.pause_circle_outline
                    : Icons.headphones),
                onPressed: () =>
                    isThis ? app.audio.toggle() : app.audio.play(s.number),
              );
            },
          ),
          IconButton(
            tooltip: 'التلاوة آية آية والتكرار',
            icon: const Icon(Icons.repeat),
            onPressed: () => _openAyahAudioSheet(app),
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => app.setFontSize(app.fontSize - 2),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: () => app.setFontSize(app.fontSize + 2),
          ),
        ],
      ),
      body: ayahs == null
          ? _MissingText(surah: s)
          : NotificationListener<ScrollNotification>(
              onNotification: (n) {
                _lastActivity = DateTime.now();
                if (n is ScrollEndNotification && !_restoring) _updateLastRead();
                return false;
              },
              child: ListView.builder(
                controller: _controller,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: chunks.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) return _SurahHeader(surah: s);
                  final (start, end) = chunks[i - 1];
                  final first = ayahs[start];
                  final newJuz = first.juz > 0 &&
                      (start == 0 || ayahs[start - 1].juz != first.juz) &&
                      !(start == 0 && first.juz == 1 && s.number == 1);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (newJuz)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 4),
                          child: Center(
                            child: Chip(
                              label: Text(tr('الجزء {n}', {'n': toArabicDigits(first.juz)})),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                      _AyahFlow(
                        app: app,
                        surahNumber: s.number,
                        ayahs: ayahs.sublist(start, end),
                        firstNumber: start + 1,
                        keys: _keys,
                        textColor: textColor,
                        onTap: (n, text) => _openAyahSheet(app, n, text),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }
}

/// فقرة متصلة من الآيات: كل آية تتبعها علامة رقمها في السطر نفسه، والنص يلتفّ
/// ويُضبط على عرض الشاشة كالمصحف. النقر على أي آية (أو علامتها) يفتح قائمتها.
class _AyahFlow extends StatefulWidget {
  const _AyahFlow({
    required this.app,
    required this.surahNumber,
    required this.ayahs,
    required this.firstNumber,
    required this.keys,
    required this.textColor,
    required this.onTap,
  });

  final AppState app;
  final int surahNumber;
  final List<Ayah> ayahs;

  /// رقم أول آية في هذه الفقرة (يبدأ من ١).
  final int firstNumber;
  final Map<int, GlobalKey> keys;
  final Color textColor;
  final void Function(int ayah, String text) onTap;

  @override
  State<_AyahFlow> createState() => _AyahFlowState();
}

class _AyahFlowState extends State<_AyahFlow> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // يُعاد بناء الفقرة عند انتقال الآية المتلوّة فقط (وليس مع كل ثانية تشغيل).
    return ValueListenableBuilder<int?>(
      valueListenable: widget.app.audio.ayahCursor,
      builder: (context, cursor, _) => _buildText(context, cursor),
    );
  }

  Widget _buildText(BuildContext context, int? cursor) {
    final app = widget.app;
    final playing =
        cursor != null && cursor ~/ 1000 == widget.surahNumber ? cursor % 1000 : null;
    final cs = Theme.of(context).colorScheme;
    _disposeRecognizers();

    final spans = <InlineSpan>[];
    for (var k = 0; k < widget.ayahs.length; k++) {
      final a = widget.ayahs[k];
      final n = widget.firstNumber + k;
      final marked = app.isBookmarked(widget.surahNumber, n);
      final rec = TapGestureRecognizer()
        ..onTap = () => widget.onTap(n, a.text);
      _recognizers.add(rec);

      spans.add(TextSpan(
        text: app.hideTashkeel ? stripDiacritics(a.text) : a.text,
        recognizer: rec,
        style: n == playing
            ? TextStyle(backgroundColor: cs.tertiaryContainer)
            : marked
                ? TextStyle(
                    backgroundColor: cs.primaryContainer.withValues(alpha: 0.6))
                : null,
      ));
      spans.add(const TextSpan(text: ' '));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: KeyedSubtree(
          key: widget.keys.putIfAbsent(n, GlobalKey.new),
          child: GestureDetector(
            onTap: () => widget.onTap(n, a.text),
            child: _AyahBadge(number: n),
          ),
        ),
      ));
      if (a.sajda) {
        spans.add(TextSpan(
            text: ' ۩', style: TextStyle(color: cs.primary)));
      }
      spans.add(const TextSpan(text: ' '));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: app.fontSize,
          fontFamily: app.quranFont,
          height: app.lineHeight,
          color: widget.textColor,
        ),
      ),
    );
  }
}

class _AyahBadge extends StatelessWidget {
  const _AyahBadge({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: cs.primary, width: 1.5),
      ),
      child: Text(
        toArabicDigits(number),
        style: TextStyle(
            fontSize: 14, color: cs.primary, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surah});
  final Surah surah;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final showBasmala = surah.number != 1 && surah.number != 9;
    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8, bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.primary.withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              Text(tr('سورة {name}', {'name': surah.arabic}),
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: cs.onPrimaryContainer)),
              const SizedBox(height: 4),
              Text(
                '${surah.typeLabel} • ${toArabicDigits(surah.ayahCount)} آية',
                style: TextStyle(color: cs.onPrimaryContainer),
              ),
            ],
          ),
        ),
        if (showBasmala)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              basmala,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppScope.of(context).quranFont,
                  fontSize: 26, height: 2, color: cs.onSurface),
            ),
          ),
      ],
    );
  }
}

class _MissingText extends StatelessWidget {
  const _MissingText({required this.surah});
  final Surah surah;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_outlined, size: 56),
            const SizedBox(height: 16),
            Text(tr('نص سورة {name} غير مضمّن بعد', {'name': surah.arabic}),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(tr('نزّل المصحف الكامل ليظهر نص هذه السورة.'),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const DownloadCard(),
          ],
        ),
      ),
    );
  }
}
