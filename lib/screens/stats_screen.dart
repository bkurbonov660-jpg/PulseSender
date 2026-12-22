import 'dart:math' as math;
import 'package:intl/intl.dart' as intl;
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
    final topList = store.topDebtorsList;
    final maxDebtor = topList.isNotEmpty ? topList.first.balance : 1.0;
    final totalOut = store.totalOutstandingDebt;
    final days = store.last7DaysActivity;

    final overviewCard = LedgerCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            height: 88,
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
                  style: TextStyle(color: p.ink, fontSize: 17, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatLine(dot: p.debt, label: 'Остаток', value: MoneyFmt.format(totalOut, currency)),
                const SizedBox(height: 6),
                _StatLine(dot: p.paid, label: 'Погашено', value: MoneyFmt.format(store.totalRepaidEver, currency)),
                const SizedBox(height: 6),
                _StatLine(dot: p.inkTertiary, label: 'Выдано', value: MoneyFmt.format(store.totalIssuedEver, currency)),
              ],
            ),
          ),
        ],
      ),
    );

    final kpiRow = LedgerCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Expanded(child: _MiniKpi(label: 'Средний', value: MoneyFmt.format(store.averageActiveDebt, currency), color: p.ink)),
          Container(width: 1, height: 26, color: p.hairline),
          Expanded(child: _MiniKpi(label: 'Актив.', value: '${store.activeDebtorsCount}', color: p.debt)),
          Container(width: 1, height: 26, color: p.hairline),
          Expanded(child: _MiniKpi(label: 'Закр.', value: '${store.closedCustomersCount}', color: p.paid)),
          Container(width: 1, height: 26, color: p.hairline),
          Expanded(child: _MiniKpi(label: 'Опер.', value: '${store.transactions.length}', color: p.brand)),
        ],
      ),
    );

    final topCard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
          child: Text('Крупнейшие должники', style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
        ),
        LedgerCard(
          padding: const EdgeInsets.all(12),
          child: topList.isEmpty
              ? const EmptyStateBlock(icon: Icons.leaderboard_outlined, title: 'Нет должников')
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
                                    width: 32,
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

    final weekCard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
          child: Text('За 7 дней', style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
        ),
        LedgerCard(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          child: Column(
            children: [
              SizedBox(
                height: 130,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BarsPainter(
                    days: days,
                    debtColor: p.debt,
                    paidColor: p.paid,
                    gridColor: p.hairline,
                    labelColor: p.inkTertiary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _KeyDot(color: p.debt, text: 'Выдано'),
                  const SizedBox(width: 16),
                  _KeyDot(color: p.paid, text: 'Погашено'),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Отчёты')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          if (wide) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: [overviewCard, const SizedBox(height: 10), kpiRow])),
                    const SizedBox(width: 14),
                    Expanded(child: weekCard),
                  ],
                ),
                const SizedBox(height: 14),
                topCard,
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
            children: [
              overviewCard,
              const SizedBox(height: 8),
              kpiRow,
              const SizedBox(height: 14),
              topCard,
              const SizedBox(height: 14),
              weekCard,
            ],
          );
        },
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  final Color dot;
  final String label;
  final String value;

  const _StatLine({required this.dot, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label, style: TextStyle(color: p.inkSecondary, fontSize: 12.5)),
        const Spacer(),
        Text(value, style: TextStyle(color: p.ink, fontSize: 13.5, fontWeight: FontWeight.w700, fontFeatures: HisoblyTheme.tabular)),
      ],
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniKpi({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800, fontFeatures: HisoblyTheme.tabular)),
          ),
          Text(label, style: TextStyle(color: context.palette.inkSecondary, fontSize: 11)),
        ],
      ),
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

  _DonutPainter({required this.ratio, required this.paidColor, required this.debtColor, required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 8;
    const stroke = 10.0;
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

class _BarsPainter extends CustomPainter {
  final List<({DateTime day, double issued, double repaid})> days;
  final Color debtColor;
  final Color paidColor;
  final Color gridColor;
  final Color labelColor;

  _BarsPainter({required this.days, required this.debtColor, required this.paidColor, required this.gridColor, required this.labelColor});

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 20.0;
    final chartH = size.height - labelH - 4;
    double maxVal = 1;
    for (final d in days) {
      if (d.issued > maxVal) maxVal = d.issued;
      if (d.repaid > maxVal) maxVal = d.repaid;
    }
    final grid = Paint()..color = gridColor..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = chartH * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final slotW = size.width / days.length;
    final barW = math.min(10.0, slotW * 0.28);
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final cx = slotW * i + slotW / 2;
      final ih = d.issued > 0 ? math.max(4.0, (d.issued / maxVal) * (chartH - 4)) : 0.0;
      final rh = d.repaid > 0 ? math.max(4.0, (d.repaid / maxVal) * (chartH - 4)) : 0.0;
      if (ih > 0) {
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(cx - barW - 1.5, chartH - ih, barW, ih), topLeft: const Radius.circular(3), topRight: const Radius.circular(3)), Paint()..color = debtColor);
      }
      if (rh > 0) {
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(cx + 1.5, chartH - rh, barW, rh), topLeft: const Radius.circular(3), topRight: const Radius.circular(3)), Paint()..color = paidColor);
      }
      final tp = TextPainter(
        text: TextSpan(text: intl.DateFormat('E', 'ru_RU').format(d.day), style: TextStyle(color: labelColor, fontSize: 10.5, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, size.height - labelH + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter old) => true;
}
