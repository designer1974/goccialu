import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'theme.dart';

const shapeCount = 4;
const magicShape = 1;

/// Uno strato di liquido. [amount] va da 0 a 1 durante il travaso.
class Layer {
  const Layer(this.color, {this.amount = 1, this.hidden = false});
  final int color;
  final double amount;
  final bool hidden;
}

/// Contorno del vaso in uno spazio 100 x 200, adattato a [s].
Path vesselPath(int shape, Size s) {
  final p = Path();
  switch (shape) {
    case 1:
      p
        ..moveTo(28, 4)
        ..lineTo(72, 4)
        ..lineTo(72, 26)
        ..quadraticBezierTo(97, 44, 97, 90)
        ..lineTo(97, 130)
        ..quadraticBezierTo(97, 196, 50, 196)
        ..quadraticBezierTo(3, 196, 3, 130)
        ..lineTo(3, 90)
        ..quadraticBezierTo(3, 44, 28, 26)
        ..close();
    case 2:
      p
        ..moveTo(26, 4)
        ..lineTo(74, 4)
        ..lineTo(74, 34)
        ..lineTo(97, 160)
        ..quadraticBezierTo(101, 196, 74, 196)
        ..lineTo(26, 196)
        ..quadraticBezierTo(-1, 196, 3, 160)
        ..lineTo(26, 34)
        ..close();
    case 3:
      p
        ..moveTo(4, 4)
        ..lineTo(96, 4)
        ..quadraticBezierTo(100, 110, 84, 140)
        ..quadraticBezierTo(74, 160, 78, 178)
        ..quadraticBezierTo(80, 196, 66, 196)
        ..lineTo(34, 196)
        ..quadraticBezierTo(20, 196, 22, 178)
        ..quadraticBezierTo(26, 160, 16, 140)
        ..quadraticBezierTo(0, 110, 4, 4)
        ..close();
    default:
      p
        ..moveTo(7, 4)
        ..lineTo(93, 4)
        ..lineTo(93, 150)
        ..quadraticBezierTo(93, 196, 50, 196)
        ..quadraticBezierTo(7, 196, 7, 150)
        ..close();
  }
  return p.transform(
    Matrix4.diagonal3Values(s.width / 100, s.height / 200, 1).storage,
  );
}

/// Un simbolo per ogni colore, per chi li distingue male.
void paintSymbol(Canvas c, int color, Offset o, double r, Color ink) {
  final p =
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .32
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
  Path poly(int n, double rot) =>
      Path()..addPolygon([
        for (var i = 0; i < n; i++)
          o + Offset.fromDirection(rot + i * 2 * math.pi / n, r),
      ], true);
  switch (color) {
    case 0:
      c.drawCircle(o, r * .85, p);
    case 1:
      c.drawPath(poly(3, -math.pi / 2), p);
    case 2:
      c.drawPath(poly(4, math.pi / 4), p);
    case 3:
      c.drawPath(
        Path()
          ..moveTo(o.dx - r, o.dy)
          ..quadraticBezierTo(o.dx - r / 2, o.dy - r, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + r / 2, o.dy + r, o.dx + r, o.dy),
        p,
      );
    case 4:
      c.drawPath(poly(4, 0), p);
    case 5:
      c.drawLine(o - Offset(r, 0), o + Offset(r, 0), p);
      c.drawLine(o - Offset(0, r), o + Offset(0, r), p);
    case 6:
      c.drawLine(o - Offset(r, r) * .75, o + Offset(r, r) * .75, p);
      c.drawLine(o + Offset(-r, r) * .75, o + Offset(r, -r) * .75, p);
    default:
      c.drawLine(o + Offset(-r, -r * .45), o + Offset(r, -r * .45), p);
      c.drawLine(o + Offset(-r, r * .45), o + Offset(r, r * .45), p);
  }
}

/// Mano con il pollice in su, disegnata a mano libera (nessuna emoji).
void paintThumb(Canvas canvas, Offset center, double size) {
  canvas.save();
  canvas.translate(center.dx - size / 2, center.dy - size / 2);
  canvas.scale(size / 24);
  final hand =
      Path()
        ..moveTo(8.5, 10.5)
        ..lineTo(12, 3)
        ..quadraticBezierTo(15.6, 2.6, 15.2, 6.4)
        ..lineTo(14.6, 9.4)
        ..lineTo(19.6, 9.4)
        ..quadraticBezierTo(22, 9.4, 21.7, 11.8)
        ..lineTo(20.4, 19)
        ..quadraticBezierTo(20, 21, 18, 21)
        ..lineTo(8.5, 21)
        ..close();
  final cuff =
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(2, 10, 7, 21.4),
          const Radius.circular(1.4),
        ),
      );
  final line =
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round;
  canvas
    ..drawPath(hand, Paint()..color = white)
    ..drawPath(hand, line)
    ..drawPath(cuff, Paint()..color = yellow)
    ..drawPath(cuff, line)
    ..restore();
}

void _paintStar(Canvas c, Offset o, double r, Color color) {
  final p = Path()..moveTo(o.dx, o.dy - r);
  for (final d in [Offset(r, 0), Offset(0, r), Offset(-r, 0), Offset(0, -r)]) {
    p.quadraticBezierTo(o.dx, o.dy, o.dx + d.dx, o.dy + d.dy);
  }
  c.drawPath(p, Paint()..color = color);
}

class VesselPainter extends CustomPainter {
  const VesselPainter({
    required this.shape,
    required this.liquids,
    this.layers = const [],
    this.angle = 0,
    this.edge = ink,
    this.symbols = false,
    this.thumb = 0,
    this.capped = false,
    this.magic = false,
    this.phase = 0,
    this.lock = 0,
  });

  final int shape;
  final List<Color> liquids;
  final List<Layer> layers;

  /// Inclinazione del vaso: il liquido resta orizzontale.
  final double angle;
  final Color edge;
  final bool symbols;

  /// Grandezza del pollice, 1 = normale.
  final double thumb;
  final bool capped;
  final bool magic;

  /// Da 0 a 1, fa scintillare il contenitore magico.
  final double phase;

  /// Colori che mancano per aprire il lucchetto; 0 = aperto.
  final int lock;

  @override
  void paint(Canvas canvas, Size s) {
    final path = vesselPath(shape, s);
    canvas.drawPath(
      path,
      Paint()..color = magic ? const Color(0xFFFFF3CF) : white,
    );

    final top = s.height * .17, bottom = s.height * .98;
    final filled =
        layers.fold(0.0, (a, l) => a + l.amount) / 4 * (bottom - top);
    if (filled > 0) {
      canvas.save();
      canvas.clipPath(path);
      final center = Offset(s.width / 2, bottom - filled / 2);
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-angle);
      final span =
          filled * math.cos(angle).abs() + s.width * math.sin(angle).abs();
      final unit = span / layers.fold(0.0, (a, l) => a + l.amount);
      final reach = s.width + s.height;
      var y = span / 2;
      for (var i = 0; i < layers.length; i++) {
        final l = layers[i], h = l.amount * unit;
        final color = l.hidden ? const Color(0xFF6B6D85) : liquids[l.color];
        // Il primo strato arriva fino al fondo; gli altri si toccano.
        final extra = i == 0 ? reach : .6;
        canvas.drawRect(
          Rect.fromLTRB(-reach, y - h, reach, y + extra),
          Paint()..color = color,
        );
        final o = Offset(0, y - h / 2);
        final on = color.computeLuminance() > .18 ? ink : white;
        if (l.hidden) {
          final t = TextPainter(
            text: TextSpan(
              text: '?',
              style: strong.copyWith(color: white, fontSize: s.width * .3),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          t.paint(canvas, o - Offset(t.width / 2, t.height / 2));
          t.dispose();
        } else if (symbols && l.amount > .9 && thumb == 0 && angle.abs() < .2) {
          paintSymbol(canvas, l.color, o, s.width * .11, on);
        }
        y -= h;
      }
      canvas.restore();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = magic && edge == ink ? yellow : edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = magic ? 5 : 4
        ..strokeJoin = StrokeJoin.round,
    );
    if (capped) {
      final half = s.width * (shape == 1 || shape == 2 ? .25 : .44);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            s.width / 2 - half,
            -s.height * .05,
            s.width / 2 + half,
            s.height * .07,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = ink,
      );
    }
    if (lock > 0) _paintLock(canvas, path, s);
    if (thumb > 0) {
      paintThumb(
        canvas,
        Offset(s.width / 2, s.height * .58),
        s.width * .7 * thumb,
      );
    }
    if (magic) {
      for (var i = 0; i < 4; i++) {
        final k = .5 + .5 * math.sin(phase * 2 * math.pi + i * 1.7);
        _paintStar(
          canvas,
          Offset(
            s.width * const [.04, .98, .9, .1][i],
            s.height * const [.12, .2, .02, .32][i],
          ),
          s.width * (.07 + .07 * k),
          white,
        );
      }
    }
  }

  void _paintLock(Canvas canvas, Path path, Size s) {
    canvas.drawPath(path, Paint()..color = const Color(0x8015173A));
    final w = s.width * .56, c = Offset(s.width / 2, s.height * .56);
    canvas.drawArc(
      Rect.fromCenter(
        center: c - Offset(0, w * .42),
        width: w * .6,
        height: w * .8,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .15,
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w, height: w * .84),
      Radius.circular(w * .2),
    );
    canvas
      ..drawRRect(body, Paint()..color = yellow)
      ..drawRRect(
        body,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    final t = TextPainter(
      text: TextSpan(
        text: '$lock',
        style: strong.copyWith(color: ink, fontSize: w * .6, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(canvas, c - Offset(t.width / 2, t.height / 2));
    t.dispose();
  }

  @override
  bool shouldRepaint(VesselPainter o) => true;
}

/// Medaglia d'oro con la stella; grigia finché non è vinta.
void paintMedal(Canvas canvas, Size s, {required bool won}) {
  final w = s.width, h = s.height;
  Path ribbon(double x, double lean) =>
      Path()
        ..moveTo(w * x, 0)
        ..lineTo(w * (x + .24), 0)
        ..lineTo(w * (x + .24 + lean), h * .5)
        ..lineTo(w * (x + lean), h * .5)
        ..close();
  final fill = Paint();
  canvas
    ..drawPath(
      ribbon(.14, .16),
      fill..color = won ? const Color(0xFFE5402B) : const Color(0xFF9A9BAE),
    )
    ..drawPath(
      ribbon(.62, -.16),
      fill..color = won ? const Color(0xFF2B3BE8) : const Color(0xFFB4B5C4),
    );
  final c = Offset(w / 2, h * .64), r = w * .34;
  canvas
    ..drawCircle(
      c,
      r,
      fill..color = won ? const Color(0xFFFF9F1C) : const Color(0xFFD5D6E0),
    )
    ..drawCircle(
      c,
      r,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .06,
    );
  final star =
      Path()..addPolygon([
        for (var i = 0; i < 10; i++)
          c +
              Offset.fromDirection(
                -math.pi / 2 + i * math.pi / 5,
                r * (i.isEven ? .66 : .29),
              ),
      ], true);
  canvas.drawPath(star, fill..color = won ? white : const Color(0xFF9A9BAE));
}

class Medal extends StatelessWidget {
  const Medal({super.key, required this.size, required this.won});
  final double size;
  final bool won;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 1.15), painter: _MedalPainter(won));
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter(this.won);
  final bool won;

  @override
  void paint(Canvas canvas, Size size) => paintMedal(canvas, size, won: won);

  @override
  bool shouldRepaint(_MedalPainter o) => o.won != won;
}
