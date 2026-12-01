import 'dart:math' show Point;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_rules.dart';
import 'watercolour_icons.dart';

typedef BoardCoordinates = ({List<double> columns, List<double> rows}) Function(
  Size size,
);

/// Gives a board a camera while keeping its layout and hit testing in board coordinates.
class BoardViewport extends StatefulWidget {
  const BoardViewport({
    super.key,
    required this.board,
    required this.awards,
    required this.counter,
    required this.coordinates,
    this.lessonTarget,
    this.margins = draftingMargins,
  });

  // Paper drawing margins from the original drafting sheet.
  static const frameInset = 1.4;
  static const controlInset = 4.0;
  static double get controlsBottom => controlInset + consoleButtonSize.height;
  static const draftingMargins = EdgeInsets.fromLTRB(24, 22, 6, 8);
  final EdgeInsets margins;
  final Widget Function(bool zoomed) board;
  final Widget awards, counter;
  final Point<int>? lessonTarget;
  final BoardCoordinates coordinates;

  static Rect? surfaceBounds(BuildContext boardContext) {
    final box = boardContext
        .findAncestorStateOfType<_BoardViewportState>()
        ?._surface
        .currentContext
        ?.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  /// Test the pointer against the fixed viewport before the board's zoom transform.
  static bool containsPointer(BuildContext boardContext, Offset global) =>
      surfaceBounds(boardContext)?.contains(global) ?? true;

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardViewportState extends State<BoardViewport> {
  static const _maxScale = 3.0;
  final _surface = GlobalKey();
  double _scale = 1;
  double _gestureStartScale = 1;
  Offset _offset = Offset.zero;

  Offset _boundedOffset(Size size, double scale, Offset offset) => Offset(
    offset.dx.clamp(size.width * (1 - scale), 0.0),
    offset.dy.clamp(size.height * (1 - scale), 0.0),
  );

  void _move(Size size, double scale, Offset from, Offset to) {
    final origin = _boundedOffset(size, _scale, _offset);
    final offset = _boundedOffset(
      size,
      scale,
      to - (from - origin) * (scale / _scale),
    );
    if (_scale == scale && _offset == offset) return;
    setState(() {
      _scale = scale;
      _offset = offset;
    });
  }

  void _update(Size size, ScaleUpdateDetails details) {
    final scale = (_gestureStartScale * details.scale).clamp(1.0, _maxScale);
    _move(
      size,
      scale,
      details.localFocalPoint - details.focalPointDelta,
      details.localFocalPoint,
    );
  }

  void _scroll(Size size, PointerSignalEvent signal) {
    if (_scale == 1 || signal is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(
      signal,
      (_) => _move(size, _scale, Offset.zero, -signal.scrollDelta),
    );
  }

  @override
  void didUpdateWidget(BoardViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonTarget != widget.lessonTarget && _scale > 1) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _revealLessonTarget(),
      );
    }
  }

  void _revealLessonTarget() {
    if (!mounted || _scale == 1) return;
    final target = widget.lessonTarget;
    final box = _surface.currentContext?.findRenderObject();
    if (target == null || box is! RenderBox) return;
    final axes = widget.coordinates(box.size);
    final point =
        Offset(axes.columns[target.x], axes.rows[target.y]) * _scale + _offset;
    final visible = EdgeInsets.fromLTRB(
      24,
      BoardViewport.controlsBottom + 12,
      24,
      24,
    ).deflateRect(Offset.zero & box.size);
    if (!visible.contains(point)) {
      _move(box.size, _scale, point, box.size.center(Offset.zero));
    }
  }

  void _toggleZoom() {
    final surface = _surface.currentContext?.findRenderObject();
    if (surface is! RenderBox || !surface.hasSize) return;
    final center = surface.size.center(Offset.zero);
    _move(surface.size, _scale == 1 ? 2 : 1, center, center);
    _revealLessonTarget();
  }

  Widget _zoomButton(BuildContext context) {
    final fitted = _scale == 1;
    return SizedBox.fromSize(
      size: consoleButtonSize,
      child: Material(
        color: context.sheet.paper,
        shape: CircleBorder(side: BorderSide(color: context.sheet.fineRule)),
        child: IconButton(
          color: context.sheet.ink,
          tooltip: context.t(fitted ? 'Zoom in' : 'Fit board'),
          icon: SheetIcon(fitted ? SheetGlyph.zoom : SheetGlyph.fit),
          onPressed: _toggleZoom,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: _BoardFrame(context.sheet, widget.margins)),
      Padding(
        padding: widget.margins,
        child: Padding(
          key: const ValueKey('playing-area'),
          padding: const EdgeInsets.all(BoardViewport.frameInset),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _playableSurface(),
              Positioned(
                top: BoardViewport.controlInset,
                left: BoardViewport.controlInset,
                right: BoardViewport.controlInset,
                height: consoleButtonSize.height,
                child: Row(
                  children: [
                    widget.awards,
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: IgnorePointer(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: widget.counter,
                          ),
                        ),
                      ),
                    ),
                    _zoomButton(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _playableSurface() => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final offset = _boundedOffset(size, _scale, _offset);
      final coordinates = widget.coordinates(size);
      return Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          ClipRect(
            key: _surface,
            child: Listener(
              onPointerSignal: (signal) => _scroll(size, signal),
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  _BoardScale:
                      GestureRecognizerFactoryWithHandlers<_BoardScale>(
                        _BoardScale.new,
                        (recognizer) {
                          recognizer.onStart = (_) =>
                              _gestureStartScale = _scale;
                          recognizer.onUpdate = (details) =>
                              _update(size, details);
                        },
                      ),
                },
                child: Transform(
                  transform: Matrix4.identity()
                    ..translateByDouble(offset.dx, offset.dy, 0, 1)
                    ..scaleByDouble(_scale, _scale, 1, 1),
                  child: widget.board(_scale > 1),
                ),
              ),
            ),
          ),
          Positioned(
            left: -17,
            width: 14,
            top: 0,
            bottom: 0,
            child: _ruler(
              coordinates.rows,
              horizontal: false,
              offset: offset.dy,
            ),
          ),
          Positioned(
            top: -17,
            height: 14,
            left: 0,
            right: 0,
            child: _ruler(
              coordinates.columns,
              horizontal: true,
              offset: offset.dx,
            ),
          ),
        ],
      );
    },
  );

  Widget _ruler(
    List<double> centers, {
    required bool horizontal,
    required double offset,
  }) => ExcludeSemantics(
    child: ClipRect(
      child: Stack(
        children: [
          for (final (index, value) in centers.indexed)
            Positioned(
              left: horizontal ? value * _scale + offset - 7 : 0,
              top: horizontal ? 0 : value * _scale + offset - 7,
              width: 14,
              height: 14,
              child: Center(
                child: Text(
                  horizontal ? String.fromCharCode(65 + index) : '${index + 1}',
                  key: ValueKey('axis-${horizontal ? 'column' : 'row'}-$index'),
                  textScaler: TextScaler.noScaling,
                  style: draftingLettering(
                    12,
                    weight: FontWeight.w600,
                    color: context.sheet.ink,
                    spacing: 0,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A strip of pale paper carries the coordinates between two separately inked rules.
class _BoardFrame extends CustomPainter {
  const _BoardFrame(this.sheet, this.margins);
  final SheetStyle sheet;
  final EdgeInsets margins;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Offset.zero & size;
    final field = margins.deflateRect(outside);
    if (field.isEmpty) return;
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(outside)
        ..addRect(field),
      Paint()..color = sheet.paper.withValues(alpha: .62),
    );
    WatercolourRule(sheet.ink, width: .85).paint(canvas, size);
    canvas.save();
    canvas.translate(field.left, field.top);
    WatercolourRule(sheet.ink).paint(canvas, field.size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BoardFrame old) =>
      sheet != old.sheet || margins != old.margins;
}

class _BoardScale extends ScaleGestureRecognizer {
  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    // Claim a two-finger gesture before an undecided part drag can start.
    if ((event is PointerDownEvent || event is PointerPanZoomStartEvent) &&
        pointerCount >= 2) {
      resolve(GestureDisposition.accepted);
    }
  }
}
