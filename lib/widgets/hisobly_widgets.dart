import 'package:material_ui/material_ui.dart';
import '../theme/hisobly_theme.dart';

/// Classic crisp bordered container with gentle neutral surface.
class LedgerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Border? border;
  final double radius;

  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.onTap,
    this.color,
    this.border,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: p.hairline, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

class CustomerMonogram extends StatelessWidget {
  final String name;
  final double size;
  final bool isClosed;

  const CustomerMonogram({
    super.key,
    required this.name,
    this.size = 36,
    this.isClosed = false,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].characters.take(2).toString().toUpperCase();
    }
    return '${parts[0].characters.first}${parts[1].characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isClosed ? p.paidSoft : p.brandSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: (isClosed ? p.paid : p.brand).withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      child: Text(
        _initials,
        style: TextStyle(
          color: isClosed ? p.paid : p.brand,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact "?" help hint badge placed next to headers, buttons, and forms.
class HelpHintButton extends StatelessWidget {
  final String title;
  final List<String> tips;
  final double size;

  const HelpHintButton({
    super.key,
    required this.title,
    required this.tips,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: 'Подсказка: $title',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => showHelpDialog(context, title: title, tips: tips),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.surfaceMuted,
            shape: BoxShape.circle,
            border: Border.all(color: p.hairline),
          ),
          child: Text(
            '?',
            style: TextStyle(
              color: p.inkSecondary,
              fontSize: size * 0.62,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showHelpDialog(
  BuildContext context, {
  required String title,
  required List<String> tips,
}) {
  final p = context.palette;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
      contentPadding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
      title: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.brandSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '?',
              style: TextStyle(color: p.brand, fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: p.ink, fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < tips.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(color: p.brand, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      tips[i],
                      style: TextStyle(color: p.ink, fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
              if (i < tips.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Понятно'),
        ),
      ],
    ),
  );
}

Future<void> showFullGuideDialog(BuildContext context) {
  final p = context.palette;
  const steps = <(String, String)>[
    ('1. Записать долг', 'Нажмите «+ Долг». Имя и сумма обязательны, телефон, адрес и заметка — по желанию.'),
    ('2. Один клиент — один архив', 'Если тот же человек снова возьмёт долг, введите его имя — запись добавится в общую историю с пересчётом остатка.'),
    ('3. Погашение без ошибок', 'Нельзя погасить больше оставшегося долга (например, при долге 500 нельзя ввести 600). Когда долг стал 0, карточка автоматически переходит в «Архив → Закрытые».'),
    ('4. Фильтры и поиск', 'Сортируйте по самому большому долгу, ищите по имени, телефону или адресу. Карточка «Топ» показывает самого крупного должника.'),
    ('5. Отчёты', 'Переключайте «Неделя», «Месяц» и «Год» — смотрите сколько выдано, сколько погашено и рейтинг должников.'),
    ('6. Телефон и ПК', 'На телефоне вкладки внизу. На ПК — меню слева и двухпанельный режим: список клиентов слева, история выбранного клиента справа.'),
  ];

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          const HisoblyLogoMark(size: 26),
          const SizedBox(width: 10),
          Text('Инструкция Hisobly', style: TextStyle(color: p.ink, fontSize: 16.5, fontWeight: FontWeight.w700)),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[i].$1,
                        style: TextStyle(color: p.brand, fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$2,
                        style: TextStyle(color: p.ink, fontSize: 12.8, height: 1.38),
                      ),
                    ],
                  ),
                ),
                if (i < steps.length - 1) Divider(color: p.hairline),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Закрыть'),
        ),
      ],
    ),
  );
}

class HisoblyLogoMark extends StatelessWidget {
  final double size;
  const HisoblyLogoMark({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF2B4C7E),
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: CustomPaint(painter: _ClassicLogoPainter()),
    );
  }
}

class _ClassicLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final white = Paint()..color = Colors.white;
    final navy = Paint()..color = const Color(0xFF2B4C7E);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.2, w * 0.52, h * 0.6),
        Radius.circular(w * 0.07),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.35, h * 0.36, w * 0.3, h * 0.07),
        Radius.circular(w * 0.03),
      ),
      navy,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.35, h * 0.5, w * 0.22, h * 0.06),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFF1F7A52),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.35, h * 0.63, w * 0.16, h * 0.06),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFFB63E34),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class EmptyStateBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateBlock({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: p.inkTertiary),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.ink, fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.inkSecondary, fontSize: 12.5),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
