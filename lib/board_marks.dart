import 'package:flutter/widgets.dart';

import 'drafting_annotations.dart';

/// Places the console's award buttons inside the drawing without resizing it.
class BoardMarks extends InheritedWidget {
  const BoardMarks({
    super.key,
    required this.size,
    required this.buildMarks,
    required super.child,
  });

  final Size size;
  final WidgetBuilder buildMarks;

  static BoardMarks? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoardMarks>();

  Rect locate(
    Rect grid, {
    Iterable<Rect> obstacles = const [],
    List<(Offset, Offset)> traces = const [],
  }) {
    final preferred = grid.topLeft + const Offset(12, 12) & size;
    final available = grid.deflate(5);
    Iterable<Offset> centers() sync* {
      yield preferred.center;
      for (
        var top = available.top;
        top + size.height <= available.bottom;
        top += 12
      ) {
        for (
          var left = available.left;
          left + size.width <= available.right;
          left += 12
        ) {
          yield Offset(left + size.width / 2, top + size.height / 2);
        }
      }
    }

    return DraftingAnnotations(
          bounds: grid,
          obstacles: obstacles,
          traces: traces,
        ).placeLabel(size, centers()) ??
        preferred;
  }

  Widget at(Rect bounds) => Positioned.fromRect(
    rect: bounds,
    child: Builder(builder: buildMarks),
  );

  @override
  bool updateShouldNotify(BoardMarks old) =>
      size != old.size || buildMarks != old.buildMarks;
}
