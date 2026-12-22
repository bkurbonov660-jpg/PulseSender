import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/ledger_models.dart';
import '../state/ledger_store.dart';
import '../theme/hisobly_theme.dart';
import '../widgets/hisobly_widgets.dart';
import 'customer_archive_screen.dart';

class StatsScreen extends StatelessWidget {
  final LedgerStore store;

  const StatsScreen({super.key, required this.store});

  void _openCustomer(BuildContext context, Customer customer) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomerArchiveScreen(store: store, customerId: customer.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currency = store.currency;
    final period = store.reportPeriod;
    final report = store.buildPeriodReport(period);
    final topList = store.topDebtorsList;
    final maxDebtor = topList.isNotEmpty ? topList.first.balance : 1.0;
    final totalOut = store.totalOutstandingDebt;

    final periodSwitcher = LedgerCard(
      padding: const EdgeInsets.all(4),
      radius: 10,
      color: p.surfaceMuted,
      child: Row(
        children: ReportPeriod.values.map((rp) {
          final selected = period == rp;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: () => store.setReportPeriod(rp),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? p.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: selected ? Border.all(color: p.hairline) : null,
                ),
                child: Text(
                  rp.label,
                  style: TextStyle(
                    color: selected ? p.brand : p.inkSecondary,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    final periodSummary = LedgerCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                report.title,
                style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              const HelpHintButton(
                size: 18,
                title: 'Отчёт за период',
                tips: [
                  '«Неделя» — понедельник–воскресенье текущей недели.',
                  '«Месяц» — разбивка текущего месяца по неделям.',
                  '«Год» — все 12 месяцев текущего года.',
                  '«Разница» = выдано минус погашено за выбранный период.',
                ],
              ),
              const Spacer(),
              Text(
                '${report.totalOperations} опер.',
                style: TextStyle(color: p.inkTertiary, fontSize: 12, fontFeatures: HisoblyTheme.tabular),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ReportMetric(
                  label: 'Выдано',
                  value: MoneyFmt.format(report.totalIssued, currency),
                  sub: '${report.debtCount} раз',
                  color: p.debt,
                ),
              ),
              Container(width: 1, height: 34, color: p.hairline),
              Expanded(
                child: _ReportMetric(
                  label: 'Погашено',
                  value: MoneyFmt.format(report.totalRepaid, currency),
                  sub: '${report.paymentCount} оплат',
                  color: p.paid,
                  center: true,
                ),
              ),
              Container(width: 1, height: 34, color: p.hairline),
              Expanded(
                child: _ReportMetric(
                  label: 'Разница',
                  value: MoneyFmt.format(report.net, currency, showSign: true),
                  sub: 'возврат ${(report.repaidRatio * 100).round()}%',
                  color: report.net > 0 ? p.debt : (report.net < 0 ? p.paid : p.ink),
                  end: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final chartCard = LedgerCard(
      padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            period == ReportPeriod.year
                ? 'Выдача и возвраты по месяцам'
                : (period == ReportPeriod.month ? 'Выдача и возвраты по неделям' : 'Выдача и возвраты за неделю'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _KeyDot(color: p.debt, text: 'Выдано'),
              _KeyDot(color: p.paid, text: 'Погашено'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 164,
            width: double.infinity,
            child: CustomPaint(
              painter: _PeriodBarsPainter(
                buckets: report.buckets,
                debtColor: p.debt,
                paidColor: p.paid,
                gridColor: p.hairline,
                labelColor: p.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );

    final breakdownTable = LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text('Период', style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Выдано', textAlign: TextAlign.right, style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Погашено', textAlign: TextAlign.right, style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          for (var i = 0; i < report.buckets.length; i++) ...[
            Builder(builder: (_) {
              final b = report.buckets[i];
              final muted = !b.hasActivity;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        b.fullLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: muted ? p.inkTertiary : p.ink,
                          fontSize: 12.5,
                          fontWeight: muted ? FontWeight.w500 : FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        b.issued > 0 ? MoneyFmt.shortNumber(b.issued) : '—',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: b.issued > 0 ? p.debt : p.inkTertiary,
                          fontSize: 12.5,
                          fontWeight: b.issued > 0 ? FontWeight.w700 : FontWeight.w500,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        b.repaid > 0 ? MoneyFmt.shortNumber(b.repaid) : '—',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: b.repaid > 0 ? p.paid : p.inkTertiary,
                          fontSize: 12.5,
                          fontWeight: b.repaid > 0 ? FontWeight.w700 : FontWeight.w500,
                          fontFeatures: HisoblyTheme.tabular,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (i < report.buckets.length - 1) Divider(color: p.hairline),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: p.brandSoft,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text('Итого', style: TextStyle(color: p.brand, fontSize: 12.5, fontWeight: FontWeight.w800)),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    MoneyFmt.shortNumber(report.totalIssued),
                    textAlign: TextAlign.right,
                    style: TextStyle(color: p.debt, fontSize: 12.5, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    MoneyFmt.shortNumber(report.totalRepaid),
                    textAlign: TextAlign.right,
                    style: TextStyle(color: p.paid, fontSize: 12.5, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final overallCard = LedgerCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('За всё время', style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(
                'возврат ${(store.globalRepaidRatio * 100).round()}%',
                style: TextStyle(color: p.paid, fontSize: 12, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CustomPaint(
                  painter: _DonutPainter(
                    ratio: store.globalRepaidRatio,
                    paidColor: p.paid,
                    debtColor: p.debt,
                    trackColor: p.surfaceMuted,
                  ),
                  child: Center(
                    child: Text(
                      '${(store.globalRepaidRatio * 100).round()}%',
                      style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    _KeyValueLine(label: 'Сейчас должны', value: MoneyFmt.format(totalOut, currency), color: p.debt),
                    const SizedBox(height: 5),
                    _KeyValueLine(label: 'Погашено всего', value: MoneyFmt.format(store.totalRepaidEver, currency), color: p.paid),
                    const SizedBox(height: 5),
                    _KeyValueLine(label: 'Средний долг', value: MoneyFmt.format(store.averageActiveDebt, currency), color: p.ink),
                    const SizedBox(height: 5),
                    _KeyValueLine(
                      label: 'Клиентов',
                      value: '${store.activeDebtorsCount} акт. / ${store.closedCustomersCount} арх.',
                      color: p.inkSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final topCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
          child: Row(
            children: [
              Text('Крупнейшие должники', style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              const HelpHintButton(
                size: 18,
                title: 'Рейтинг должников',
                tips: [
                  'Показывает активных клиентов с самым большим текущим остатком.',
                  'Нажмите на любую строку, чтобы открыть архив клиента.',
                ],
              ),
            ],
          ),
        ),
        LedgerCard(
          padding: const EdgeInsets.all(12),
          child: topList.isEmpty
              ? const EmptyStateBlock(icon: Icons.leaderboard_outlined, title: 'Активных долгов нет')
              : Column(
                  children: [
                    for (var i = 0; i < topList.length; i++) ...[
                      InkWell(
                        onTap: () => _openCustomer(context, topList[i].customer),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  SizedBox(
                                    width: 18,
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        color: i == 0 ? p.brass : p.inkTertiary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: HisoblyTheme.tabular,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      topList[i].customer.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: p.ink, fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    MoneyFmt.format(topList[i].balance, currency),
                                    style: TextStyle(
                                      color: i == 0 ? p.debt : p.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: HisoblyTheme.tabular,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      '${totalOut > 0 ? ((topList[i].balance / totalOut) * 100).round() : 0}%',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(color: p.inkTertiary, fontSize: 11, fontFeatures: HisoblyTheme.tabular),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Padding(
                                padding: const EdgeInsets.only(left: 18),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: maxDebtor > 0 ? (topList[i].balance / maxDebtor).clamp(0.03, 1.0) : 0,
                                    minHeight: 5,
                                    backgroundColor: p.surfaceMuted,
                                    valueColor: AlwaysStoppedAnimation(i == 0 ? p.debt : (i == 1 ? p.brass : p.brand)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < topList.length - 1) const SizedBox(height: 6),
                    ],
                  ],
                ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Отчёты'),
            SizedBox(width: 8),
            HelpHintButton(
              size: 20,
              title: 'Как читать отчёты',
              tips: [
                'Выберите период сверху: Неделя, Месяц или Год.',
                'График и таблица показывают суммы выданных долгов и полученных оплат.',
                'Ниже видна сводка за всё время и рейтинг крупнейших должников.',
              ],
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 820;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: wide
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(width: 340, child: periodSwitcher),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  periodSummary,
                                  const SizedBox(height: 12),
                                  chartCard,
                                  const SizedBox(height: 12),
                                  breakdownTable,
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  overallCard,
                                  const SizedBox(height: 14),
                                  topCard,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                      children: [
                        periodSwitcher,
                        const SizedBox(height: 10),
                        periodSummary,
                        const SizedBox(height: 10),
                        chartCard,
                        const SizedBox(height: 10),
                        breakdownTable,
                        const SizedBox(height: 14),
                        overallCard,
                        const SizedBox(height: 14),
                        topCard,
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;
  final bool center;
  final bool end;

  const _ReportMetric({
    required this.label,
    required this.value,
    required this.sub,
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
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(color: color, fontSize: 14.5, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
            ),
          ),
          Text(sub, style: TextStyle(color: context.palette.inkTertiary, fontSize: 10.5)),
        ],
      ),
    );
  }
}

class _KeyValueLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KeyValueLine({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: context.palette.inkSecondary, fontSize: 12)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular),
        ),
      ],
    );
  }
}

class _KeyDot extends StatelessWidget {
  final Color color;
  final String text;

  const _KeyDot({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: context.palette.inkSecondary, fontSize: 11.5)),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double ratio;
  final Color paidColor;
  final Color debtColor;
  final Color trackColor;

  _DonutPainter({
    required this.ratio,
    required this.paidColor,
    required this.debtColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 7;
    const stroke = 8.5;
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(center, r, Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = stroke);
    final start = -math.pi / 2;
    final paidSweep = (math.pi * 2 * ratio).clamp(0.0, math.pi * 2);
    final debtSweep = math.pi * 2 - paidSweep;
    if (debtSweep > 0.03) {
      canvas.drawArc(rect, start + paidSweep, debtSweep, false, Paint()..color = debtColor.withValues(alpha: 0.85)..style = PaintingStyle.stroke..strokeWidth = stroke);
    }
    if (paidSweep > 0.02) {
      canvas.drawArc(rect, start, paidSweep, false, Paint()..color = paidColor..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.ratio != ratio;
}

class _PeriodBarsPainter extends CustomPainter {
  final List<PeriodBucket> buckets;
  final Color debtColor;
  final Color paidColor;
  final Color gridColor;
  final Color labelColor;

  _PeriodBarsPainter({
    required this.buckets,
    required this.debtColor,
    required this.paidColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const labelH = 22.0;
    const topPad = 8.0;
    final chartH = size.height - labelH - topPad;

    double maxVal = 1;
    for (final b in buckets) {
      if (b.issued > maxVal) maxVal = b.issued;
      if (b.repaid > maxVal) maxVal = b.repaid;
    }

    final grid = Paint()..color = gridColor..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = topPad + chartH * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final slotW = size.width / buckets.length;
    final barW = math.max(3.5, math.min(12.0, slotW * 0.30));
    final gap = math.min(2.0, slotW * 0.06);
    final baseY = topPad + chartH;

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final cx = slotW * i + slotW / 2;
      final ih = b.issued > 0 ? math.max(4.0, (b.issued / maxVal) * (chartH - 2)) : 0.0;
      final rh = b.repaid > 0 ? math.max(4.0, (b.repaid / maxVal) * (chartH - 2)) : 0.0;

      if (ih > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - barW - gap / 2, baseY - ih, barW, ih),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()..color = debtColor,
        );
      }
      if (rh > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx + gap / 2, baseY - rh, barW, rh),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()..color = paidColor,
        );
      }

      // Skip crowded labels on very narrow mobile 12-month chart
      final skipOdd = buckets.length == 12 && slotW < 28 && i.isOdd;
      if (!skipOdd) {
        final tp = TextPainter(
          text: TextSpan(
            text: b.shortLabel,
            style: TextStyle(
              color: labelColor,
              fontSize: buckets.length == 12 ? 9.5 : 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, baseY + 6));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PeriodBarsPainter old) => true;
}
