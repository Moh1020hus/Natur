import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Flächige Pflanzen-Illustrationen, vollständig im Code gezeichnet.
/// Rein dekorativ: für Screenreader und Berührungen unsichtbar.
class Botanical extends StatelessWidget {
  /// Ganze Szene mit Baum, für die Anmeldung.
  const Botanical.scene({super.key, this.horizon = 250, this.treeX = 0.3})
    : _kind = _Kind.scene;

  /// Niedriges Band mit Kronendach und Hügeln, für Kopfbereiche.
  const Botanical.banner({super.key}) : _kind = _Kind.banner, horizon = 0, treeX = 0;

  /// Ruhige Büsche am unteren Rand, für Formulare.
  const Botanical.bushes({super.key}) : _kind = _Kind.bushes, horizon = 0, treeX = 0;

  final _Kind _kind;

  /// Höhe, auf der der Baum steht, in Pixeln von oben.
  final double horizon;

  /// Waagerechte Position des Baums als Anteil der Breite.
  final double treeX;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BotanicalPainter(
            _kind,
            horizon,
            treeX,
            Theme.of(context).brightness == Brightness.dark,
          ),
        ),
      ),
    ),
  );
}

enum _Kind { scene, banner, bushes }

class _BotanicalPainter extends CustomPainter {
  _BotanicalPainter(this.kind, this.horizon, this.treeX, this.dark);
  final _Kind kind;
  final double horizon;
  final double treeX;
  final bool dark;

  Color get _ink => dark ? Palette.slateDeep : Palette.slate;
  Color get _inkSoft => dark ? Palette.slate : Palette.slateLight;
  Color get _bush => dark ? const Color(0xFF3A5A50) : Palette.sage;
  Color get _line => dark ? Palette.mist : Palette.slate;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    switch (kind) {
      case _Kind.scene:
        _scene(canvas, size);
      case _Kind.banner:
        _banner(canvas, size);
      case _Kind.bushes:
        _bushes(canvas, size, size.height * 0.45);
    }
  }

  void _scene(Canvas c, Size s) {
    final k = (s.width / 412).clamp(1.0, 1.7);
    // Auf dem Handy schmal genug, dass die Wortmarke links frei bleibt.
    _canopy(c, Offset(s.width, 0), math.min(250 * k, s.width * .5), 130 * k);
    _hill(c, Offset(s.width * 1.02, s.height), s.width * 0.75, s.height * 0.42);
    _at(c, Offset(treeX * s.width, horizon), 0, k, _tree);

    // Rechts: Farnwedel, der vom Rand hereinragt.
    _at(c, Offset(s.width + 8, 150 * k), math.pi * 0.80, 1.15 * k, _frond);
    // Links: dunkle Blätter am Rand.
    _at(
      c,
      Offset(-6, horizon + 70 * k),
      -0.45,
      k,
      (c) => _leaf(c, 92, 34, _ink, Palette.leaf),
    );
    _at(
      c,
      Offset(-6, horizon + 74 * k),
      0.25,
      k,
      (c) => _leaf(c, 70, 28, _ink, Palette.leaf),
    );
    _at(c, Offset(-10, 120 * k), 0.1, k, _rosette);

    _at(c, Offset(treeX * s.width + 92 * k, horizon + 6), 0, k, _coralPlant);
    _at(c, Offset(s.width * 0.60, 172 * k), -0.35, k, _flyingLeaf);
    _at(c, Offset(s.width * 0.08, 92 * k), 0.5, k * 0.9, _flyingLeaf);
    if (s.width >= 840) _at(c, Offset(s.width * 0.46, 120 * k), 0, k, _bird);

    _bushes(c, s, math.min(120 * k, s.height * 0.16));
    _at(c, Offset(s.width * 0.10, s.height + 4), -math.pi / 2 + 0.15, k, _frond);
    _at(c, Offset(s.width * 0.88, s.height), 0, k, _sunFlowers);
  }

  void _banner(Canvas c, Size s) {
    _canopy(c, Offset(s.width, 0), 210, 96);
    _bushes(c, s, 34);
    _at(c, Offset(s.width - 44, s.height - 20), 0, 0.9, _sunFlowers);
    _at(c, Offset(s.width - 128, s.height - 18), 0, 0.72, _coralPlant);
    _at(c, Offset(s.width * 0.48, 34), -0.3, 0.9, _flyingLeaf);
    _at(c, const Offset(-10, 28), 0.15, 0.8, _rosette);
  }

  void _at(Canvas c, Offset o, double angle, double scale, void Function(Canvas) draw) {
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(angle)
      ..scale(scale);
    draw(c);
    c.restore();
  }

  Paint _fill(Color color) => Paint()..color = color;
  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  /// Dunkles Kronendach in der oberen rechten Ecke, hinten heller und gebogt.
  void _canopy(Canvas c, Offset corner, double w, double h) {
    final left = corner.dx - w;
    final shape = Path()
      ..moveTo(left, -2)
      ..cubicTo(left + w * .08, h * .62, left + w * .24, h * 1.1, left + w * .46, h)
      ..cubicTo(
        left + w * .62,
        h * .88,
        left + w * .72,
        h * 1.02,
        left + w * .84,
        h * .96,
      )
      ..cubicTo(left + w * .92, h * .9, left + w, h * .74, corner.dx + 2, h * .62)
      ..lineTo(corner.dx + 2, -2)
      ..close();
    c
      ..drawPath(shape, _fill(_ink))
      ..save()
      ..clipPath(shape);
    final back = Path()..moveTo(left - 4, -4);
    back.lineTo(left + w * .16, h * .92);
    const scallops = [(.30, .50), (.56, .36), (.72, .26), (.90, .22), (1.06, .16)];
    for (final (x, y) in scallops) {
      back.arcToPoint(
        Offset(left + w * x, h * y),
        radius: Radius.circular(w * .13),
        clockwise: false,
      );
    }
    back
      ..lineTo(corner.dx + 10, -4)
      ..close();
    c
      ..drawPath(back, _fill(_inkSoft))
      ..restore();
  }

  void _hill(Canvas c, Offset corner, double w, double h) => c.drawPath(
    Path()
      ..moveTo(corner.dx - w, corner.dy)
      ..cubicTo(
        corner.dx - w * .72,
        corner.dy - h * .75,
        corner.dx - w * .34,
        corner.dy - h,
        corner.dx,
        corner.dy - h,
      )
      ..lineTo(corner.dx, corner.dy)
      ..close(),
    _fill(_ink),
  );

  /// Reihe runder Büsche über die ganze Breite.
  void _bushes(Canvas c, Size s, double h) {
    const tops = [1.0, .66, .92, .6, .78, .98, .7];
    const widths = [84.0, 62.0, 96.0, 58.0, 74.0, 90.0, 66.0];
    final path = Path()..moveTo(-20, s.height);
    var x = -20.0;
    path.lineTo(x, s.height - h * .7);
    for (var i = 0; x < s.width + 20; i++) {
      final w = widths[i % widths.length];
      final y = s.height - h * tops[(i + 1) % tops.length] * .8;
      path.arcToPoint(Offset(x + w, y), radius: Radius.circular(w * .52));
      x += w;
    }
    path
      ..lineTo(x, s.height)
      ..close();
    c.drawPath(path, _fill(_bush));
  }

  Path _leafPath(double length, double width) => Path()
    ..cubicTo(length * .25, -width * .75, length * .7, -width * .6, length, 0)
    ..cubicTo(length * .7, width * .6, length * .25, width * .75, 0, 0)
    ..close();

  /// Blatt mit Mittelrippe und Seitenadern.
  void _leaf(Canvas c, double length, double width, Color color, Color vein) {
    c.drawPath(_leafPath(length, width), _fill(color));
    final line = _stroke(vein, 1.8);
    c.drawLine(Offset(-length * .1, 0), Offset(length * .9, 0), line);
    for (var i = 1; i <= 4; i++) {
      final x = length * (.1 + i * .15);
      final reach = width * (.30 - (i - 2).abs() * .05);
      c
        ..drawLine(Offset(x, 0), Offset(x + length * .09, -reach), line)
        ..drawLine(Offset(x, 0), Offset(x + length * .09, reach), line);
    }
  }

  void _frond(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(80, -12, 150, 10),
      _stroke(_ink, 2.4),
    );
    for (var i = 0; i < 7; i++) {
      final t = .12 + i * .14;
      final x = 2 * (1 - t) * t * 80 + t * t * 150;
      final y = 2 * (1 - t) * t * -12 + t * t * 10;
      final length = 52 - i * 3.5;
      for (final side in const [-1, 1]) {
        _at(c, Offset(x, y), side * (.85 - i * .05), 1, (c) {
          c
            ..drawPath(_leafPath(length, 13), _fill(Palette.leaf))
            ..drawLine(Offset.zero, Offset(length * .86, 0), _stroke(_ink, 1.3));
        });
      }
    }
  }

  void _rosette(Canvas c) {
    for (final angle in const [-1.25, -.55, .1, .75, 1.4]) {
      _at(c, Offset.zero, angle, 1, (c) {
        c
          ..drawPath(_leafPath(50, 21), _fill(Palette.leaf))
          ..drawLine(const Offset(4, 0), const Offset(34, 0), _stroke(Palette.mist, 1.6));
      });
    }
  }

  void _flyingLeaf(Canvas c) {
    c
      ..drawPath(_leafPath(30, 14), _fill(Palette.mossLight))
      ..drawPath(
        Path()
          ..cubicTo(8, 10, 20, 9, 30, 0)
          ..close(),
        _fill(Palette.moss),
      )
      ..drawPath(
        Path()
          ..moveTo(-16, 6)
          ..quadraticBezierTo(-4, 6, 20, 0),
        _stroke(Palette.moss, 1.8),
      );
  }

  /// Weißer Stamm mit gebogter Krone, zweifarbig wie das Kronendach.
  void _tree(Canvas c) {
    final bark = _fill(Colors.white);
    c.drawPath(
      Path()
        ..moveTo(-9, 420)
        ..lineTo(-5, -92)
        ..lineTo(5, -92)
        ..lineTo(9, 420)
        ..close(),
      bark,
    );
    c
      ..drawPath(_cloud(const Offset(0, -108), 62, 54, 11), _fill(Palette.leaf))
      ..save()
      ..clipPath(_cloud(const Offset(0, -108), 62, 54, 11))
      ..drawPath(_cloud(const Offset(-20, -130), 48, 40, 9), _fill(Palette.mossLight))
      ..restore();
    final limb = _stroke(Colors.white, 5);
    c
      ..drawLine(const Offset(0, -58), const Offset(0, -122), limb)
      ..drawLine(const Offset(0, -70), const Offset(-26, -98), limb..strokeWidth = 4)
      ..drawLine(const Offset(0, -82), const Offset(24, -110), limb);
    for (final (x, y) in const [
      (-38.0, -126.0),
      (30.0, -140.0),
      (40.0, -92.0),
      (-10.0, -148.0),
      (-34.0, -82.0),
    ]) {
      c.drawCircle(Offset(x, y), 4.5, _fill(Palette.sun));
    }
  }

  Path _cloud(Offset center, double rx, double ry, int bumps) {
    Offset point(int i) {
      final a = 2 * math.pi * i / bumps;
      return center + Offset(math.cos(a) * rx, math.sin(a) * ry);
    }

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    final radius = Radius.circular(math.pi * (rx + ry) / 2 / bumps * 1.12);
    for (var i = 1; i <= bumps; i++) {
      path.arcToPoint(point(i), radius: radius);
    }
    return path..close();
  }

  void _coralPlant(Canvas c) {
    _at(c, Offset.zero, -math.pi / 2 - .08, 1, (c) => _coralLeaf(c, 84));
    _at(c, const Offset(4, 0), -math.pi / 2 + .85, 1, (c) => _coralLeaf(c, 90));
  }

  void _coralLeaf(Canvas c, double length) {
    final ink = _stroke(_line, 2);
    c
      ..drawLine(Offset.zero, Offset(length * .4, 0), ink)
      ..save()
      ..translate(length * .34, 0);
    final l = length * .66;
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(-l * .08, -l * .42, l * .45, -l * .46, l, 0)
        ..cubicTo(l * .45, l * .46, -l * .08, l * .42, 0, 0)
        ..close(),
      _fill(Palette.coral),
    );
    final vein = _stroke(Palette.slate, 1.5);
    c.drawLine(Offset.zero, Offset(l * .8, 0), vein);
    for (var i = 0; i < 4; i++) {
      final x = l * (.14 + i * .17), reach = l * (.27 - i * .045);
      for (final side in const [-1.0, 1.0]) {
        c.drawPath(
          Path()
            ..moveTo(x, 0)
            ..quadraticBezierTo(x - 1, side * reach * .8, x + l * .12, side * reach),
          vein,
        );
      }
    }
    c.restore();
  }

  void _sunFlowers(Canvas c) {
    for (final (x, y, r) in const [
      (-26.0, -48.0, 9.0),
      (0.0, -62.0, 10.0),
      (24.0, -44.0, 8.5),
    ]) {
      c
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(x * .3, y * .5, x, y),
          _stroke(Palette.leaf, 2.2),
        )
        ..drawPath(_cloud(Offset(x, y), r, r, 9), _fill(Palette.sun))
        ..drawCircle(Offset(x, y), r * .5, _fill(Palette.slate));
    }
  }

  void _bird(Canvas c) {
    c
      ..drawPath(
        Path()
          ..moveTo(-20, 4)
          ..quadraticBezierTo(-4, 8, 12, -2)
          ..quadraticBezierTo(18, -5, 23, -1)
          ..quadraticBezierTo(14, 10, -2, 9)
          ..close(),
        _fill(const Color(0xFF4D8CAF)),
      )
      ..drawPath(
        Path()
          ..moveTo(4, 2)
          ..quadraticBezierTo(-4, -6, -16, -14)
          ..quadraticBezierTo(4, -14, 12, -1)
          ..close(),
        _fill(Palette.sky),
      );
  }

  @override
  bool shouldRepaint(_BotanicalPainter old) =>
      old.kind != kind ||
      old.horizon != horizon ||
      old.treeX != treeX ||
      old.dark != dark;
}

/// Wortmarke mit Blatt, wie das Logo oben links in der Vorlage.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Icon(Icons.park, color: Theme.of(context).colorScheme.onSurface, size: 28),
      Flexible(
        child: Text(
          'Kronendach',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    ],
  );
}
