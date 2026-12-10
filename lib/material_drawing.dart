part of 'junction_maze_room.dart';

void _paintMaterial(
  Canvas canvas,
  BuildTool tool,
  int setting,
  SheetStyle sheet, {
  bool miniature = false,
  int heading = 0,
  bool active = false,
}) {
  final ink = sheet.fittingFaceInk;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .055
    ..color = ink;
  if (tool == BuildTool.laser || tool == BuildTool.detector) {
    canvas.save();
    canvas.rotate(heading * math.pi / 2);
    final emitter = tool == BuildTool.laser;
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-.48, -.30, .48, .30),
      const Radius.circular(.09),
    );
    canvas.drawRRect(
      body,
      Paint()..color = active ? sheet.signalInk : SheetStyle.mazeIvory,
    );
    canvas.drawRRect(body, outline);
    final edge = emitter ? .36 : -.36;
    canvas.drawLine(
      Offset(edge, -.20),
      Offset(edge, .20),
      outline..strokeWidth = .075,
    );
    canvas.rotate(-heading * math.pi / 2);
    canvas.scale(.01);
    paintLettering(
      canvas,
      emitter ? 'LAS' : 'DET',
      Offset.zero,
      size: 27,
      color: active ? Colors.white : ink,
      maxWidth: 62,
    );
    canvas.restore();
    return;
  }
  canvas.save();
  if (miniature) {
    canvas.scale(switch (tool) {
      BuildTool.glassBlock => .17,
      BuildTool.glassWedge => .4,
      _ => .88,
    });
  }
  final points = materialFace(tool, setting);
  final mesh = tool == BuildTool.copperScreen;
  final mirror = tool == BuildTool.mirror;
  final shape = Path()..addPolygon(points, !mirror);
  if (mirror) {
    canvas.drawPath(shape, outline..strokeWidth = .18);
    canvas.drawLine(
      points.first + const Offset(0, -.03),
      points.last + const Offset(0, -.03),
      Paint()
        ..color = SheetStyle.mazeIvory
        ..strokeWidth = .04,
    );
  } else {
    canvas.drawPath(
      shape,
      Paint()..color = mesh ? const Color(0x55b06a36) : const Color(0x4436a7ad),
    );
    canvas.drawPath(
      shape,
      outline
        ..strokeWidth = miniature && tool == BuildTool.glassBlock ? .21 : .06,
    );
    if (mesh) {
      canvas.clipPath(shape);
      for (double x = -1; x < 1; x += .19) {
        canvas.drawLine(
          Offset(x, -.5),
          Offset(x + .6, .5),
          outline..strokeWidth = .034,
        );
        canvas.drawLine(Offset(x, .5), Offset(x + .6, -.5), outline);
      }
    }
  }
  canvas.restore();
}

List<(Offset, int)> _paintMaterials(
  Canvas canvas,
  MazeBoardLayout layout,
  JunctionMaze run,
  SheetStyle sheet,
  double progress,
  Cell? dragging,
  void Function(Cell, Offset) drawSocket,
) {
  final board = run.sheet;
  final ink = sheet.usesEnamel ? sheet.ink : Colors.black;
  final targetInk = sheet.signalInk;
  final airborneBits = <(Offset, int)>[];
  final spacing =
      (layout.point(const Cell(1, 0)) - layout.point(const Cell(0, 0))).dx;
  final projectRay = layout.materialPoint;
  Path rayPath(List<Offset> points) =>
      Path()..addPolygon(points.map(projectRay).toList(), false);
  void sightLine(List<Offset> points, Color color) {
    final stroke = Paint()
      ..color = color
      ..strokeWidth = .052
      ..style = PaintingStyle.stroke;
    for (final metric in rayPath(points).computeMetrics()) {
      for (double t = 0; t < metric.length; t += .24) {
        canvas.drawPath(metric.extractPath(t, t + .14), stroke);
      }
    }
  }

  for (final post in board.opticalPosts) {
    final rect = opticalPostBounds(post);
    canvas.drawRect(
      Rect.fromPoints(projectRay(rect.topLeft), projectRay(rect.bottomRight)),
      Paint()..color = ink,
    );
  }
  if (run.canBuild) {
    for (final entry in board.materialMounts.entries) {
      if (entry.value.tool == BuildTool.laser &&
          run.materialInstalled(entry.key)) {
        sightLine(run.traceBeam(entry.key).points, targetInk);
      }
    }
  }
  if (board.radioMounts.isNotEmpty) {
    for (final tx in board.radioMounts.entries.where(
      (e) => e.value.transmits,
    )) {
      if (!run.canBuild && !run.arrivingRadio.any((w) => w.from == tx.key)) {
        continue;
      }
      for (final rx in board.radioMounts.entries.where(
        (e) => !e.value.transmits,
      )) {
        final stop = run.screenHit(tx.key, rx.key);
        sightLine([
          cellPoint(tx.key),
          stop ?? cellPoint(rx.key),
        ], stop == null ? targetInk : ink);
        if (stop != null) {
          canvas.drawCircle(projectRay(stop), .11, Paint()..color = targetInk);
        }
      }
    }
  }
  for (final entry in board.materialMounts.entries) {
    final at = entry.key;
    final center = layout.point(at);
    if (!run.materialInstalled(at) || at == dragging) {
      if (run.canBuild) drawSocket(at, center);
      continue;
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(spacing);
    _paintMaterial(
      canvas,
      entry.value.tool,
      run.build.materialSettings[at] ?? 0,
      sheet,
      heading: entry.value.heading,
      active: run.activatedFittings.contains(at),
    );
    canvas.restore();
  }
  for (final flight in run.beamFlights) {
    final metric = rayPath(flight.trace.points).computeMetrics().first;
    final distance = progress * metric.length;
    canvas.drawPath(
      metric.extractPath(0, distance),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .085
        ..color = targetInk,
    );
    if (metric.getTangentForOffset(distance) case final tangent?) {
      airborneBits.add((tangent.position, flight.pulse.digit));
    }
  }
  return airborneBits;
}
