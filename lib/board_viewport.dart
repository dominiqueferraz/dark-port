import 'dart:math' show Point, exp;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'localization.dart';
import 'watercolour_icons.dart';

/// Gives a board a camera while keeping its layout and hit testing in board coordinates.
class BoardViewport extends StatefulWidget {
  const BoardViewport({
    super.key,
    required this.board,
    required this.layout,
    this.cellCenter,
    this.lessonTarget,
  });

  final Widget Function(Widget viewport, Widget zoomButton) layout;
  final Widget Function(bool zoomed) board;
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

  @override
  State<BoardViewport> createState() => _BoardViewportState();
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

  void _scroll(Size size, PointerSignalEvent signal) {
    if (signal is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(signal, (_) {
      final scale = (_scale * exp(-signal.scrollDelta.dy * .0025)).clamp(
        1.0,
        _maxScale,
      );
      _move(size, scale, signal.localPosition, signal.localPosition);
    });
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

  void _setZoom(double scale) {
    final surface = _surface.currentContext?.findRenderObject();
    if (surface is! RenderBox || !surface.hasSize) return;
    final center = surface.size.center(Offset.zero);
    _move(surface.size, scale, center, center);
    _revealLessonTarget();
  }

  @override
  Widget build(BuildContext context) => widget.layout(
    KeyedSubtree(
      key: const ValueKey('playing-area'),
      child: _playableSurface(),
    ),
    PopupMenuButton<double>(
      tooltip: context.t('Board zoom'),
      icon: SheetIcon(_scale == 1 ? SheetGlyph.zoom : SheetGlyph.fit),
      padding: EdgeInsets.zero,
      onSelected: _setZoom,
      itemBuilder: (context) => [
        for (final scale in [1, 2, 4, 6, 8, 10])
          CheckedPopupMenuItem(
            value: scale.toDouble(),
            checked: _scale == scale,
            child: Text(scale == 1 ? context.t('Fit board') : '$scale×'),
          ),
      ],
    ),
  );

  Widget _playableSurface() => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final offset = _boundedOffset(size, _scale, _offset);
      return ClipRect(
        key: _surface,
        child: Listener(
          onPointerSignal: (signal) => _scroll(size, signal),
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
              child: widget.board(_scale > 1),
            ),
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
