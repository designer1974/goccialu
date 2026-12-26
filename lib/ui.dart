import 'package:flutter/widgets.dart';

import 'i18n.dart';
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
    this.wide = false,
  });

  /// Più spazio ai lati, quando la larghezza segue il testo.
  final bool wide;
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
        padding: EdgeInsets.symmetric(
          horizontal: wide ? 16 : (height > 48 ? 12 : 5),
        ),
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
    container: true,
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

enum IconKind {
  back,
  symbols,
  waves,
  clock,
  friends,
  star,
  undo,
  bulb,
  magic,
  plus,
  question,
  lock,
}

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
    if (isRtl && (kind == IconKind.back || kind == IconKind.undo)) {
      c.translate(24, 0);
      c.scale(-1, 1);
    }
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
      case IconKind.undo:
        c.drawPath(
          Path()
            ..moveTo(9, 4)
            ..lineTo(4, 9)
            ..lineTo(9, 14)
            ..moveTo(4, 9)
            ..lineTo(14, 9)
            ..quadraticBezierTo(20, 9, 20, 14.5)
            ..quadraticBezierTo(20, 20, 14, 20)
            ..lineTo(9, 20),
          p,
        );
      case IconKind.bulb:
        c.drawPath(
          Path()
            ..moveTo(9, 17)
            ..quadraticBezierTo(9, 15, 7.4, 13.4)
            ..quadraticBezierTo(5.5, 11.4, 5.5, 9)
            ..quadraticBezierTo(5.5, 2.5, 12, 2.5)
            ..quadraticBezierTo(18.5, 2.5, 18.5, 9)
            ..quadraticBezierTo(18.5, 11.4, 16.6, 13.4)
            ..quadraticBezierTo(15, 15, 15, 17)
            ..close()
            ..moveTo(10, 21)
            ..lineTo(14, 21),
          p,
        );
      case IconKind.magic:
        for (final (x, y, r) in [(10.0, 13.0, 8.0), (19.0, 5.0, 4.0)]) {
          c.drawPath(
            Path()
              ..moveTo(x, y - r)
              ..quadraticBezierTo(x, y, x + r, y)
              ..quadraticBezierTo(x, y, x, y + r)
              ..quadraticBezierTo(x, y, x - r, y)
              ..quadraticBezierTo(x, y, x, y - r),
            Paint()..color = color,
          );
        }
      case IconKind.plus:
        c.drawLine(const Offset(12, 4), const Offset(12, 20), p);
        c.drawLine(const Offset(4, 12), const Offset(20, 12), p);
      case IconKind.question:
        c.drawPath(
          Path()
            ..moveTo(7.5, 8)
            ..quadraticBezierTo(7.5, 3.5, 12, 3.5)
            ..quadraticBezierTo(16.5, 3.5, 16.5, 7.6)
            ..quadraticBezierTo(16.5, 10.4, 13.8, 11.6)
            ..quadraticBezierTo(12, 12.5, 12, 15),
          p,
        );
        c.drawCircle(const Offset(12, 20), 1.6, Paint()..color = color);
      case IconKind.lock:
        c.drawPath(
          Path()
            ..moveTo(7.5, 11)
            ..lineTo(7.5, 8)
            ..quadraticBezierTo(7.5, 3, 12, 3)
            ..quadraticBezierTo(16.5, 3, 16.5, 8)
            ..lineTo(16.5, 11),
          p,
        );
        c.drawRect(const Rect.fromLTWH(5, 11, 14, 10), p);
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

/// Pulsante con l'icona sopra la scritta.
class IconPill extends StatelessWidget {
  const IconPill(
    this.label,
    this.icon, {
    super.key,
    required this.onTap,
    this.color = ink,
  });

  final String label;
  final IconKind icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final on = color == ink ? white : ink;
    return Tap(
      label: label,
      onTap: onTap,
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Opacity(
          opacity: onTap == null ? .5 : 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LineIcon(icon, color: on, size: 24),
              const SizedBox(height: 3),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: strong.copyWith(color: on, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pagina "Come si gioca".
class HelpSheet extends StatelessWidget {
  const HelpSheet({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: white,
    child: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              children: [
                Text(t('howto'), style: title.copyWith(fontSize: 28)),
                const SizedBox(height: 20),
                for (final (icon, color, key) in const [
                  (IconKind.waves, sky, 'h1'),
                  (IconKind.symbols, pink, 'h2'),
                  (IconKind.bulb, coral, 'h3'),
                  (IconKind.magic, yellow, 'h4'),
                  (IconKind.lock, cloud, 'h5'),
                  (IconKind.star, mint, 'h6'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: LineIcon(icon),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text(t(key), style: body)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Pill(t('gotIt'), onTap: onClose),
          ),
        ],
      ),
    ),
  );
}
