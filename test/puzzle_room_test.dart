import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/wired_boards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/signal_cable.dart';

void main() {
  testWidgets(
    'puzzle rooms accept standalone mode controls and emit snapshots',
    (tester) async {
      var leaves = 0;
      final navigation = PuzzleNavigation(
        backLabel: 'Practice menu',
        onBack: () => leaves++,
        advance: (
          label: 'Next practice board',
          icon: Icons.arrow_forward,
          onPressed: () => fail('Neither practice board has been solved.'),
        ),
      );
      List<Optic>? opticalLayout;
      SignalBoardState? signalState;

      for (final (title, room) in [
        (
          'Optical practice',
          OpticalRoom(
            level: reflectionLesson,
            layout: reflectionLesson.initial.toList(),
            brief: const PuzzleBrief(title: 'Optical practice'),
            navigation: navigation,
            onChange: (layout) => opticalLayout = layout,
          ),
        ),
        (
          'Wiring practice',
          SignalRoom(
            boardState: SignalBoardState(patchLeadBoard),
            brief: const PuzzleBrief(title: 'Wiring practice'),
            navigation: navigation,
            onChange: (state) => signalState = state,
          ),
        ),
      ]) {
        await tester.pumpWidget(MaterialApp(home: room));
        await tester.pumpAndSettle();
        final console = tester.widget<PuzzleConsole>(
          find.byType(PuzzleConsole),
        );
        expect(console.brief.title, title);
        expect(
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (widget) => widget is IconButton && widget.tooltip == 'Hint',
                ),
              )
              .onPressed,
          isNull,
        );

        await tester.tap(find.byTooltip('Reset room'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Practice menu'));
      }

      expect(leaves, 2);
      expect(opticalLayout, reflectionLesson.initial);
      expect(() => opticalLayout!.clear(), throwsUnsupportedError);
      expect(signalState!.board, same(patchLeadBoard));
      expect(signalState!.links, patchLeadBoard.initialLinks);
    },
  );

  testWidgets('wiring in either tap order clears both selections', (
    tester,
  ) async {
    final board = splitRatingsBoard;
    var state = SignalBoardState(board);
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Wiring practice'),
            navigation: PuzzleNavigation(
              backLabel: 'Practice menu',
              onBack: () {},
            ),
            onChange: (next) => setState(() {
              state = next;
              edits++;
            }),
          ),
        ),
      ),
    );

    Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
    Future<void> tapPart(String id) async {
      await tester.tap(part(id));
      await tester.pumpAndSettle();
    }

    void expectDeselected(String id) {
      final semantics = find.ancestor(
        of: part(id),
        matching: find.byType(Semantics),
      );
      expect(
        tester.widget<Semantics>(semantics.first).properties.selected,
        isFalse,
      );
    }

    const link = (from: 'beacon', to: 'threeWay', input: 0, output: 0);
    await tapPart(link.to);
    await tapPart(link.from);
    expect(state.links, [link]);
    expect(edits, 1);
    expectDeselected(link.from);
    expectDeselected(link.to);
    expect(
      tester
          .widget<SignalPlayfield>(find.byType(SignalPlayfield))
          .selectedOutput,
      isNull,
    );
    expect(find.byIcon(Icons.link_off), findsNothing);

    await tester.tapAt(signalCablePoint(tester, link));
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.links, [link]);
    expect(edits, 1);
    await doubleTapSignalCable(tester, link);
    expect(state.links, isEmpty);
    expect(edits, 2);

    await tapPart(link.from);
    await tapPart(link.to);
    expect(state.links, [link]);
    expect(edits, 3);
    expectDeselected(link.from);
    expectDeselected(link.to);

    // Explicitly select the input of a component that has outputs too.
    final bounds = tester.getRect(
      find.byKey(const ValueKey('signal-playfield')),
    );
    final input = SignalBoard.inputPort(0);
    await tester.tapAt(
      tester.getCenter(part('twoWay')) +
          Offset(
            input.x * bounds.width / board.size,
            input.y * bounds.height / board.height,
          ),
    );
    await tester.pumpAndSettle();
    await tapPart('threeWay');
    expect(state.links.last, (
      from: 'threeWay',
      to: 'twoWay',
      input: 0,
      output: 0,
    ));
    expectDeselected('threeWay');
    expectDeselected('twoWay');
  });
}
