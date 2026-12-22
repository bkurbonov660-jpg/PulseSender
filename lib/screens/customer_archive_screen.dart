import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/hisobly_widgets.dart';

class CustomerArchiveScreen extends StatefulWidget {
  final LedgerStore store;
  final String customerId;

  const CustomerArchiveScreen({
    super.key,
    required this.store,
    required this.customerId,
  });

  @override
  State<CustomerArchiveScreen> createState() => _CustomerArchiveScreenState();
}

class _CustomerArchiveScreenState extends State<CustomerArchiveScreen> {
  int _filterTab = 0; // 0 = все, 1 = долги, 2 = погашения

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final p = context.palette;
        final summary = widget.store.summaryForCustomer(widget.customerId);
        if (summary == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyStateBlock(
              icon: Icons.person_off_outlined,
              title: 'Клиент не найден',
              subtitle: 'Возможно, карточка была удалена.',
            ),
          );
        }

        final currency = widget.store.currency;
        final customer = summary.customer;
        final filteredEntries = summary.entriesNewestFirst.where((snap) {
          if (_filterTab == 1) return snap.transaction.type == TransactionType.debt;
          if (_filterTab == 2) return snap.transaction.type == TransactionType.payment;
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                CustomerMonogram(name: customer.name, size: 36, isClosed: summary.isClosed),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        summary.isClosed
                            ? 'Архив · всё погашено'
                            : 'Единый архив · ${summary.totalOperations} опер.',
                        style: TextStyle(
                          color: summary.isClosed ? p.paid : p.inkSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz_rounded, color: p.ink),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (val) async {
                  if (val == 'edit') {
                    await showEditCustomerSheet(context, widget.store, customer);
                  } else if (val == 'delete') {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: Text('Удалить «${customer.name}»?'),
                        content: const Text(
                          'Вместе с клиентом удалится вся история его долгов и погашений.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(d).pop(false),
                            child: const Text('Отмена'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: p.debt),
                            onPressed: () => Navigator.of(d).pop(true),
                            child: const Text('Удалить'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await widget.store.deleteCustomer(customer.id);
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('Изменить данные'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, size: 19, color: p.debt),
                        const SizedBox(width: 10),
                        Text('Удалить клиента', style: TextStyle(color: p.debt)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              // Карточка остатка и сводки
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: p.heroBg,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          summary.isClosed
                              ? 'ЗАДОЛЖЕННОСТЬ ЗАКРЫТА'
                              : (summary.isAdvance ? 'ПЕРЕПЛАТА КЛИЕНТА' : 'ТЕКУЩИЙ ДОЛГ'),
                          style: TextStyle(
                            color: p.heroSubtext,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        if (summary.isClosed)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 13, color: Color(0xFF7DE2B8)),
                                SizedBox(width: 4),
                                Text(
                                  'Погашено',
                                  style: TextStyle(
                                    color: Color(0xFF7DE2B8),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      MoneyFmt.format(summary.balance.abs(), currency),
                      style: TextStyle(
                        color: p.heroText,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.1,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: summary.repaidRatio,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF5AD4A2)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Возвращено ${(summary.repaidRatio * 100).round()}% от всех долгов',
                          style: TextStyle(color: p.heroSubtext, fontSize: 12),
                        ),
                        if (summary.lastPaymentAt != null)
                          Text(
                            'Посл. оплата: ${MoneyFmt.dateRu(summary.lastPaymentAt!)}',
                            style: TextStyle(color: p.heroSubtext, fontSize: 12),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _HeroStat(
                            label: 'Всего взято',
                            value: MoneyFmt.format(summary.totalDebt, currency),
                            sub: '${summary.debtCount} раз',
                            labelColor: p.heroSubtext,
                            valueColor: p.heroText,
                          ),
                        ),
                        Container(width: 1, height: 34, color: Colors.white.withValues(alpha: 0.12)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _HeroStat(
                            label: 'Всего погашено',
                            value: MoneyFmt.format(summary.totalPaid, currency),
                            sub: '${summary.paymentCount} оплат',
                            labelColor: p.heroSubtext,
                            valueColor: const Color(0xFF7DE2B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Необязательные контакты (показываем только если заполнены)
              if (customer.phone != null || customer.address != null) ...[
                const SizedBox(height: 12),
                LedgerCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    children: [
                      if (customer.phone != null)
                        Row(
                          children: [
                            Icon(Icons.phone_outlined, size: 17, color: p.inkSecondary),
                            const SizedBox(width: 10),
                            Text(
                              customer.phone!,
                              style: TextStyle(
                                color: p.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: HisoblyTheme.tabular,
                              ),
                            ),
                          ],
                        ),
                      if (customer.phone != null && customer.address != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Divider(color: p.hairline),
                        ),
                      if (customer.address != null)
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 17, color: p.inkSecondary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                customer.address!,
                                style: TextStyle(
                                  color: p.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Фильтры истории клиента
              Row(
                children: [
                  Text(
                    'История операций',
                    style: TextStyle(
                      color: p.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Нажмите для правки',
                    style: TextStyle(color: p.inkTertiary, fontSize: 11.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _TinyTabChip(
                      label: 'Все (${summary.totalOperations})',
                      selected: _filterTab == 0,
                      onTap: () => setState(() => _filterTab = 0),
                    ),
                    const SizedBox(width: 8),
                    _TinyTabChip(
                      label: 'Долги (${summary.debtCount})',
                      selected: _filterTab == 1,
                      onTap: () => setState(() => _filterTab = 1),
                    ),
                    const SizedBox(width: 8),
                    _TinyTabChip(
                      label: 'Погашения (${summary.paymentCount})',
                      selected: _filterTab == 2,
                      onTap: () => setState(() => _filterTab = 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (filteredEntries.isEmpty)
                const EmptyStateBlock(
                  icon: Icons.receipt_long_outlined,
                  title: 'Записей пока нет',
                  subtitle: 'Добавьте новый долг или погашение — всё сохранится здесь с датой и остатком.',
                )
              else
                ...filteredEntries.map((snap) {
                  final tx = snap.transaction;
                  final isDebt = tx.type == TransactionType.debt;
                  final accent = isDebt ? p.debt : p.paid;
                  final soft = isDebt ? p.debtSoft : p.paidSoft;
                  final settledHere = !isDebt && snap.balanceAfter <= 0.009;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LedgerCard(
                      padding: const EdgeInsets.all(14),
                      radius: 18,
                      onTap: () => showEditTransactionSheet(context, widget.store, tx),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: soft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              isDebt ? Icons.south_west_rounded : Icons.north_east_rounded,
                              color: accent,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        isDebt ? 'Взял в долг' : 'Погашение долга',
                                        style: TextStyle(
                                          color: p.ink,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${isDebt ? '+' : '−'}${MoneyFmt.format(tx.amount, currency)}',
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: HisoblyTheme.tabular,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      MoneyFmt.fullDateTimeRu(tx.createdAt),
                                      style: TextStyle(
                                        color: p.inkSecondary,
                                        fontSize: 12,
                                        fontFeatures: HisoblyTheme.tabular,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${MoneyFmt.shortNumber(snap.balanceBefore)} → ${MoneyFmt.shortNumber(snap.balanceAfter)} ${currency.symbol}',
                                      style: TextStyle(
                                        color: p.inkTertiary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: HisoblyTheme.tabular,
                                      ),
                                    ),
                                  ],
                                ),
                                if (tx.note != null || settledHere) ...[
                                  const SizedBox(height: 7),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      if (settledHere)
                                        StatusPill(
                                          label: 'Долг закрыт',
                                          color: p.paid,
                                          background: p.paidSoft,
                                          icon: Icons.check_rounded,
                                        ),
                                      if (tx.note != null)
                                        Text(
                                          tx.note!,
                                          style: TextStyle(
                                            color: p.inkSecondary,
                                            fontSize: 12.5,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(top: BorderSide(color: p.hairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.debt,
                          side: BorderSide(color: p.debt.withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => showAddDebtSheet(
                          context,
                          widget.store,
                          preselectedCustomer: customer,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('Новый долг'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: summary.isActiveDebtor ? p.paid : p.brand,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => showAddPaymentSheet(context, widget.store, summary),
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text('Погасить'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color labelColor;
  final Color valueColor;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.sub,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: labelColor, fontSize: 11.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            fontFeatures: HisoblyTheme.tabular,
          ),
        ),
        Text(sub, style: TextStyle(color: labelColor.withValues(alpha: 0.8), fontSize: 11.5)),
      ],
    );
  }
}

class _TinyTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TinyTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.ink : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? p.ink : p.hairline),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.canvas : p.inkSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
