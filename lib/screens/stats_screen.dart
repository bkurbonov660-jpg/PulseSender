import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' as intl;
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
        builder: (_) => CustomerArchiveScreen(
          store: store,
          customerId: customer.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currency = store.currency;
    final totalIssued = store.totalIssuedEver;
    final totalRepaid = store.totalRepaidEver;
    final totalOutstanding = store.totalOutstandingDebt;
    final topList = store.topDebtorsList;
    final maxDebtor = topList.isNotEmpty ? topList.first.balance : 1.0;
    final days = store.last7DaysActivity;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
          children: [
            Text(
              'Статистика',
              style: TextStyle(
                color: p.ink,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Кто должен больше всех и общая картина возвратов',
              style: TextStyle(color: p.inkSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Donut card: Выдано vs Погашено
            LedgerCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: _RecoveryDonutPainter(
                        ratio: store.globalRepaidRatio,
                        paidColor: p.paid,
                        debtColor: p.debt,
                        trackColor: p.surfaceMuted,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(store.globalRepaidRatio * 100).round()}%',
                              style: TextStyle(
                                color: p.ink,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                fontFeatures: HisoblyTheme.tabular,
                              ),
                            ),
                            Text(
                              'возврат',
                              style: TextStyle(
                                color: p.inkTertiary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LegendRow(
                          dotColor: p.debt,
                          label: 'Остаток долга',
                          value: MoneyFmt.format(totalOutstanding, currency),
                        ),
                        const SizedBox(height: 12),
                        _LegendRow(
                          dotColor: p.paid,
                          label: 'Всего погашено',
                          value: MoneyFmt.format(totalRepaid, currency),
                        ),
                        const SizedBox(height: 12),
                        _LegendRow(
                          dotColor: p.inkTertiary,
                          label: 'Выдано за всё время',
                          value: MoneyFmt.format(totalIssued, currency),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // KPI grid
            Row(
              children: [
                Expanded(
                  child: _KpiTile(
                    label: 'Средний долг',
                    value: MoneyFmt.format(store.averageActiveDebt, currency),
                    sub: 'на 1 должника',
                    color: p.ink,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiTile(
                    label: 'Операций',
                    value: '${store.transactions.length}',
                    sub: '${store.customers.length} клиентов',
                    color: p.brand,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _KpiTile(
                    label: 'Активных',
                    value: '${store.activeDebtorsCount}',
                    sub: 'с остатком > 0',
                    color: p.debt,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiTile(
                    label: 'Закрытых',
                    value: '${store.closedCustomersCount}',
                    sub: 'в архиве',
                    color: p.paid,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Top debtors ranking
            Row(
              children: [
                Icon(Icons.leaderboard_rounded, size: 20, color: p.brass),
                const SizedBox(width: 8),
                Text(
                  'У кого самый большой долг',
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (topList.isEmpty)
              const LedgerCard(
                child: EmptyStateBlock(
                  icon: Icons.emoji_events_outlined,
                  title: 'Нет активных должников',
                  subtitle: 'Когда появятся открытые долги, здесь отобразится рейтинг крупнейших.',
                ),
              )
            else
              LedgerCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (var i = 0; i < topList.length; i++) ...[
                      _TopDebtorBar(
                        rank: i + 1,
                        summary: topList[i],
                        currency: currency,
                        ratioToMax: maxDebtor > 0 ? (topList[i].balance / maxDebtor).clamp(0.04, 1.0) : 0,
                        shareOfTotal: totalOutstanding > 0
                            ? ((topList[i].balance / totalOutstanding) * 100).round()
                            : 0,
                        onTap: () => _openCustomer(context, topList[i].customer),
                      ),
                      if (i < topList.length - 1) const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 18),

            // 7-day activity chart
            Text(
              'Движение за 7 дней',
              style: TextStyle(
                color: p.ink,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            LedgerCard(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 150,
                    child: CustomPaint(
                      painter: _WeeklyBarsPainter(
                        days: days,
                        debtColor: p.debt,
                        paidColor: p.paid,
                        gridColor: p.hairline,
                        labelColor: p.inkTertiary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _MiniKey(color: p.debt, label: 'Выдано'),
                      const SizedBox(width: 20),
                      _MiniKey(color: p.paid, label: 'Погашено'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color dotColor;
  final String label;
  final String value;

  const _LegendRow({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: p.inkSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
              Text(
                value,
                style: TextStyle(
                  color: p.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: HisoblyTheme.tabular,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LedgerCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.inkSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              fontFeatures: HisoblyTheme.tabular,
            ),
          ),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: p.inkTertiary, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _TopDebtorBar extends StatelessWidget {
  final int rank;
  final CustomerSummary summary;
  final CurrencyOption currency;
  final double ratioToMax;
  final int shareOfTotal;
  final VoidCallback onTap;

  const _TopDebtorBar({
    required this.rank,
    required this.summary,
    required this.currency,
    required this.ratioToMax,
    required this.shareOfTotal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final barColor = rank == 1 ? p.debt : (rank == 2 ? p.brass : p.brand);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  '$rank',
                  style: TextStyle(
                    color: rank == 1 ? p.brass : p.inkTertiary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: HisoblyTheme.tabular,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  summary.customer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                MoneyFmt.format(summary.balance, currency),
                style: TextStyle(
                  color: barColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFeatures: HisoblyTheme.tabular,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$shareOfTotal%',
                style: TextStyle(
                  color: p.inkTertiary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: HisoblyTheme.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: ratioToMax,
                minHeight: 7,
                backgroundColor: p.surfaceMuted,
                valueColor: AlwaysStoppedAnimation(barColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniKey extends StatelessWidget {
  final Color color;
  final String label;

  const _MiniKey({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: p.inkSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _RecoveryDonutPainter extends CustomPainter {
  final double ratio;
  final Color paidColor;
  final Color debtColor;
  final Color trackColor;

  _RecoveryDonutPainter({
    required this.ratio,
    required this.paidColor,
    required this.debtColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const stroke = 13.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (ratio <= 0 && debtColor.a > 0) {
      final debtPaint = Paint()
        ..color = debtColor.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, debtPaint);
      return;
    }

    final start = -math.pi / 2;
    final paidSweep = (math.pi * 2 * ratio).clamp(0.0, math.pi * 2);
    final debtSweep = math.pi * 2 - paidSweep;

    if (debtSweep > 0.04) {
      final debtPaint = Paint()
        ..color = debtColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start + paidSweep, debtSweep, false, debtPaint);
    }

    if (paidSweep > 0.02) {
      final paidPaint = Paint()
        ..color = paidColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start, paidSweep, false, paidPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RecoveryDonutPainter old) =>
      old.ratio != ratio || old.paidColor != paidColor || old.debtColor != debtColor;
}

class _WeeklyBarsPainter extends CustomPainter {
  final List<({DateTime day, double issued, double repaid})> days;
  final Color debtColor;
  final Color paidColor;
  final Color gridColor;
  final Color labelColor;

  _WeeklyBarsPainter({
    required this.days,
    required this.debtColor,
    required this.paidColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bottomLabelH = 22.0;
    final chartH = size.height - bottomLabelH - 6;

    double maxVal = 1;
    for (final d in days) {
      if (d.issued > maxVal) maxVal = d.issued;
      if (d.repaid > maxVal) maxVal = d.repaid;
    }

    // Subtle horizontal lines
    final gridPaint = Paint()..color = gridColor..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = chartH * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotW = size.width / days.length;
    final barW = math.min(11.0, slotW * 0.28);

    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final cx = slotW * i + slotW / 2;

      final issuedH = d.issued > 0 ? math.max(5.0, (d.issued / maxVal) * (chartH - 4)) : 0.0;
      final repaidH = d.repaid > 0 ? math.max(5.0, (d.repaid / maxVal) * (chartH - 4)) : 0.0;

      if (issuedH > 0) {
        final r = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW - 2, chartH - issuedH, barW, issuedH),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(r, Paint()..color = debtColor);
      }

      if (repaidH > 0) {
        final r = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx + 2, chartH - repaidH, barW, repaidH),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(r, Paint()..color = paidColor);
      }

      final dayShort = intl.DateFormat('E', 'ru_RU').format(d.day);
      final tp = TextPainter(
        text: TextSpan(
          text: dayShort,
          style: TextStyle(color: labelColor, fontSize: 11, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, size.height - bottomLabelH + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyBarsPainter old) => true;
}
