import 'dart:math' as math;
import 'dart:ui';

import 'junction_maze.dart';
import 'maze_grid.dart' show Cell, headings;

typedef FiberTip = ({Cell cell, int direction});
typedef RotationContacts = ({Set<FiberTip> moving, Set<FiberTip> stationary});

/// Find fiber ends that face one another in at least one quarter-turn position.
/// Coordinates are on the unturned sheet; the painter carries the moving half
/// with its plate or insert. Use the actual fittings, including empty sockets.
List<RotationContacts> rotationContacts(MazeBuild build) {
  final view = JunctionMaze.fromBuild(build);
  view.rotations.fillRange(0, view.rotations.length, 0);
  bool hasTip(Cell cell, int direction) =>
      view.lanesAt(cell)?.any((l) => l.a == direction || l.b == direction) ??
      false;

  RotationContacts contacts(Cell origin, int side) {
    final moving = <FiberTip>{}, stationary = <FiberTip>{};
    for (var offset = 0; offset < side; offset++) {
      var local = Cell(side - 1, offset);
      final orbit = <FiberTip>[];
      for (var d = 0; d < 4; d++) {
        orbit.add((cell: origin + local, direction: d));
        local = Cell(side - 1 - local.y, local.x);
      }
      final inner = [
        for (final tip in orbit)
          if (hasTip(tip.cell, tip.direction)) tip,
      ];
      if (inner.isEmpty) continue;
      final outer = <FiberTip>[];
      for (final tip in orbit) {
        final cell = tip.cell + headings[tip.direction];
        final direction = (tip.direction + 2) % 4;
        if (hasTip(cell, direction)) {
          outer.add((cell: cell, direction: direction));
        }
      }
      if (outer.isEmpty) continue;
      moving.addAll(inner);
      stationary.addAll(outer);
    }
    return (moving: moving, stationary: stationary);
  }

  return [
    for (final plate in build.sheet.plates)
      if (plate.rotates)
        contacts(plate.origin, plate.side)
      else
        (moving: <FiberTip>{}, stationary: <FiberTip>{}),
    for (final rotor in build.sheet.rotors)
      contacts(
        build.sheet.plates[rotor.plate].origin +
            rotor.center -
            const Cell(1, 1),
        3,
      ),
  ];
}

typedef _PlateSpan = ({int start, int end, double space});

/// Drawing coordinates in cell units. The routing model always advances one cell.
class MazeBoardLayout {
  MazeBoardLayout(this.sheet, {MazePlate? plate, this.leadSpacing = Size.zero})
    : plate = plate ?? sheet.plates.first;
  final MazeSheet sheet;
  final MazePlate plate;
  final Size leadSpacing;

  /// Distribute spare room across the steps between stationary cells and
  /// plate edges. The grid within each plate stays square at every bearing.
  MazeBoardLayout fittedTo(Size viewport) {
    if (!sheet.fillPlayingArea || viewport.isEmpty) return this;
    final pitch = math.min(
      viewport.width / field.width,
      viewport.height / field.height,
    );
    double spacing(double spare, int cells, List<_PlateSpan> spans) {
      final steps =
          cells -
          1 -
          spans.fold(0, (total, span) => total + span.end - span.start - 1);
      return steps > 0 ? math.max(0.0, spare) / steps : 0.0;
    }

    return MazeBoardLayout(
      sheet,
      leadSpacing: Size(
        spacing(viewport.width / pitch - field.width, sheet.width, _xSpans),
        spacing(viewport.height / pitch - field.height, sheet.height, _ySpans),
      ),
    );
  }

  static const deviceScale = .90;
  static const contactRadius = .17;
  static const _contactClearance = .20;
  static const socketWidth = .68;

  final _drawings = <MazePlate, MazeBoardLayout>{};
  MazeBoardLayout forPlate(MazePlate p) => p == plate
      ? this
      : _drawings.putIfAbsent(
          p,
          () => MazeBoardLayout(sheet, plate: p, leadSpacing: leadSpacing),
        );

  late final Offset plateOrigin = point(plate.origin);
  Offset localPoint(Cell cell) => Offset(cell.x.toDouble(), cell.y.toDouble());

  // The outer ring of the turntable carries connector stubs beyond the plate.
  late final RRect rim = _plateRim();

  RRect _plateRim() {
    final first = plate.rotates ? 1.0 : 0.0;
    final last = plate.side - 1 - first;
    final surface = Rect.fromLTRB(first, first, last, last).inflate(.55);
    return RRect.fromRectAndRadius(surface, const Radius.circular(.23));
  }

  // The outermost point of a rounded square during a quarter turn.
  late final double _sweep =
      math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;

  final _points = <Cell, Offset>{};
  Offset point(Cell cell) => _points.putIfAbsent(cell, () => _project(cell));

  Offset _project(Cell cell) {
    // Expand each distinct plate span once. Transfer strands share one sheet
    // coordinate system even when the plates are in different orientations.
    return localPoint(cell) +
        Offset(_axisShift(cell.x, true), _axisShift(cell.y, false));
  }

  double _axisShift(int value, bool horizontal) {
    var shift = 0.0;
    var stationarySteps = value;
    for (final span in (horizontal ? _xSpans : _ySpans)) {
      if (value < span.start) shift -= span.space;
      if (value >= span.end) shift += span.space;
      stationarySteps -= (value - span.start).clamp(
        0,
        span.end - span.start - 1,
      );
    }
    shift +=
        stationarySteps * (horizontal ? leadSpacing.width : leadSpacing.height);
    return shift;
  }

  late final _xSpans = _spans(true), _ySpans = _spans(false);
  List<_PlateSpan> _spans(bool horizontal) {
    int start(MazePlate p) => horizontal ? p.origin.x : p.origin.y;
    final ordered = [...sheet.plates]
      ..sort((a, b) => start(a).compareTo(start(b)));
    final result = <_PlateSpan>[];
    for (final p in ordered) {
      var lo = start(p), hi = lo + p.side;
      var space = p.rotates
          ? math.max(0.0, forPlate(p)._sweep + .66 - (p.side + 1) / 2)
          : .45;
      if (result.isNotEmpty && lo < result.last.end) {
        final previous = result.removeLast();
        lo = previous.start;
        hi = math.max(hi, previous.end);
        space = math.max(space, previous.space);
      }
      result.add((start: lo, end: hi, space: space));
    }
    return result;
  }

  // Allow for tap targets, directional arrows and the travelling digit beside
  // the outermost fiber, including a clip fitted after the board is laid out.
  late final Rect field = sheet.outside.keys
      .followedBy(sheet.outsideSockets)
      .followedBy(sheet.junctions.keys.where((p) => !sheet.onPlate(p)))
      .followedBy([sheet.source])
      .fold(
        sheet.plates
            .map((p) {
              final drawing = forPlate(p);
              if (p.rotates) {
                return Rect.fromCircle(
                  center: drawing.plateOrigin + drawing.rim.center,
                  radius:
                      drawing._sweep + _contactClearance + contactRadius + .04,
                );
              }
              return drawing.rim.outerRect
                  .shift(drawing.plateOrigin)
                  .inflate(.17);
            })
            .reduce((a, b) => a.expandToInclude(b)),
        (area, cell) => area.expandToInclude(
          Rect.fromCircle(center: point(cell), radius: .84),
        ),
      );

  /// Break the outline on either side of each entering or leaving fiber.
  late final List<Rect> rimOpenings = [
    if (plate.rotates) ...[
      for (final entry in plate.fixedPlate.entries)
        for (final lane in entry.value)
          for (final d in [lane.a, lane.b])
            if (d >= 0 &&
                !plate.contains(plate.origin + entry.key + headings[d]))
              _opening(entry.key, (d + 2) % 4),
    ] else
      for (final entry in {
        ...sheet.outside,
        for (final e in sheet.junctions.entries)
          if (!sheet.onPlate(e.key)) e.key: junctionPassages[e.value],
      }.entries)
        for (final lane in entry.value)
          for (final d in [lane.a, lane.b])
            if (d >= 0 && plate.contains(entry.key + headings[d]))
              _opening(entry.key + headings[d] - plate.origin, d),
  ];

  Rect _opening(Cell local, int inward) {
    final bounds = rim.outerRect;
    final port = localPoint(local);
    final center = switch (inward) {
      0 => Offset(bounds.left, port.dy),
      1 => Offset(port.dx, bounds.top),
      2 => Offset(bounds.right, port.dy),
      _ => Offset(port.dx, bounds.bottom),
    };
    return Rect.fromCenter(center: center, width: .70, height: .70);
  }

  /// The turntable's fiber tips meet the stationary leads beyond the swept rim.
  /// Both sides use this endpoint, including the animated pulse.
  Offset joint(Cell a, Cell b, {bool rotatingTip = false, JunctionMaze? run}) {
    final pa = point(a), pb = point(b);
    final index = sheet.plateIndex(a);
    final neighbor = index < 0 ? sheet.plateIndex(b) : index;
    if (neighbor >= 0 && sheet.plates[neighbor] != plate) {
      return forPlate(sheet.plates[neighbor])
          .joint(a, b, rotatingTip: rotatingTip, run: run);
    }
    final aOnPlate = plate.contains(a), bOnPlate = plate.contains(b);
    if (aOnPlate == bOnPlate) {
      final midpoint = (pa + pb) / 2;
      // Fixed fibers and fitted pieces share the edge of the outlined socket.
      // The painter uses launch coordinates; a moving pulse uses the turned grid.
      Cell local(Cell p) => run?.localCell(p, index) ?? p - plate.origin;
      final sockets = aOnPlate ? plate.sockets : sheet.outsideSockets;
      final fixed = aOnPlate ? plate.fixedPlate : sheet.outside;
      final first = aOnPlate ? local(a) : a;
      final second = aOnPlate ? local(b) : b;
      final towardB = localPoint(b - a);
      if (sockets.contains(first) && fixed.containsKey(second)) {
        return pa + towardB * (socketWidth / 2);
      }
      if (sockets.contains(second) && fixed.containsKey(first)) {
        return pb - towardB * (socketWidth / 2);
      }
      if (!plate.rotates || !aOnPlate) return midpoint;
      // Loose ends stop inside the rim. Fixed connectors pass through it.
      final surface = rim.outerRect.shift(plateOrigin);
      final aInside = surface.contains(pa);
      if (aInside == surface.contains(pb)) return midpoint;
      final stub = aInside ? b : a;
      final hasStub = run == null
          ? plate.fixedPlate.containsKey(stub - plate.origin)
          : run.lanesAt(stub) != null;
      if (hasStub) return midpoint;
      return aInside ? pa + (pb - pa) * .21 : pb + (pa - pb) * .21;
    }
    final inside = aOnPlate ? a : b;
    final outside = inside == a ? b : a;
    final direction = headings.indexOf(outside - inside);
    final entry = (direction + 2) % 4;
    final mates =
        sheet.outsideSockets.contains(outside) ||
        sheet.junctions.containsKey(outside) ||
        (sheet.outside[outside]?.any(
              (lane) => lane.a == entry || lane.b == entry,
            ) ??
            false);
    final port = point(inside);
    final outward = localPoint(headings[direction]);
    if (!mates && !rotatingTip) return port + outward * .21;
    if (!plate.rotates) return port + outward * .5;
    // End the stationary lead just outside the corner's swept circle.
    final offset = port - plateOrigin - rim.center;
    final along = direction.isEven ? offset.dy : offset.dx;
    final clear = _sweep + _contactClearance;
    final reach =
        math.sqrt(clear * clear - along * along) - (plate.side - 1) / 2;
    return port + outward * reach;
  }

  Path plateLanePath(Cell local, FiberLane lane) => lanePath(
    plate.origin + local,
    lane,
    rotatingTip: plate.rotates,
  ).shift(-plateOrigin);

  Path lanePath(
    Cell cell,
    FiberLane lane, {
    bool rotatingTip = false,
    JunctionMaze? run,
  }) {
    final center = point(cell);
    Offset end(int d) => d < 0
        ? center
        : joint(cell, cell + headings[d], rotatingTip: rotatingTip, run: run);
    return fiberPassage(center, end(lane.a), end(lane.b));
  }
}

Path fiberPassage(Offset center, Offset a, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
