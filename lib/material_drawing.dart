part of 'junction_maze_room.dart';

void _paintMaterial(
  Canvas canvas,
  BuildTool tool,
  int setting,
  SheetStyle sheet, {
  bool miniature = false,
  int heading = 0,
  bool active = false,
  Offset aperture = Offset.zero,
}) {
  final ink = sheet.fittingFaceInk;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .055
    ..color = ink;
  if (tool == BuildTool.laser || tool == BuildTool.detector) {
    canvas.save();
    canvas.rotate(heading * math.pi / 2);
    final face = Paint()
      ..color = active ? sheet.signalInk : sheet.fittingPaper;
    final detail = Paint()
      ..color = active ? sheet.onAccent : ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = .058
      ..strokeCap = StrokeCap.round;
    if (tool == BuildTool.laser) {
      // Ribbed laser barrel, collimating lens and the emerging beam.
      final barrel = Path()
        ..moveTo(-.45, -.21)
        ..lineTo(.03, -.21)
        ..lineTo(.18, -.12)
        ..lineTo(.18, .12)
        ..lineTo(.03, .21)
        ..lineTo(-.45, .21)
        ..close();
      canvas.drawPath(barrel, face);
      canvas.drawPath(barrel, outline);
      for (final x in [-.33, -.21]) {
        canvas.drawLine(Offset(x, -.15), Offset(x, .15), detail);
      }
      final lens = RRect.fromRectAndRadius(
        const Rect.fromLTRB(.12, -.17, .23, .17),
        const Radius.circular(.04),
      );
      canvas.drawRRect(lens, face);
      canvas.drawRRect(lens, outline);
      final ray = Paint()
        ..color = sheet.signalInk
        ..strokeWidth = .065
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(.26, 0), const Offset(.47, 0), ray);
    } else {
      // A separate connector and concentric lens distinguish the photosensor
      // from the directional barrel even at the smallest board scale.
      canvas.drawLine(
        const Offset(.21, 0),
        const Offset(.47, 0),
        outline..strokeWidth = .12,
      );
      final housing = RRect.fromRectAndRadius(
        const Rect.fromLTRB(-.32, -.30, .32, .30),
        const Radius.circular(.16),
      );
      canvas.drawRRect(housing, face);
      canvas.drawRRect(housing, outline..strokeWidth = .06);
      canvas.rotate(-heading * math.pi / 2);
      final center = aperture.distance < .24 ? aperture : Offset.zero;
      canvas.drawCircle(center, .15, detail);
      canvas.drawCircle(
        center,
        .064,
        Paint()..color = active ? sheet.onAccent : sheet.signalInk,
      );
    }
    canvas.restore();
    return;
  }
  canvas.save();
  if (miniature) canvas.scale(.94);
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
        ..color = sheet.fittingPaper
        ..strokeWidth = .04,
    );
  } else {
    canvas.drawPath(
      shape,
      Paint()..color = mesh ? const Color(0x55b06a36) : const Color(0x4436a7ad),
    );
    canvas.drawPath(shape, outline..strokeWidth = .06);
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
  void Function(Cell, Rect) actionHalo,
  bool Function(Cell) isPulsing,
) {
  final board = run.sheet;
  final ink = sheet.boardInk;
  final targetInk = sheet.signalInk;
  final airborneBits = <(Offset, int)>[];
  final spacing = layout.materialPoint(const Offset(1, 0)).dx;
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
  if (board.materialMounts.values.any(
    (mount) => mount.tool == BuildTool.copperScreen,
  )) {
    for (final tx in board.radioMounts.entries.where(
      (e) => e.value.transmits,
    )) {
      if (!run.canBuild && !run.arrivingRadio.any((w) => w.from == tx.key)) {
        continue;
      }
      for (final rx in run.radioCandidates(tx.key)) {
        final stop = run.screenHit(tx.key, rx);
        sightLine([
          cellPoint(tx.key),
          stop ?? cellPoint(rx),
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
    if (run.canBuild && !entry.value.fixed) drawSocket(at, center);
    if (!run.materialInstalled(at) || at == dragging) continue;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(spacing);
    final aperture = entry.value.opticalOffset;
    if (aperture != Offset.zero) {
      final line = Paint()
        ..color = sheet.fittingFaceInk
        ..strokeWidth = .045;
      canvas.drawLine(Offset.zero, aperture, line);
      canvas.drawCircle(aperture, entry.value.apertureRadius, line);
    }
    final tool = entry.value.tool;
    if (tool == BuildTool.laser || tool == BuildTool.detector) {
      actionHalo(at, const Rect.fromLTRB(-.47, -.34, .47, .34));
    }
    _paintMaterial(
      canvas,
      entry.value.tool,
      run.build.materialSettings[at] ?? 0,
      sheet,
      heading: entry.value.heading,
      aperture: aperture,
      active: isPulsing(at),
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
