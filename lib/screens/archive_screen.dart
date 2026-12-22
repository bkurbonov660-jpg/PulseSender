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
        builder: (_) => CustomerArchiveScreen(
          store: widget.store,
          customerId: customer.id,
        ),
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
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Архив операций',
                    style: TextStyle(
                      color: p.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Все выданные долги, погашения и закрытые клиенты по датам',
                    style: TextStyle(color: p.inkSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: store.setArchiveSearch,
                    decoration: InputDecoration(
                      hintText: 'Найти по имени, адресу, телефону или заметке...',
                      fillColor: p.surface,
                      prefixIcon: Icon(Icons.search_rounded, color: p.inkSecondary, size: 20),
                      suffixIcon: store.archiveSearch.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                store.setArchiveSearch('');
                              },
                              icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 19),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: ArchiveFilter.values.map((f) {
                  final selected = filter == f;
                  return GestureDetector(
                    onTap: () => store.setArchiveFilter(f),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? p.ink : p.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: selected ? p.ink : p.hairline),
                      ),
                      child: Text(
                        f.label,
                        style: TextStyle(
                          color: selected ? p.canvas : p.inkSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filter == ArchiveFilter.closedClients
                  ? _buildClosedClients(context, store, currency)
                  : _buildTransactionsFeed(context, store, currency),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClosedClients(BuildContext context, LedgerStore store, CurrencyOption currency) {
    final p = context.palette;
    final closed = store.filteredClosedClients;
    if (closed.isEmpty) {
      return const EmptyStateBlock(
        icon: Icons.verified_outlined,
        title: 'Закрытых клиентов пока нет',
        subtitle: 'Как только клиент полностью погасит долг, он появится здесь с полной историей.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
      itemCount: closed.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final s = closed[idx];
        return LedgerCard(
          padding: const EdgeInsets.all(14),
          radius: 18,
          onTap: () => _openCustomer(context, s.customer),
          child: Row(
            children: [
              CustomerMonogram(name: s.customer.name, size: 44, isClosed: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.customer.name,
                      style: TextStyle(color: p.ink, fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Закрыт: ${s.lastPaymentAt != null ? MoneyFmt.dateRu(s.lastPaymentAt!) : MoneyFmt.dateRu(s.lastActivityAt)} · ${s.totalOperations} опер.',
                      style: TextStyle(color: p.inkSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(
                    label: '0 ${currency.symbol}',
                    color: p.paid,
                    background: p.paidSoft,
                    icon: Icons.check_rounded,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Оборот ${MoneyFmt.shortNumber(s.totalDebt)}',
                    style: TextStyle(
                      color: p.inkTertiary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: HisoblyTheme.tabular,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTransactionsFeed(BuildContext context, LedgerStore store, CurrencyOption currency) {
    final p = context.palette;
    final txs = store.filteredArchiveTransactions;
    if (txs.isEmpty) {
      return const EmptyStateBlock(
        icon: Icons.inventory_2_outlined,
        title: 'Операции не найдены',
        subtitle: 'Все выданные долги и возвраты будут автоматически собираться в этот хронологический архив.',
      );
    }

    // Group transactions by human date label
    final groups = <String, List<LedgerTransaction>>{};
    for (final tx in txs) {
      final label = MoneyFmt.dateRu(tx.createdAt);
      groups.putIfAbsent(label, () => []).add(tx);
    }
    final keys = groups.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 100),
      itemCount: keys.length,
      itemBuilder: (context, gIdx) {
        final dateLabel = keys[gIdx];
        final list = groups[dateLabel]!;
        double dayIssued = 0;
        double dayRepaid = 0;
        for (final t in list) {
          if (t.type == TransactionType.debt) {
            dayIssued += t.amount;
          } else {
            dayRepaid += t.amount;
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                child: Row(
                  children: [
                    Text(
                      dateLabel,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    if (dayIssued > 0)
                      Text(
                        '+${MoneyFmt.shortNumber(dayIssued)}',
                        style: TextStyle(
                          color: p.debt,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                    if (dayIssued > 0 && dayRepaid > 0)
                      Text('  ·  ', style: TextStyle(color: p.inkTertiary, fontSize: 12)),
                    if (dayRepaid > 0)
                      Text(
                        '−${MoneyFmt.shortNumber(dayRepaid)}',
                        style: TextStyle(
                          color: p.paid,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                  ],
                ),
              ),
              LedgerCard(
                padding: EdgeInsets.zero,
                radius: 18,
                child: Column(
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      _ArchiveTxRow(
                        tx: list[i],
                        customer: store.findCustomerById(list[i].customerId),
                        currency: currency,
                        onTap: () {
                          final c = store.findCustomerById(list[i].customerId);
                          if (c != null) _openCustomer(context, c);
                        },
                      ),
                      if (i < list.length - 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Divider(color: p.hairline),
                        ),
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

class _ArchiveTxRow extends StatelessWidget {
  final LedgerTransaction tx;
  final Customer? customer;
  final CurrencyOption currency;
  final VoidCallback onTap;

  const _ArchiveTxRow({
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
    final soft = isDebt ? p.debtSoft : p.paidSoft;
    final timeStr =
        '${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isDebt ? Icons.south_west_rounded : Icons.north_east_rounded,
                color: accent,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer?.name ?? 'Клиент',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tx.note != null
                        ? '${isDebt ? 'Взял в долг' : 'Погасил'} · $timeStr · ${tx.note}'
                        : '${isDebt ? 'Взял в долг' : 'Погасил'} · $timeStr',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.inkSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${isDebt ? '+' : '−'}${MoneyFmt.format(tx.amount, currency)}',
              style: TextStyle(
                color: accent,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                fontFeatures: HisoblyTheme.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
