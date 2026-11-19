part of 'part_symbols.dart';

/// Shares the decoded sprite atlas across puzzles, the Parts guide and previews.
class HarborWorkshopArtwork extends StatefulWidget {
  const HarborWorkshopArtwork({super.key, required this.child});

  static const asset = AssetImage(
    'assets/drafting/surfaces/harbor-hardware.webp',
  );

  final Widget child;

  static PartSymbols resolve(BuildContext context, PartSymbols selected) {
    if (selected != PartSymbols.harborWorkshop) return selected;
    return context
            .dependOnInheritedWidgetOfExactType<_WorkshopAtlas>()
            ?.symbols ??
        selected;
  }

  @override
  State<HarborWorkshopArtwork> createState() => _HarborWorkshopArtworkState();
}

class _HarborWorkshopArtworkState extends State<HarborWorkshopArtwork> {
  late final _listener = ImageStreamListener(_receive);
  ImageStream? _stream;
  ImageInfo? _art;
  HarborWorkshopSymbols _symbols = PartSymbols.harborWorkshop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = HarborWorkshopArtwork.asset.resolve(
      createLocalImageConfiguration(context),
    );
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _receive(ImageInfo info, bool synchronous) {
    _art?.dispose();
    _art = info;
    _symbols = HarborWorkshopSymbols._withAtlas(info.image);
    if (!synchronous) setState(() {});
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _art?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _WorkshopAtlas(symbols: _symbols, child: widget.child);
}

class _WorkshopAtlas extends InheritedWidget {
  const _WorkshopAtlas({required this.symbols, required super.child});

  final HarborWorkshopSymbols symbols;

  @override
  bool updateShouldNotify(_WorkshopAtlas oldWidget) =>
      symbols != oldWidget.symbols;
}

// The order matches the packed atlas from left to right and top to bottom.
enum _WorkshopSprite {
  mirror,
  splitter,
  laser,
  wired,
  latch,
  alarm,
  transmitter,
  wiredSplitter,
  attenuator,
  relay,
  blocker,
  wiredCase,
  broadcaster,
  antenna,
  converter,
  opticalCase,
  fiberSplitter,
  filter,
}

/// Enameled hardware with raised metal edges and bold, inked shadows.
class HarborWorkshopSymbols extends PartSymbols {
  const HarborWorkshopSymbols() : _atlas = null;
  const HarborWorkshopSymbols._withAtlas(this._atlas);

  final ui.Image? _atlas;

  static const _outline = Color(0xff0a1821);
  static const _enamel = Color(0xff53707c);
  static const _shadow = Color(0xff263b48);
  static const _edge = Color(0xffd2bc97);
  static const _mark = Color(0xffffedc9);
  static const _lens = Color(0xff77f3dc);
  static const _warning = Color(0xffffa662);
  static const _brass = Color(0xffd0a36d);

  @override
  String get id => 'harbor-workshop';
  @override
  String get name => 'Workshop parts';
  @override
  String get description => 'Illustrated metal housings and recessed optics';

  bool _paintSprite(
    Canvas canvas,
    _WorkshopSprite sprite,
    Offset center,
    double size, {
    double? height,
    double opacity = 1,
  }) {
    final atlas = _atlas;
    if (atlas == null || size <= 0) return false;
    const cell = 128.0;
    final source = Rect.fromLTWH(
      (sprite.index % 3) * cell,
      (sprite.index ~/ 3) * cell,
      cell,
      cell,
    );
    // The laser cell is registered to its aperture. Other cells use the
    // center of their working face, leaving room for sidewalls below it.
    final anchorX = sprite == _WorkshopSprite.laser ? 113 / cell : .5;
    final spriteHeight = height ?? size;
    canvas.drawImageRect(
      atlas,
      source,
      Rect.fromLTWH(
        center.dx - size * anchorX,
        center.dy - spriteHeight / 2,
        size,
        spriteHeight,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: opacity)
        ..filterQuality = FilterQuality.medium,
    );
    return true;
  }

  @override
  void _fillHousing(
    Canvas canvas,
    Path housing,
    SheetStyle style, {
    double opacity = 1,
  }) => _paintEnamel(canvas, housing, Offset.fromDirection(.94), opacity);

  void _paintEnamel(Canvas canvas, Path housing, Offset shade, double opacity) {
    canvas.drawPath(
      housing,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-shade.dx, -shade.dy),
          end: Alignment(shade.dx, shade.dy),
          colors: [
            _faded(const Color(0xffa4b7b3), opacity),
            _faded(_enamel, opacity),
            _faded(const Color(0xff3b525e), opacity),
            _faded(_shadow, opacity),
          ],
          stops: const [0, .47, .50, 1],
        ).createShader(housing.getBounds()),
    );
  }

  void _paintCasing(
    Canvas canvas,
    Path housing, {
    required double weight,
    double opacity = 1,
    double lightingAngle = 0,
  }) {
    final bounds = housing.getBounds();
    if (bounds.isEmpty) return;
    final shade = Offset.fromDirection(.94 - lightingAngle);
    _paintRelief(canvas, housing, shade * (weight * 1.28), weight, opacity);
    canvas.drawPath(
      housing,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-shade.dx, -shade.dy),
          end: Alignment(shade.dx, shade.dy),
          colors: [
            _faded(const Color(0xffffebc4), opacity),
            _faded(const Color(0xffc5b89b), opacity),
            _faded(const Color(0xff747c76), opacity),
          ],
          stops: const [0, .48, 1],
        ).createShader(bounds),
    );
    final face = _inset(housing, bounds);
    _paintEnamel(canvas, face, shade, opacity);
    canvas.drawPath(face, _stroke(_faded(_outline, opacity), weight * .39));
    canvas.drawPath(housing, _stroke(_faded(_outline, opacity), weight * .46));
  }

  Path _inset(Path housing, Rect bounds) {
    final inset = math.min(bounds.width, bounds.height) * .14;
    final x = (bounds.width - inset * 2) / bounds.width;
    final y = (bounds.height - inset * 2) / bounds.height;
    final transform = Matrix4.diagonal3Values(x, y, 1)
      ..setTranslationRaw(
        bounds.center.dx * (1 - x),
        bounds.center.dy * (1 - y),
        0,
      );
    return housing.transform(transform.storage);
  }

  void _paintRelief(
    Canvas canvas,
    Path housing,
    Offset depth,
    double weight,
    double opacity,
  ) {
    final base = housing.shift(depth);
    canvas.drawPath(
      housing.shift(depth * 1.45),
      _fill(_outline.withValues(alpha: .55 * opacity)),
    );
    canvas.drawPath(base, _fill(_faded(_shadow, opacity)));
    canvas.drawPath(base, _stroke(_faded(_outline, opacity), weight * .7));
    canvas.drawPath(
      housing.shift(depth * .58),
      _fill(_faded(const Color(0xff495563), opacity)),
    );
  }

  Path _roundedCase(Rect bounds, double radius) =>
      Path()
        ..addRRect(RRect.fromRectAndRadius(bounds, Radius.circular(radius)));

  Path _clippedCase(Rect bounds, double corner) => Path()
    ..addPolygon([
      bounds.topLeft + Offset(corner, 0),
      bounds.topRight - Offset(corner, 0),
      bounds.topRight + Offset(0, corner),
      bounds.bottomRight - Offset(0, corner),
      bounds.bottomRight - Offset(corner, 0),
      bounds.bottomLeft + Offset(corner, 0),
      bounds.bottomLeft - Offset(0, corner),
      bounds.topLeft + Offset(0, corner),
    ], true);

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final c = optic.center;
    final r = optic.radius;
    final splitter = optic.kind == OpticKind.splitter;
    final illustrated = _paintSprite(
      canvas,
      splitter ? _WorkshopSprite.splitter : _WorkshopSprite.mirror,
      c,
      r * 2.5,
      opacity: optic.opacity,
    );
    if (!illustrated) {
      final housing = splitter
          ? _clippedCase(Rect.fromCircle(center: c, radius: r * .9), r * .23)
          : (Path()..addOval(Rect.fromCircle(center: c, radius: r)));
      _paintCasing(canvas, housing, weight: r * .26, opacity: optic.opacity);
    }
    if (!illustrated && !splitter) {
      final lens = Rect.fromCircle(center: c, radius: r * .69);
      canvas.drawOval(
        lens,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _faded(const Color(0xffacdae0), optic.opacity),
              _faded(const Color(0xff5b8a97), optic.opacity),
              _faded(const Color(0xff1b374a), optic.opacity),
            ],
            stops: const [0, .23, .68],
          ).createShader(lens),
      );
      canvas.drawCircle(
        c,
        r * .70,
        _stroke(_faded(_outline, optic.opacity), r * .08),
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(lens));
      canvas.drawPath(
        Path()..addPolygon([
          c + Offset(-r * .62, -r * .5),
          c + Offset(-r * .3, -r * .69),
          c + Offset(r * .64, r * .19),
          c + Offset(r * .46, r * .31),
        ], true),
        _fill(const Color(0xffd0e9e5).withValues(alpha: .44 * optic.opacity)),
      );
      canvas.restore();
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * .62),
        -math.pi * .93,
        math.pi * .53,
        false,
        _stroke(_faded(const Color(0xffa6dcdf), optic.opacity), 1.1),
      );
    }
    final face = optic.face;
    canvas.drawLine(
      c - face,
      c + face,
      _stroke(_faded(_outline, optic.opacity), r * .27),
    );
    canvas.drawLine(
      c - face,
      c + face,
      _stroke(_faded(_mark, optic.opacity), r * .16),
    );
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        c,
        optic.acrossFace * (r * .62),
        r * .14,
        _faded(_outline, optic.opacity),
        _faded(_edge, optic.opacity),
      );
    }
  }

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) => _paintPlate(
    canvas,
    bounds,
    style,
    _WorkshopSprite.wired,
    fixed: fixed,
    rim: rim,
  );

  Color paintSignalHousing(
    Canvas canvas,
    Rect bounds,
    SheetStyle sheet,
    SignalDevice device, {
    required Color rim,
    required bool flipped,
  }) {
    final sprite = switch (device.kind) {
      SignalDeviceKind.transmitter => _WorkshopSprite.transmitter,
      SignalDeviceKind.splitter => _WorkshopSprite.wiredSplitter,
      SignalDeviceKind.attenuator => _WorkshopSprite.attenuator,
      SignalDeviceKind.relay => _WorkshopSprite.relay,
      SignalDeviceKind.receiver =>
        device.dualInput ? _WorkshopSprite.blocker : _WorkshopSprite.wired,
      SignalDeviceKind.broadcaster => _WorkshopSprite.broadcaster,
      SignalDeviceKind.antenna => _WorkshopSprite.antenna,
      SignalDeviceKind.lightEmitter => _WorkshopSprite.laser,
      SignalDeviceKind.lightPickup => _WorkshopSprite.latch,
      SignalDeviceKind.mirror => _WorkshopSprite.mirror,
      SignalDeviceKind.opticalSplitter => _WorkshopSprite.splitter,
      SignalDeviceKind.assemblyCase => _WorkshopSprite.wiredCase,
    };
    final optical =
        sprite == _WorkshopSprite.laser || sprite == _WorkshopSprite.latch;
    final aperture = device.lightApertureOffset;
    final angle = optical
        ? math.atan2(aperture.y, flipped ? -aperture.x : aperture.x)
        : 0.0;
    return _paintPlate(
      canvas,
      bounds,
      sheet,
      sprite,
      fixed: device.fixed,
      rim: rim,
      angle: angle,
    );
  }

  void paintModule(
    Canvas canvas,
    Rect bounds,
    SheetStyle sheet,
    AssemblyModule module, {
    required bool selected,
  }) {
    final sprite = switch (module) {
      AssemblyModule.interlock => _WorkshopSprite.blocker,
      AssemblyModule.fanout => _WorkshopSprite.wiredSplitter,
      AssemblyModule.pad => _WorkshopSprite.attenuator,
      AssemblyModule.opticalSplitter => _WorkshopSprite.fiberSplitter,
      AssemblyModule.opticalFilter => _WorkshopSprite.filter,
    };
    _paintPlate(
      canvas,
      bounds,
      sheet,
      sprite,
      fixed: false,
      rim: selected ? sheet.beam : sheet.ink,
    );
  }

  Color _paintPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style,
    _WorkshopSprite sprite, {
    required bool fixed,
    required Color rim,
    double angle = 0,
  }) {
    final housing = _roundedCase(bounds, 5);
    final width = bounds.width;
    final height = bounds.height;
    final spriteHeight = switch (sprite) {
      _WorkshopSprite.broadcaster || _WorkshopSprite.antenna => height * 1.68,
      _WorkshopSprite.transmitter || _WorkshopSprite.latch => height * 1.60,
      _WorkshopSprite.laser => height * 1.95,
      _ => height * 2.20,
    };
    if (_atlas == null) {
      _paintCasing(canvas, housing, weight: 4);
    } else {
      canvas.save();
      canvas.translate(bounds.center.dx, bounds.center.dy);
      canvas.rotate(angle);
      _paintSprite(
        canvas,
        sprite,
        sprite == _WorkshopSprite.laser ? Offset(width * .48, 0) : Offset.zero,
        width * 1.14,
        height: spriteHeight,
      );
      canvas.restore();
    }
    if (rim != style.ink) {
      canvas.drawPath(housing, _stroke(rim, 1.6));
    }
    if (fixed) {
      _paintBoltPair(
        canvas,
        bounds.center,
        Offset(bounds.width * .38, bounds.height * .30),
        1.85,
        _outline,
        _edge,
      );
    }
    return _mark;
  }

  @override
  void paintSource(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    double lightingAngle = 0,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final aperture = c + Offset(s * .14, 0);
    if (_paintSprite(canvas, _WorkshopSprite.laser, aperture, s * .56)) {
      canvas.save();
      canvas.translate(aperture.dx, aperture.dy);
      canvas.scale(.56, 1);
      _paintLamp(canvas, Offset.zero, s * .063, _lens, lit: true);
      canvas.restore();
      return;
    }
    final body = Rect.fromLTRB(
      c.dx - s * .30,
      c.dy - s * .19,
      c.dx + s * .18,
      c.dy + s * .19,
    );
    _paintCasing(
      canvas,
      _clippedCase(body, s * .073),
      weight: s * .081,
      lightingAngle: lightingAngle,
    );
    canvas.drawLine(
      c + Offset(s * .01, -s * .105),
      c + Offset(s * .01, s * .105),
      _stroke(_brass, s * .047),
    );
    for (final y in [-.065, 0.0, .065]) {
      canvas.drawLine(
        c + Offset(-s * .21, s * y),
        c + Offset(-s * .08, s * y),
        _stroke(_outline, s * .036),
      );
    }
    _paintLamp(canvas, c + Offset(s * .105, 0), s * .106, _lens, lit: true);
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
    double lightingAngle = 0,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    if (_paintSprite(canvas, _WorkshopSprite.latch, c, s * .54)) {
      if (lit) _paintLamp(canvas, c, s * .080, _lens, lit: true);
      return;
    }
    final housing = Path()
      ..addPolygon([
        c + Offset(-s * .21, -s * .14),
        c + Offset(-s * .09, -s * .23),
        c + Offset(s * .20, -s * .23),
        c + Offset(s * .20, s * .23),
        c + Offset(-s * .09, s * .23),
        c + Offset(-s * .21, s * .14),
      ], true);
    _paintCasing(
      canvas,
      housing,
      weight: s * .075,
      lightingAngle: lightingAngle,
    );
    canvas.drawLine(
      c + Offset(s * .15, -s * .17),
      c + Offset(s * .15, s * .17),
      _stroke(_outline, 1.2),
    );
    _paintLamp(canvas, c + Offset(s * .02, 0), s * .095, _lens, lit: lit);
  }

  @override
  void paintReceiver(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
    required bool alarm,
    double lightingAngle = 0,
  }) {
    if (!alarm) {
      _paintLatch(canvas, size, style, lit: lit, lightingAngle: lightingAngle);
      return;
    }
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    if (_paintSprite(canvas, _WorkshopSprite.alarm, c, s * .61)) {
      if (lit) {
        _paintLamp(canvas, c, s * .074, _warning, lit: true);
        _paintAlarmFlash(canvas, c, s);
      }
      return;
    }
    final triangle = Path()
      ..addPolygon([
        c + Offset(-s * .22, 0),
        c + Offset(s * .15, -s * .23),
        c + Offset(s * .15, s * .23),
      ], true);
    final light = Offset.fromDirection(.94 - lightingAngle);
    _paintRelief(canvas, triangle, light * (s * .089), s * .073, 1);
    final enamel = lit
        ? const [Color(0xfff79552), Color(0xffba502e), Color(0xff692d25)]
        : const [Color(0xff88909a), _shadow];
    canvas.drawPath(
      triangle,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-light.dx, -light.dy),
          end: Alignment(light.dx, light.dy),
          colors: enamel,
        ).createShader(triangle.getBounds()),
    );
    canvas.drawPath(triangle, _stroke(_outline, 3));
    canvas.drawPath(triangle, _stroke(lit ? _warning : _edge, 1.1));
    _paintLamp(canvas, c + Offset(s * .025, 0), s * .088, _warning, lit: lit);
    if (lit) _paintAlarmFlash(canvas, c, s);
  }

  void _paintAlarmFlash(Canvas canvas, Offset center, double size) {
    final flash = _stroke(_warning, 1.3);
    for (final side in [-1, 1]) {
      canvas.drawLine(
        center + Offset(size * .18, side * size * .18),
        center + Offset(size * .22, side * size * .27),
        flash,
      );
    }
  }

  void _paintLamp(
    Canvas canvas,
    Offset c,
    double r,
    Color color, {
    required bool lit,
  }) {
    final bounds = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c + Offset(r * .2, r * .34), r * 1.13, _fill(_outline));
    canvas.drawOval(
      bounds,
      lit
          ? (Paint()
              ..shader = RadialGradient(
                center: const Alignment(-.4, -.45),
                colors: [
                  Color.lerp(color, const Color(0xfffff3cb), .85)!,
                  color,
                  Color.lerp(color, _shadow, .54)!,
                ],
                stops: const [0, .48, 1],
              ).createShader(bounds))
          : _fill(_outline),
    );
    canvas.drawCircle(c, r, _stroke(lit ? _outline : _edge, 1.2));
    if (lit) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * .62),
        -math.pi,
        math.pi * .52,
        false,
        _stroke(_mark, 1.15),
      );
    }
  }
}
