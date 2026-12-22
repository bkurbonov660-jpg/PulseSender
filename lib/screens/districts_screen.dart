import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/hisobly_widgets.dart';
import 'customer_archive_screen.dart';

class DistrictsScreen extends StatefulWidget {
  final LedgerStore store;
  final bool isDesktop;

  const DistrictsScreen({
    super.key,
    required this.store,
    this.isDesktop = false,
  });

  @override
  State<DistrictsScreen> createState() => _DistrictsScreenState();
}

class _DistrictsScreenState extends State<DistrictsScreen> {
  String? _selectedKey;

  void _openDistrict(BuildContext context, DistrictSummary district) {
    if (widget.isDesktop) {
      setState(() => _selectedKey = district.key);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _DistrictDetailScreen(
          store: widget.store,
          districtKey: district.key,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final districts = store.districtSummaries;
    final totalOut = store.totalOutstandingDebt;
    final assignedCount = districts.where((d) => !d.isUnassigned).length;

    String? effectiveKey = _selectedKey;
    if (widget.isDesktop) {
      final exists = effectiveKey != null && districts.any((d) => d.key == effectiveKey);
      if (!exists && districts.isNotEmpty) {
        effectiveKey = districts.first.key;
      } else if (!exists) {
        effectiveKey = null;
      }
    }

    final listPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(bottom: BorderSide(color: p.hairline)),
          ),
          child: Row(
            children: [
              const Text(
                'Районы',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2),
              ),
              const SizedBox(width: 8),
              const HelpHintButton(
                size: 19,
                title: 'Долги по районам',
                tips: [
                  'Клиенты с одинаковым адресом или населённым пунктом объединяются в один район автоматически.',
                  'Если указать «Бустон, ул. Навои 5» и «Бустон, дом 12» — оба попадут в район «Бустон» (часть до первой запятой).',
                  'Если адрес без запятой (например, «Адрес Б») — район называется «Адрес Б».',
                ],
              ),
              const Spacer(),
              Text(
                '$assignedCount р-н.',
                style: TextStyle(
                  color: p.inkSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFeatures: HisoblyTheme.tabular,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              // Sort strip
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: DistrictSort.values.map((s) {
                    final sel = store.districtSort == s;
                    return GestureDetector(
                      onTap: () => store.setDistrictSort(s),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? p.brand : p.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: sel ? p.brand : p.hairline),
                        ),
                        child: Text(
                          s.label,
                          style: TextStyle(
                            color: sel ? p.brandOn : p.inkSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              if (districts.isEmpty)
                const LedgerCard(
                  child: EmptyStateBlock(
                    icon: Icons.location_city_outlined,
                    title: 'Районов пока нет',
                    subtitle: 'При добавлении долга укажите адрес или населённый пункт — клиенты сами соберутся по районам.',
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < districts.length; i++) ...[
                      _DistrictCard(
                        district: districts[i],
                        currency: store.currency,
                        totalShopDebt: totalOut,
                        selected: widget.isDesktop && districts[i].key == effectiveKey,
                        isLargest: i == 0 &&
                            !districts[i].isUnassigned &&
                            districts[i].outstandingDebt > 0 &&
                            store.districtSort == DistrictSort.highestDebt,
                        onTap: () => _openDistrict(context, districts[i]),
                      ),
                      if (i < districts.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );

    if (widget.isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(width: 380, child: listPane),
            VerticalDivider(width: 1, thickness: 1, color: p.hairline),
            Expanded(
              child: effectiveKey != null
                  ? _DistrictDetailPane(
                      key: ValueKey(effectiveKey),
                      store: store,
                      districtKey: effectiveKey,
                      embedded: true,
                    )
                  : const EmptyStateBlock(
                      icon: Icons.location_city_outlined,
                      title: 'Выберите район слева',
                      subtitle: 'Здесь появятся все клиенты и общая сумма долга этого района.',
                    ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: listPane),
    );
  }
}

class _DistrictCard extends StatelessWidget {
  final DistrictSummary district;
  final CurrencyOption currency;
  final double totalShopDebt;
  final bool selected;
  final bool isLargest;
  final VoidCallback onTap;

  const _DistrictCard({
    required this.district,
    required this.currency,
    required this.totalShopDebt,
    required this.selected,
    required this.isLargest,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final share = totalShopDebt > 0
        ? (district.outstandingDebt / totalShopDebt).clamp(0.0, 1.0)
        : 0.0;
    final sharePct = (share * 100).round();

    return LedgerCard(
      color: selected ? p.brandSoft : p.surface,
      border: Border.all(
        color: selected ? p.brand.withValues(alpha: 0.4) : p.hairline,
      ),
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: district.isUnassigned ? p.surfaceMuted : (isLargest ? p.brassSoft : p.brandSoft),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  district.isUnassigned
                      ? Icons.location_off_outlined
                      : Icons.location_on_outlined,
                  size: 18,
                  color: district.isUnassigned ? p.inkSecondary : (isLargest ? p.brass : p.brand),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            district.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (isLargest) ...[
                          const SizedBox(width: 5),
                          Icon(Icons.star_rounded, size: 14, color: p.brass),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${district.activeDebtorsCount} должн. · ${district.closedCustomersCount} арх.',
                      style: TextStyle(
                        color: p.inkSecondary,
                        fontSize: 11.5,
                        fontFeatures: HisoblyTheme.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (district.outstandingDebt <= 0.009)
                      StatusPill(label: 'Закрыт', color: p.paid, background: p.paidSoft)
                    else
                      Text(
                        MoneyFmt.format(district.outstandingDebt, currency),
                        style: TextStyle(
                          color: p.debt,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                    if (district.outstandingDebt > 0.009)
                      Text(
                        '$sharePct% книги',
                        style: TextStyle(
                          color: p.inkTertiary,
                          fontSize: 11,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (district.outstandingDebt > 0.009) ...[
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: share.clamp(0.02, 1.0),
                minHeight: 4.5,
                backgroundColor: p.surfaceMuted,
                valueColor: AlwaysStoppedAnimation(isLargest ? p.debt : p.brand),
              ),
            ),
            if (district.topDebtor != null) ...[
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Макс.: ${district.topDebtor!.customer.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    MoneyFmt.format(district.topDebtor!.balance, currency),
                    style: TextStyle(
                      color: p.ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: HisoblyTheme.tabular,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _DistrictDetailScreen extends StatelessWidget {
  final LedgerStore store;
  final String districtKey;

  const _DistrictDetailScreen({
    required this.store,
    required this.districtKey,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final d = store.districtByKey(districtKey);
        return Scaffold(
          appBar: AppBar(title: Text(d?.name ?? 'Район')),
          body: _DistrictDetailPane(
            store: store,
            districtKey: districtKey,
            embedded: false,
          ),
        );
      },
    );
  }
}

class _DistrictDetailPane extends StatefulWidget {
  final LedgerStore store;
  final String districtKey;
  final bool embedded;

  const _DistrictDetailPane({
    super.key,
    required this.store,
    required this.districtKey,
    required this.embedded,
  });

  @override
  State<_DistrictDetailPane> createState() => _DistrictDetailPaneState();
}

class _DistrictDetailPaneState extends State<_DistrictDetailPane> {
  int _tab = 0; // 0 = активные, 1 = все, 2 = закрытые

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final p = context.palette;
        final d = widget.store.districtByKey(widget.districtKey);
        if (d == null) {
          return const EmptyStateBlock(icon: Icons.location_off_outlined, title: 'Район пуст');
        }

        final currency = widget.store.currency;
        final filtered = d.clients.where((c) {
          if (_tab == 0) return c.isActiveDebtor;
          if (_tab == 2) return c.isClosed;
          return true;
        }).toList();

        return Column(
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
                    Icon(
                      d.isUnassigned ? Icons.location_off_outlined : Icons.location_on_outlined,
                      color: p.brand,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.ink, fontSize: 16.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (!d.isUnassigned)
                      FilledButton.icon(
                        onPressed: () => showAddDebtSheet(
                          context,
                          widget.store,
                          initialAddress: d.name,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Долг сюда'),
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
                      12,
                      widget.embedded ? 18 : 12,
                      24,
                    ),
                    children: [
                      // District summary strip
                      LedgerCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _Metric(
                                    label: 'Долг района',
                                    value: MoneyFmt.format(d.outstandingDebt, currency),
                                    color: d.outstandingDebt > 0 ? p.debt : p.paid,
                                  ),
                                ),
                                Container(width: 1, height: 30, color: p.hairline),
                                Expanded(
                                  child: _Metric(
                                    label: 'Погашено',
                                    value: MoneyFmt.format(d.totalPaid, currency),
                                    color: p.paid,
                                    center: true,
                                  ),
                                ),
                                Container(width: 1, height: 30, color: p.hairline),
                                Expanded(
                                  child: _Metric(
                                    label: 'Клиентов',
                                    value: '${d.totalClients}',
                                    color: p.ink,
                                    end: true,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: d.repaidRatio,
                                minHeight: 4.5,
                                backgroundColor: p.surfaceMuted,
                                valueColor: AlwaysStoppedAnimation(p.paid),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (!widget.embedded && !d.isUnassigned) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 40,
                          child: FilledButton.icon(
                            onPressed: () => showAddDebtSheet(
                              context,
                              widget.store,
                              initialAddress: d.name,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Добавить долг в этот район'),
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _SegBtn(label: 'Должны (${d.activeDebtorsCount})', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                          _SegBtn(label: 'Все (${d.totalClients})', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                          _SegBtn(label: 'Закрытые (${d.closedCustomersCount})', selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
                        ],
                      ),

                      const SizedBox(height: 8),

                      if (filtered.isEmpty)
                        const LedgerCard(
                          child: EmptyStateBlock(icon: Icons.people_outline_rounded, title: 'Список пуст'),
                        )
                      else
                        LedgerCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                InkWell(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => CustomerArchiveScreen(
                                        store: widget.store,
                                        customerId: filtered[i].customer.id,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    child: Row(
                                      children: [
                                        CustomerMonogram(
                                          name: filtered[i].customer.name,
                                          size: 36,
                                          isClosed: filtered[i].isClosed,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                filtered[i].customer.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                                              ),
                                              if (filtered[i].customer.address != null || filtered[i].customer.phone != null)
                                                Text(
                                                  [?filtered[i].customer.address, ?filtered[i].customer.phone].join(' · '),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(color: p.inkSecondary, fontSize: 11.5),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (filtered[i].isClosed)
                                          StatusPill(label: 'Закрыт', color: p.paid, background: p.paidSoft)
                                        else
                                          Text(
                                            MoneyFmt.format(filtered[i].balance, currency),
                                            style: TextStyle(
                                              color: p.debt,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: HisoblyTheme.tabular,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (i < filtered.length - 1) Divider(color: p.hairline, indent: 58),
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
      },
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool center;
  final bool end;

  const _Metric({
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
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.palette.inkSecondary, fontSize: 11)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegBtn({required this.label, required this.selected, required this.onTap});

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
          style: TextStyle(color: selected ? p.brandOn : p.inkSecondary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
