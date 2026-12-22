import 'package:material_ui/material_ui.dart';
import '../theme/hisobly_theme.dart';

/// Editorial card with subtle hairline border and ultra-light ambient depth.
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
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.border,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final box = Container(
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: border ?? Border.all(color: p.hairline, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.18 : 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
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
    return box;
  }
}

/// Calm editorial monogram avatar using muted earthy tones (no neon rainbows).
class CustomerMonogram extends StatelessWidget {
  final String name;
  final double size;
  final bool isClosed;

  const CustomerMonogram({
    super.key,
    required this.name,
    this.size = 46,
    this.isClosed = false,
  });

  static const _swatches = <Color>[
    Color(0xFF1F4E46),
    Color(0xFF7B4A35),
    Color(0xFF394D63),
    Color(0xFF6B5B2E),
    Color(0xFF53445E),
    Color(0xFF2D594A),
    Color(0xFF83483A),
    Color(0xFF3D5A5C),
  ];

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
    final hash = name.codeUnits.fold<int>(0, (a, b) => a + b);
    final bg = isClosed ? p.paidSoft : _swatches[hash % _swatches.length].withValues(alpha: 0.13);
    final fg = isClosed ? p.paid : _swatches[hash % _swatches.length];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedFg = (isDark && !isClosed) ? Color.lerp(fg, Colors.white, 0.45)! : fg;
    final resolvedBg = (isDark && !isClosed) ? fg.withValues(alpha: 0.28) : bg;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(
          color: isClosed ? p.paid.withValues(alpha: 0.25) : resolvedFg.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Text(
        _initials,
        style: TextStyle(
          color: resolvedFg,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class HisoblyLogoMark extends StatelessWidget {
  final double size;
  const HisoblyLogoMark({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.heroBg,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: CustomPaint(
        painter: _LogoMarkPainter(),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cream = Paint()..color = const Color(0xFFF6F4EF);
    final line = Paint()..color = const Color(0xFF0F4C3A);
    final gold = Paint()..color = const Color(0xFFD9A441);

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.2, w * 0.52, h * 0.6),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(rect, cream);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.39, w * 0.28, h * 0.065),
        Radius.circular(w * 0.03),
      ),
      line,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.52, w * 0.22, h * 0.055),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFF0F4C3A).withValues(alpha: 0.3),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.63, w * 0.16, h * 0.055),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFFB8422B).withValues(alpha: 0.8),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.58, h * 0.18, w * 0.09, h * 0.15),
      gold,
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
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.hairline),
              ),
              child: Icon(icon, size: 28, color: p.inkSecondary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.ink,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.inkSecondary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
