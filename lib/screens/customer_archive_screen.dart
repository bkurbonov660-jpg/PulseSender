import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/hisobly_widgets.dart';

class CustomerArchiveScreen extends StatefulWidget {
  final LedgerStore store;
  final String customerId;
  final bool embedded;

  const CustomerArchiveScreen({
    super.key,
    required this.store,
    required this.customerId,
    this.embedded = false,
  });

  @override
  State<CustomerArchiveScreen> createState() => _CustomerArchiveScreenState();
}

class _CustomerArchiveScreenState extends State<CustomerArchiveScreen> {
  int _tab = 0; // 0=все, 1=долги, 2=оплаты

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final p = context.palette;
        final summary = widget.store.summaryForCustomer(widget.customerId);
        if (summary == null) {
          return const EmptyStateBlock(
            icon: Icons.person_outline_rounded,
            title: 'Выберите клиента',
          );
        }

        final currency = widget.store.currency;
        final c = summary.customer;
        final entries = summary.entriesNewestFirst.where((s) {
          if (_tab == 1) return s.transaction.type == TransactionType.debt;
          if (_tab == 2) return s.transaction.type == TransactionType.payment;
          return true;
        }).toList();

        final body = Column(
          children: [
            // Compact header bar when embedded in desktop split view
            if (widget.embedded)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(bottom: BorderSide(color: p.hairline)),
                ),
                child: Row(
                  children: [
                    CustomerMonogram(name: c.name, size: 34, isClosed: summary.isClosed),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.ink, fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                          if (c.phone != null || c.address != null)
                            Text(
                              [?c.phone, ?c.address].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Изменить',
                      onPressed: () => showEditCustomerSheet(context, widget.store, c),
                      icon: Icon(Icons.edit_outlined, size: 18, color: p.inkSecondary),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Удалить',
                      onPressed: () => _confirmDelete(context, c),
                      icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.debt),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  // Classic compact 3-column summary
                  LedgerCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _CompactMetric(
                                label: summary.isClosed ? 'Статус' : 'Долг',
                                value: summary.isClosed
                                    ? 'Погашено'
                                    : MoneyFmt.format(summary.balance.abs(), currency),
                                color: summary.isClosed || summary.isAdvance ? p.paid : p.debt,
                              ),
                            ),
                            Container(width: 1, height: 30, color: p.hairline),
                            Expanded(
                              child: _CompactMetric(
                                label: 'Взято',
                                value: MoneyFmt.format(summary.totalDebt, currency),
                                color: p.ink,
                                alignCenter: true,
                              ),
                            ),
                            Container(width: 1, height: 30, color: p.hairline),
                            Expanded(
                              child: _CompactMetric(
                                label: 'Погашено',
                                value: MoneyFmt.format(summary.totalPaid, currency),
                                color: p.paid,
                                alignEnd: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: summary.repaidRatio,
                            minHeight: 4,
                            backgroundColor: p.surfaceMuted,
                            valueColor: AlwaysStoppedAnimation(p.paid),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Optional contacts on mobile (desktop shows in top bar)
                  if (!widget.embedded && (c.phone != null || c.address != null)) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (c.phone != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.phone_outlined, size: 13.5, color: p.inkSecondary),
                                const SizedBox(width: 4),
                                Text(c.phone!, style: TextStyle(color: p.inkSecondary, fontSize: 12, fontFeatures: HisoblyTheme.tabular)),
                              ],
                            ),
                          if (c.address != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.location_on_outlined, size: 13.5, color: p.inkSecondary),
                                const SizedBox(width: 4),
                                Text(c.address!, style: TextStyle(color: p.inkSecondary, fontSize: 12)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.debt,
                              side: BorderSide(color: p.debt.withValues(alpha: 0.45)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            onPressed: () => showAddDebtSheet(
                              context,
                              widget.store,
                              preselectedCustomer: c,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text('Долг'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.paid,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            onPressed: () => showAddPaymentSheet(context, widget.store, summary),
                            icon: const Icon(Icons.check_rounded, size: 17),
                            label: const Text('Погасить'),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // History tabs
                  Row(
                    children: [
                      _MiniSeg(label: 'Все (${summary.totalOperations})', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                      const SizedBox(width: 6),
                      _MiniSeg(label: 'Долги (${summary.debtCount})', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                      const SizedBox(width: 6),
                      _MiniSeg(label: 'Оплаты (${summary.paymentCount})', selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Classic single-container ledger history
                  if (entries.isEmpty)
                    const LedgerCard(
                      child: EmptyStateBlock(icon: Icons.receipt_long_outlined, title: 'Нет записей'),
                    )
                  else
                    LedgerCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < entries.length; i++) ...[
                            _buildEntryRow(context, entries[i], currency),
                            if (i < entries.length - 1) Divider(color: p.hairline, indent: 48),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );

        if (widget.embedded) return body;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Изменить',
                onPressed: () => showEditCustomerSheet(context, widget.store, c),
                icon: Icon(Icons.edit_outlined, size: 20, color: p.inkSecondary),
              ),
              IconButton(
                tooltip: 'Удалить',
                onPressed: () => _confirmDelete(context, c),
                icon: Icon(Icons.delete_outline_rounded, size: 20, color: p.debt),
              ),
            ],
          ),
          body: body,
        );
      },
    );
  }

  Widget _buildEntryRow(BuildContext context, LedgerEntrySnapshot snap, CurrencyOption currency) {
    final p = context.palette;
    final tx = snap.transaction;
    final isDebt = tx.type == TransactionType.debt;
    final accent = isDebt ? p.debt : p.paid;
    final settled = !isDebt && snap.balanceAfter <= 0.009;

    return InkWell(
      onTap: () => showEditTransactionSheet(context, widget.store, tx),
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
              child: Icon(
                isDebt ? Icons.south_west_rounded : Icons.north_east_rounded,
                size: 15,
                color: accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isDebt ? 'Взял' : 'Погасил',
                        style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      if (settled) ...[
                        const SizedBox(width: 6),
                        StatusPill(label: 'Закрыт', color: p.paid, background: p.paidSoft),
                      ],
                      if (tx.note != null) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            tx.note!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.inkTertiary, fontSize: 11.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${MoneyFmt.fullDateTimeRu(tx.createdAt)}  ·  ${MoneyFmt.shortNumber(snap.balanceBefore)} → ${MoneyFmt.shortNumber(snap.balanceAfter)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.inkSecondary, fontSize: 11, fontFeatures: HisoblyTheme.tabular),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isDebt ? '+' : '−'}${MoneyFmt.format(tx.amount, currency)}',
              style: TextStyle(
                color: accent,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                fontFeatures: HisoblyTheme.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Customer c) async {
    final p = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Удалить «${c.name}»?'),
        content: const Text('Вся история клиента будет удалена.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Отмена')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.debt),
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.deleteCustomer(c.id);
      if (!widget.embedded && context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }
}

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool alignCenter;
  final bool alignEnd;

  const _CompactMetric({
    required this.label,
    required this.value,
    required this.color,
    this.alignCenter = false,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final align = alignEnd
        ? CrossAxisAlignment.end
        : (alignCenter ? CrossAxisAlignment.center : CrossAxisAlignment.start);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(label, style: TextStyle(color: context.palette.inkSecondary, fontSize: 11, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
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

class _MiniSeg extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MiniSeg({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
          ),
        ),
      ),
    );
  }
}
