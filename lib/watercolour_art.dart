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
  comms,
  turnOutline('turn'),
  copyOutline('copy'),
  mirrorOutline('mirror'),
  invertOutline('invert'),
  repeaterOutline('repeater'),
  antennaOutline('antenna'),
  sourceOutline('source'),
  sinkOutline('sink'),
  tokenOutline('token'),
  wallOutline('wall');

  const WatercolourArt([this._outline]);

  final String? _outline;
  String get path => _outline == null
      ? 'assets/watercolour/$name.webp'
      : 'assets/watercolour/outlines/$_outline.webp';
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

  static WatercolourArt housing(Part part, {required bool outlined}) =>
      switch (part) {
        Part.turn => outlined ? turnOutline : turn,
        Part.copy => outlined ? copyOutline : copy,
        Part.mirror => outlined ? mirrorOutline : mirror,
        Part.invert => outlined ? invertOutline : invert,
        Part.repeater => outlined ? repeaterOutline : repeater,
        Part.antenna => outlined ? antennaOutline : antenna,
      };

  static WatercolourArt groupScene(String group) => switch (group) {
    'Routing' => station,
    'Feedback' => coolant,
    'Reach' => manipulator,
    'Antennas' => comms,
    _ => throw ArgumentError.value(group, 'group'),
  };

  // Deepen pooled pigment along the original brush edges at phone scale.
  // Near-white paper highlights and the sprite's alpha stay intact.
  // dart format off
  static const _instrumentInk = ColorFilter.matrix([
    1.70, -.10, -.10, 0, -127,
    -.10, 1.70, -.10, 0, -127,
    -.10, -.10, 1.70, 0, -127,
       0,    0,    0, 1,    0,
  ]);
  // dart format on

  void paint(Canvas canvas, Offset center, double side) {
    final image = _image!;
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final bounds = Size.square(side);
    final destination = _outline == null
        ? bounds
        : applyBoxFit(BoxFit.contain, source, bounds).destination;
    canvas.drawImageRect(
      image,
      Offset.zero & source,
      Rect.fromCenter(
        center: center,
        width: destination.width,
        height: destination.height,
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = this == token ? _instrumentInk : null,
    );
  }

  // Fit the painted front plate to the target square, preserving the complete
  // illustration around it. Measurements use the same 512-unit artboard.
  void paintPlate(Canvas canvas, Offset center, double side, Rect face) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(side / face.width, side / face.height);
    paint(canvas, const Offset(256, 256) - face.center, 512);
    canvas.restore();
  }

  Widget vignette() => SizedBox.expand(
    child: CustomPaint(painter: _StationIllustration(_image!)),
  );

  Widget illustration({BoxFit fit = BoxFit.contain}) =>
      RawImage(image: _image, fit: fit, filterQuality: FilterQuality.medium);
}

class _StationIllustration extends CustomPainter {
  const _StationIllustration(this.image);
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
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_StationIllustration old) => old.image != image;
}
