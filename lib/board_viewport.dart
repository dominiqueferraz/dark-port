import 'dart:math' show Point;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Gives a board a camera while keeping its layout and hit testing in board coordinates.
class BoardViewport extends StatefulWidget {
  const BoardViewport({
    super.key,
    required this.board,
    this.cellCenter,
    this.lessonTarget,
  });

  final Widget board;
  final Point<int>? lessonTarget;
  final Offset Function(Size, Point<int>)? cellCenter;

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

  static bool isAtFit(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BoardFitStatus>()?.atFit ?? true;

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardFitStatus extends InheritedWidget {
  const _BoardFitStatus({required this.atFit, required super.child});

  final bool atFit;

  @override
  bool updateShouldNotify(_BoardFitStatus oldWidget) => atFit != oldWidget.atFit;
}

class _BoardViewportState extends State<BoardViewport> {
  static const _maxScale = 10.0;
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
    final center = widget.cellCenter;
    if (target == null || center == null || box is! RenderBox) return;
    final point = center(box.size, target) * _scale + _offset;
    final visible = const EdgeInsets.all(24)
        .deflateRect(Offset.zero & box.size);
    if (!visible.contains(point)) {
      _move(box.size, _scale, point, box.size.center(Offset.zero));
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final offset = _boundedOffset(size, _scale, _offset);
      return ClipRect(
        key: _surface,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            _BoardScale: GestureRecognizerFactoryWithHandlers<_BoardScale>(
              _BoardScale.new,
              (recognizer) {
                recognizer.onStart = (_) => _gestureStartScale = _scale;
                recognizer.onUpdate = (details) => _update(size, details);
              },
            ),
          },
          child: Transform(
            transform: Matrix4.identity()
              ..translateByDouble(offset.dx, offset.dy, 0, 1)
              ..scaleByDouble(_scale, _scale, 1, 1),
            child: _BoardFitStatus(atFit: _scale == 1, child: widget.board),
          ),
        ),
      );
    },
  );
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
