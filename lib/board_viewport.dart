import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'drafting_controls.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// Gives a board a camera while keeping its layout and hit testing in board coordinates.
class BoardViewport extends StatefulWidget {
  const BoardViewport({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  /// Tests a global point against the viewport before the zoom transform.
  static bool containsPointer(BuildContext boardContext, Offset global) {
    final clip = boardContext
        .findAncestorStateOfType<_BoardViewportState>()
        ?.context
        .findRenderObject();
    return clip is! RenderBox ||
        (Offset.zero & clip.size).contains(clip.globalToLocal(global));
  }

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardViewportState extends State<BoardViewport> {
  static const _maxScale = 3.0;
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
    if (!widget.enabled) return;
    final scale = (_gestureStartScale * details.scale).clamp(1.0, _maxScale);
    _move(
      size,
      scale,
      details.localFocalPoint - details.focalPointDelta,
      details.localFocalPoint,
    );
  }

  void _scroll(Size size, PointerSignalEvent signal) {
    if (!widget.enabled || _scale == 1 || signal is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(
      signal,
      (_) => _move(size, _scale, Offset.zero, -signal.scrollDelta),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final offset = _boundedOffset(size, _scale, _offset);
      final fitted = _scale == 1;
      final center = size.center(Offset.zero);
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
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
                  child: widget.child,
                ),
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: SizedBox.fromSize(
              size: consoleButtonSize,
              child: Material(
                color: context.sheet.paper,
                shape: CircleBorder(
                  side: BorderSide(color: context.sheet.fineRule),
                ),
                child: IconButton(
                  color: context.sheet.ink,
                  tooltip: context.t(fitted ? 'Zoom in' : 'Fit board'),
                  icon: Icon(fitted ? Icons.zoom_in : Icons.fit_screen),
                  onPressed: widget.enabled
                      ? () => _move(size, fitted ? 2 : 1, center, center)
                      : null,
                ),
              ),
            ),
          ),
        ],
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
