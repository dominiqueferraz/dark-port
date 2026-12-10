part of 'junction_maze.dart';

/// Coordinates are cell centers. The same faces drive ray tracing and painting.
class MaterialMount {
  const MaterialMount(
    this.tool, {
    this.fixed = false,
    this.heading = 0,
    this.opticalOffset = Offset.zero,
  });
  // Distance from the fiber mount to the center of a remote optical aperture.
  final Offset opticalOffset;
  double get apertureRadius => opticalOffset == Offset.zero ? .34 : .055;
  final BuildTool tool;
  final bool fixed;
  final int heading;
}

const glassIndex = 1.6;
Rect opticalPostBounds(Cell cell) =>
    Rect.fromCenter(center: cellPoint(cell), width: .20, height: .12);
Offset cellPoint(Cell c) => Offset(c.x.toDouble(), c.y.toDouble());

List<Offset> materialFace(BuildTool tool, int setting) {
  final tilt = setting.isEven ? 1.0 : -1.0;
  return switch (tool) {
    BuildTool.mirror => [Offset(-.45, .45 * tilt), Offset(.45, -.45 * tilt)],
    // Opposite faces of the slab are parallel. Only the exit face of the
    // wedge is inclined. Reflecting each shape swaps its two mount settings.
    BuildTool.glassBlock => [
      Offset(-.448, -.18 * tilt),
      Offset(.089, -.18 * tilt),
      Offset(.448, .18 * tilt),
      Offset(-.089, .18 * tilt),
    ],
    BuildTool.glassWedge => [
      Offset(-.232, -.432 * tilt),
      Offset(.080, -.432 * tilt),
      Offset(.368, .432 * tilt),
      Offset(-.232, .432 * tilt),
    ],
    BuildTool.copperScreen => const [
      Offset(-.38, -.48),
      Offset(.38, -.48),
      Offset(.38, .48),
      Offset(-.38, .48),
    ],
    _ => const [],
  };
}

typedef BeamTrace = ({List<Offset> points, Cell? detector});

/// Split each straight beam segment at grid boundaries. A corner touch has
/// zero length and does not visit either of the two neighboring squares.
Iterable<Cell> beamCells(BeamTrace trace) sync* {
  for (var i = 1; i < trace.points.length; i++) {
    final start = trace.points[i - 1];
    final delta = trace.points[i] - start;
    if (delta.distanceSquared < 1e-16) continue;
    final cuts = <double>[0, 1];
    void crossBoundaries(double from, double change) {
      if (change.abs() < 1e-10) return;
      final to = from + change;
      final first = (math.min(from, to) + .5).floor() + .5;
      for (var boundary = first; boundary < math.max(from, to); boundary++) {
        cuts.add((boundary - from) / change);
      }
    }

    crossBoundaries(start.dx, delta.dx);
    crossBoundaries(start.dy, delta.dy);
    cuts.sort();
    for (var j = 1; j < cuts.length; j++) {
      if (cuts[j] - cuts[j - 1] < 1e-9) continue;
      final mid = start + delta * ((cuts[j] + cuts[j - 1]) / 2);
      yield Cell((mid.dx + .5).floor(), (mid.dy + .5).floor());
    }
  }
}

double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;
double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

// Distance along a unit ray to a finite segment. Skip the face just crossed.
double? _intersect(Offset start, Offset ray, Offset a, Offset b) {
  final edge = b - a;
  final divisor = _cross(ray, edge);
  if (divisor.abs() < 1e-8) return null;
  final delta = a - start;
  final t = _cross(delta, edge) / divisor;
  final along = _cross(delta, ray) / divisor;
  return t > 1e-6 && along >= 0 && along <= 1 ? t : null;
}

extension MaterialOptics on JunctionMaze {
  bool materialInstalled(Cell cell) =>
      sheet.materialMounts[cell]?.fixed == true ||
      build.materialSettings.containsKey(cell);

  Offset? screenHit(Cell from, Cell to) {
    final delta = cellPoint(to - from);
    final ray = delta / delta.distance;
    var nearest = delta.distance;
    for (final entry in sheet.materialMounts.entries) {
      if (entry.value.tool != BuildTool.copperScreen ||
          !materialInstalled(entry.key)) {
        continue;
      }
      final face = materialFace(BuildTool.copperScreen, 0);
      final center = cellPoint(entry.key);
      for (var i = 0; i < face.length; i++) {
        final hit = _intersect(
          cellPoint(from),
          ray,
          center + face[i],
          center + face[(i + 1) % face.length],
        );
        if (hit != null && hit < nearest) nearest = hit;
      }
    }
    return nearest < delta.distance ? cellPoint(from) + ray * nearest : null;
  }

  BeamTrace traceBeam(Cell emitter) {
    var ray = cellPoint(headings[sheet.materialMounts[emitter]!.heading]);
    var start = cellPoint(emitter);
    final points = [start];
    Cell? inside;
    // A closed optical path must terminate even if a future sheet encloses it.
    for (var bounce = 0; bounce < 64; bounce++) {
      final bounds = Rect.fromLTRB(
        -.5,
        -.5,
        sheet.width - .5,
        sheet.height - .5,
      );
      final corners = [
        bounds.topLeft,
        bounds.topRight,
        bounds.bottomRight,
        bounds.bottomLeft,
      ];
      var nearest = double.infinity;
      Cell? target;
      Offset? normal;
      void edge(Offset a, Offset b, Cell? cell) {
        final hit = _intersect(start, ray, a, b);
        if (hit == null || hit >= nearest) return;
        nearest = hit;
        target = cell;
        final tangent = (b - a) / (b - a).distance;
        normal = Offset(-tangent.dy, tangent.dx);
      }

      for (var i = 0; i < 4; i++) {
        edge(corners[i], corners[(i + 1) % 4], null);
      }
      for (final post in sheet.opticalPosts) {
        final box = opticalPostBounds(post);
        final corners = [
          box.topLeft,
          box.topRight,
          box.bottomRight,
          box.bottomLeft,
        ];
        for (var i = 0; i < 4; i++) {
          edge(corners[i], corners[(i + 1) % 4], null);
        }
      }
      for (final entry in sheet.materialMounts.entries) {
        if (!materialInstalled(entry.key) || entry.key == emitter) continue;
        final center = cellPoint(entry.key);
        final tool = entry.value.tool;
        if (tool == BuildTool.detector) {
          final delta = center + entry.value.opticalOffset - start;
          final along = _dot(delta, ray);
          if (along > 0 &&
              along < nearest &&
              _cross(delta, ray).abs() <= entry.value.apertureRadius) {
            nearest = along;
            target = entry.key;
          }
          continue;
        }
        final face = materialFace(tool, build.materialSettings[entry.key] ?? 0);
        final edges = face.length == 2 ? 1 : face.length;
        for (var i = 0; i < edges; i++) {
          edge(
            center + face[i],
            center + face[(i + 1) % face.length],
            entry.key,
          );
        }
      }
      start += ray * nearest;
      points.add(start);
      final cell = target;
      if (cell == null) break;
      final tool = sheet.materialMounts[cell]!.tool;
      if (tool == BuildTool.detector) return (points: points, detector: cell);
      if (tool == BuildTool.copperScreen) break;
      var n = normal!;
      if (_dot(n, ray) > 0) n = -n;
      final cosIn = -_dot(n, ray);
      final ratio = inside == cell ? glassIndex : 1 / glassIndex;
      final discriminant = 1 - ratio * ratio * (1 - cosIn * cosIn);
      if (tool == BuildTool.mirror || discriminant < 0) {
        ray += n * (2 * cosIn);
      } else {
        ray = ray * ratio + n * (ratio * cosIn - math.sqrt(discriminant));
        inside = inside == cell ? null : cell;
      }
    }
    return (points: points, detector: null);
  }
}
