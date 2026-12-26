import 'package:flutter/widgets.dart';

import 'store.dart';
import 'theme.dart';

/// Pulsante a pillola, alto almeno 48.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    required this.onTap,
    this.color = ink,
    this.textColor,
    this.height = 56,
    this.selected,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Color? textColor;
  final double height;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Tap(
      label: label,
      selected: selected,
      onTap: onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: height > 48 ? 12 : 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Opacity(
            opacity: off ? .6 : 1,
            child: Text(
              label,
              maxLines: 1,
              style: strong.copyWith(
                color: textColor ?? (color == ink ? white : ink),
                fontSize: 17,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Area toccabile con etichetta per i lettori di schermo.
class Tap extends StatelessWidget {
  const Tap({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.selected,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    selected: selected,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:
          onTap == null
              ? null
              : () {
                Feel.tick();
                onTap!();
              },
      child: child,
    ),
  );
}

class RoundIcon extends StatelessWidget {
  const RoundIcon({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.on = false,
  });

  final String label;
  final IconKind icon;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) => Tap(
    label: label,
    selected: on,
    onTap: onTap,
    child: Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? white : ink,
        shape: BoxShape.circle,
      ),
      child: LineIcon(icon, color: on ? ink : white),
    ),
  );
}

enum IconKind { back, symbols, waves, clock, friends, star }

class LineIcon extends StatelessWidget {
  const LineIcon(this.kind, {super.key, this.color = ink, this.size = 26});
  final IconKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _IconPainter(kind, color));
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.kind, this.color);
  final IconKind kind;
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 24);
    final p =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
    switch (kind) {
      case IconKind.back:
        c.drawPath(
          Path()
            ..moveTo(15, 5)
            ..lineTo(8, 12)
            ..lineTo(15, 19),
          p,
        );
      case IconKind.symbols:
        c.drawCircle(const Offset(7, 7), 4, p);
        c.drawPath(
          Path()..addPolygon(const [
            Offset(17, 3),
            Offset(21, 10),
            Offset(13, 10),
          ], true),
          p,
        );
        c.drawRect(const Rect.fromLTWH(3.5, 14, 7, 7), p);
        c.drawPath(
          Path()..addPolygon(const [
            Offset(17, 13),
            Offset(21, 17.5),
            Offset(17, 22),
            Offset(13, 17.5),
          ], true),
          p,
        );
      case IconKind.waves:
        for (final y in [8.0, 16.0]) {
          final w = Path()..moveTo(2, y);
          for (var x = 2.0; x < 20; x += 10) {
            w
              ..quadraticBezierTo(x + 2.5, y - 4, x + 5, y)
              ..quadraticBezierTo(x + 7.5, y + 4, x + 10, y);
          }
          c.drawPath(w, p);
        }
      case IconKind.clock:
        c.drawCircle(const Offset(12, 14), 8, p);
        c.drawLine(const Offset(12, 14), const Offset(12, 9.5), p);
        c.drawLine(const Offset(9.5, 2.5), const Offset(14.5, 2.5), p);
      case IconKind.friends:
        c.drawCircle(const Offset(8, 8), 4, p);
        c.drawCircle(const Offset(17, 9), 3, p);
        c.drawPath(
          Path()
            ..moveTo(2, 20)
            ..quadraticBezierTo(2, 14, 8, 14)
            ..quadraticBezierTo(14, 14, 14, 20)
            ..moveTo(17, 15)
            ..quadraticBezierTo(22, 15, 22, 20),
          p,
        );
      case IconKind.star:
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final o =
              const Offset(12, 12.6) +
              Offset.fromDirection(-1.5708 + i * .62832, i.isEven ? 10.5 : 4.6);
          i == 0 ? star.moveTo(o.dx, o.dy) : star.lineTo(o.dx, o.dy);
        }
        c.drawPath(star..close(), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_IconPainter o) => o.color != color || o.kind != kind;
}

/// Riga di vasi o tessere di pari larghezza.
class EvenRow extends StatelessWidget {
  const EvenRow(this.children, {super.key, this.gap = 10});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(child: children[i]),
      ],
    ],
  );
}
