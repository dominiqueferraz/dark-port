part of 'junction_maze.dart';

/// Coordinates are cell centers. The same faces drive ray tracing and painting.
class MaterialMount {
  const MaterialMount(this.tool, {this.fixed = false, this.heading = 0});
  final BuildTool tool;
  final bool fixed;
  final int heading;
}

const glassIndex = 1.6;
Rect opticalPostBounds(Cell cell) =>
    Rect.fromCenter(center: cellPoint(cell), width: .32, height: .65);
Offset cellPoint(Cell c) => Offset(c.x.toDouble(), c.y.toDouble());

List<Offset> materialFace(BuildTool tool, int setting) {
  final tilt = setting.isEven ? 1.0 : -1.0;
  return switch (tool) {
    BuildTool.mirror => [Offset(-.45, .45 * tilt), Offset(.45, -.45 * tilt)],
    // Opposite faces of the slab are parallel. Only the exit face of the
    // wedge is inclined. Reflecting each shape swaps its two mount settings.
    BuildTool.glassBlock => [
      Offset(-2.42, -.97 * tilt),
      Offset(.48, -.97 * tilt),
      Offset(2.42, .97 * tilt),
      Offset(-.48, .97 * tilt),
    ],
    BuildTool.glassWedge => [
      Offset(-.58, -1.08 * tilt),
      Offset(.20, -1.08 * tilt),
      Offset(.92, 1.08 * tilt),
      Offset(-.58, 1.08 * tilt),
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
          final delta = center - start;
          final along = _dot(delta, ray);
          if (along > 0 && along < nearest && _cross(delta, ray).abs() <= .34) {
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
