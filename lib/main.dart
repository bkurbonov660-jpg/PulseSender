import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/archive_screen.dart';
import 'screens/districts_screen.dart';
import 'screens/ledger_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'state/ledger_store.dart';
import 'theme/hisobly_theme.dart';
import 'widgets/add_debt_sheet.dart';
import 'widgets/hisobly_widgets.dart';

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
          home: _AdaptiveShell(store: store),
        );
      },
    );
  }
}

class _AdaptiveShell extends StatefulWidget {
  final LedgerStore store;

  const _AdaptiveShell({required this.store});

  @override
  State<_AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<_AdaptiveShell> {
  int _index = 0;

  static const _navItems = <({IconData icon, IconData selectedIcon, String label})>[
    (icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book_rounded, label: 'Книга'),
    (icon: Icons.location_on_outlined, selectedIcon: Icons.location_on_rounded, label: 'Районы'),
    (icon: Icons.inventory_2_outlined, selectedIcon: Icons.inventory_2_rounded, label: 'Архив'),
    (icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart_rounded, label: 'Отчёты'),
    (icon: Icons.tune_outlined, selectedIcon: Icons.tune_rounded, label: 'Ещё'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 860;
        final pages = [
          LedgerScreen(store: widget.store, isDesktop: isDesktop),
          DistrictsScreen(store: widget.store, isDesktop: isDesktop),
          ArchiveScreen(store: widget.store),
          StatsScreen(store: widget.store),
          SettingsScreen(store: widget.store),
        ];

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: 210,
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border(right: BorderSide(color: p.hairline)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        child: Row(
                          children: [
                            const HisoblyLogoMark(size: 30),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Hisobly', style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                                  Text(
                                    widget.store.shopName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.inkSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: SizedBox(
                          height: 40,
                          child: FilledButton.icon(
                            onPressed: () => showAddDebtSheet(context, widget.store),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Новый долг'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < _navItems.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          child: Material(
                            color: _index == i ? p.brandSoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(9),
                              onTap: () => setState(() => _index = i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                                child: Row(
                                  children: [
                                    Icon(
                                      _index == i ? _navItems[i].selectedIcon : _navItems[i].icon,
                                      size: 19,
                                      color: _index == i ? p.brand : p.inkSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _navItems[i].label,
                                      style: TextStyle(
                                        color: _index == i ? p.brand : p.ink,
                                        fontSize: 13.5,
                                        fontWeight: _index == i ? FontWeight.w700 : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () => showFullGuideDialog(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              child: Row(
                                children: [
                                  Icon(Icons.help_outline_rounded, size: 19, color: p.inkSecondary),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Инструкция',
                                    style: TextStyle(color: p.inkSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 6, 14, 14),
                        child: Text(
                          '${widget.store.activeDebtorsCount} акт. · ${widget.store.closedCustomersCount} арх.',
                          style: TextStyle(color: p.inkTertiary, fontSize: 11, fontFeatures: HisoblyTheme.tabular),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: IndexedStack(index: _index, children: pages)),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(index: _index, children: pages),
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
              height: 58,
              elevation: 0,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final item in _navItems)
                  NavigationDestination(
                    icon: Icon(item.icon, size: 21, color: p.inkSecondary),
                    selectedIcon: Icon(item.selectedIcon, size: 21, color: p.brand),
                    label: item.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
