import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/archive_screen.dart';
import 'screens/ledger_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'state/ledger_store.dart';
import 'theme/hisobly_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ru_RU', null);
  final store = LedgerStore();
  await store.init();
  runApp(HisoblyApp(store: store));
}

class HisoblyApp extends StatelessWidget {
  final LedgerStore store;

  const HisoblyApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Hisobly',
          debugShowCheckedModeBanner: false,
          themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: HisoblyTheme.build(dark: false),
          darkTheme: HisoblyTheme.build(dark: true),
          home: _MainShell(store: store),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  final LedgerStore store;

  const _MainShell({required this.store});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          LedgerScreen(store: widget.store),
          ArchiveScreen(store: widget.store),
          StatsScreen(store: widget.store),
          SettingsScreen(store: widget.store),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: p.surface,
          indicatorColor: p.brandSoft,
          height: 68,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined, color: p.inkSecondary),
              selectedIcon: Icon(Icons.menu_book_rounded, color: p.brand),
              label: 'Книга',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined, color: p.inkSecondary),
              selectedIcon: Icon(Icons.inventory_2_rounded, color: p.brand),
              label: 'Архив',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined, color: p.inkSecondary),
              selectedIcon: Icon(Icons.bar_chart_rounded, color: p.brand),
              label: 'Отчёты',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined, color: p.inkSecondary),
              selectedIcon: Icon(Icons.tune_rounded, color: p.brand),
              label: 'Настройки',
            ),
          ],
        ),
      ),
    );
  }
}
