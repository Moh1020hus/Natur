import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'theme.dart';

/// Gebogte Ellipse, die Grundform aller Kronen.
Path scallop(Offset center, double rx, double ry, int bumps) {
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

/// Wuchsform je Art: Höhe der Krone im Verhältnis zur Breite, und Zahl der Bögen.
(double, int) _habit(String species) => switch (species) {
  'Sandbirke' => (1.55, 13),
  'Hainbuche' => (1.3, 13),
  'Winterlinde' || 'Sommerlinde' => (1.2, 11),
  'Gemeine Esche' || 'Robinie' => (1.15, 9),
  'Stieleiche' || 'Traubeneiche' => (0.82, 9),
  'Platane' || 'Rosskastanie' => (0.92, 10),
  _ => (1.0, 11),
};

/// Zeichnet einen Baum aus seinen Angaben: Kronengröße, Stammumfang, Art und
/// Zustand. Je schlechter der Zustand, desto lichter die Krone.
class TreePortrait extends StatelessWidget {
  const TreePortrait({
    super.key,
    required this.species,
    required this.crownDiameterM,
    required this.trunkGirthCm,
    required this.condition,
  });

  TreePortrait.of(Tree tree, {super.key})
    : species = tree.species,
      crownDiameterM = tree.crownDiameterM,
      trunkGirthCm = tree.trunkGirthCm,
      condition = tree.condition;

  final String species;
  final int crownDiameterM;
  final int? trunkGirthCm;
  final Condition? condition;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final target = Offset(
      (crownDiameterM / 18).clamp(0.0, 1.0),
      ((trunkGirthCm ?? 120) / 350).clamp(0.0, 1.0),
    );
    // Wächst nur als Antwort auf eine Eingabe, nicht beim Öffnen.
    return ExcludeSemantics(
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: target),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (_, size, _) => CustomPaint(
          size: Size.infinite,
          painter: _PortraitPainter(
            species: species,
            crown: size.dx,
            girth: size.dy,
            condition: condition,
            color: conditionColor(context, condition),
            bark: scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  _PortraitPainter({
    required this.species,
    required this.crown,
    required this.girth,
    required this.condition,
    required this.color,
    required this.bark,
  });
  final String species;
  final double crown;
  final double girth;
  final Condition? condition;
  final Color color;
  final Color bark;

  @override
  void paint(Canvas canvas, Size size) {
    final (aspect, bumps) = _habit(species);
    final height = size.height * (0.56 + 0.40 * crown);
    final ry = height * 0.36;
    final rx = math.min(ry / aspect, size.width * 0.44);
    final ground = size.height;
    final center = Offset(size.width / 2, ground - height + ry * 1.08);
    final trunk = height * (0.035 + 0.055 * girth);

    final birch = species == 'Sandbirke';
    final barkColor = birch ? Colors.white : bark;

    _foliage(canvas, center, rx, ry, bumps);

    // Stamm und Äste liegen wie in der Vorlage über dem Laub.
    final top = center.dy - ry * 0.35;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - trunk * 0.62, ground)
        ..lineTo(center.dx - trunk * 0.25, top)
        ..lineTo(center.dx + trunk * 0.25, top)
        ..lineTo(center.dx + trunk * 0.62, ground)
        ..close(),
      Paint()..color = barkColor,
    );
    final limb = Paint()
      ..color = barkColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.2, trunk * 0.42);
    // Kahle Bäume zeigen mehr Astwerk.
    final bare = condition == Condition.dead || condition == Condition.severe;
    for (final (from, x, y) in [
      (0.45, -0.48, 0.02),
      (0.18, 0.46, -0.22),
      if (bare) ...[
        (-0.05, -0.50, -0.52),
        (-0.22, 0.30, -0.74),
        (-0.30, -0.12, -0.90),
        (0.55, 0.62, 0.26),
      ],
    ]) {
      canvas.drawLine(
        center + Offset(0, ry * from),
        center + Offset(rx * x, ry * y),
        limb,
      );
    }
    if (birch) {
      final mark = Paint()
        ..color = Palette.slate
        ..strokeWidth = math.max(1, height * 0.012);
      for (var i = 0; i < 4; i++) {
        final y = ground - height * (0.05 + i * 0.07);
        final side = i.isEven ? -1 : 1;
        canvas.drawLine(
          Offset(center.dx + side * trunk * 0.5, y),
          Offset(center.dx - side * trunk * 0.05, y),
          mark,
        );
      }
    }
  }

  void _foliage(Canvas canvas, Offset c, double rx, double ry, int bumps) {
    Path blob(double x, double y, double r, [int n = 8]) =>
        scallop(c + Offset(rx * x, ry * y), rx * r, ry * r, n);
    Path without(Path path, List<Path> gaps) =>
        gaps.fold(path, (rest, gap) => Path.combine(PathOperation.difference, rest, gap));

    final full = scallop(c, rx, ry, bumps);
    final leaves = switch (condition) {
      null || Condition.vital => full,
      Condition.light => without(full, [
        blob(0.62, 0.30, 0.17),
        blob(-0.34, -0.58, 0.14),
      ]),
      Condition.medium => without(full, [
        blob(0.74, 0.22, 0.34),
        blob(-0.42, -0.52, 0.22),
        blob(-0.62, 0.50, 0.26),
        blob(0.24, -0.72, 0.15),
      ]),
      Condition.severe =>
        blob(-0.60, 0.08, 0.32)
          ..addPath(blob(0.52, -0.34, 0.28), Offset.zero)
          ..addPath(blob(-0.10, -0.92, 0.17), Offset.zero),
      Condition.dead => null,
    };
    if (leaves == null) return;
    canvas
      ..drawPath(leaves, Paint()..color = color)
      ..save()
      ..clipPath(leaves)
      ..drawPath(
        scallop(c + Offset(-rx * 0.32, -ry * 0.36), rx * 0.78, ry * 0.74, 9),
        Paint()..color = Color.lerp(color, Colors.white, 0.28)!,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PortraitPainter old) =>
      old.species != species ||
      old.crown != crown ||
      old.girth != girth ||
      old.condition != condition ||
      old.color != color ||
      old.bark != bark;
}

/// Baum im Salbei-Feld, als Vorschaubild in Listen.
class TreeTile extends StatelessWidget {
  const TreeTile({super.key, required this.child, this.size = 56});
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.only(top: size * 0.06),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(size * 0.25),
    ),
    child: child,
  );
}

/// Krone von oben, für Karte, Legende und Bewertungen. Der Zustand ist an Farbe
/// und Form erkennbar: Lücken bei Schäden, nur Äste bei abgestorbenen Bäumen.
class CrownMark extends StatelessWidget {
  const CrownMark(this.condition, {super.key, this.size = 24, this.halo = false});
  final Condition? condition;
  final double size;

  /// Heller Rand, der die Krone von der Karte abhebt.
  final bool halo;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _CrownPainter(condition, conditionColor(context, condition), halo),
  );
}

class _CrownPainter extends CustomPainter {
  _CrownPainter(this.condition, this.color, this.halo);
  final Condition? condition;
  final Color color;
  final bool halo;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.86;
    final bumps = size.shortestSide > 60 ? 13 : 9;
    final crown = scallop(c, r, r, bumps);
    if (halo) {
      canvas.drawPath(
        crown,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 4,
      );
    }
    if (condition == Condition.dead) {
      canvas.drawPath(crown, Paint()..color = Colors.white);
      final twig = Paint()
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1.8, r * 0.16);
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 3 * i + 0.3;
        canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.86, twig);
      }
      return;
    }
    var leaves = crown;
    final gaps = switch (condition) {
      Condition.light => const [(0.5, 0.62, 0.22)],
      Condition.medium => const [(0.3, 0.72, 0.36), (3.6, 0.70, 0.28)],
      // Nur noch eine angefressene Sichel, unverwechselbar mit den Lücken davor.
      Condition.severe => const [(0.5, 0.72, 0.80), (4.3, 0.95, 0.34)],
      _ => const <(double, double, double)>[],
    };
    for (final (angle, distance, radius) in gaps) {
      leaves = Path.combine(
        PathOperation.difference,
        leaves,
        Path()..addOval(
          Rect.fromCircle(
            center: c + Offset(math.cos(angle), math.sin(angle)) * r * distance,
            radius: r * radius,
          ),
        ),
      );
    }
    if (halo) canvas.drawPath(crown, Paint()..color = Colors.white);
    canvas
      ..drawPath(leaves, Paint()..color = color)
      ..save()
      ..clipPath(leaves)
      ..drawPath(
        scallop(c - Offset(r, r) * 0.28, r * 0.66, r * 0.66, 7),
        Paint()..color = Color.lerp(color, Colors.white, 0.28)!,
      )
      ..restore()
      ..drawCircle(c, math.max(1.6, r * 0.13), Paint()..color = Palette.slateDeep);
  }

  @override
  bool shouldRepaint(_CrownPainter old) =>
      old.condition != condition || old.color != color || old.halo != halo;
}
