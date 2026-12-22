import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/hisobly_widgets.dart';
import 'customer_archive_screen.dart';

class ArchiveScreen extends StatefulWidget {
  final LedgerStore store;

  const ArchiveScreen({super.key, required this.store});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCustomer(BuildContext context, Customer customer) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomerArchiveScreen(store: widget.store, customerId: customer.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final currency = store.currency;
    final filter = store.archiveFilter;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Архив'),
            SizedBox(width: 8),
            HelpHintButton(
              size: 20,
              title: 'Как работает архив',
              tips: [
                '«Закрытые» — клиенты, которые полностью погасили долг (остаток = 0).',
                '«Все операции», «Выдано», «Погашено» — хронологическая лента по дням.',
                'Нажмите на любого клиента, чтобы посмотреть историю или записать новый долг.',
              ],
            ),
          ],
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: store.setArchiveSearch,
                      style: TextStyle(color: p.ink, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Поиск по архиву',
                        prefixIcon: Icon(Icons.search_rounded, size: 18, color: p.inkSecondary),
                        prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 36),
                        suffixIcon: store.archiveSearch.isNotEmpty
                            ? IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  _searchCtrl.clear();
                                  store.setArchiveSearch('');
                                },
                                icon: Icon(Icons.close_rounded, size: 16, color: p.inkSecondary),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: ArchiveFilter.values.map((f) {
                          final selected = filter == f;
                          final label = f == ArchiveFilter.closedClients
                              ? 'Закрытые ${store.closedCustomersCount}'
                              : (f == ArchiveFilter.all ? 'Все' : f.label);
                          return GestureDetector(
                            onTap: () => store.setArchiveFilter(f),
                            child: Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 11),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected ? p.brand : p.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: selected ? p.brand : p.hairline),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: selected ? p.brandOn : p.inkSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: HisoblyTheme.tabular,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filter == ArchiveFilter.closedClients
                    ? _buildClosed(context, store, currency)
                    : _buildFeed(context, store, currency),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClosed(BuildContext context, LedgerStore store, CurrencyOption currency) {
    final p = context.palette;
    final closed = store.filteredClosedClients;
    if (closed.isEmpty) {
      return const EmptyStateBlock(
        icon: Icons.verified_outlined,
        title: 'Закрытых клиентов пока нет',
        subtitle: 'Когда клиент полностью погасит долг, его карточка перейдёт сюда.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        LedgerCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < closed.length; i++) ...[
                InkWell(
                  onTap: () => _openCustomer(context, closed[i].customer),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        CustomerMonogram(name: closed[i].customer.name, size: 36, isClosed: true),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                closed[i].customer.name,
                                style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'Закрыт ${MoneyFmt.dateRu(closed[i].lastPaymentAt ?? closed[i].lastActivityAt)} · оборот ${MoneyFmt.format(closed[i].totalDebt, currency)}',
                                style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontFeatures: HisoblyTheme.tabular),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(label: 'Закрыто', color: p.paid, background: p.paidSoft, icon: Icons.check_rounded),
                      ],
                    ),
                  ),
                ),
                if (i < closed.length - 1) Divider(color: p.hairline, indent: 60),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeed(BuildContext context, LedgerStore store, CurrencyOption currency) {
    final p = context.palette;
    final txs = store.filteredArchiveTransactions;
    if (txs.isEmpty) {
      return const EmptyStateBlock(icon: Icons.inventory_2_outlined, title: 'Нет операций');
    }

    final groups = <String, List<LedgerTransaction>>{};
    for (final tx in txs) {
      groups.putIfAbsent(MoneyFmt.dateRu(tx.createdAt), () => []).add(tx);
    }
    final keys = groups.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: keys.length,
      itemBuilder: (context, gIdx) {
        final dateLabel = keys[gIdx];
        final list = groups[dateLabel]!;
        double issued = 0, repaid = 0;
        for (final t in list) {
          if (t.type == TransactionType.debt) {
            issued += t.amount;
          } else {
            repaid += t.amount;
          }
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 5),
                child: Row(
                  children: [
                    Text(dateLabel, style: TextStyle(color: p.inkSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (issued > 0)
                      Text('+${MoneyFmt.shortNumber(issued)}', style: TextStyle(color: p.debt, fontSize: 11.5, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular)),
                    if (issued > 0 && repaid > 0)
                      Text(' · ', style: TextStyle(color: p.inkTertiary, fontSize: 11.5)),
                    if (repaid > 0)
                      Text('−${MoneyFmt.shortNumber(repaid)}', style: TextStyle(color: p.paid, fontSize: 11.5, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular)),
                  ],
                ),
              ),
              LedgerCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      _TxRow(
                        tx: list[i],
                        customer: store.findCustomerById(list[i].customerId),
                        currency: currency,
                        onTap: () {
                          final c = store.findCustomerById(list[i].customerId);
                          if (c != null) _openCustomer(context, c);
                        },
                      ),
                      if (i < list.length - 1) Divider(color: p.hairline, indent: 48),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TxRow extends StatelessWidget {
  final LedgerTransaction tx;
  final Customer? customer;
  final CurrencyOption currency;
  final VoidCallback onTap;

  const _TxRow({
    required this.tx,
    required this.customer,
    required this.currency,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDebt = tx.type == TransactionType.debt;
    final accent = isDebt ? p.debt : p.paid;
    final time = '${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isDebt ? p.debtSoft : p.paidSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(isDebt ? Icons.south_west_rounded : Icons.north_east_rounded, color: accent, size: 15),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer?.name ?? 'Клиент',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    tx.note != null ? '$time · ${tx.note}' : '${isDebt ? 'Взял' : 'Погасил'} · $time',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isDebt ? '+' : '−'}${MoneyFmt.format(tx.amount, currency)}',
              style: TextStyle(color: accent, fontSize: 13.5, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular),
            ),
          ],
        ),
      ),
    );
  }
}
