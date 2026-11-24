import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_silent_game.dart';
import 'puzzle_announcement.dart';
import 'signal_cable.dart';
import 'wire_fixtures.dart';

Future<void> playWirePath(WidgetTester tester, GameStore store) async {
  final wire = find.byKey(const ValueKey('endless-group-wire'));
  final guide = find.byKey(const ValueKey('lesson-guide'));
  final field = find.byKey(const ValueKey('signal-playfield'));

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));

  SignalBoardGeometry geometry() =>
      SignalBoardGeometry(playfield().state.board, tester.getSize(field));

  Future<void> tapSocket(
    String id, {
    required bool output,
    int index = 0,
  }) async {
    final state = playfield().state;
    final offset = geometry().socketOffset((
      id: id,
      output: output,
      index: index,
    ), flipped: state.flipped.contains(id));
    await tester.tapAt(
      tester.getTopLeft(field) +
          geometry().project(state.positions[id]!) +
          offset,
    );
    await tester.pumpAndSettle();
  }

  Future<void> wireLead(SignalLink link, {bool confirm = false}) async {
    await tapSocket(link.from, output: true, index: link.output);
    await tapSocket(link.to, output: false, index: link.input);
    if (confirm) {
      expect(playfield().preview, link);
      expect(playfield().state.links, isNot(contains(link)));
      await tapSocket(link.to, output: false, index: link.input);
    }
  }

  Future<void> movePart(Finder part, Offset end) async {
    final start = tester.getCenter(part);
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(Offset.lerp(start, end, .5)!);
    await gesture.moveTo(end);
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> move(String id, SignalPoint to) async {
    final deployed = !playfield().state.stowed.contains(id);
    await movePart(
      find.byKey(ValueKey(deployed ? 'signal-device-$id' : 'tray-part-$id')),
      tester.getTopLeft(field) + geometry().project(to),
    );
    expect(playfield().state.stowed, isNot(contains(id)));
    expect(playfield().state.positions[id], to);
  }

  Future<void> flip(String id) async {
    final part = find.byKey(ValueKey('signal-device-$id'));
    await tester.tap(part);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(part);
    await tester.pumpAndSettle();
  }

  Future<void> adjust(String id, String option) async {
    await tester.longPress(find.byKey(ValueKey('signal-device-$id')));
    await tester.pumpAndSettle();
    await tap(find.text(option));
  }

  Future<void> handoff() async {
    await adjust('pilot', '20 u output');
    await adjust('pad', '10 u loss');
    await adjust('pilot', '10 u output');
    await adjust('pad', '0 u loss');
    await doubleTapSignalCable(tester, alarmLead('pilot'));
    expect(playfield().state.alarmFailed, isFalse);
    await adjust('pilot', '30 u output');
    await wireLead(lead('pilot', 'service'));
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  expect(find.byTooltip('Wire · Locked'), findsOneWidget);
  await tap(wire);
  expect(find.byKey(const ValueKey('endless-3.1')), findsNothing);

  await tester.pumpWidget(const SizedBox.shrink());
  await tester.runAsync(() => store.write(readyForWire()));
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  await tap(wire);
  await tap(find.byKey(const ValueKey('endless-3.1')));
  for (final level in wireGroup) {
    if (level.role == EndlessRole.intro) {
      expect(guide, findsOneWidget);
      await tap(find.text('Start lesson'));
    }
    expect(guide, findsNothing);
    final solution = wireWinningSave(level);
    final win = solution.signal!;
    if (solution.opticalBoard != null) {
      final optical = find.byType(OpticalDeck);
      expect(optical, findsOneWidget);
      if (level != wireLitZero) {
        final deck = tester.widget<OpticalDeck>(optical);
        final field = find.byKey(const ValueKey('optical-deck'));
        final origin = tester.getTopLeft(field);
        for (final (index, target) in solution.layout.indexed) {
          if (!deck.layout[index].inTray) continue;
          await movePart(
            find.byKey(ValueKey('tray-part-${target.id}')),
            origin + deck.geometry.project(target.position),
          );
        }
      }
      await tap(find.text('Wired'));
    }
    final start = playfield().state;
    expect(start.board, same(win.board));
    if (level == wirePatchLead) {
      final demo = lead('feed', 'lampOne');
      expect(start.links, isEmpty);
      expect(start.stowed, {'feed'});
      await move('feed', const SignalPoint(2.5, 1.5));
      await wireLead(demo, confirm: true);
      await move('feed', const SignalPoint(.5, 4.5));
      expect(playfield().beyondReach, contains(demo));
      await move('feed', const SignalPoint(2.5, 1.5));
      expect(playfield().beyondReach, isNot(contains(demo)));
      expect(playfield().state.deliveries[demo]?.strength, 100);
      final tray = find.byKey(const ValueKey('parts-tray'));
      final deployed = find.byKey(const ValueKey('signal-device-feed'));
      final stored = find.byKey(const ValueKey('tray-part-feed'));
      await tap(find.text('State'));
      await tap(find.byTooltip('Collapse tray'));
      await movePart(deployed, tester.getCenter(tray));
      expect(deployed, findsNothing);
      expect(find.byKey(const ValueKey('signal-reading-feed')), findsNothing);
      expect(find.text('Tray (1)'), findsOneWidget);
      expect(playfield().state.links, isEmpty);
      expect(playfield().state.deliveries, isEmpty);
      await tap(find.byTooltip('Undo'));
      expect(playfield().state.links, [demo]);
      expect(playfield().state.deliveries[demo]?.strength, 100);
      await tap(find.byTooltip('Redo'));
      expect(playfield().state.stowed, {'feed'});
      await tap(find.byTooltip('Expand tray'));
      expect(stored, findsOneWidget);
      await move('feed', const SignalPoint(2.5, 1.5));
      expect(stored, findsNothing);
      expect(find.byKey(const ValueKey('signal-reading-feed')), findsOneWidget);
      expect(playfield().state.links, isEmpty);
      await tap(find.text('Puzzle'));
      await wireLead(demo, confirm: true);
      await doubleTapSignalCable(tester, demo);
      expect(playfield().state.links, isEmpty);
      await tap(find.byTooltip('Hint'));
      expect(find.text('Leads · Best — · Par 1'), findsNothing);
      await tap(find.byTooltip('Close hint'));
    }
    if (level == wireCloseButWalled) {
      final rejected = lead('feedA', 'lampC');
      await wireLead(rejected);
      expect(playfield().preview, rejected);
      expect(playfield().previewRejected, isTrue);
      expect(
        find.byKey(const ValueKey('signal-cable-preview')),
        findsOneWidget,
      );
      expect(playfield().state.links, isEmpty);
      await tapSocket('lampC', output: false);
      expect(playfield().state.links, isEmpty);
      await tapSocket('feedA', output: true);
    }
    if (level == wireShieldCap) {
      await wireLead(lead('feedA', 'lampC'));
      expect(
        find.text('Needs 6.26 length units. Shielded lead reaches 4.'),
        findsOneWidget,
      );
      expect(playfield().state.links, isEmpty);
    }
    for (final entry in win.positions.entries) {
      if (playfield().state.stowed.contains(entry.key) ||
          entry.value != playfield().state.positions[entry.key]) {
        await move(entry.key, entry.value);
      }
    }
    if (level == wireRightSocket) {
      await wireLead(win.links.single);
      expect(playfield().state.links, isEmpty);
      await flip('feedA');
      expect(playfield().state.flipped, {'lampB'});
      await wireLead(win.links.single);
      expect(playfield().state.links, isEmpty);
      await flip('lampB');
      expect(playfield().state.flipped, isEmpty);
    }
    if (level == wireSwapTheFeed) {
      await wireLead(win.links.last);
      expect(playfield().state.links, start.links);
      await wireLead(win.links.first);
      expect(playfield().state.links, [win.links.first]);
      await tap(find.byTooltip('Undo'));
      expect(playfield().state.links, start.links);
      expect(playfield().state.solved, isFalse);
    }
    if (level == wireTwoLamps) {
      await wireLead(lead('feedC', 'lampA'));
      expect(playfield().state.links, isEmpty);
    }
    for (final device in win.board.devices) {
      if (win.flipped.contains(device.id) ==
          playfield().state.flipped.contains(device.id)) {
        continue;
      }
      if (device.canTurn) {
        await tap(find.byKey(ValueKey('signal-device-${device.id}')));
      } else {
        await flip(device.id);
      }
    }
    if (level == wireUnusedShare) {
      for (final link in start.links.reversed) {
        await doubleTapSignalCable(tester, link);
      }
    }
    final liveHandoff = level == wireKeepalive || level == wireTestLine;
    for (final link in win.links) {
      if (playfield().state.links.contains(link) ||
          (liveHandoff && link.from == 'pilot')) {
        continue;
      }
      await wireLead(link, confirm: win.board.confirmsCables);
    }
    if (level == wireBenchPad) await adjust('pad', '10 u loss');
    if (level == wireEitherFeed) {
      await adjust('feedA', '35 u output');
      await adjust('feedB', '35 u output');
    }
    if (liveHandoff) await handoff();
    if (level == wireLitZero) {
      expect(playfield().state.deliveries, isEmpty);
      await tap(find.text('Optical'));
      await tap(find.byKey(const ValueKey('optical-source-bit')));
    } else {
      expect(
        playfield().state.solved,
        isTrue,
        reason: '${level.title}: ${playfield().state.deliveries}',
      );
      expect(playfield().state.links, unorderedEquals(win.links));
      expect(playfield().state.leadTypes, win.leadTypes);
    }
    await dismissPuzzleAnnouncement(tester);
    await tap(
      find.byTooltip(switch (level.role) {
        EndlessRole.capstone => 'Finish group',
        _ => 'Next',
      }),
    );
  }
  final progress = (await tester.runAsync(store.load))!;
  for (final level in wireGroup) {
    expect(progress.isEndlessComplete(level), isTrue);
    expect(
      progress.starsFor(level).take(2).every((star) => star.earned),
      isTrue,
    );
  }
  await tap(find.byKey(const ValueKey('endless-3.5')));
  expect(guide, findsNothing);
  expect(playfield().state.solved, isFalse);
}
