import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/quran_repository.dart';
import 'l10n/l10n.dart';
import 'pages/audio_page.dart';
import 'pages/more_page.dart';
import 'pages/qibla_page.dart';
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

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B6B50),
          brightness: b,
        ),
      );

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

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = <Widget>[
    SurahListPage(),
    SectionsPage(),
    AudioPage(),
    QiblaPage(),
    MorePage(),
  ];

  @override
  Widget build(BuildContext context) {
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
      bottomNavigationBar: NavigationBar(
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
    );
  }
}
