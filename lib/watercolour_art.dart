import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'machine.dart';

/// Individual offline paintings. Board, tray and guide share each decoded sprite.
enum WatercolourArt {
  paper,
  tabWash,
  turn,
  copy,
  mirror,
  invert,
  repeater,
  antenna,
  source,
  sink,
  token,
  wall,
  station,
  coolant,
  manipulator,
  comms;

  String get path => switch (this) {
    paper ||
    tabWash ||
    station ||
    coolant ||
    manipulator ||
    comms => 'assets/watercolour/$name.webp',
    _ => 'assets/watercolour/outlines/$name.webp',
  };
  static final _images = <WatercolourArt, ui.Image>{};
  ui.Image? get _image => _images[this];
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _loadAll();

  static Future<void> _loadAll() async {
    try {
      await Future.wait(values.map((art) => art._load()));
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  Future<void> _load() async {
    if (_image != null) return;
    final bytes = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      _images[this] = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static WatercolourArt housing(Part part) => switch (part) {
    Part.turn => turn,
    Part.mirror => mirror,
    Part.invert => invert,
    Part.repeater => repeater,
    Part.antenna => antenna,
    _ => copy,
  };

  static WatercolourArt groupScene(String group) => switch (group) {
    'Routing' || 'Switching' || 'Control' => station,
    'Feedback' || 'Memory' || 'Streams' => coolant,
    'Reach' || 'Timing' => manipulator,
    'Antennas' || 'Logic' => comms,
    _ => throw ArgumentError.value(group, 'group'),
  };

  // A crop of the unprinted paper keeps the board grain at the same scale
  // as the surrounding sheet without repeating the painted page margins.
  static void paintPaperGrain(Canvas canvas, Rect bounds) {
    final image = paper._image;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(
        image.width * .22,
        image.height * .20,
        image.width * .56,
        image.height * .60,
      ),
      bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  // Follow the painted edge of the original Turn or Copy sprite along a fiber.
  // Each row samples pigment across the stroke, including its irregular edge.
  static final _shaders = <WatercolourArt, ui.ImageShader>{};
  ui.ImageShader get _shader => _shaders[this] ??= ui.ImageShader(
    _image!,
    TileMode.clamp,
    TileMode.clamp,
    Matrix4.identity().storage,
  );
  void paintFiber(Canvas canvas, Path path) {
    final fixed = this == turn;
    final coordinates = <Offset>[], vertices = <Offset>[], indices = <int>[];
    final samples = fixed
        ? const [
            (20.0, 35.0),
            (17.0, 28.0),
            (13.0, 25.0),
            (9.0, 26.0),
            (9.0, 27.0),
            (11.0, 28.0),
            (15.0, 33.0),
          ]
        : const [
            (11.0, 22.0),
            (10.0, 21.0),
            (8.0, 22.0),
            (9.0, 22.0),
            (10.0, 22.0),
            (11.0, 20.0),
            (11.0, 19.0),
          ];
    for (final contour in path.computeMetrics()) {
      final count = (contour.length * 20).ceil();
      for (var i = 0; i <= count; i++) {
        final t = contour.getTangentForOffset(contour.length * i / count)!;
        final pos = t.position, normal = Offset(-t.vector.dy, t.vector.dx);
        final phase = (1 + math.sin(pos.dx * 1.84 + pos.dy * 2.17)) * 2.999;
        final n = phase.floor(), fraction = phase - n;
        final left = ui.lerpDouble(samples[n].$1, samples[n + 1].$1, fraction)!;
        final right = ui.lerpDouble(
          samples[n].$2,
          samples[n + 1].$2,
          fraction,
        )!;
        final y = (fixed ? 89 : 88) + phase * (fixed ? 77 : 76) / 6;
        final half = .102 + .015 * math.sin(pos.dx * 6 + pos.dy * 4.5);
        final index = vertices.length;
        vertices.addAll([pos - normal * half, pos + normal * half]);
        coordinates.addAll([Offset(left + .5, y), Offset(right - .5, y)]);
        if (i > 0) {
          indices.addAll([
            index - 2,
            index - 1,
            index,
            index,
            index - 1,
            index + 1,
          ]);
        }
      }
    }
    if (vertices.isEmpty) return;
    final mesh = ui.Vertices(
      ui.VertexMode.triangles,
      vertices,
      textureCoordinates: coordinates,
      indices: indices,
    );
    canvas.drawVertices(
      mesh,
      BlendMode.srcOver,
      Paint()
        ..shader = _shader
        ..filterQuality = FilterQuality.low,
    );
    mesh.dispose();
  }

  static void paintPlateWash(Canvas canvas, Rect target) {
    final image = paper._image!;
    final side = image.height * .63;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(image.width * .014, image.height * .033, side, side),
      target,
      Paint()
        ..color = Colors.white.withValues(alpha: .46)
        ..filterQuality = FilterQuality.medium,
    );
  }

  static void paintTabWash(Canvas canvas, Rect band) {
    final image = tabWash._image;
    if (image == null) return;
    canvas.saveLayer(band, Paint());
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      band,
      Paint()
        ..color = Colors.white.withValues(alpha: .40)
        ..filterQuality = FilterQuality.medium,
    );
    // Let the pigment thin into the page on all four edges of the swatch.
    final mask = Paint()..blendMode = BlendMode.dstIn;
    for (final (start, end, stops) in [
      (band.topCenter, band.bottomCenter, const [0.0, .12, .55, 1.0]),
      (band.centerLeft, band.centerRight, const [0.0, .04, .94, 1.0]),
    ]) {
      mask.shader = ui.Gradient.linear(start, end, const [
        Colors.transparent,
        Colors.white,
        Colors.white,
        Colors.transparent,
      ], stops);
      canvas.drawRect(band, mask);
    }
    canvas.restore();
  }

  // Visible pigment bounds in the original sprites. Transparent margins differ
  // between the round, triangular and capsule-shaped parts.
  Rect get _pigmentBounds => switch (this) {
    turn => const Rect.fromLTRB(8, 8, 246, 248),
    copy => const Rect.fromLTRB(8, 10, 248, 245),
    mirror => const Rect.fromLTRB(8, 8, 247, 247),
    invert => const Rect.fromLTRB(8, 7, 249, 123),
    repeater => const Rect.fromLTRB(9, 9, 233, 247),
    antenna => const Rect.fromLTRB(9, 8, 241, 247),
    source => const Rect.fromLTRB(9, 9, 245, 246),
    sink => const Rect.fromLTRB(9, 6, 250, 108),
    token => const Rect.fromLTRB(7, 8, 247, 248),
    wall => const Rect.fromLTRB(8, 8, 247, 245),
    _ =>
      Offset.zero & Size(_image!.width.toDouble(), _image!.height.toDouble()),
  };

  Rect faceIn(Rect slot) => Alignment.center.inscribe(
    applyBoxFit(BoxFit.contain, _pigmentBounds.size, slot.size).destination,
    slot,
  );

  void paintIn(Canvas canvas, Rect slot) {
    final source = _pigmentBounds;
    final face = faceIn(slot);
    // Include the dry edge outside the measured face at the same scale.
    canvas.drawImageRect(
      _image!,
      source.inflate(3),
      face.inflate(3 * face.width / source.width),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void paint(Canvas canvas, Offset center, double side) => paintIn(
    canvas,
    Rect.fromCenter(center: center, width: side, height: side),
  );

  Widget vignette({bool etched = false}) => SizedBox.expand(
    child: CustomPaint(painter: _StationIllustration(_image!, etched)),
  );

  Widget illustration({BoxFit fit = BoxFit.contain, Color? paperTint}) =>
      RawImage(
        image: _image,
        fit: fit,
        filterQuality: FilterQuality.medium,
        color: switch (this) {
          paper => paperTint ?? const Color(0xffd7d4cf),
          tabWash => const Color(0xffbfbcb6),
          _ => null,
        },
        colorBlendMode: BlendMode.screen,
      );
}

class _StationIllustration extends CustomPainter {
  const _StationIllustration(this.image, this.etched);
  final bool etched;
  final ui.Image image;

  @override
  void paint(Canvas canvas, Size size) {
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final target = applyBoxFit(BoxFit.contain, source, size).destination;
    canvas.drawImageRect(
      image,
      Offset.zero & source,
      Alignment.center.inscribe(target, Offset.zero & size),
      Paint()
        ..blendMode = BlendMode.multiply
        ..colorFilter = etched
            ? const ColorFilter.matrix([
                .19,
                .59,
                .07,
                0,
                38,
                .19,
                .59,
                .07,
                0,
                38,
                .19,
                .59,
                .07,
                0,
                38,
                0,
                0,
                0,
                1,
                0,
              ])
            : null
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_StationIllustration old) =>
      old.image != image || old.etched != etched;
}
