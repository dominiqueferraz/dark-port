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
    final speed = math.max(_boundary, (reach - _boundary) / .75);
    return math.min(reach, _boundary + speed * progress);
  }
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

  // Small sheets can have very large cells at Fit. Keep the fiber visible
  // between neighboring faces and retain the whole cell as the touch target.
  static double deviceScale(double pitch) => math.min(.90, 48 / pitch);
  static const contactRadius = .17;
  // Open space between the outermost fitting mark and a moving or fixed rim.
  static const fittingRimClearance = .25;
  static const _contactClearance = .20;
  static const _stubContactReach = .50;
  static const socketWidth = .68;
  static const radioBadgeSize = Size(1.20, .74);
  static const _antennaLead = .65;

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
    // A three-cell turntable carries working fibers in its outer cells.
    final first = plate.rotates && plate.side > 3 ? 1.0 : 0.0;
    final last = plate.side - 1 - first;
    final padding = plate.side == 1 && plate.railOffset != null ? .43 : .55;
    final surface = Rect.fromLTRB(first, first, last, last).inflate(padding);
    return RRect.fromRectAndRadius(surface, const Radius.circular(.23));
  }

  // The outermost point of a rounded square during a quarter turn.
  late final double _sweep =
      math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;

  final _points = <Cell, Offset>{};
  Offset point(Cell cell) => _points.putIfAbsent(cell, () => _project(cell));

  late final _railGrid = sheet.plates.isNotEmpty &&
      sheet.plates.every((p) => p.railOffset != null);

  // Keep the pitch inside each berth square. Add room at the edge of the
  // berth and between stationary controls without stretching a moving plate.
  late final _railColumns = _railSpacing(true);
  late final _railRows = _railSpacing(false);

  List<double> _railSpacing(bool horizontal) {
    final count = horizontal ? sheet.width : sheet.height;
    final across = horizontal ? sheet.height : sheet.width;
    final stops = [
      for (final p in sheet.plates)
        for (final origin in [p.origin, p.origin + p.railOffset!])
          (start: horizontal ? origin.x : origin.y, side: p.side),
    ];
    final numbered = {for (final d in sheet.dispatches) ...[d.source, d.sink]};
    final shifts = List.filled(count, 0.0);
    for (var i = 1; i < count; i++) {
      shifts[i] = shifts[i - 1];
      if (stops.any((s) => i > s.start && i < s.start + s.side)) continue;
      var gap = stops.any((s) => i == s.start || i == s.start + s.side) ? .78 : 0.0;
      for (var j = 0; j < across; j++) {
        final a = horizontal ? Cell(i - 1, j) : Cell(j, i - 1);
        final b = horizontal ? Cell(i, j) : Cell(j, i);
        if (_fittings.contains(a) && _fittings.contains(b)) {
          gap = math.max(gap, numbered.contains(a) || numbered.contains(b) ? .68 : .28);
        }
      }
      shifts[i] += gap;
    }
    return shifts;
  }

  Offset _project(Cell cell) {
    // Both berths share a uniform pitch so the plate meets the fixed leads.
    if (_railGrid) {
      return localPoint(cell) + Offset(
        _railColumns[cell.x.clamp(0, sheet.width - 1)] +
            _radioSpacing.columns.where((gap) => gap < cell.x).length * _antennaLead,
        _railRows[cell.y.clamp(0, sheet.height - 1)] +
            _radioSpacing.rows.where((gap) => gap < cell.y).length * _antennaLead,
      ) + (_radioSpacing.endpoints[cell] ?? Offset.zero);
    }
    // Expand each distinct plate span once. Transfer strands share one sheet
    // coordinate system even when the plates are in different orientations.
    return localPoint(cell) +
        Offset(
          _axisShift(cell.x, true) + _staggeredGap(cell, true),
          _rowShift(cell) + _staggeredGap(cell, false),
        ) +
        (_radioSpacing.endpoints[cell] ?? Offset.zero);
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
        sheet.radioMounts.isNotEmpty ||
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
    for (final gap in (horizontal ? _radioSpacing.columns : _radioSpacing.rows)) {
      if (value > gap) shift += _antennaLead;
    }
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
    if (sheet.fillPlayingArea || sheet.radioMounts.isNotEmpty) return savings;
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

  late final _radioSpacing = _spaceRadioLeads();

  bool _gapInsidePlate(int gap, {required bool horizontal}) {
    final spans = horizontal ? _xSpans : _ySpans;
    if (spans.any((s) => s.start <= gap && gap < s.end - 1)) return true;
    return sheet.plates.any((plate) {
      final offset = plate.railOffset;
      if (offset == null) return false;
      final stop = plate.origin + offset;
      final start = horizontal ? stop.x : stop.y;
      return start <= gap && gap < start + plate.side - 1;
    });
  }

  ({Set<int> columns, Set<int> rows, Map<Cell, Offset> endpoints})
  _spaceRadioLeads() {
    final columns = <int>{}, rows = <int>{};
    final offsets = <Cell, Offset>{};
    for (final entry in sheet.radioMounts.entries) {
      final cell = entry.key, mount = entry.value;
      // A radio badge is wider than one cell. Leave a visible gap when a
      // receiver, fitting or another station occupies the next column.
      for (final dx in [-1, 1]) {
        final neighbor = cell + Cell(dx, 0);
        final gap = math.min(cell.x, neighbor.x);
        if ((_stations.contains(neighbor) || sheet.routingSites.contains(neighbor) ||
            sheet.switchSites.containsKey(neighbor) || sheet.radioMounts.containsKey(neighbor)) &&
            !_gapInsidePlate(gap, horizontal: true)) {
          columns.add(gap);
        }
      }
      final lead = headings[(mount.heading + (mount.transmits ? 2 : 0)) % 4];
      final horizontal = lead.y == 0;
      final next = cell + lead;
      final gap = horizontal ? math.min(cell.x, next.x) : math.min(cell.y, next.y);
      if (_gapInsidePlate(gap, horizontal: horizontal)) {
        // A plate needs its square pitch. Extend only the stationary endpoint
        // on the parallel track, staying within its original half-cell.
        offsets[cell] = -localPoint(lead) * .42;
      } else {
        (horizontal ? columns : rows).add(gap);
      }
    }
    return (columns: columns, rows: rows, endpoints: offsets);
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

  double _plateGap(MazePlate p, int direction) {
    final drawing = forPlate(p);
    final half = (p.side - 1) / 2;
    // Allow for a full turn next to the field, then enlarge only the edges
    // where a contact actually faces a fitting that needs more room.
    var gap = p.rotates && sheet.radioMounts.isNotEmpty
        ? math.max(0.0, drawing._sweep + .70 - (p.side + 1) / 2)
        : p.rotates
        ? 0.0
        : .12;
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
    return drawing.rim.outerRect.shift(drawing.plateOrigin).inflate(.17);
  }

  late final _rimTips = <FiberTip>{
    for (final entry in plate.fixedPlate.entries)
      for (final lane in entry.value)
        for (final d in [lane.a, lane.b])
          if (d >= 0 && !plate.contains(plate.origin + entry.key + headings[d]))
            (cell: entry.key, direction: d),
  };

  /// Project fractional cell coordinates for the range preview. Range and aim
  /// use the logical grid even where optical leads occupy extra drawing space.
  Offset _projectSample(Offset sample) {
    final x = sample.dx.floor(), y = sample.dy.floor();
    final dx = sample.dx - x, dy = sample.dy - y;
    final top = Offset.lerp(point(Cell(x, y)), point(Cell(x + 1, y)), dx)!;
    final bottom = Offset.lerp(point(Cell(x, y + 1)), point(Cell(x + 1, y + 1)), dx)!;
    return Offset.lerp(top, bottom, dy)!;
  }

  final _wavefronts = Expando<RadioWavefront>();

  RadioWavefront wavefront(RadioWave wave) =>
      _wavefronts[wave] ??= _wavefront(wave);

  RadioWavefront _wavefront(RadioWave wave) {
    final antenna = wave.antenna;
    if (antenna == null) return RadioWavefront(Path(), const {}, 0);
    final center = point(wave.from);
    final outline = _coverageOutline(wave.from, antenna, wave.aim);
    final distances = {
      for (final rx in wave.receivers) rx: (point(rx) - center).distance,
    };
    // A listener can sit exactly on the boundary between two arc samples.
    final reach = [
      for (final p in outline) (p - center).distance,
      ...distances.values,
    ].reduce(math.max);
    return RadioWavefront(Path()..addPolygon(outline, true), distances, reach);
  }

  bool radioArrivedAt(JunctionMaze run, Cell cell, double progress) {
    for (final wave in run.arrivingRadio) {
      if (!wave.receivers.contains(cell)) continue;
      final front = wavefront(wave);
      if (front.radiusAt(progress, receiving: true) < front.distances[cell]!) {
        return false;
      }
    }
    return true;
  }

  Path radioCoverage(Cell station, RadioAntenna antenna, int aim) =>
      Path()..addPolygon(_coverageOutline(station, antenna, aim), true);

  List<Offset> _coverageOutline(Cell station, RadioAntenna antenna, int aim) {
    final center = localPoint(station);
    final radius = antenna.range.toDouble();
    final directional = antenna == RadioAntenna.directional;
    final start = directional ? (aim * 2 - 1) * math.pi / 4 : 0.0;
    final steps = directional ? 24 : 96;
    Offset sample(double angle, double distance) => _projectSample(
      center + Offset(math.cos(angle), math.sin(angle)) * distance,
    );
    return [
      if (directional)
        for (var i = 0; i < antenna.range * 2; i++) sample(start, i / 2),
      for (var i = 0; i <= steps; i++) sample(start + i * math.pi / 48, radius),
      if (directional)
        for (var i = antenna.range * 2 - 1; i > 0; i--)
          sample(start + math.pi / 2, i / 2),
    ];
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
    return Rect.fromCenter(center: center, width: .70, height: .70);
  }

  /// The turntable's fiber tips meet the stationary leads beyond the swept rim.
  /// Both sides use this endpoint, including the animated pulse.
  Offset joint(Cell a, Cell b, {bool rotatingTip = false, JunctionMaze? run}) {
    final pa = point(a), pb = point(b);
    // Each moving fiber ends half a cell from its edge, at either berth.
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
    // Clear both the turning rim and the fitting at the center of the stub.
    // Near a corner, the swept-circle clearance alone can put the dot over
    // the elbow or crossing that feeds it.
    final offset = port - plateOrigin - rim.center;
    final along = direction.isEven ? offset.dy : offset.dx;
    return port + outward * _contactReach(along);
  }

  // Opposite edges have the same contact geometry through quarter turns.
  // A crossing, bend or cap at a stub needs space between its mark and the dot.
  late final _crowdedOffsets = {
    for (final tip in _rimTips)
      if (plate.fixedPlate[tip.cell]!.length > 1 ||
          plate.fixedPlate[tip.cell]!.any((lane) => lane.b != (lane.a + 2) % 4))
        (2 * (tip.direction.isEven ? tip.cell.y : tip.cell.x) - plate.side + 1)
            .abs(),
  };

  double _contactReach(double across) {
    final clear = _sweep + _contactClearance;
    final reach =
        math.sqrt(clear * clear - across * across) - (plate.side - 1) / 2;
    final minimum = _crowdedOffsets.contains((across.abs() * 2).round())
        ? _stubContactReach
        : 0.0;
    return math.max(minimum, reach);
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
