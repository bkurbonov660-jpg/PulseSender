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
  int _tab = 0;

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
            if (widget.embedded)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(bottom: BorderSide(color: p.hairline)),
                ),
                child: Row(
                  children: [
                    CustomerMonogram(name: c.name, size: 36, isClosed: summary.isClosed),
                    const SizedBox(width: 12),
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
                                  style: TextStyle(color: p.ink, fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const HelpHintButton(
                                size: 18,
                                title: 'Карточка клиента',
                                tips: [
                                  'Все долги и оплаты этого человека хранятся в одной истории.',
                                  'Нажмите на любую запись ниже, чтобы изменить сумму, дату или удалить.',
                                  'Когда долг полностью погашен, кнопка «Погасить» скрывается, а карточка уходит в Архив.',
                                ],
                              ),
                            ],
                          ),
                          if (c.phone != null || c.address != null)
                            Text(
                              [?c.phone, ?c.address].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.inkSecondary, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Изменить данные',
                      onPressed: () => showEditCustomerSheet(context, widget.store, c),
                      icon: Icon(Icons.edit_outlined, size: 19, color: p.inkSecondary),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Удалить клиента',
                      onPressed: () => _confirmDelete(context, c),
                      icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.debt),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      widget.embedded ? 18 : 12,
                      14,
                      widget.embedded ? 18 : 12,
                      24,
                    ),
                    children: [
                      LedgerCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _CompactMetric(
                                    label: summary.isClosed ? 'Статус' : 'Остаток долга',
                                    value: summary.isClosed
                                        ? 'Закрыто'
                                        : MoneyFmt.format(summary.balance, currency),
                                    color: summary.isClosed ? p.paid : p.debt,
                                  ),
                                ),
                                Container(width: 1, height: 32, color: p.hairline),
                                Expanded(
                                  child: _CompactMetric(
                                    label: 'Всего взято',
                                    value: MoneyFmt.format(summary.totalDebt, currency),
                                    color: p.ink,
                                    alignCenter: true,
                                  ),
                                ),
                                Container(width: 1, height: 32, color: p.hairline),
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
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: summary.repaidRatio,
                                minHeight: 5,
                                backgroundColor: p.surfaceMuted,
                                valueColor: AlwaysStoppedAnimation(p.paid),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!widget.embedded && (c.phone != null || c.address != null)) ...[
                        const SizedBox(height: 8),
                        Wrap(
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
                      ],
                      const SizedBox(height: 12),

                      // Strict rule: if debt is CLOSED (0 remaining), DO NOT show "Погасить"!
                      if (summary.isActiveDebtor)
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: p.debt,
                                    side: BorderSide(color: p.debt.withValues(alpha: 0.45)),
                                  ),
                                  onPressed: () => showAddDebtSheet(
                                    context,
                                    widget.store,
                                    preselectedCustomer: c,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Новый долг'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: p.paid,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () async {
                                    final closed = await showAddPaymentSheet(
                                      context,
                                      widget.store,
                                      summary,
                                    );
                                    if (closed == true && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          SnackBar(
                                            duration: const Duration(seconds: 2),
                                            content: Text('Долг «${c.name}» закрыт и перенесён в Архив'),
                                          ),
                                        );
                                    }
                                  },
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Погасить')),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 42,
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: p.paidSoft,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(color: p.paid.withValues(alpha: 0.25)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.check_circle_outline_rounded, size: 16, color: p.paid),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'В архиве',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: p.paid, fontSize: 13, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: p.debt,
                                    side: BorderSide(color: p.debt.withValues(alpha: 0.45)),
                                  ),
                                  onPressed: () => showAddDebtSheet(
                                    context,
                                    widget.store,
                                    preselectedCustomer: c,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Новый долг')),
                                ),
                              ),
                            ),
                          ],
                        ),

                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _MiniSeg(label: 'Все (${summary.totalOperations})', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                          _MiniSeg(label: 'Долги (${summary.debtCount})', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                          _MiniSeg(label: 'Оплаты (${summary.paymentCount})', selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
                        ],
                      ),
                      const SizedBox(height: 8),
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
              ),
            ),
          ],
        );

        if (widget.embedded) return body;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                Flexible(
                  child: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 6),
                const HelpHintButton(
                  size: 19,
                  title: 'История клиента',
                  tips: [
                    'Все долги и оплаты этого человека в одном архиве.',
                    'Нажмите на запись, чтобы исправить сумму или удалить.',
                    'Когда остаток равен 0, кнопка «Погасить» скрывается автоматически.',
                  ],
                ),
              ],
            ),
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
    final amountText = '${isDebt ? '+' : '−'}${MoneyFmt.format(tx.amount, currency)}';

    return InkWell(
      onTap: () => showEditTransactionSheet(context, widget.store, tx),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Container(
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
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Row 1: Action label + status badge | Amount (always fits cleanly)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        isDebt ? 'Взял' : 'Погасил',
                        style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      if (settled) ...[
                        const SizedBox(width: 6),
                        StatusPill(label: 'Закрыто', color: p.paid, background: p.paidSoft),
                      ],
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            amountText,
                            maxLines: 1,
                            style: TextStyle(
                              color: accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFeatures: HisoblyTheme.tabular,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Row 2: Date & time | Balance transition (clean, no awkward truncation)
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          MoneyFmt.fullDateTimeRu(tx.createdAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.inkSecondary,
                            fontSize: 11,
                            fontFeatures: HisoblyTheme.tabular,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${MoneyFmt.shortNumber(snap.balanceBefore)} → ${MoneyFmt.shortNumber(snap.balanceAfter)}',
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.inkTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            fontFeatures: HisoblyTheme.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (tx.note != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      tx.note!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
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
              style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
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
