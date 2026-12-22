import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/hisobly_widgets.dart';

class SettingsScreen extends StatelessWidget {
  final LedgerStore store;

  const SettingsScreen({super.key, required this.store});

  Future<void> _editShopName(BuildContext context) async {
    final ctrl = TextEditingController(text: store.shopName);
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Магазин'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'Название')),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: const Text('Отмена')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.palette.brand),
            onPressed: () async {
              await store.setShopName(ctrl.text);
              if (d.mounted) Navigator.of(d).pop();
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _pickCurrency(BuildContext context) async {
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 420),
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: Text('Валюта', style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            ...CurrencyOption.values.map((c) {
              final sel = store.currency == c;
              return ListTile(
                dense: true,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                tileColor: sel ? p.brandSoft : Colors.transparent,
                title: Text('${c.code} (${c.symbol}) — ${c.fullName}', style: TextStyle(color: sel ? p.brand : p.ink, fontSize: 13.5, fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
                trailing: sel ? Icon(Icons.check_rounded, size: 18, color: p.brand) : null,
                onTap: () async {
                  await store.setCurrency(c);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _pickThreshold(BuildContext context) async {
    final p = context.palette;
    const opts = <double>[500, 1000, 2000, 5000, 10000];
    await showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 420),
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: Text('Крупный долг (фильтр)', style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            ...opts.map((v) {
              final sel = (store.largeDebtThreshold - v).abs() < 0.01;
              return ListTile(
                dense: true,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                tileColor: sel ? p.brandSoft : Colors.transparent,
                title: Text('от ${MoneyFmt.format(v, store.currency)}', style: TextStyle(color: sel ? p.brand : p.ink, fontSize: 13.5, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, fontFeatures: HisoblyTheme.tabular)),
                trailing: sel ? Icon(Icons.check_rounded, size: 18, color: p.brand) : null,
                onTap: () async {
                  await store.setLargeDebtThreshold(v);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              LedgerCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Row(icon: Icons.storefront_outlined, title: 'Магазин', value: store.shopName, onTap: () => _editShopName(context)),
                    Divider(color: p.hairline, indent: 48),
                    _Row(icon: Icons.payments_outlined, title: 'Валюта', value: '${store.currency.code} (${store.currency.symbol})', onTap: () => _pickCurrency(context)),
                    Divider(color: p.hairline, indent: 48),
                    _Row(icon: Icons.filter_alt_outlined, title: 'Крупный долг', value: 'от ${MoneyFmt.format(store.largeDebtThreshold, store.currency)}', onTap: () => _pickThreshold(context)),
                    Divider(color: p.hairline, indent: 48),
                    SwitchListTile(
                      dense: true,
                      secondary: Icon(store.darkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 20, color: p.inkSecondary),
                      title: Text('Тёмная тема', style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w600)),
                      value: store.darkMode,
                      activeThumbColor: p.brand,
                      onChanged: store.setDarkMode,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              LedgerCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _Row(
                      icon: Icons.restart_alt_rounded,
                      title: 'Загрузить демо-данные',
                      onTap: () async {
                        await store.restoreDemoData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Демо-данные загружены')));
                        }
                      },
                    ),
                    Divider(color: p.hairline, indent: 48),
                    _Row(
                      icon: Icons.delete_sweep_outlined,
                      title: 'Очистить всё',
                      color: p.debt,
                      onTap: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (d) => AlertDialog(
                            title: const Text('Очистить книгу?'),
                            content: const Text('Все клиенты и операции будут удалены.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Отмена')),
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: p.debt),
                                onPressed: () => Navigator.of(d).pop(true),
                                child: const Text('Очистить'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) await store.clearAllData();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Hisobly v1.0 · ${store.customers.length} кл. · ${store.transactions.length} опер.',
                  style: TextStyle(color: p.inkTertiary, fontSize: 11.5, fontFeatures: HisoblyTheme.tabular),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final Color? color;
  final VoidCallback onTap;

  const _Row({required this.icon, required this.title, this.value, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: color ?? p.inkSecondary),
      title: Text(title, style: TextStyle(color: color ?? p.ink, fontSize: 13.5, fontWeight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(value!, style: TextStyle(color: p.inkSecondary, fontSize: 12.5, fontFeatures: HisoblyTheme.tabular)),
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, size: 18, color: p.inkTertiary),
        ],
      ),
      onTap: onTap,
    );
  }
}
