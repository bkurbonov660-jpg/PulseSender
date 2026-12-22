import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/hisobly_widgets.dart';
import 'customer_archive_screen.dart';

class LedgerScreen extends StatefulWidget {
  final LedgerStore store;
  final bool isDesktop;

  const LedgerScreen({
    super.key,
    required this.store,
    this.isDesktop = false,
  });

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedCustomerId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCustomer(BuildContext context, Customer customer) {
    if (widget.isDesktop) {
      setState(() => _selectedCustomerId = customer.id);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomerArchiveScreen(
          store: widget.store,
          customerId: customer.id,
        ),
      ),
    );
  }

  Future<void> _openSortSheet(BuildContext context) async {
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
              child: Text(
                'Сортировка',
                style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            ...CustomerSort.values.map((sort) {
              final selected = widget.store.customerSort == sort;
              return ListTile(
                dense: true,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                tileColor: selected ? p.brandSoft : Colors.transparent,
                leading: Icon(_sortIcon(sort), size: 19, color: selected ? p.brand : p.inkSecondary),
                title: Text(
                  sort.label,
                  style: TextStyle(
                    color: selected ? p.brand : p.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
                trailing: selected ? Icon(Icons.check_rounded, size: 18, color: p.brand) : null,
                onTap: () {
                  widget.store.setCustomerSort(sort);
                  Navigator.of(ctx).pop();
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  IconData _sortIcon(CustomerSort sort) {
    switch (sort) {
      case CustomerSort.highestDebt:
        return Icons.trending_up_rounded;
      case CustomerSort.lowestDebt:
        return Icons.trending_down_rounded;
      case CustomerSort.newestActivity:
        return Icons.schedule_rounded;
      case CustomerSort.oldestActivity:
        return Icons.history_rounded;
      case CustomerSort.nameAsc:
        return Icons.sort_by_alpha_rounded;
      case CustomerSort.mostOperations:
        return Icons.repeat_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final items = store.filteredSummaries;

    String? effectiveSelectedId = _selectedCustomerId;
    if (widget.isDesktop) {
      final exists = effectiveSelectedId != null && store.findCustomerById(effectiveSelectedId) != null;
      if (!exists && items.isNotEmpty) {
        effectiveSelectedId = items.first.customer.id;
      } else if (!exists) {
        effectiveSelectedId = null;
      }
    }

    final listPane = _buildListPane(context, items, effectiveSelectedId);

    if (widget.isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 372, child: listPane),
            VerticalDivider(width: 1, thickness: 1, color: p.hairline),
            Expanded(
              child: effectiveSelectedId != null
                  ? CustomerArchiveScreen(
                      key: ValueKey(effectiveSelectedId),
                      store: store,
                      customerId: effectiveSelectedId,
                      embedded: true,
                    )
                  : EmptyStateBlock(
                      icon: Icons.menu_book_outlined,
                      title: store.customers.isEmpty
                          ? 'Книга долгов пуста'
                          : 'Выберите клиента слева',
                      subtitle: store.customers.isEmpty
                          ? 'Нажмите «Новый долг» в меню слева, чтобы записать первого клиента.'
                          : 'Здесь откроется полная история его долгов и погашений.',
                      action: store.customers.isEmpty
                          ? FilledButton.icon(
                              onPressed: () => _onAddDebt(context),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Добавить долг'),
                            )
                          : null,
                    ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: listPane),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.brand,
        foregroundColor: p.brandOn,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onPressed: () => _onAddDebt(context),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Долг', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Future<void> _onAddDebt(BuildContext context) async {
    final customer = await showAddDebtSheet(context, widget.store);
    if (customer != null && context.mounted) {
      if (widget.isDesktop) {
        setState(() => _selectedCustomerId = customer.id);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text('Добавлено: ${customer.name}'),
              action: SnackBarAction(
                label: 'Открыть',
                textColor: const Color(0xFF7DE2B8),
                onPressed: () => _openCustomer(context, customer),
              ),
            ),
          );
      }
    }
  }

  Widget _buildListPane(
    BuildContext context,
    List<CustomerSummary> items,
    String? selectedId,
  ) {
    final p = context.palette;
    final store = widget.store;
    final currency = store.currency;
    final top = store.topDebtor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Classic compact header
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.hairline)),
          ),
          child: Row(
            children: [
              if (!widget.isDesktop) ...[
                const HisoblyLogoMark(size: 28),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.isDesktop ? 'Книга долгов' : 'Hisobly',
                          style: TextStyle(
                            color: p.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const HelpHintButton(
                          size: 18,
                          title: 'Книга долгов',
                          tips: [
                            'Здесь отображаются клиенты с открытым долгом (фильтр «Должны»).',
                            'Когда клиент полностью погашает долг, он автоматически переходит в «Архив → Закрытые».',
                            'Если он снова возьмёт в долг позже — вернётся сюда со всей прошлой историей.',
                          ],
                        ),
                      ],
                    ),
                    Text(
                      store.shopName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Сортировка',
                onPressed: () => _openSortSheet(context),
                icon: Icon(Icons.swap_vert_rounded, color: p.ink, size: 20),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 88),
            children: [
              // Compact 3-column summary
              LedgerCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryCell(
                        label: 'Долг',
                        value: MoneyFmt.format(store.totalOutstandingDebt, currency),
                        color: p.debt,
                      ),
                    ),
                    Container(width: 1, height: 28, color: p.hairline),
                    Expanded(
                      child: _SummaryCell(
                        label: 'Погашено',
                        value: MoneyFmt.format(store.totalRepaidEver, currency),
                        color: p.paid,
                        center: true,
                      ),
                    ),
                    Container(width: 1, height: 28, color: p.hairline),
                    Expanded(
                      child: _SummaryCell(
                        label: 'Должников',
                        value: '${store.activeDebtorsCount}',
                        color: p.ink,
                        end: true,
                      ),
                    ),
                  ],
                ),
              ),

              if (top != null) ...[
                const SizedBox(height: 8),
                LedgerCard(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  color: p.brassSoft,
                  border: Border.all(color: p.brass.withValues(alpha: 0.25)),
                  radius: 10,
                  onTap: () => _openCustomer(context, top.customer),
                  child: Row(
                    children: [
                      Icon(Icons.star_rounded, size: 15, color: p.brass),
                      const SizedBox(width: 6),
                      Text('Топ:', style: TextStyle(color: p.brass, fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          top.customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        MoneyFmt.format(top.balance, currency),
                        style: TextStyle(
                          color: p.debt,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, size: 16, color: p.brass),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 9),

              TextField(
                controller: _searchCtrl,
                onChanged: store.setSearchQuery,
                style: TextStyle(color: p.ink, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Поиск: имя, телефон, адрес',
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: p.inkSecondary),
                  prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 36),
                  suffixIcon: store.searchQuery.isNotEmpty
                      ? IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            _searchCtrl.clear();
                            store.setSearchQuery('');
                          },
                          icon: Icon(Icons.close_rounded, size: 16, color: p.inkSecondary),
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 8),

              // Compact filter strip + help icon
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: () => _openSortSheet(context),
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: p.brandSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_sortIcon(store.customerSort), size: 13, color: p.brand),
                                  const SizedBox(width: 4),
                                  Text(
                                    _shortSortLabel(store.customerSort),
                                    style: TextStyle(color: p.brand, fontSize: 11.5, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          ...CustomerFilter.values.map((f) {
                            final selected = store.customerFilter == f;
                            final count = _filterCount(store, f);
                            return GestureDetector(
                              onTap: () => store.setCustomerFilter(f),
                              child: Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected ? p.brand : p.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: selected ? p.brand : p.hairline),
                                ),
                                child: Text(
                                  count != null ? '${_shortFilterLabel(f)} $count' : _shortFilterLabel(f),
                                  style: TextStyle(
                                    color: selected ? p.brandOn : p.inkSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: HisoblyTheme.tabular,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const HelpHintButton(
                    size: 19,
                    title: 'Фильтры и сортировка',
                    tips: [
                      '«Должны» — активные должники (по умолчанию).',
                      '«Крупные» — долг выше порога из Настроек.',
                      '«Архив» — полностью погашенные клиенты.',
                      'Кнопка сортировки слева позволяет сразу увидеть у кого самый большой долг.',
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 10),

              if (items.isEmpty)
                LedgerCard(
                  child: EmptyStateBlock(
                    icon: store.customers.isEmpty
                        ? Icons.menu_book_outlined
                        : Icons.filter_list_off_rounded,
                    title: store.customers.isEmpty
                        ? 'Пока нет записей'
                        : 'По фильтру пусто',
                    subtitle: store.customers.isEmpty
                        ? 'Добавьте первый долг — он появится здесь.'
                        : 'Переключите фильтр или измените поиск.',
                    action: store.customers.isEmpty
                        ? FilledButton.icon(
                            onPressed: () => _onAddDebt(context),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Добавить долг'),
                          )
                        : TextButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              store.setSearchQuery('');
                              store.setCustomerFilter(CustomerFilter.active);
                            },
                            child: const Text('Показать активных'),
                          ),
                  ),
                )
              else
                LedgerCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        _CompactClientRow(
                          summary: items[i],
                          currency: currency,
                          selected: widget.isDesktop && items[i].customer.id == selectedId,
                          isTop: top != null && items[i].customer.id == top.customer.id,
                          onTap: () => _openCustomer(context, items[i].customer),
                        ),
                        if (i < items.length - 1) Divider(color: p.hairline, indent: 58),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _shortFilterLabel(CustomerFilter f) {
    switch (f) {
      case CustomerFilter.active:
        return 'Должны';
      case CustomerFilter.all:
        return 'Все';
      case CustomerFilter.large:
        return 'Крупные';
      case CustomerFilter.closed:
        return 'Архив';
      case CustomerFilter.recent7d:
        return '7 дн.';
    }
  }

  String _shortSortLabel(CustomerSort sort) {
    switch (sort) {
      case CustomerSort.highestDebt:
        return 'Макс. долг';
      case CustomerSort.lowestDebt:
        return 'Мин. долг';
      case CustomerSort.newestActivity:
        return 'Новые';
      case CustomerSort.oldestActivity:
        return 'Старые';
      case CustomerSort.nameAsc:
        return 'А–Я';
      case CustomerSort.mostOperations:
        return 'Частые';
    }
  }

  int? _filterCount(LedgerStore store, CustomerFilter f) {
    switch (f) {
      case CustomerFilter.active:
        return store.activeDebtorsCount;
      case CustomerFilter.all:
        return store.customers.length;
      case CustomerFilter.large:
        return store.largeDebtorsCount;
      case CustomerFilter.closed:
        return store.closedCustomersCount;
      case CustomerFilter.recent7d:
        return null;
    }
  }
}

class _SummaryCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool center;
  final bool end;

  const _SummaryCell({
    required this.label,
    required this.value,
    required this.color,
    this.center = false,
    this.end = false,
  });

  @override
  Widget build(BuildContext context) {
    final align = end
        ? CrossAxisAlignment.end
        : (center ? CrossAxisAlignment.center : CrossAxisAlignment.start);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(label, style: TextStyle(color: context.palette.inkSecondary, fontSize: 11)),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                fontFeatures: HisoblyTheme.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactClientRow extends StatelessWidget {
  final CustomerSummary summary;
  final CurrencyOption currency;
  final bool selected;
  final bool isTop;
  final VoidCallback onTap;

  const _CompactClientRow({
    required this.summary,
    required this.currency,
    required this.selected,
    required this.isTop,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = summary.customer;
    final subParts = <String>[
      '${summary.totalOperations} опер.',
      if (c.address != null && c.address!.isNotEmpty)
        c.address!
      else if (c.phone != null && c.phone!.isNotEmpty)
        c.phone!,
    ];

    return Material(
      color: selected ? p.brandSoft : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              CustomerMonogram(name: c.name, size: 36, isClosed: summary.isClosed),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (isTop) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.star_rounded, size: 13.5, color: p.brass),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (summary.isClosed)
                    StatusPill(label: 'Закрыт', color: p.paid, background: p.paidSoft)
                  else
                    Text(
                      MoneyFmt.format(summary.balance, currency),
                      style: TextStyle(
                        color: p.debt,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                  const SizedBox(height: 1),
                  Text(
                    MoneyFmt.dateRu(
                      summary.isClosed && summary.lastPaymentAt != null
                          ? summary.lastPaymentAt!
                          : summary.lastActivityAt,
                    ),
                    style: TextStyle(color: p.inkTertiary, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
