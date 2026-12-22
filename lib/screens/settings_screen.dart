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
        title: const Text('Название магазина'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Например: Магазин «Баракат»'),
        ),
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
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: p.hairline, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Валюта книги', style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ...CurrencyOption.values.map((c) {
              final selected = store.currency == c;
              return ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: selected ? p.brandSoft : Colors.transparent,
                leading: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? p.brand : p.surfaceMuted,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    c.symbol,
                    style: TextStyle(
                      color: selected ? p.brandOn : p.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                title: Text(
                  c.fullName,
                  style: TextStyle(
                    color: selected ? p.brand : p.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                subtitle: Text(c.code, style: TextStyle(color: p.inkTertiary, fontSize: 12)),
                trailing: selected ? Icon(Icons.check_rounded, color: p.brand) : null,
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
    const options = <double>[500, 1000, 2000, 5000, 10000];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: p.hairline, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Порог «Крупного долга»',
              style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Используется в фильтре «Крупные» на главном экране',
              style: TextStyle(color: p.inkSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ...options.map((v) {
              final selected = (store.largeDebtThreshold - v).abs() < 0.01;
              return ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: selected ? p.brandSoft : Colors.transparent,
                title: Text(
                  'От ${MoneyFmt.format(v, store.currency)}',
                  style: TextStyle(
                    color: selected ? p.brand : p.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontFeatures: HisoblyTheme.tabular,
                  ),
                ),
                trailing: selected ? Icon(Icons.check_rounded, color: p.brand) : null,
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
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
          children: [
            Text(
              'Настройки',
              style: TextStyle(
                color: p.ink,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 16),

            // Brand header card
            LedgerCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const HisoblyLogoMark(size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hisobly',
                          style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Цифровая книга долгов · ${store.customers.length} клиентов, ${store.transactions.length} записей',
                          style: TextStyle(color: p.inkSecondary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            _SectionLabel('Магазин'),
            const SizedBox(height: 8),
            LedgerCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.storefront_outlined,
                    title: 'Название магазина',
                    trailingText: store.shopName,
                    onTap: () => _editShopName(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(color: p.hairline),
                  ),
                  _SettingRow(
                    icon: Icons.payments_outlined,
                    title: 'Валюта',
                    trailingText: '${store.currency.code} (${store.currency.symbol})',
                    onTap: () => _pickCurrency(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(color: p.hairline),
                  ),
                  _SettingRow(
                    icon: Icons.filter_alt_outlined,
                    title: 'Крупный долг',
                    trailingText: 'от ${MoneyFmt.format(store.largeDebtThreshold, store.currency)}',
                    onTap: () => _pickThreshold(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            _SectionLabel('Оформление'),
            const SizedBox(height: 8),
            LedgerCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  store.darkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  color: p.inkSecondary,
                ),
                title: Text(
                  'Тёмная тема «Графит»',
                  style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  store.darkMode ? 'Включена' : 'Светлая бумага',
                  style: TextStyle(color: p.inkSecondary, fontSize: 12.5),
                ),
                value: store.darkMode,
                activeThumbColor: p.brand,
                onChanged: store.setDarkMode,
              ),
            ),

            const SizedBox(height: 18),
            _SectionLabel('Данные'),
            const SizedBox(height: 8),
            LedgerCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingRow(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Загрузить примеры записей',
                    subtitle: 'Поможет посмотреть фильтры и архив',
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: const Text('Загрузить демо-данные?'),
                          content: const Text('Текущие записи будут заменены на примеры клиентов.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Отмена')),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: p.brand),
                              onPressed: () => Navigator.of(d).pop(true),
                              child: const Text('Загрузить'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await store.restoreDemoData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Примеры записей загружены')),
                          );
                        }
                      }
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(color: p.hairline),
                  ),
                  _SettingRow(
                    icon: Icons.delete_sweep_outlined,
                    title: 'Очистить всю книгу',
                    iconColor: p.debt,
                    titleColor: p.debt,
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: const Text('Очистить все данные?'),
                          content: const Text('Все клиенты и история операций будут удалены с устройства.'),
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
                      if (ok == true) {
                        await store.clearAllData();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Книга полностью очищена')),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Hisobly v1.0 · Локальное хранение на устройстве',
                style: TextStyle(color: p.inkTertiary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: context.palette.inkTertiary,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Color? iconColor;
  final Color? titleColor;
  final VoidCallback onTap;

  const _SettingRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.iconColor,
    this.titleColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, color: iconColor ?? p.inkSecondary, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor ?? p.ink,
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle!, style: TextStyle(color: p.inkSecondary, fontSize: 12))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                trailingText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.inkSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFeatures: HisoblyTheme.tabular,
                ),
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: p.inkTertiary, size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}
