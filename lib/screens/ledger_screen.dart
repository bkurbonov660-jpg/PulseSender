import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/hisobly_widgets.dart';
import 'customer_archive_screen.dart';

class LedgerScreen extends StatefulWidget {
  final LedgerStore store;

  const LedgerScreen({super.key, required this.store});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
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

  Future<void> _openSortSheet(BuildContext context) async {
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
            Text(
              'Сортировка списка',
              style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...CustomerSort.values.map((sort) {
              final selected = widget.store.customerSort == sort;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                tileColor: selected ? p.brandSoft : Colors.transparent,
                leading: Icon(
                  _sortIcon(sort),
                  color: selected ? p.brand : p.inkSecondary,
                  size: 21,
                ),
                title: Text(
                  sort.label,
                  style: TextStyle(
                    color: selected ? p.brand : p.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                trailing: selected
                    ? Icon(Icons.check_rounded, color: p.brand, size: 21)
                    : null,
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
    final currency = store.currency;
    final totalDebt = store.totalOutstandingDebt;
    final totalPaid = store.totalRepaidEver;
    final top = store.topDebtor;
    final items = store.filteredSummaries;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Header
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const HisoblyLogoMark(size: 38),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hisobly',
                            style: TextStyle(
                              color: p.ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            store.shopName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.inkSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Сортировка',
                      onPressed: () => _openSortSheet(context),
                      style: IconButton.styleFrom(
                        backgroundColor: p.surface,
                        side: BorderSide(color: p.hairline),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      icon: Icon(Icons.swap_vert_rounded, color: p.ink, size: 21),
                    ),
                  ],
                ),
              ),
            ),

            // Демо-баннер (деликатный, убирается в 1 нажатие)
            if (store.isDemoData)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.brassSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.brass.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome_outlined, size: 17, color: p.brass),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Показаны примеры записей для знакомства',
                            style: TextStyle(
                              color: p.brass,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor: p.brass,
                          ),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (d) => AlertDialog(
                                title: const Text('Очистить примеры?'),
                                content: const Text('Книга станет пустой — можно начинать вводить реальных клиентов.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(d).pop(false),
                                    child: const Text('Отмена'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: p.brand),
                                    onPressed: () => Navigator.of(d).pop(true),
                                    child: const Text('Очистить'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await store.clearAllData();
                            }
                          },
                          child: const Text('Очистить', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Hero balance card
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: p.heroBg,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: p.heroBg.withValues(alpha: 0.24),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'ВСЕГО В ДОЛГ У КЛИЕНТОВ',
                            style: TextStyle(
                              color: p.heroSubtext,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${store.activeDebtorsCount} должн.',
                              style: TextStyle(
                                color: p.heroText,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: HisoblyTheme.tabular,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        MoneyFmt.format(totalDebt, currency),
                        style: TextStyle(
                          color: p.heroText,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.1,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                      const SizedBox(height: 15),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: store.globalRepaidRatio,
                          minHeight: 6,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF5AD4A2)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Погашено всего',
                                  style: TextStyle(color: p.heroSubtext, fontSize: 11.5),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  MoneyFmt.format(totalPaid, currency),
                                  style: const TextStyle(
                                    color: Color(0xFF7DE2B8),
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: HisoblyTheme.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Возвратность',
                                  style: TextStyle(color: p.heroSubtext, fontSize: 11.5),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(store.globalRepaidRatio * 100).round()}% · ${store.closedCustomersCount} закр.',
                                  style: TextStyle(
                                    color: p.heroText,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: HisoblyTheme.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Spotlight: У кого самый большой долг
            if (top != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                sliver: SliverToBoxAdapter(
                  child: LedgerCard(
                    color: p.brassSoft,
                    border: Border.all(color: p.brass.withValues(alpha: 0.25)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    radius: 18,
                    onTap: () => _openCustomer(context, top.customer),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: p.brass.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(Icons.workspace_premium_rounded, color: p.brass, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Самый большой долг',
                                style: TextStyle(
                                  color: p.brass,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              Text(
                                top.customer.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.ink,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              MoneyFmt.format(top.balance, currency),
                              style: TextStyle(
                                color: p.debt,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                fontFeatures: HisoblyTheme.tabular,
                              ),
                            ),
                            if (totalDebt > 0)
                              Text(
                                '${((top.balance / totalDebt) * 100).round()}% книги',
                                style: TextStyle(
                                  color: p.inkSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: HisoblyTheme.tabular,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, color: p.brass, size: 20),
                      ],
                    ),
                  ),
                ),
              ),

            // Search bar
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: store.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Поиск по имени, телефону или адресу...',
                    fillColor: p.surface,
                    prefixIcon: Icon(Icons.search_rounded, color: p.inkSecondary, size: 21),
                    suffixIcon: store.searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              store.setSearchQuery('');
                            },
                            icon: Icon(Icons.close_rounded, color: p.inkSecondary, size: 19),
                          )
                        : null,
                  ),
                ),
              ),
            ),

            // Filter chips + active sort indicator
            SliverPadding(
              padding: const EdgeInsets.only(top: 12),
              sliver: SliverToBoxAdapter(
                child: SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      // Quick Sort Pill
                      GestureDetector(
                        onTap: () => _openSortSheet(context),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.brandSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.brand.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_sortIcon(store.customerSort), size: 15, color: p.brand),
                              const SizedBox(width: 5),
                              Text(
                                _shortSortLabel(store.customerSort),
                                style: TextStyle(
                                  color: p.brand,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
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
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? p.ink : p.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: selected ? p.ink : p.hairline),
                            ),
                            child: Text(
                              count != null ? '${f.label} · $count' : f.label,
                              style: TextStyle(
                                color: selected ? p.canvas : p.inkSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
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
            ),

            // Section header
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Text(
                      'Клиенты',
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${items.length}',
                      style: TextStyle(
                        color: p.inkTertiary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                    const Spacer(),
                    if (store.customerFilter == CustomerFilter.large)
                      Text(
                        'от ${MoneyFmt.format(store.largeDebtThreshold, currency)}',
                        style: TextStyle(color: p.inkTertiary, fontSize: 12, fontFeatures: HisoblyTheme.tabular),
                      ),
                  ],
                ),
              ),
            ),

            // Customer list
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateBlock(
                  icon: Icons.menu_book_outlined,
                  title: store.customers.isEmpty
                      ? 'Книга долгов пока пуста'
                      : 'По фильтру ничего не найдено',
                  subtitle: store.customers.isEmpty
                      ? 'Нажмите «Записать долг», чтобы добавить первого клиента — вся история будет храниться в одном архиве.'
                      : 'Попробуйте изменить поиск или переключить фильтр на «Все».',
                  action: store.customers.isEmpty
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: p.brand,
                            foregroundColor: p.brandOn,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                          onPressed: () => showAddDebtSheet(context, store),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Записать первый долг', style: TextStyle(fontWeight: FontWeight.w700)),
                        )
                      : OutlinedButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            store.setSearchQuery('');
                            store.setCustomerFilter(CustomerFilter.all);
                          },
                          child: const Text('Сбросить фильтры'),
                        ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 104),
                sliver: SliverList.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final s = items[idx];
                    final isTop = top != null && s.customer.id == top.customer.id;
                    return _CustomerRowCard(
                      summary: s,
                      currency: currency,
                      isTopDebtor: isTop,
                      isLargeDebt: s.balance >= store.largeDebtThreshold,
                      onTap: () => _openCustomer(context, s.customer),
                      onQuickRepay: s.isActiveDebtor
                          ? () => showAddPaymentSheet(context, store, s)
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.brand,
        foregroundColor: p.brandOn,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onPressed: () async {
          final customer = await showAddDebtSheet(context, store);
          if (customer != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Записано в архив «${customer.name}»'),
                action: SnackBarAction(
                  label: 'Открыть',
                  textColor: const Color(0xFF7DE2B8),
                  onPressed: () => _openCustomer(context, customer),
                ),
              ),
            );
          }
        },
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Долг',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  String _shortSortLabel(CustomerSort sort) {
    switch (sort) {
      case CustomerSort.highestDebt:
        return 'Больший долг';
      case CustomerSort.lowestDebt:
        return 'Меньший долг';
      case CustomerSort.newestActivity:
        return 'Недавние';
      case CustomerSort.oldestActivity:
        return 'Давние';
      case CustomerSort.nameAsc:
        return 'А–Я';
      case CustomerSort.mostOperations:
        return 'Частые';
    }
  }

  int? _filterCount(LedgerStore store, CustomerFilter f) {
    switch (f) {
      case CustomerFilter.all:
        return store.customers.length;
      case CustomerFilter.active:
        return store.activeDebtorsCount;
      case CustomerFilter.large:
        return store.largeDebtorsCount;
      case CustomerFilter.closed:
        return store.closedCustomersCount;
      case CustomerFilter.recent7d:
        return null;
    }
  }
}

class _CustomerRowCard extends StatelessWidget {
  final CustomerSummary summary;
  final CurrencyOption currency;
  final bool isTopDebtor;
  final bool isLargeDebt;
  final VoidCallback onTap;
  final VoidCallback? onQuickRepay;

  const _CustomerRowCard({
    required this.summary,
    required this.currency,
    required this.isTopDebtor,
    required this.isLargeDebt,
    required this.onTap,
    this.onQuickRepay,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = summary.customer;

    return LedgerCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              CustomerMonogram(name: c.name, size: 46, isClosed: summary.isClosed),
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
                            style: TextStyle(
                              color: p.ink,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        if (isTopDebtor) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.workspace_premium_rounded, size: 16, color: p.brass),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitleText(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.inkSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (summary.isClosed)
                    StatusPill(
                      label: 'Погашено',
                      color: p.paid,
                      background: p.paidSoft,
                      icon: Icons.check_rounded,
                    )
                  else
                    Text(
                      MoneyFmt.format(summary.balance.abs(), currency),
                      style: TextStyle(
                        color: summary.isAdvance ? p.paid : p.debt,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                  const SizedBox(height: 3),
                  Text(
                    summary.isClosed && summary.lastPaymentAt != null
                        ? MoneyFmt.dateRu(summary.lastPaymentAt!)
                        : (isLargeDebt ? 'Крупный долг' : MoneyFmt.dateRu(summary.lastActivityAt)),
                    style: TextStyle(
                      color: isLargeDebt && !summary.isClosed ? p.brass : p.inkTertiary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Полоска прогресса погашения, если клиент уже частично возвращал долг
          if (summary.isActiveDebtor && summary.totalPaid > 0.009) ...[
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: summary.repaidRatio,
                      minHeight: 4.5,
                      backgroundColor: p.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation(p.paid),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'погасил ${MoneyFmt.shortNumber(summary.totalPaid)}',
                  style: TextStyle(
                    color: p.paid,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: HisoblyTheme.tabular,
                  ),
                ),
                if (onQuickRepay != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onQuickRepay,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: p.paidSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Погасить',
                        style: TextStyle(color: p.paid, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ] else if (summary.isActiveDebtor && onQuickRepay != null) ...[
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: onQuickRepay,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Записать оплату',
                      style: TextStyle(color: p.ink, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _subtitleText() {
    final ops = '${summary.totalOperations} опер.';
    final c = summary.customer;
    if (c.address != null && c.address!.isNotEmpty) {
      return '$ops · ${c.address}';
    }
    if (c.phone != null && c.phone!.isNotEmpty) {
      return '$ops · ${c.phone}';
    }
    return summary.isClosed ? 'Архив · $ops' : ops;
  }
}
