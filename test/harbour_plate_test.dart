import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance() + .05;
  final second = b.computeLuminance() + .05;
  return first > second ? first / second : second / first;
}

void main() {
  testWidgets(
    'Harbour decks stand out from the field and their cobalt routes',
    (tester) async {
      final sheet = timedPassages.sheets[19];
      const style = SheetStyle.harbourEnamel;
      await openSheet(tester, sheet, style);
      final board = find.byKey(const ValueKey('maze-fibers'));
      final layout = MazeBoardLayout(sheet).fittedTo(tester.getSize(board));
      for (final plate in sheet.plates) {
        final deck = layout.forPlate(plate);
        final face = await sampleBoard(
          tester,
          deck,
          deck.plateOrigin + const Offset(.34, .36),
        );
        final rim = await sampleBoard(
          tester,
          deck,
          deck.plateOrigin + Offset(.05, deck.rim.top + .05),
        );
        expect(contrast(rim, style.paper), greaterThanOrEqualTo(4.5));
        expect(contrast(face, style.paper), greaterThanOrEqualTo(1.9));
        expect(contrast(face, style.beam), greaterThanOrEqualTo(3));
      }
    },
  );
}
