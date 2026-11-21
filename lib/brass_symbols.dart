part of 'part_symbols.dart';

enum BrassAtlas {
  instruments('assets/drafting/surfaces/brass-instruments.webp'),
  fittings('assets/drafting/surfaces/brass-fittings.webp');

  const BrassAtlas(this.asset);

  final String asset;
}

/// Resolves the shared atlas through Flutter's image cache.
class BrassArtwork extends StatefulWidget {
  const BrassArtwork({super.key, required this.atlas, required this.builder});

  final BrassAtlas atlas;

  final Widget Function(ui.Image?) builder;

  @override
  State<BrassArtwork> createState() => _BrassArtworkState();
}

class _BrassArtworkState extends State<BrassArtwork> {
  ImageStream? _stream;
  ImageInfo? _artwork;
  late final _listener = ImageStreamListener(_receive);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(BrassArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.atlas != oldWidget.atlas) _resolve();
  }

  void _resolve() {
    final asset = AssetImage(widget.atlas.asset);
    final next = asset.resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _artwork?.dispose();
    _artwork = null;
    _stream = next..addListener(_listener);
  }

  void _receive(ImageInfo info, bool synchronous) {
    // A synchronous cache hit arrives during didChangeDependencies; the
    // imminent build will already use it.
    void replace() {
      _artwork?.dispose();
      _artwork = info;
    }

    if (synchronous) {
      replace();
    } else {
      setState(replace);
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _artwork?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_artwork?.image);
}

/// Small instrument faces and brass contacts on the same board sockets.
class BrassSymbols extends DraftingSymbols {
  const BrassSymbols();

  static Color rimFor(SheetStyle sheet) => sheet.brightness == Brightness.dark
      ? const Color(0xffd5a258)
      : const Color(0xff875729);
  static const _highlight = Color(0xfff8d695);
  static const _ebonite = Color(0xff25201c);
  static const _ivory = Color(0xfff8e4b8);
  static const _copper = Color(0xffbc7139);
  static const _amber = Color(0xffffba51);

  @override
  String get id => 'brass';
  @override
  String get name => 'Brass parts';
  @override
  String get description => 'Compact gauges, coils, and brass contacts';

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) {
    final face = Rect.fromCenter(
      center: bounds.center,
      width: bounds.width * .77,
      height: bounds.height * .88,
    );
    canvas.drawOval(face, _fill(_ebonite));
    canvas.drawOval(face, _stroke(rim, 1.6));
    if (fixed) _bolts(canvas, rim, center: bounds.center);
    return _ivory;
  }

  static BrassAtlas atlasFor(SignalDevice device) => switch (device.kind) {
    SignalDeviceKind.transmitter ||
    SignalDeviceKind.receiver ||
    SignalDeviceKind.splitter ||
    SignalDeviceKind.attenuator => BrassAtlas.instruments,
    _ => BrassAtlas.fittings,
  };

  /// Socket hardware stays in board coordinates, outside the drawn body.
  bool paintInstrument(
    Canvas canvas,
    ui.Image? artwork,
    SignalDevice device,
    double power,
    Color rim, {
    required bool flipped,
    required Offset? aperture,
    required bool lightPowered,
  }) {
    if (artwork == null) return false;
    final instrument = switch (device.kind) {
      SignalDeviceKind.transmitter =>
        device.alternateTint ? _BrassInstrument.lamp : _BrassInstrument.coil,
      SignalDeviceKind.receiver =>
        device.dualInput ? _BrassInstrument.blocker : _BrassInstrument.dial,
      SignalDeviceKind.splitter => _BrassInstrument.splitter,
      SignalDeviceKind.attenuator => _BrassInstrument.knob,
      SignalDeviceKind.relay => _BrassInstrument.relay,
      SignalDeviceKind.broadcaster => _BrassInstrument.mast,
      SignalDeviceKind.antenna => _BrassInstrument.dish,
      SignalDeviceKind.assemblyCase => _BrassInstrument.wiredCase,
      SignalDeviceKind.lightEmitter => _BrassInstrument.emitter,
      SignalDeviceKind.lightPickup => _BrassInstrument.pickup,
      SignalDeviceKind.mirror || SignalDeviceKind.opticalSplitter => null,
    };
    if (instrument == null) return false;

    final body = instrument.body;
    final live = aperture == null ? power > 0 : lightPowered;
    canvas.save();
    if (aperture != null) {
      final back = instrument == _BrassInstrument.pickup ? math.pi : 0;
      canvas.rotate(aperture.direction - back);
    } else if (flipped) {
      canvas.scale(-1, 1);
    }
    if (device.splitter case final splitter?) {
      _paintManifold(canvas, artwork, splitter, rim, live: live);
    } else {
      instrument.paint(canvas, artwork, body, live: live);
      if (instrument == _BrassInstrument.dial) _needle(canvas, device, power);
    }
    canvas.restore();
    if (instrument == _BrassInstrument.mast) {
      final tip = Offset(0, body.top + 3);
      for (final side in [0.0, math.pi]) {
        canvas.drawArc(
          Rect.fromCircle(center: tip, radius: 9),
          side - .55,
          1.1,
          false,
          _stroke(live ? _highlight : rim, 1.5),
        );
      }
    }
    if (aperture != null) {
      final lens = Offset.fromDirection(aperture.direction, body.width * .46);
      canvas.drawLine(lens, aperture, _stroke(rim, 2));
      canvas.drawCircle(aperture, 2.65, _fill(live ? _amber : _ebonite));
      canvas.drawCircle(aperture, 2.65, _stroke(rim, 1.1));
    }
    if (device.fixed) {
      _paintBoltPair(
        canvas,
        Offset.zero,
        device.splitter == null
            ? Offset(body.width * .40, body.height * .35)
            : const Offset(17.5, 10),
        1.9,
        rim,
        _ebonite,
      );
    }
    return true;
  }

  static void _paintManifold(
    Canvas canvas,
    ui.Image artwork,
    SplitterType splitter,
    Color rim, {
    required bool live,
  }) {
    final housing = switch (splitter) {
      SplitterType.twoWay =>
        Path()..addRRect(
          RRect.fromLTRBR(-20, -13, 20, 13, const Radius.circular(6)),
        ),
      SplitterType.threeWay =>
        Path()..addPolygon(const [
          Offset(-20, -9),
          Offset(-13, -14),
          Offset(14, -14),
          Offset(20, -8),
          Offset(20, 8),
          Offset(14, 14),
          Offset(-13, 14),
          Offset(-20, 9),
        ], true),
      SplitterType.fourWay =>
        Path()..addPolygon(const [
          Offset(-20, -10),
          Offset(-15, -15),
          Offset(15, -15),
          Offset(20, -10),
          Offset(20, 10),
          Offset(15, 15),
          Offset(-15, 15),
          Offset(-20, 10),
        ], true),
    };
    final plate = housing.getBounds();
    canvas.drawPath(housing.shift(const Offset(0, 2)), _fill(Colors.black54));
    canvas.drawPath(
      housing,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffc69854), Color(0xff6d4929), Color(0xff312119)],
          stops: [0, .45, 1],
        ).createShader(plate),
    );
    canvas.drawPath(housing, _stroke(rim, 1.5));
    final window = RRect.fromLTRBR(
      -15.5,
      -10.5,
      15.5,
      -.5,
      const Radius.circular(3),
    );
    canvas.drawRRect(window, _fill(const Color(0xff152728)));
    canvas.drawRRect(window, _stroke(const Color(0xff301d12), .9));
    for (var index = 0; index < splitter.outputs; index++) {
      final x = (index - (splitter.outputs - 1) / 2) * 7.2;
      final port = Rect.fromCenter(
        center: Offset(x, -5.5),
        width: 4.6,
        height: 6.6,
      );
      canvas.drawOval(port, _fill(live ? _amber : const Color(0xff406563)));
      canvas.drawOval(
        port,
        _stroke(live ? _highlight : const Color(0xff6c857d), .5),
      );
    }

    _BrassInstrument.splitter.paint(
      canvas,
      artwork,
      const Rect.fromLTRB(-16, -.3, 16, 12),
    );
    paintLettering(
      canvas,
      splitter.fraction,
      const Offset(0, 5.3),
      size: 13,
      color: _ivory,
    );
  }

  static void _paintPrismFrame(
    Canvas canvas,
    Offset center,
    double radius,
    Color rim,
    double opacity,
  ) {
    final outer = radius * .96;
    final shoulder = radius * .30;
    final mount = Path()
      ..addPolygon([
        center + Offset(-shoulder, -outer),
        center + Offset(shoulder, -outer),
        center + Offset(outer, -shoulder),
        center + Offset(outer, shoulder),
        center + Offset(shoulder, outer),
        center + Offset(-shoulder, outer),
        center + Offset(-outer, shoulder),
        center + Offset(-outer, -shoulder),
      ], true);
    canvas.drawPath(
      mount,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _faded(const Color(0xff80644a), opacity),
            _faded(_ebonite, opacity),
            _faded(const Color(0xff344948), opacity),
          ],
        ).createShader(mount.getBounds()),
    );
    canvas.drawPath(mount, _stroke(rim, radius * .10));
    for (final side in [-1, 1]) {
      final end = center + Offset(side * radius * .82, 0);
      final plate = Rect.fromCenter(
        center: end,
        width: radius * .32,
        height: radius * .42,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(plate, Radius.circular(radius * .09)),
        _fill(_faded(_copper, opacity)),
      );
      canvas.drawLine(
        plate.topLeft + Offset(radius * .07, 0),
        plate.bottomLeft + Offset(radius * .07, 0),
        _stroke(_faded(_highlight, opacity), radius * .06),
      );
    }
  }

  @override
  void paintOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final image = optic.artwork;
    if (image == null ||
        optic.kind == OpticKind.converter ||
        optic.kind == OpticKind.repeater ||
        optic.kind == OpticKind.inverter) {
      super.paintOptic(canvas, optic, style);
      return;
    }
    final center = optic.center;
    final radius = optic.radius;
    final ink = _faded(_ivory, optic.opacity);
    final rim = _faded(rimFor(style), optic.opacity);
    final instrument = switch (optic.kind) {
      OpticKind.mirror => _BrassInstrument.mirror,
      OpticKind.splitter => _BrassInstrument.prism,
      _ => _BrassInstrument.opticalCase,
    };
    final prism = optic.kind == OpticKind.splitter;
    if (prism) _paintPrismFrame(canvas, center, radius, rim, optic.opacity);
    final artworkBounds = Rect.fromCircle(center: center, radius: radius * .91);
    final innerRadius = radius * (prism ? .75 : .70);
    final glass = optic.kind == OpticKind.mirror
        ? (Path()
            ..addOval(Rect.fromCircle(center: center, radius: innerRadius)))
        : (Path()..addPolygon([
            center + Offset(0, -innerRadius),
            center + Offset(innerRadius, 0),
            center + Offset(0, innerRadius),
            center + Offset(-innerRadius, 0),
          ], true));
    // Trim the decorative screws from the sprite. Only an anchored optic
    // gets the pair of bolts that players use to distinguish it.
    canvas.save();
    canvas.clipPath(glass);
    instrument.paint(canvas, image, artworkBounds, opacity: optic.opacity);
    canvas.restore();
    canvas.drawPath(
      glass,
      _stroke(rim, radius * (prism ? .15 : .22))
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _faded(_highlight, optic.opacity),
            rim,
            _faded(_copper, optic.opacity),
          ],
        ).createShader(artworkBounds),
    );
    if (optic.kind == OpticKind.workbenchSplitter) {
      _paintCaseMark(canvas, optic, ink);
    } else {
      // Keep the actual reflecting face visible on polished glass.
      final a = center - optic.face;
      final b = center + optic.face;
      canvas.drawLine(a, b, _stroke(_faded(_ebonite, optic.opacity), 3.4));
      canvas.drawLine(a, b, _stroke(ink, 1.7));
    }
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        optic.kind == OpticKind.workbenchSplitter
            ? Offset(0, radius * .72)
            : optic.acrossFace * (radius * .64),
        radius * .13,
        rim,
        _faded(_ebonite, optic.opacity),
      );
    }
  }

  static void paintEndpoint(
    Canvas canvas,
    Size size,
    ui.Image artwork, {
    required bool receiver,
    required bool alarm,
    required bool lit,
  }) {
    final unit = size.shortestSide;
    final center = size.center(Offset.zero);
    final instrument = !receiver
        ? _BrassInstrument.laser
        : alarm
        ? _BrassInstrument.alarm
        : _BrassInstrument.target;
    final bounds = switch (instrument) {
      _BrassInstrument.laser => Rect.fromCenter(
        center: center - Offset(unit * .07, 0),
        width: unit * .50,
        height: unit * .16,
      ),
      _BrassInstrument.alarm => Rect.fromCenter(
        center: center + Offset(unit * .015, 0),
        width: unit * .40,
        height: unit * .41,
      ),
      _ => Rect.fromCircle(
        center: center + Offset(unit * .04, 0),
        radius: unit * .17,
      ),
    };
    if (alarm) {
      canvas.save();
      canvas.translate(bounds.center.dx, bounds.center.dy);
      canvas.rotate(-math.pi / 2);
      instrument.paint(
        canvas,
        artwork,
        bounds.shift(-bounds.center),
        live: lit,
      );
      canvas.restore();
    } else {
      instrument.paint(canvas, artwork, bounds, live: !receiver || lit);
    }
  }

  static void paintConverter(
    Canvas canvas,
    ui.Image artwork,
    Rect body, {
    required bool live,
  }) => _BrassInstrument.converter.paint(canvas, artwork, body, live: live);

  static void paintFeedthrough(Canvas canvas, ui.Image artwork, Rect body) =>
      _BrassInstrument.feedthrough.paint(canvas, artwork, body);

  void _needle(Canvas canvas, SignalDevice device, double power) {
    final fullScale =
        (device.maximumStrength ?? device.minimumStrength ?? 100) * 1.25;
    final level = (power / math.max(1, fullScale)).clamp(0.0, 1.0);
    final angle = -2.64 + 2.14 * level;
    canvas.drawLine(
      Offset.zero,
      Offset.fromDirection(angle, 11.5),
      _stroke(const Color(0xff7f2418), 2.2),
    );
    canvas.drawCircle(Offset.zero, 1.65, _fill(_copper));
  }

  void _roundBezel(
    Canvas canvas,
    Offset center,
    double radius,
    Color rim,
    Color face,
  ) {
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final surface = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [face, Color.lerp(face, _copper, .28)!],
      ).createShader(bounds);
    canvas.drawCircle(
      center + const Offset(0, 1.6),
      radius + .45,
      _fill(Colors.black54),
    );
    canvas.drawCircle(center, radius, surface);
    canvas.drawCircle(center, radius, _stroke(rim, 2.0));
    canvas.drawArc(
      bounds,
      math.pi,
      math.pi * .68,
      false,
      _stroke(_highlight, .8),
    );
  }

  void _lamp(Canvas canvas, Offset center, double radius, Color rim, bool lit) {
    _roundBezel(canvas, center, radius, rim, _ebonite);
    final glow = lit ? _amber : _copper;
    final envelope = Rect.fromCenter(
      center: center - Offset(0, radius * .12),
      width: radius,
      height: radius * 1.23,
    );
    if (lit) {
      canvas.drawOval(
        envelope,
        Paint()
          ..shader = RadialGradient(
            colors: [glow.withValues(alpha: .55), const Color(0x2bff8742)],
          ).createShader(envelope),
      );
    }
    canvas.drawOval(envelope, _stroke(glow, radius * .15));
    canvas.drawLine(
      center + Offset(0, radius * .14),
      center + Offset(0, radius * .56),
      _stroke(glow, radius * .18),
    );
  }

  void _bolts(Canvas canvas, Color rim, {Offset center = Offset.zero}) =>
      _paintBoltPair(canvas, center, const Offset(8, 9), 1.65, rim, _ebonite);

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final center = optic.center;
    final radius = optic.radius;
    final rim = _faded(rimFor(style), optic.opacity);
    final reflector = _faded(_ivory, optic.opacity);
    final housing = Path();
    if (optic.kind == OpticKind.splitter) {
      housing.addPolygon([
        center + Offset(0, -radius),
        center + Offset(radius, 0),
        center + Offset(0, radius),
        center + Offset(-radius, 0),
      ], true);
    } else {
      housing.addOval(Rect.fromCircle(center: center, radius: radius * .88));
    }
    canvas.drawPath(housing, _fill(_faded(_ebonite, optic.opacity)));
    canvas.drawPath(housing, _stroke(rim, 1.5));
    canvas.drawLine(
      center - optic.face,
      center + optic.face,
      _stroke(reflector, 2.2),
    );
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        optic.acrossFace * (radius * .60),
        radius * .12,
        rim,
        _faded(_ebonite, optic.opacity),
      );
    }
  }

  @override
  void paintSource(Canvas canvas, Size size, SheetStyle style) {
    final unit = size.shortestSide;
    final center = size.center(Offset.zero);
    final body = Rect.fromLTRB(
      center.dx - unit * .30,
      center.dy - unit * .17,
      center.dx + unit * .18,
      center.dy + unit * .17,
    );
    final housing = RRect.fromRectAndRadius(body, Radius.circular(unit * .065));
    canvas.drawRRect(housing, _fill(_ebonite));
    canvas.drawRRect(housing, _stroke(rimFor(style), 1.3));
    canvas.drawLine(
      body.topRight - Offset(unit * .06, 0),
      body.bottomRight - Offset(unit * .06, 0),
      _stroke(_highlight, 1),
    );
    canvas.drawCircle(
      center - Offset(unit * .10, 0),
      unit * .055,
      _fill(_amber),
    );
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  }) {
    final unit = size.shortestSide;
    final target = size.center(Offset.zero) + Offset(unit * .07, 0);
    _lamp(canvas, target, unit * .145, rimFor(style), lit);
  }
}

/// Source rectangles in the two bundled 768 × 512 atlases.
enum _BrassInstrument {
  coil(Rect.fromLTRB(58, 57, 223, 225), 33, 33, showsPower: true),
  dial(Rect.fromLTRB(301, 57, 465, 226), 34, 34),
  lamp(Rect.fromLTRB(571, 57, 684, 224), 22, 32, showsPower: true),
  splitter(Rect.fromLTRB(49, 335, 232, 432), 37, 20),
  knob(Rect.fromLTRB(305, 301, 458, 460), 27, 28),
  blocker(Rect.fromLTRB(548, 298, 706, 463), 32, 33, showsPower: true),
  relay(Rect.fromLTRB(44, 31, 179, 123), 34, 23, showsPower: true),
  mast(Rect.fromLTRB(254, 7, 322, 132), 19, 35),
  dish(Rect.fromLTRB(419, 8, 539, 130), 30, 30),
  wiredCase(Rect.fromLTRB(610, 21, 735, 123), 38, 31),
  laser(Rect.fromLTRB(24, 171, 184, 221), 41, 13),
  emitter(Rect.fromLTRB(227, 158, 350, 233), 32, 20, showsPower: true),
  pickup(Rect.fromLTRB(414, 146, 544, 245), 31, 24, showsPower: true),
  converter(Rect.fromLTRB(616, 139, 728, 251), 30, 30, showsPower: true),
  mirror(Rect.fromLTRB(41, 263, 154, 378), 30, 30),
  prism(Rect.fromLTRB(233, 261, 342, 373), 30, 30),
  opticalCase(Rect.fromLTRB(421, 259, 538, 375), 30, 30),
  target(Rect.fromLTRB(615, 263, 728, 377), 30, 30, showsPower: true),
  alarm(Rect.fromLTRB(37, 394, 154, 497), 30, 27, showsPower: true),
  interlock(Rect.fromLTRB(209, 405, 367, 490), 36, 20),
  filter(Rect.fromLTRB(420, 387, 537, 507), 28, 28),
  feedthrough(Rect.fromLTRB(616, 393, 728, 500), 30, 30);

  const _BrassInstrument(
    this.source,
    this.width,
    this.height, {
    this.showsPower = false,
  });

  final Rect source;
  final double width;
  final double height;
  final bool showsPower;

  Rect get body =>
      Rect.fromCenter(center: Offset.zero, width: width, height: height);

  void paint(
    Canvas canvas,
    ui.Image image,
    Rect destination, {
    bool live = true,
    double opacity = 1,
  }) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..filterQuality = FilterQuality.medium;
    if (showsPower && !live) {
      paint.colorFilter = const ColorFilter.mode(
        Color(0x66000000),
        BlendMode.srcATop,
      );
    }
    canvas.drawImageRect(image, source, destination, paint);
  }
}

/// The same Brass module artwork is used on mounts, in the picker and in help.
class BrassModuleSymbol extends StatelessWidget {
  const BrassModuleSymbol({
    super.key,
    required this.module,
    this.selected = false,
  });

  final AssemblyModule module;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final (instrument, atlas) = switch (module) {
      AssemblyModule.interlock => (
        _BrassInstrument.interlock,
        BrassAtlas.fittings,
      ),
      AssemblyModule.fanout => (
        _BrassInstrument.splitter,
        BrassAtlas.instruments,
      ),
      AssemblyModule.pad => (_BrassInstrument.knob, BrassAtlas.instruments),
      AssemblyModule.opticalSplitter => (
        _BrassInstrument.prism,
        BrassAtlas.fittings,
      ),
      AssemblyModule.opticalFilter => (
        _BrassInstrument.filter,
        BrassAtlas.fittings,
      ),
    };
    final sheet = context.sheet;
    return Container(
      decoration: BoxDecoration(
        color: BrassSymbols._ebonite,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? sheet.beam : BrassSymbols.rimFor(sheet),
          width: selected ? 2 : 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      child: BrassArtwork(
        atlas: atlas,
        builder: (image) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (image != null)
              Expanded(
                child: CustomPaint(
                  painter: _BrassModuleDrawing(
                    image,
                    instrument,
                    BrassSymbols.rimFor(sheet),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.t(module.symbol),
                style: draftingLettering(
                  9,
                  color: BrassSymbols._ivory,
                  spacing: .2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrassModuleDrawing extends CustomPainter {
  const _BrassModuleDrawing(this.image, this.instrument, this.rim);

  final ui.Image image;
  final _BrassInstrument instrument;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (instrument == _BrassInstrument.splitter) {
      final scale = math.min(size.width / 42, size.height / 30);
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.scale(scale);
      BrassSymbols._paintManifold(
        canvas,
        image,
        SplitterType.twoWay,
        rim,
        live: false,
      );
      canvas.restore();
      return;
    }
    final box = applyBoxFit(
      BoxFit.contain,
      instrument.body.size,
      size,
    ).destination;
    if (instrument == _BrassInstrument.prism) {
      BrassSymbols._paintPrismFrame(
        canvas,
        size.center(Offset.zero),
        box.shortestSide * .48,
        rim,
        1,
      );
      instrument.paint(
        canvas,
        image,
        Alignment.center.inscribe(box * .76, Offset.zero & size),
      );
      return;
    }
    instrument.paint(
      canvas,
      image,
      Alignment.center.inscribe(box, Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BrassModuleDrawing oldDelegate) =>
      image != oldDelegate.image ||
      instrument != oldDelegate.instrument ||
      rim != oldDelegate.rim;
}
