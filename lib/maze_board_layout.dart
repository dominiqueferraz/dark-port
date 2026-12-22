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

/// Distances on the drawing keep the expanding front round even where the
/// chart gives optical leads extra space. Eligibility still uses grid cells.
class RadioWavefront {
  RadioWavefront(this.coverage, this.distances, this.reach);

  final Path coverage;
  final Map<Cell, double> distances;
  final double reach;
  late final double _boundary = distances.isEmpty
      ? reach
      : .8 * distances.values.reduce(math.min);

  double radiusAt(double progress, {required bool receiving}) {
    if (!receiving) return _boundary * progress;
    // Finish sweeping the coverage area by the last quarter of the receive
    // beat so even the farthest listener can show its digit before moving it.
    return math.min(reach, _boundary + _receiveSpeed * progress);
  }

  double get _receiveSpeed => math.max(_boundary, (reach - _boundary) / .75);

  double arrivalPhase(Cell receiver) =>
      ((distances[receiver]! - _boundary) / _receiveSpeed).clamp(0.0, 1.0);
}

typedef _PlateSpan = ({int start, int end, double before, double after});
typedef _SideRuns = ({int edge, bool left, int row, List<double> savings});

/// Drawing coordinates in cell units. The routing model always advances one cell.
class MazeBoardLayout {
  MazeBoardLayout(this.sheet, {MazePlate? plate, this.leadSpacing = Size.zero})
    : plate = plate ?? sheet.west;
  final MazeSheet sheet;
  final MazePlate plate;
  final Size leadSpacing;

  /// Distribute spare room across the steps between stationary cells and
  /// plate edges. The grid within each plate stays square at every bearing.
  MazeBoardLayout fittedTo(Size viewport, {bool limitSpacing = false}) {
    if (!sheet.fillPlayingArea || viewport.isEmpty || _spacedGrid) {
      return this;
    }
    final pitch = math.min(
      viewport.width / field.width,
      viewport.height / field.height,
    );
    double spacing(double spare, int cells, List<_PlateSpan> spans) {
      final steps =
          cells -
          1 -
          spans.fold(0, (total, span) => total + span.end - span.start - 1);
      if (steps <= 0) return 0;
      final extra = math.max(0.0, spare) / steps;
      // On tall displays a handful of leads can otherwise absorb several
      // extra cells each. Leave the rest as equal margins around the board.
      return limitSpacing ? math.min(.4, extra) : extra;
    }

    return MazeBoardLayout(
      sheet,
      leadSpacing: Size(
        spacing(viewport.width / pitch - field.width, sheet.width, _xSpans),
        spacing(viewport.height / pitch - field.height, sheet.height, _ySpans),
      ),
    );
  }

  // Small sheets can have very large cells at Fit. Keep the fiber visible
  // between neighboring faces and retain the whole cell as the touch target.
  static double deviceScale(double pitch) => math.min(.90, 48 / pitch);
  static const contactRadius = .17;
  // Open space between the outermost fitting mark and a moving or fixed rim.
  static const fittingRimClearance = .25;
  static const _contactClearance = MazePlate.contactClearance;
  static const socketWidth = .68;
  static const radioBadgeSize = Size(1.20, .74);

  final _drawings = <MazePlate, MazeBoardLayout>{};
  MazeBoardLayout forPlate(MazePlate p) => p == plate
      ? this
      : _drawings.putIfAbsent(
          p,
          () => MazeBoardLayout(sheet, plate: p, leadSpacing: leadSpacing),
        );

  late final Offset plateOrigin = point(plate.origin);
  // Rail travel uses drawn stop positions, including clearance at radio leads.
  late final Offset railTravel = point(plate.origin + plate.railOffset!) - plateOrigin;

  Offset localPoint(Cell cell) => Offset(cell.x.toDouble(), cell.y.toDouble());

  // The outer ring of the turntable carries connector stubs beyond the plate.
  late final RRect rim = _plateRim();

  RRect _plateRim() {
    // Keep edge sockets and the working fibers of small turntables inside the rim.
    final edge = plate.side - 1;
    final first = plate.rimInset;
    final last = edge - first;
    final surface = Rect.fromLTRB(first, first, last, last).inflate(plate.rimPadding);
    return RRect.fromRectAndRadius(surface, const Radius.circular(MazePlate.rimRadius));
  }

  late final Offset bearingCorner = _bearingCorner();

  Offset _bearingCorner() {
    final inset = plate.rimInset.toInt();
    final local = Cell(inset, inset);
    final corner = plate.origin + local;
    if (!plate.sockets.contains(local) &&
        !sheet.fixedReaders.containsKey(corner) &&
        !_clipTools.any((tool) => _launch.canFit(corner, tool))) {
      return rim.outerRect.topLeft + const Offset(.18, .18);
    }
    // Leave the corner fitting clear. On a two-cell plate the letter uses
    // the top gap, so the triangle uses the corresponding gap at the left.
    return plate.side == 2
        ? Offset(rim.left + .145, .40)
        : Offset(inset + .40, rim.top + .145);
  }

  double get _nameColumn => plate.side - 1.5 - plate.rimInset;

  double get nameTabScale => switch (plate.side) {
    1 => .78,
    2 => .88,
    _ => 1,
  };

  Rect get clockMark => Rect.fromCenter(
    center: Offset(_nameColumn, rim.top),
    width: .44 * nameTabScale,
    height: .40 * nameTabScale,
  );

  static const insertRadius = 1.48;
  static final insertMark = Rect.fromCenter(
    center: Offset(.49, -math.sqrt(insertRadius * insertRadius - .49 * .49)),
    width: .38,
    height: .36,
  );

  late final _sweep = plate.sweepRadius;
  final _contactReaches = <double, double>{};

  double _contactReach(double across) =>
      _contactReaches.putIfAbsent(across.abs(), () => plate.contactReach(across));

  final _points = <Cell, Offset>{};
  Offset point(Cell cell) => _points.putIfAbsent(cell, () {
    final original = _project(cell);
    if (sheet.plates.isEmpty || _plateStopAt(cell) || sheet.radioMounts.containsKey(cell) || sheet.materialMounts.containsKey(cell)) {
      return original;
    }
    return Offset(
      _approachCoordinate(cell, original.dx, horizontal: false),
      _approachCoordinate(cell, original.dy, horizontal: true),
    );
  });

  bool _plateStopAt(Cell cell) => sheet.plates.any((frame) =>
      frame.contains(cell) ||
      (frame.railOffset != null && frame.contains(cell - frame.railOffset!)));

  bool _hasLead(Cell cell, int direction) =>
      sheet.junctions.containsKey(cell) || sheet.outsideSockets.contains(cell) ||
      (sheet.outside[cell]?.any((lane) => lane.a == direction || lane.b == direction) ??
          false);

  Cell? _plateAhead(Cell cell, int direction) {
    var p = cell;
    while (_hasLead(p, direction)) {
      p += headings[direction];
      if (_plateStopAt(p)) return p;
      if (sheet.radioMounts.containsKey(p) || sheet.materialMounts.containsKey(p) || !_hasLead(p, (direction + 2) % 4)) break;
    }
    return null;
  }

  // Carry the contact's row or column back along the stationary fiber, as far
  // as its last elbow or station. At a corner the two axes are independent.
  double _approachCoordinate(Cell cell, double original, {required bool horizontal}) {
    Cell? nearest;
    for (final direction in horizontal ? const [0, 2] : const [1, 3]) {
      final port = _plateAhead(cell, direction);
      if (port != null && (nearest == null ||
          cell.squaredDistanceTo(port) < cell.squaredDistanceTo(nearest))) {
        nearest = port;
      }
    }
    if (nearest == null) return original;
    final port = _project(nearest);
    final coordinate = horizontal ? port.dy : port.dx;
    if (coordinate == original) return original;
    // Preserve the clearance of a run skirting the side of a second plate.
    for (final frame in sheet.plates) {
      for (final shift in [const Cell(0, 0), ?frame.railOffset]) {
        final local = cell - frame.origin - shift;
        final along = horizontal ? local.x : local.y;
        final across = horizontal ? local.y : local.x;
        if (along >= 0 && along < frame.side &&
            ((across == -1 && coordinate > original) ||
             (across == frame.side && coordinate < original))) {
          return original;
        }
      }
    }
    return coordinate;
  }

  late final _railGrid = sheet.plates.isNotEmpty &&
      sheet.plates.every((p) => p.railOffset != null);

  // Keep a square cell pitch at both stops. Leave room beside the plate
  // and between stationary controls without stretching the moving plate.
  final _railColumns = <int, List<double>>{};
  final _railRows = <int, List<double>>{};

  List<double> _railSpacing(bool horizontal, int strip) {
    final count = horizontal ? sheet.width : sheet.height;
    final across = horizontal ? sheet.height : sheet.width;
    final stops = [
      for (final p in sheet.plates)
        for (final origin in [p.origin, p.origin + p.railOffset!])
          (start: horizontal ? origin.x : origin.y, across: horizontal ? origin.y : origin.x, side: p.side),
    ];
    const rimGap = .78;
    final shifts = List.filled(count, 0.0);
    for (var i = 1; i < count; i++) {
      shifts[i] += shifts[i - 1];
      final edge = stops.any((s) => i == s.start || i == s.start + s.side);
      final inside = stops.where((s) => i > s.start && i < s.start + s.side);
      // Where one rail ends alongside another, open room at its rim
      // without stretching the cells of the neighbouring rigid plate.
      if (inside.isNotEmpty && !edge) continue;
      final plate = inside.where((s) =>
          strip >= s.across && strip < s.across + s.side).firstOrNull;
      if (plate != null) {
        // When both rims of a smaller stop fall inside a larger one,
        // centre the rigid plate between them. Carry the remaining space
        // past its far edge so the next approach keeps its full pitch.
        final end = plate.start + plate.side;
        if (stops.any((s) => s.start > plate.start && s.start + s.side < end &&
            (i == s.start || i == s.start + s.side))) {
          for (var j = plate.start; j <= i; j++) {
            shifts[j] += rimGap / 2;
          }
          if (end < count) shifts[end] += rimGap / 2;
        }
        continue;
      }
      var gap = edge ? rimGap : 0.0;
      for (var j = 0; j < across; j++) {
        final a = horizontal ? Cell(i - 1, j) : Cell(j, i - 1);
        final b = horizontal ? Cell(i, j) : Cell(j, i);
        if (_fittings.contains(a) && _fittings.contains(b)) {
          gap = math.max(gap, .28);
        }
      }
      shifts[i] += gap;
    }
    return shifts;
  }

  // Radio range is measured on a square grid. Keep station positions on that
  // grid while the fibers inside each plate retain their rigid local pitch.
  static const _radioPitch = 1.5;

  // A radio station cannot leave its coverage grid. When its fiber feeds a
  // fixed plate along a straight, align the plate with the nearest such lead.
  late final _radioPlateOffsets = {
    for (final frame in sheet.plates)
      if (!frame.rotates && frame.railOffset == null) frame: _radioPlateOffset(frame),
  };

  Offset _radioPlateOffset(MazePlate frame) {
    final columns = <(int, double)>[], rows = <(int, double)>[];
    final half = (frame.side - 1) / 2;
    for (final entry in sheet.radioMounts.entries) {
      final mount = entry.value;
      final axis = (mount.heading + (mount.transmits ? 2 : 0)) % 4;
      final port = _plateAhead(entry.key, axis);
      if (port == null || !frame.contains(port)) continue;
      final distance = entry.key.squaredDistanceTo(port);
      final local = port - frame.origin;
      final shift = ((axis.isEven ? local.y : local.x) - half) * (_radioPitch - 1);
      (axis.isEven ? rows : columns).add((distance, shift));
    }

    double nearestOffset(List<(int, double)> leads) {
      if (leads.isEmpty) return 0;
      final nearest = leads.map((lead) => lead.$1).reduce(math.min);
      return {for (final (length, shift) in leads) if (length == nearest) shift}
          .singleOrNull ?? 0;
    }
    return Offset(nearestOffset(columns), nearestOffset(rows));
  }

  Offset _radioPoint(Cell cell) {
    for (final frame in sheet.plates) {
      for (final shift in [const Cell(0, 0), ?frame.railOffset]) {
        if (!frame.contains(cell - shift)) continue;
        final half = (frame.side - 1) / 2;
        final midpoint = Offset(half, half);
        final origin = frame.origin + shift;
        return (localPoint(origin) + midpoint) * _radioPitch +
            localPoint(cell - origin) - midpoint +
            (_radioPlateOffsets[frame] ?? Offset.zero);
      }
    }
    return localPoint(cell) * _radioPitch;
  }

  bool get _spacedGrid => sheet.radioMounts.isNotEmpty ||
      (sheet.materialMounts.isNotEmpty && sheet.plates.isNotEmpty);

  Offset materialPoint(Offset cell) => _spacedGrid ? cell * _radioPitch : cell;

  Offset _project(Cell cell) {
    if (_spacedGrid) return _radioPoint(cell);
    if (sheet.materialMounts.isNotEmpty) return localPoint(cell);
    // Both stops share a uniform pitch so the plate meets the fixed leads.
    if (_railGrid) {
      return localPoint(cell) + Offset(
        _railColumns.putIfAbsent(cell.y, () => _railSpacing(true, cell.y))[cell.x.clamp(0, sheet.width - 1)],
        _railRows.putIfAbsent(cell.x, () => _railSpacing(false, cell.x))[cell.y.clamp(0, sheet.height - 1)],
      );
    }
    // Expand each distinct plate span once. Transfer strands share one sheet
    // coordinate system even when the plates are in different orientations.
    return localPoint(cell) +
        Offset(
          _axisShift(cell.x, true) + _staggeredGap(cell, true),
          _rowShift(cell) + _staggeredGap(cell, false),
        );
  }

  // A staggered plate can end inside another plate’s projected axis span.
  // Keep its adjacent stationary leads outside the sweep while preserving
  // square cells on both plates. The nearest plate in the other axis owns
  // the local strip until the shared outer margin takes over.
  double _staggeredGap(Cell cell, bool horizontal) {
    if (sheet.plates.length < 2) return 0;
    final axis = horizontal ? cell.x : cell.y;
    final across = horizontal ? cell.y : cell.x;
    final spans = horizontal ? _xSpans : _ySpans;
    for (final span in spans) {
      if (axis < span.start || axis >= span.end) continue;
      MazePlate? nearest;
      int? distance;
      for (final frame in sheet.plates) {
        final start = horizontal ? frame.origin.x : frame.origin.y;
        if (start < span.start || start + frame.side > span.end) continue;
        final edge = horizontal ? frame.origin.y : frame.origin.x;
        final gap = math.max(
          0,
          math.max(edge - across, across - edge - frame.side + 1),
        );
        if (distance == null || gap < distance) {
          nearest = frame;
          distance = gap;
        }
      }
      if (nearest == null) break;
      final start = horizontal ? nearest.origin.x : nearest.origin.y;
      if (axis < start) return -span.before;
      if (axis >= start + nearest.side) return span.after;
    }
    return 0;
  }

  double _rowShift(Cell cell) {
    for (final side in _sideRuns) {
      if ((cell.x < side.edge) != side.left) continue;
      final row = cell.y.clamp(0, sheet.height - 1);
      return _axisShift(side.row, false) +
          side.savings[side.row] -
          side.savings[row];
    }
    return _axisShift(cell.y, false);
  }

  late final _sideRuns = _findSideRuns();

  // A stationary field with a single link row beside its plate can use its
  // own vertical spacing. Anchor it at that row so fibers meet across the
  // boundary, and leave the plate itself on its original square grid.
  List<_SideRuns> _findSideRuns() {
    if (sheet.fillPlayingArea ||
        sheet.plates.length != 1 ||
        sheet.rotors.isNotEmpty ||
        plate.rotates) {
      return const [];
    }
    bool reaches(Cell cell, int heading) =>
        (sheet.socketAt(cell) != null) ||
        (_launch
                .lanesAt(cell)
                ?.any((lane) => lane.a == heading || lane.b == heading) ??
            false);
    final sides = <_SideRuns>[];
    for (final left in [true, false]) {
      final edge = plate.origin.x + (left ? 0 : plate.side);
      if (edge <= 0 || edge >= sheet.width) continue;
      final rows = [
        for (var y = 0; y < sheet.height; y++)
          if (reaches(Cell(edge - 1, y), 0) || reaches(Cell(edge, y), 2)) y,
      ];
      if (rows.length != 1) continue;
      sides.add((
        edge: edge,
        left: left,
        row: rows.single,
        savings: _stationarySavings(
          false,
          include: (cell) => (cell.x < edge) == left,
        ),
      ));
    }
    return sides;
  }

  double _axisShift(int value, bool horizontal) {
    var shift = 0.0;
    var stationarySteps = value;
    for (final span in (horizontal ? _xSpans : _ySpans)) {
      if (value < span.start) shift -= span.before;
      if (value >= span.end) shift += span.after;
      stationarySteps -= (value - span.start).clamp(
        0,
        span.end - span.start - 1,
      );
    }
    shift +=
        stationarySteps * (horizontal ? leadSpacing.width : leadSpacing.height);
    return shift -
        (horizontal ? _xSavings : _ySavings)[value.clamp(
          0,
          (horizontal ? sheet.width : sheet.height) - 1,
        )];
  }

  late final _xSavings = _stationarySavings(true);
  late final _ySavings = _stationarySavings(false);

  // Fit empty bands and long runs of straight fiber more tightly. Bends,
  // fittings and their selectable mounts need more room than an unfitted run.
  // Keep the grid on and beside a plate square for its rim and moving contacts.
  List<double> _stationarySavings(
    bool horizontal, {
    bool Function(Cell)? include,
  }) {
    final count = horizontal ? sheet.width : sheet.height;
    final savings = List.filled(count, 0.0);
    if (sheet.fillPlayingArea) return savings;
    int axis(Cell cell) => horizontal ? cell.x : cell.y;
    final direction = horizontal ? 0 : 1;
    bool inField(Cell cell) => include?.call(cell) ?? true;
    final spans = include == null
        ? (horizontal ? _xSpans : _ySpans)
        : const <_PlateSpan>[];
    final fittings = {
      ..._stations,
      ...sheet.outsideSockets,
      ...sheet.junctions.keys,
      ...sheet.routingSites,
    };
    bool isPlain(FiberLane lane) =>
        (lane.a == direction && lane.b == direction + 2) ||
        (lane.b == direction && lane.a == direction + 2);
    final bendsAndCrossings = {
      for (final entry in sheet.outside.entries)
        if (!entry.value.every(isPlain)) entry.key,
    };
    final landmarks = {
      ...fittings.where(inField).map(axis),
      ...bendsAndCrossings.where(inField).map(axis),
    };
    final buildable = _fittings.where(inField).map(axis).toSet();
    final extraClearance = {
      for (final cell in fittings.where(inField))
        for (final d in [direction, direction + 2])
          if (_fittings.contains(cell + headings[d]) ||
              bendsAndCrossings.contains(cell + headings[d]))
            math.max(axis(cell), axis(cell + headings[d])),
    };
    for (var i = 1; i < count; i++) {
      final besidePlate = spans.any((span) => i >= span.start && i <= span.end);
      final plainBefore = !landmarks.contains(i - 1);
      final plainAfter = !landmarks.contains(i);
      final besideMount = buildable.contains(i - 1) || buildable.contains(i);
      // Keep a visible lead beside a station even when the adjacent clip is
      // still in the tray. Empty runs can give space back to those pairs.
      final adjustment = besidePlate
          ? 0.0
          : extraClearance.contains(i)
          ? .32
          : plainBefore && plainAfter && !besideMount
          ? -.52
          : plainBefore || plainAfter
          ? -.24
          : 0.0;
      savings[i] = savings[i - 1] - adjustment;
    }
    return savings;
  }

  late final _xSpans = _spans(true), _ySpans = _spans(false);
  List<_PlateSpan> _spans(bool horizontal) {
    int start(MazePlate p) => horizontal ? p.origin.x : p.origin.y;
    final ordered = [...sheet.plates]
      ..sort((a, b) => start(a).compareTo(start(b)));
    final result = <_PlateSpan>[];
    final direction = horizontal ? 0 : 1;
    for (final p in ordered) {
      var lo = start(p), hi = lo + p.side;
      var before = _plateGap(p, direction + 2);
      var after = _plateGap(p, direction);
      if (result.isNotEmpty && lo < result.last.end) {
        final previous = result.removeLast();
        lo = previous.start;
        hi = math.max(hi, previous.end);
        before = math.max(before, previous.before);
        after = math.max(after, previous.after);
      }
      result.add((start: lo, end: hi, before: before, after: after));
    }
    return result;
  }

  late final _stations = {
    sheet.source,
    for (final launch in sheet.dispatches) launch.source,
    ...sheet.fixedReaders.keys,
  };
  late final _fittings = {
    ..._stations,
    ...sheet.radioMounts.keys,
    ...sheet.materialMounts.keys,
    ...sheet.switchSites.keys,
    ...sheet.junctions.keys,
    ...sheet.routingSites,
    ...sheet.outsideSockets,
    ...sheet.crossingMounts,
    for (final entry in sheet.outside.entries)
      if (entry.value.length > 1 ||
          _clipTools.any((tool) => _launch.canFit(entry.key, tool)))
        entry.key,
  };
  late final _launch = JunctionMaze(sheet: sheet);
  late final _clipTools = sheet.stock.keys.where((tool) => tool.part != null);

  // A build can put a clip on either side of a short lead. Reserve space
  // before launch so installing, aiming or removing one never shifts its peers.
  late final _hardwareSites = <Cell>{
    ..._fittings,
    for (final plate in sheet.plates)
      for (final local in plate.sockets) plate.origin + local,
    for (final cell in sheet.cells)
      if (sheet.onPlate(cell) &&
          _clipTools.any((tool) => _launch.canFit(cell, tool))) cell,
  };

  // Anchor tabs between the top ports. One-cell decks have a single
  // fiber across the middle and use the lower edge.
  Rect? get railMark {
    final space = _railMarkSpace;
    if (space == null) return null;
    return Rect.fromCenter(
      center: space.center,
      width: space.width * nameTabScale,
      height: space.height * nameTabScale,
    );
  }

  Rect? get _railMarkSpace {
    if (plate.railOffset == null || !sheet.hasSeveralRails) return null;
    final compact = plate.side == 1;
    return Rect.fromCenter(
      center: compact ? Offset(0, rim.bottom) : Offset(_nameColumn, rim.top),
      width: compact ? .65 : .50,
      height: compact ? .36 : .38,
    );
  }

  final _faceRooms = <Cell, double>{};

  double _faceRoom(Cell cell) => _faceRooms.putIfAbsent(cell, () {
    final pos = point(cell);
    var room = double.infinity;
    final plate = sheet.plateIndex(cell);
    final local = plate < 0 ? cell : cell - sheet.plates[plate].origin;
    final rotor = sheet.rotorCells[(plate: plate, local: local)];
    // Keep fitting faces and previews at their established size.
    final mark = plate < 0 ? null : forPlate(sheet.plates[plate])._railMarkSpace;
    if (mark != null) {
      final p = localPoint(local);
      final dx = math.max(mark.left - p.dx, p.dx - mark.right);
      final dy = math.max(mark.top - p.dy, p.dy - mark.bottom);
      room = math.max(dx, dy) - .04;
    }
    for (final other in _hardwareSites) {
      if (cell == other) continue;
      final delta = point(other) - pos;
      var separation = math.max(delta.dx.abs(), delta.dy.abs());
      if (plate >= 0 && sheet.plates[plate].contains(other)) {
        final otherLocal = other - sheet.plates[plate].origin;
        final otherRotor = sheet.rotorCells[(plate: plate, local: otherLocal)];
        if (rotor != otherRotor && (rotor == null || otherRotor == null)) {
          // A corner on the insert passes closest to the fixed neighbour
          // between two bearings. Reserve its whole circular path.
          final axis = sheet.rotors[(rotor ?? otherRotor)!].center;
          separation = ((local - axis).magnitude - (otherLocal - axis).magnitude).abs() / math.sqrt2;
        }
      }
      room = math.min(room, (separation - .06) / 2);
    }
    return math.max(0, room);
  });

  /// Limit the artwork, including its direction arrow, inside its share of
  /// the lead. The build editor continues to use the whole cell for taps.
  double faceScale(Cell cell, double extent, double preferred) =>
      math.min(preferred, _faceRoom(cell) / extent);

  double fittingScale(Cell cell, double pitch, FiberPart? part) {
    final tool = part?.clipTool;
    final extent = sheet.displayMark(cell) != null ? 1.05
        : part == FiberPart.hexDisplay ? .75
        : tool == null || tool == BuildTool.clock ? .65
        : tool == BuildTool.shutter || tool == BuildTool.delayCoil ? .46 : .55;
    final scale = deviceScale(pitch);
    return faceScale(cell, extent,
        tool != null && sheet.isComponentSocket(cell) ? math.min(scale, .65) : scale);
  }

  // Large turntables have contact cells beyond the painted rim. A fitting on
  // one of those cells sweeps a larger circle than the rim itself.
  late final double _hardwareSweep = _hardwareSites.where(plate.contains).fold(
    _sweep,
    (reach, cell) => math.max(reach,
        (localPoint(cell - plate.origin) - rim.center).distance + .92),
  );

  double _plateGap(MazePlate p, int direction) {
    final drawing = forPlate(p);
    final half = (p.side - 1) / 2;
    // Allow for a full turn next to the field, then enlarge only the edges
    // where a contact actually faces a fitting that needs more room.
    var gap = p.rotates && drawing._hardwareSweep > drawing._sweep
        ? math.max(0.0, drawing._hardwareSweep + .94 + fittingRimClearance - half - 1)
        : p.rotates ? 0.0 : .12;
    final outward = headings[direction];
    final transverse = headings[direction.isEven ? 1 : 0];
    final edge = direction < 2 ? p.side - 1 : 0;
    final first = p.origin + (direction.isEven ? Cell(edge, 0) : Cell(0, edge));
    for (var offset = -1; offset <= p.side; offset++) {
      final outside =
          first + Cell(transverse.x * offset, transverse.y * offset) + outward;
      if (!p.rotates) {
        if (_fittings.contains(outside)) return .52 + fittingRimClearance;
        continue;
      }
      final lanes = _launch.lanesAt(outside);
      final hasFitting = _fittings.contains(outside);
      if (!hasFitting && lanes == null) continue;
      final across = offset - half;
      final sweepRadius = drawing._sweep + (hasFitting ? .90 + fittingRimClearance : .30);
      final distance = math.sqrt(
        math.max(0.0, sweepRadius * sweepRadius - across * across),
      );
      gap = math.max(gap, distance - half - 1);

      if (offset < 0 || offset >= p.side) continue;
      final entry = (direction + 2) % 4;
      final accepts =
          sheet.outsideSockets.contains(outside) ||
          (lanes?.any((lane) => lane.a == entry || lane.b == entry) ?? false);
      if (!accepts) continue;
      final clearance = _stations.contains(outside)
          ? .78
          : hasFitting
          ? .68
          : .50;
      gap = math.max(gap, drawing._contactReach(across) + clearance - 1);
    }
    return gap;
  }

  // Allow for tap targets, directional arrows and the travelling digit beside
  // the outermost fiber, including a clip fitted after the board is laid out.
  late final Rect field = [
    for (final p in sheet.plates) _plateBounds(forPlate(p)),
    for (final p in sheet.plates)
      if (p.railOffset != null) _plateBounds(forPlate(p)).shift(forPlate(p).railTravel),
    for (final cell in {
      ...sheet.outside.keys,
      ...sheet.materialMounts.keys,
      ...sheet.outsideSockets,
      ...sheet.junctions.keys.where((p) => !sheet.onPlate(p)),
      sheet.source,
    })
      Rect.fromCircle(center: point(cell), radius: .84),
  ].reduce((a, b) => a.expandToInclude(b));

  Rect _plateBounds(MazeBoardLayout drawing) {
    if (drawing.plate.rotates) {
      final center = drawing.plateOrigin + drawing.rim.center;
      var reach = drawing._sweep + _contactClearance;
      for (final tip in drawing._rimTips) {
        final cell = drawing.plate.origin + tip.cell;
        final joint = drawing.joint(
          cell,
          cell + headings[tip.direction],
          rotatingTip: true,
        );
        reach = math.max(reach, (joint - center).distance);
      }
      return Rect.fromCircle(
        center: center,
        radius: reach + contactRadius + .04,
      );
    }
    final surface = drawing.rim.outerRect;
    final mark = drawing.railMark;
    final bounds = mark == null ? surface : surface.expandToInclude(mark);
    return bounds.shift(drawing.plateOrigin).inflate(.17);
  }

  late final _rimTips = <FiberTip>{
    for (final entry in plate.fixedPlate.entries)
      for (final lane in entry.value)
        for (final d in [lane.a, lane.b])
          if (d >= 0 && !plate.contains(plate.origin + entry.key + headings[d]))
            (cell: entry.key, direction: d),
  };

  final _wavefronts = Expando<RadioWavefront>();

  RadioWavefront wavefront(RadioWave wave) =>
      _wavefronts[wave] ??= _wavefront(wave);

  RadioWavefront _wavefront(RadioWave wave) {
    final antenna = wave.antenna;
    if (antenna == null) return RadioWavefront(Path(), const {}, 0);
    final center = point(wave.from);
    final distances = {
      for (final rx in wave.receivers) rx: (point(rx) - center).distance,
    };
    return RadioWavefront(
      radioCoverage(wave.from, antenna, wave.aim),
      distances,
      antenna.range * _radioPitch,
    );
  }

  bool radioArrivedAt(JunctionMaze run, Cell cell, double progress) {
    for (final wave in run.arrivingRadio) {
      if (!wave.receivers.contains(cell)) continue;
      final front = wavefront(wave);
      if (progress < front.arrivalPhase(cell)) {
        return false;
      }
    }
    return true;
  }

  Path radioCoverage(Cell station, RadioAntenna antenna, int aim) {
    final center = point(station);
    final circle = Rect.fromCircle(
      center: center,
      radius: antenna.range * _radioPitch,
    );
    if (antenna == RadioAntenna.omni) return Path()..addOval(circle);
    return Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(circle, (aim * 2 - 1) * math.pi / 4, math.pi / 2, false)
      ..close();
  }

  /// Break the outline on either side of each entering or leaving fiber.
  late final List<Rect> rimOpenings = [
    if (plate.railOffset != null) ...[
      for (final entry in plate.fixedPlate.entries)
        for (final lane in entry.value)
          for (final d in [lane.a, lane.b])
            if (d >= 0 && !plate.contains(plate.origin + entry.key + headings[d]))
              _opening(entry.key, (d + 2) % 4),
    ] else if (plate.rotates)
      for (final tip in _rimTips) _opening(tip.cell, (tip.direction + 2) % 4)
    else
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
    final opening = plate.rotates ? .38 : .25;
    return Rect.fromCenter(
      center: center,
      width: inward.isEven ? .70 : opening,
      height: inward.isEven ? opening : .70,
    );
  }

  /// The turntable's fiber tips meet the stationary leads beyond the swept rim.
  /// Both sides use this endpoint, including the animated pulse.
  Offset joint(Cell a, Cell b, {bool rotatingTip = false, JunctionMaze? run}) {
    final pa = point(a), pb = point(b);
    // Each moving fiber ends half a cell from its edge, at either stop.
    // The fixed lead spans any additional room reserved for the fittings.
    for (final rail in sheet.plates) {
      final offset = rail.railOffset;
      if (offset == null) continue;
      for (final shift in [const Cell(0, 0), offset]) {
        final insideA = rail.contains(a - shift), insideB = rail.contains(b - shift);
        if (insideA != insideB) {
          return insideA ? pa + localPoint(b - a) * .5 : pb + localPoint(a - b) * .5;
        }
      }
    }
    final index = sheet.plateIndex(a);
    final neighbor = index < 0 ? sheet.plateIndex(b) : index;
    if (neighbor >= 0 && sheet.plates[neighbor] != plate) {
      return forPlate(sheet.plates[neighbor])
          .joint(a, b, rotatingTip: rotatingTip, run: run);
    }
    final aOnPlate = plate.contains(a), bOnPlate = plate.contains(b);
    if (aOnPlate == bOnPlate) {
      var midpoint = (pa + pb) / 2;
      if (!aOnPlate && pa.dx != pb.dx && pa.dy != pb.dy) {
        // An offset beside a station needs room for the badge and a visible
        // straight lead. Put the shared turn closer to the optical fitting.
        final fromRadio = sheet.radioMounts.containsKey(a);
        if (fromRadio != sheet.radioMounts.containsKey(b)) {
          final station = fromRadio ? pa : pb;
          final fiber = fromRadio ? pb : pa;
          final turn = Offset.lerp(station, fiber, .70)!;
          midpoint = a.y == b.y
              ? Offset(turn.dx, midpoint.dy)
              : Offset(midpoint.dx, turn.dy);
        }
      }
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
    // Clear both the turning rim and the fitting at the center of the stub.
    // Near a corner, the swept-circle clearance alone can put the dot over
    // the elbow or crossing that feeds it.
    final offset = port - plateOrigin - rim.center;
    final along = direction.isEven ? offset.dy : offset.dx;
    return port + outward * _contactReach(along);
  }

  Path get sourceLead {
    final start = point(sheet.source);
    final end = point(sheet.launchCell);
    return Path()..moveTo(start.dx, start.dy)..lineTo(end.dx, end.dy);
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
    final a = end(lane.a), b = end(lane.b);
    bool aligned(Offset port) => port.dx == center.dx || port.dy == center.dy;
    final reader = run == null ? sheet.fixedReaders[cell] : run.readerAt(cell);
    final token = reader?.part == FiberPart.token;
    final onPlate = (run?.plateAt(cell) ?? sheet.plateIndex(cell)) >= 0;
    if (onPlate || (aligned(a) && aligned(b))) {
      // The two leads meet beneath the token, including when it sits on a bend.
      if (token || cell == sheet.launchJoin) {
        return Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(center.dx, center.dy)
          ..lineTo(b.dx, b.dy);
      }
      if (!onPlate && a != b && (a.dx == b.dx || a.dy == b.dy)) {
        return Path()..moveTo(a.dx, a.dy)..lineTo(b.dx, b.dy);
      }
      return fiberPassage(center, a, b);
    }

    // Keep each lead on its grid axis. An offset between the stationary
    // field and a plate is taken up by two rounded elbows between the ports.
    // At the largest board scale the T1 face and its inlet arrow reach .53 cells.
    const tokenLead = .54;
    List<Offset> arm(int side, Offset port) {
      if (port == center) return [];
      if (aligned(port)) return [port];
      final horizontal = side.isEven;
      final along = horizontal ? port.dx - center.dx : port.dy - center.dy;
      final neighbor = cell + headings[side];
      var stem = along.abs();
      if ((run?.plateAt(neighbor) ?? sheet.plateIndex(neighbor)) >= 0) {
        final minimum = sheet.radioMounts.containsKey(cell) ? .85
            : token ? tokenLead : socketWidth / 2;
        stem = math.min(stem, math.max(minimum, stem / 3));
      }
      final turn = center + localPoint(headings[side]) * stem;
      final across = horizontal ? Offset(turn.dx, port.dy) : Offset(port.dx, turn.dy);
      return [turn, across, if ((across - port).distance > .000001) port];
    }

    final points = [...arm(lane.a, a).reversed, center, ...arm(lane.b, b)];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final corner = points[i];
      if ((token || cell == sheet.launchJoin) && corner == center) {
        path.lineTo(center.dx, center.dy);
        continue;
      }
      final back = points[i - 1] - corner, ahead = points[i + 1] - corner;
      // Leave a straight tangent at both ends of the offset. Each elbow gets
      // at most half of a shared leg, so consecutive turns cannot overlap.
      var radius = math.min(
        back.distance * (i > 1 ? .5 : 1),
        ahead.distance * (i < points.length - 2 ? .5 : 1),
      );
      if (points[i - 1] == center || points[i + 1] == center) {
        final lead = token ? tokenLead : sheet.radioMounts.containsKey(cell) ? .90 : 0.0;
        radius = math.min(radius, math.max(0, (corner - center).distance - lead));
      }
      _fiberCorner(path, corner, back, ahead, radius);
    }
    return path..lineTo(points.last.dx, points.last.dy);
  }
}

// Keep the turn inside the narrowest standard socket. Additional lead length
// belongs to the straight arms, even when only one contact is far away.
void _fiberCorner(Path path, Offset center, Offset back, Offset ahead, double room) {
  final radius = math.min(MazeBoardLayout.socketWidth / 2, room);
  if (radius <= 0) {
    path.lineTo(center.dx, center.dy);
    return;
  }
  final entry = center + back * (radius / back.distance);
  final exit = center + ahead * (radius / ahead.distance);
  path.lineTo(entry.dx, entry.dy);
  path.conicTo(center.dx, center.dy, exit.dx, exit.dy, math.sqrt1_2);
}

Path fiberPassage(Offset center, Offset a, Offset b) {
  final path = Path()..moveTo(a.dx, a.dy);
  final back = a - center, ahead = b - center;
  if (back == Offset.zero || ahead == Offset.zero ||
      (back.dx * ahead.dy == back.dy * ahead.dx &&
          back.dx * ahead.dx + back.dy * ahead.dy <= 0)) {
    return path..lineTo(b.dx, b.dy);
  }
  if (back.dx * ahead.dx + back.dy * ahead.dy != 0) {
    return path..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
  }
  _fiberCorner(path, center, back, ahead, math.min(back.distance, ahead.distance));
  return path..lineTo(b.dx, b.dy);
}
