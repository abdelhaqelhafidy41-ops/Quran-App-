import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/quran_repository.dart';
import 'data/surahs.dart';
import 'l10n/l10n.dart';
import 'pages/audio_page.dart';
import 'pages/hijri_page.dart';
import 'pages/more_page.dart';
import 'pages/prayer_page.dart';
import 'pages/qibla_page.dart';
import 'pages/reader_page.dart';
import 'pages/stats_page.dart';
import 'pages/wird_page.dart';
import 'services/app_service.dart';
import 'pages/sections_page.dart';
import 'pages/surah_list_page.dart';
import 'state/app_state.dart';
import 'widgets/mini_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // رسم التطبيق خلف شريطي الحالة والتنقل (الوضع الافتراضي في أندرويد ١٥+).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final repo = QuranRepository();
  await repo.load();
  final state = AppState(repo);
  await state.load();
  runApp(QuranApp(state: state));
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key, required this.state});

  final AppState state;

  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF145B45),
      brightness: b,
      surface: dark ? const Color(0xFF17231D) : const Color(0xFFFFFCF5),
    );
    const gold = Color(0xFFD6B66D);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF101813) : const Color(0xFFF6F4EC),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF17231D) : const Color(0xFFFFFCF5),
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: scheme.primary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? scheme.surfaceContainerHighest : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant.withOpacity(.45)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withOpacity(.4),
        thickness: .6,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minLeadingWidth: 42,
        iconColor: scheme.primary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: gold.withOpacity(.22),
        elevation: 0,
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? gold : Colors.white70,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? gold : Colors.white70,
            size: selected ? 23 : 21,
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          // تغيّر اللغة يعيد بناء التطبيق كله ليتبدّل كل نص مترجم.
          key: ValueKey(state.lang),
          title: tr('القرآن الكريم'),
          locale: Locale(state.lang),
          supportedLocales: const [Locale('ar'), Locale('en'), Locale('fr')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: state.themeMode,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            // شريط تنقل شفاف بأيقونات تتبع المظهر (فاتح/داكن).
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarContrastEnforced: false,
                systemNavigationBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
              ),
              child: Directionality(textDirection: L10n.dir, child: child!),
            );
          },
          home: const HomeShell(),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  bool _handlingWidgetAction = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openWidgetAction());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _openWidgetAction();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _openWidgetAction() async {
    if (_handlingWidgetAction) return;
    _handlingWidgetAction = true;
    try {
      final action = await AppService.consumeWidgetAction();
      if (!mounted || action == null) return;
      final target = action['target'];
      final app = AppScope.of(context);
      Widget? page;
      switch (target) {
        case 'prayer':
        case 'today':
          page = const PrayerPage();
          break;
        case 'wird':
          page = const WirdPage();
          break;
        case 'last':
          final s = app.lastSurah ?? 1;
          final a = app.lastAyah ?? 1;
          if (s >= 1 && s <= allSurahs.length) {
            page = ReaderPage(surah: allSurahs[s - 1], initialAyah: a);
          }
          break;
        case 'stats':
          page = const StatsPage();
          break;
        case 'hijri':
          page = const HijriPage();
          break;
        case 'ayah':
          final verse = app.ayahOfDay(DateTime.now());
          if (verse != null && verse.surah >= 1 && verse.surah <= allSurahs.length) {
            page = ReaderPage(
              surah: allSurahs[verse.surah - 1],
              initialAyah: verse.ayah,
            );
          }
          break;
      }
      if (mounted && page != null) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => page!),
        );
      }
    } finally {
      _handlingWidgetAction = false;
    }
  }

  static const _pages = <Widget>[
    SurahListPage(),
    SectionsPage(),
    AudioPage(),
    QiblaPage(),
    MorePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  // البوصلة لا تُبنى إلا عند فتحها لتوفير البطارية.
                  (i == 3 && _tab != 3) ? const SizedBox.shrink() : _pages[i],
              ],
            ),
          ),
          const MiniPlayer(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
              color: const Color(0xFFD6B66D).withOpacity(.72), width: .8),
          boxShadow: [
            BoxShadow(
              color: cs.primary.withOpacity(.22),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book),
                  label: tr('السور')),
              NavigationDestination(
                  icon: const Icon(Icons.view_list_outlined),
                  selectedIcon: const Icon(Icons.view_list),
                  label: tr('الأقسام')),
              NavigationDestination(
                  icon: const Icon(Icons.headphones_outlined),
                  selectedIcon: const Icon(Icons.headphones),
                  label: tr('التلاوة')),
              NavigationDestination(
                  icon: const Icon(Icons.explore_outlined),
                  selectedIcon: const Icon(Icons.explore),
                  label: tr('القبلة')),
              NavigationDestination(
                  icon: const Icon(Icons.more_horiz),
                  selectedIcon: const Icon(Icons.more_horiz),
                  label: tr('المزيد')),
            ],
          ),
        ),
      ),
    );
  }
}
