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

  final PageController _pageController = PageController();
  final Map<int, ScrollController> _pageScrollControllers = {};
  int _currentPageIndex = 0;

  /// مفتاح علامة نهاية كل آية (رقم الآية → مفتاح) للانتقال إلى موضع محدد.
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

  /// أثناء التلاوة آية آية ننتقل للصفحة التي تحتوي الآية ونُبقيها ظاهرة.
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
    }
    _restoreTo(ayah);
  }

  /// يفتح صفحة الآية المطلوبة مباشرة، ثم يمررها إلى الظهور داخل الصفحة عموديًا.
  void _restoreTo(int ayah) {
    _restoring = true;
    final ayahs = AppScope.of(context).repo.ayahs(widget.surah.number);
    if (ayahs == null || ayahs.isEmpty) {
      _restoring = false;
      return;
    }
    final ranges = _pageRanges(ayahs);
    var targetPage = 0;
    for (var i = 0; i < ranges.length; i++) {
      final (start, end) = ranges[i];
      if (ayah - 1 >= start && ayah - 1 < end) {
        targetPage = i;
        break;
      }
    }
    if (_pageController.hasClients) _pageController.jumpToPage(targetPage);
    _currentPageIndex = targetPage;
    void reveal(int attempt) {
      if (!mounted) return;
      final ctx = _keys[ayah]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.15, duration: Duration.zero);
        _restoring = false;
        AppScope.of(context).setLastRead(widget.surah.number, ayah);
      } else if (attempt < 8) {
        WidgetsBinding.instance.addPostFrameCallback((_) => reveal(attempt + 1));
      } else {
        _restoring = false;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => reveal(0));
  }

  /// بعد انتهاء التمرير نحفظ أول آية ظاهرة في الصفحة الحالية.
  void _updateLastRead() {
    final app = AppScope.of(context);
    final ayahs = app.repo.ayahs(widget.surah.number);
    if (ayahs == null) return;
    final ranges = _pageRanges(ayahs);
    if (_currentPageIndex >= ranges.length) return;
    final (start, end) = ranges[_currentPageIndex];
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight + 8;
    for (var a = start + 1; a <= end; a++) {
      final ctx = _keys[a]?.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final dy = box.localToGlobal(Offset.zero).dy;
      if (dy + box.size.height > top) {
        app.setLastRead(widget.surah.number, a);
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
    _pageController.dispose();
    for (final controller in _pageScrollControllers.values) {
      controller.dispose();
    }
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

  /// يقسّم الآيات إلى صفحات المصحف الفعلية، مع الرجوع إلى فقرات القراءة عند
  /// عدم توفر بيانات الصفحات في النص الحالي.
  List<(int, int)> _pageRanges(List<Ayah> ayahs) {
    if (ayahs.isEmpty) return const [];
    if (ayahs.first.page <= 0) return _chunks(ayahs);
    final out = <(int, int)>[];
    var start = 0;
    var page = ayahs.first.page;
    for (var i = 1; i < ayahs.length; i++) {
      if (ayahs[i].page != page) {
        out.add((start, i));
        start = i;
        page = ayahs[i].page;
      }
    }
    out.add((start, ayahs.length));
    return out;
  }

  /// يقسّم النص إلى فقرات عند غياب ترقيم صفحات المصحف.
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

  ScrollController _scrollControllerForPage(int index) =>
      _pageScrollControllers.putIfAbsent(index, ScrollController.new);

  void _openSurah(int number) {
    if (number < 1 || number > allSurahs.length || number == widget.surah.number) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => ReaderPage(surah: allSurahs[number - 1]),
    ));
  }

  void _showSurahPicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          itemCount: allSurahs.length,
          itemBuilder: (ctx, index) {
            final surah = allSurahs[index];
            return ListTile(
              leading: CircleAvatar(child: Text(toArabicDigits(surah.number))),
              title: Text(surah.arabic),
              subtitle: Text('${surah.typeLabel} • ${toArabicDigits(surah.ayahCount)} آية'),
              selected: surah.number == widget.surah.number,
              onTap: () {
                Navigator.pop(ctx);
                _openSurah(surah.number);
              },
            );
          },
        ),
      ),
    );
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
    final pages = ayahs == null ? const <(int, int)>[] : _pageRanges(ayahs);

    return Scaffold(
      backgroundColor: paper ? const Color(0xFFF4ECD8) : null,
      bottomNavigationBar: const MiniPlayer(),
      appBar: AppBar(
        title: InkWell(
          onTap: _showSurahPicker,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(tr('سورة {name}', {'name': s.arabic}),
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: s.typeLabel,
                  child: Icon(
                    s.meccan
                        ? Icons.landscape_outlined
                        : Icons.location_city_outlined,
                    color: Theme.of(context).colorScheme.secondary,
                    size: 19,
                  ),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: tr('السورة السابقة'),
            icon: const Icon(Icons.arrow_back),
            onPressed: s.number > 1 ? () => _openSurah(s.number - 1) : null,
          ),
          IconButton(
            tooltip: tr('السورة التالية'),
            icon: const Icon(Icons.arrow_forward),
            onPressed: s.number < allSurahs.length
                ? () => _openSurah(s.number + 1)
                : null,
          ),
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
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (index) {
                  _lastActivity = DateTime.now();
                  setState(() => _currentPageIndex = index);
                  if (index >= 0 && index < pages.length) {
                    AppScope.of(context).setLastRead(
                        s.number, pages[index].$1 + 1);
                  }
                },
                itemBuilder: (context, index) {
                  final (start, end) = pages[index];
                  final first = ayahs[start];
                  final newJuz = first.juz > 0 &&
                      (start == 0 || ayahs[start - 1].juz != first.juz) &&
                      !(start == 0 && first.juz == 1 && s.number == 1);
                  return ListView(
                    controller: _scrollControllerForPage(index),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (index == 0) _SurahHeader(surah: s),
                      if (newJuz)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 4),
                          child: Center(
                            child: Chip(
                              label: Text(tr('الجزء {n}', {
                                'n': toArabicDigits(first.juz),
                              })),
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
                      if (first.page > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Center(
                            child: Text(
                              tr('صفحة {n}', {'n': toArabicDigits(first.page)}),
                              style: TextStyle(
                                color: cs.outline,
                                fontSize: 12,
                              ),
                            ),
                          ),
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
