part of 'junction_maze_room.dart';

const _darkRailStopRule = 'The dashed outline marks the empty rail stop.';

class LessonEntry extends StatelessWidget {
  const LessonEntry(this.lesson, {super.key, this.standalone = false, this.maze});
  final PuzzleLesson lesson;
  final bool standalone;
  final MazeSheet? maze;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final clockTargets = maze?.clockTargets ?? const <int>[];
    final railTargets = maze?.railTargets ?? const <int>[];
    final Iterable<String?> targetMarks = switch (lesson) {
      PuzzleLesson.clock when clockTargets.length > 1 =>
        clockTargets.map(maze!.targetMark),
      PuzzleLesson.tripSwitch when railTargets.length > 1 =>
        railTargets.map(maze!.targetMark),
      _ => const <String?>[null],
    };
    final examples = [
      for (final mark in targetMarks)
        for (var setting = 0; setting < _LessonExample.settingCount(lesson); setting++)
          for (final nextRight in lesson == PuzzleLesson.toggle
              ? const [false, true]
              : const [false])
            _LessonExample(lesson, setting: setting, nextRight: nextRight, mark: mark),
    ];
    final preview = examples.length > 1
        ? Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final example in examples)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: sheet.fineRule),
                    borderRadius: BorderRadius.circular(sheet.usesEnamel ? 4 : 0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        example,
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            example.caption(context),
                            style: draftingLettering(13, color: sheet.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          )
        : null;
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!standalone)
          Semantics(
            header: true,
            child: Text(
              context.t(lesson.title),
              style: draftingLettering(
                16,
                weight: FontWeight.w700,
                color: sheet.isDark ? sheet.headingInk : sheet.controlInk,
              ),
            ),
          ),
        Text(context.t(lesson.rule)),
        if (lesson == PuzzleLesson.clock)
          Text(context.t(maze == null || clockTargets.length > 1
              ? clockTargetRule
              : clockTurnRule)),
        if (standalone && lesson.logicGate) Text(context.t(gateInputRule)),
        if (lesson == PuzzleLesson.sliding && sheet.isDark)
          Text(context.t(_darkRailStopRule)),
        if (preview != null) ...[const SizedBox(height: 8), preview],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: preview != null
          ? description
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 42,
                  height: 40,
                  child: Center(child: examples.single),
                ),
                const SizedBox(width: 6),
                Expanded(child: description),
              ],
            ),
    );
  }
}

class _LessonExample extends StatelessWidget {
  const _LessonExample(
    this.lesson, {
    this.setting = 0,
    this.nextRight = false,
    this.fixedHeading,
    this.mark,
  });
  final PuzzleLesson lesson;
  final int setting;
  final bool nextRight;
  final int? fixedHeading;
  final String? mark;

  static int settingCount(PuzzleLesson lesson) => switch (lesson) {
    PuzzleLesson.fixedJunction ||
    PuzzleLesson.crossing => junctionPassages.length,
    PuzzleLesson.shutter ||
    PuzzleLesson.straight ||
    PuzzleLesson.clock => 2,
    PuzzleLesson.rotating || PuzzleLesson.insert => 4,
    PuzzleLesson.delayCoil || PuzzleLesson.tripSwitch || PuzzleLesson.transceiver || PuzzleLesson.omniAntenna => 1,
    _ when lesson.tool?.material == true => lesson.tool!.tilts ? 2 : 1,
    _ when lesson.tool != null => 4,
    _ => 1,
  };
  bool get junction =>
      lesson.tool == BuildTool.junction || lesson == PuzzleLesson.fixedJunction;
  int get turns => switch (lesson) {
    PuzzleLesson.clock || PuzzleLesson.shutter => 0,
    _ => setting,
  };
  String get stateName => switch (lesson) {
    PuzzleLesson.fixedJunction || PuzzleLesson.crossing => [
      'East–west and north–south',
      'East–south and west–north',
      'East–north and west–south',
    ][setting],
    PuzzleLesson.straight || PuzzleLesson.elbow =>
      lesson.tool!.fiberOrientationNames[setting],
    PuzzleLesson.rotating || PuzzleLesson.insert => '${turns * 90}°',
    PuzzleLesson.shutter => setting == 0 ? 'Odd beats' : 'Even beats',
    PuzzleLesson.clock => setting == 0 ? 'Clockwise' : 'Counterclockwise',
    PuzzleLesson.delayCoil || PuzzleLesson.tripSwitch => '',
    _ when lesson.tool?.material == true => lesson.tool!.tilts ? ['Ⅰ', 'Ⅱ'][setting] : '',
    _ when lesson.tool != null => ['→', '↓', '←', '↑'][turns],
    _ => '',
  };
  String caption(BuildContext context) {
    if (lesson == PuzzleLesson.toggle) {
      return '${context.t(stateName)} · ${context.t(tipLabel)}';
    }
    if (mark == null) return context.t(tipLabel);
    if (lesson == PuzzleLesson.tripSwitch) {
      return context.t('Moves plate {mark}', {'mark': mark!});
    }
    return '$mark · ${context.t(tipLabel)}';
  }

  String get tipLabel {
    if (lesson == PuzzleLesson.toggle) {
      return nextRight ? 'Right turn' : 'Straight';
    }
    return stateName.isEmpty ? lesson.title : stateName;
  }

  @override
  Widget build(BuildContext context) {
    final tool = lesson.illustratedTool;
    return switch (lesson) {
      PuzzleLesson.introduction => const SheetIcon(SheetGlyph.play, size: 28),
      PuzzleLesson.source => const TerminalBadge.source(),
      PuzzleLesson.radioChannels || PuzzleLesson.interference =>
        const MazeToolIcon(BuildTool.transceiver, size: 30),
      PuzzleLesson.dispatch => const TerminalBadge.source(dispatchNumber: 1),
      PuzzleLesson.fixedCrossing => const FixedFiberIcon(crossing: true),
      PuzzleLesson.mount => const FixedFiberIcon(crossing: true, socket: true),
      PuzzleLesson.fixedJunction => MazeToolIcon(
        BuildTool.junction,
        size: 30,
        junctionSetting: setting,
      ),
      PuzzleLesson.sliding || PuzzleLesson.fixedFrame => CustomPaint(
        size: const Size.square(30),
        painter: _PlateSymbol(lesson, context.sheet),
      ),
      PuzzleLesson.routingSeat ||
      PuzzleLesson.sockets => const Icon(Icons.crop_square, size: 30),
      PuzzleLesson.rotating || PuzzleLesson.insert => RotatedBox(
        quarterTurns: turns,
        child: CustomPaint(
          size: const Size.square(30),
          painter: _PlateSymbol(lesson, context.sheet),
        ),
      ),
      _ when tool != null => MazeToolIcon(
        tool,
        size: 30,
        heading: fixedHeading ?? (junction ? 0 : turns),
        opensOnOdd: setting == 0,
        junctionSetting: junction ? setting : 0,
        nextRight: nextRight,
        counterclockwise: lesson == PuzzleLesson.clock && setting == 1,
        clockMark: mark,
      ),
      _ => TerminalBadge(lesson.terminal!),
    };
  }
}

/// Passive examples keep the entire tutorial overlay available for advancing.
class _LessonTip extends StatelessWidget {
  const _LessonTip(this.page, this.maze);
  final List<PuzzleLesson> page;
  final MazeSheet maze;

  @override
  Widget build(BuildContext context) {
    final lesson = page.first;
    final examples = [
      for (final part in page)
        if (part == PuzzleLesson.toggle) ...[
          _LessonExample(part),
          _LessonExample(part, nextRight: true),
        ] else if (part == PuzzleLesson.shutter) ...[
          _LessonExample(part),
          _LessonExample(part, setting: 1),
        ] else if (page.length == 1 && _LessonExample(part).junction) ...[
          for (var setting = 0; setting < junctionPassages.length; setting++)
            _LessonExample(part, setting: setting),
        ] else
          _LessonExample(
            part,
            fixedHeading: part == PuzzleLesson.printedInvert
                ? PuzzleLesson.printedNotOn(maze).heading
                : null,
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t(lesson.title),
          style: draftingLettering(
            16,
            weight: FontWeight.w700,
            color: context.sheet.isDark
                ? context.sheet.headingInk
                : context.sheet.controlInk,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final example in examples)
              Semantics(
                image: true,
                label: context.t(example.tipLabel),
                child: example,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(context.t(PuzzleLesson.introRule(page))),
        if (lesson.logicGate) Text(context.t(gateInputRule)),
        if (page.contains(PuzzleLesson.sliding) && context.sheet.isDark)
          Text(context.t(_darkRailStopRule)),
      ],
    );
  }
}

class FixedFiberIcon extends StatelessWidget {
  const FixedFiberIcon({super.key, this.crossing = false, this.socket = false});
  final bool crossing, socket;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(30),
    painter: _FixedFiberDrawing(context.sheet, crossing, socket),
  );
}

class _FixedFiberDrawing extends CustomPainter {
  const _FixedFiberDrawing(this.sheet, this.crossing, this.socket);
  final SheetStyle sheet;
  final bool crossing, socket;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide);
    void strand(Offset from, Offset to) {
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
      _drawFiber(
        canvas,
        path,
        sheet,
        jacket: SheetStyle.fiberJacket,
        core: sheet.isDark ? sheet.printedFiberCore : SheetStyle.fiberCore,
      );
    }

    strand(const Offset(-.46, 0), const Offset(.46, 0));
    if (crossing) {
      canvas.drawLine(
        const Offset(0, -.16),
        const Offset(0, .16),
        Paint()
          ..color = sheet.paper
          ..strokeWidth = .24,
      );
      strand(const Offset(0, -.46), const Offset(0, .46));
    }
    if (socket) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-.41, -.41, .82, .82),
          const Radius.circular(.13),
        ),
        Paint()
          ..color = sheet.controlInk
          ..strokeWidth = .035
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FixedFiberDrawing old) =>
      sheet != old.sheet || crossing != old.crossing || socket != old.socket;
}

class _PlateSymbol extends CustomPainter {
  const _PlateSymbol(this.lesson, this.sheet);
  final PuzzleLesson lesson;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = (Offset.zero & size).deflate(2);
    final pen = Paint()
      ..color = sheet.controlInk
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (lesson == PuzzleLesson.insert) {
      if (sheet.usesEnamel || sheet.isDark) {
        canvas.drawOval(frame, Paint()..color = sheet.insertPaper);
      }
      canvas.drawOval(frame, pen);
      canvas.drawPath(
        Path()
          ..moveTo(frame.left, frame.center.dy)
          ..lineTo(frame.center.dx, frame.center.dy)
          ..lineTo(frame.center.dx, frame.top),
        pen,
      );
      return;
    }

    var plate = RRect.fromRectAndRadius(frame, const Radius.circular(3));
    if (lesson == PuzzleLesson.sliding) {
      final side = frame.shortestSide * .46;
      plate = RRect.fromRectAndRadius(
        Rect.fromLTWH(frame.center.dx - side / 2, frame.top, side, side),
        const Radius.circular(2),
      );
      _paintRailStop(
        canvas,
        plate.shift(Offset(0, frame.height - side)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = sheet.isDark ? sheet.railInk : sheet.fineRule
          ..strokeWidth = 1,
        pitch: 1,
        dashed: sheet.isDark,
      );
    }
    if (lesson == PuzzleLesson.sliding) {
      canvas.drawRRect(plate, _plateFace(sheet, plate, compact: true));
      canvas.drawRRect(
        plate.deflate(.5),
        pen
          ..color = sheet.usesEnamel || sheet.isDark ? sheet.plateRim : sheet.fiberAccent
          ..strokeWidth = 1,
      );
      final center = plate.center;
      final across = Offset(plate.width / 2 + 2, 0);
      canvas.drawLine(
        center - across,
        center + across,
        Paint()
          ..color = sheet.usesEnamel ? sheet.beam : sheet.printedFiberCore
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    if (sheet.usesEnamel || sheet.isDark) {
      canvas.drawRRect(plate, _plateFace(sheet, plate, compact: false));
      pen.color = sheet.plateRim;
    }
    canvas.drawRRect(plate, pen);
    if (lesson == PuzzleLesson.rotating) {
      _paintPlateBearing(
        canvas,
        plate.outerRect.topLeft + const Offset(5, 5),
        7,
        sheet.rimInk,
      );
    }
  }

  @override
  bool shouldRepaint(_PlateSymbol old) =>
      old.lesson != lesson || old.sheet != sheet;
}

class _LessonBubble extends StatefulWidget {
  const _LessonBubble({
    required this.pages,
    required this.maze,
    required this.target,
    required this.onPresent,
    required this.onAcknowledge,
  });
  final List<List<PuzzleLesson>> pages;
  final MazeSheet maze;
  final Offset Function(PuzzleLesson) target;
  final ValueChanged<PuzzleLesson> onPresent;
  final ValueChanged<Iterable<PuzzleLesson>>? onAcknowledge;

  @override
  State<_LessonBubble> createState() => _LessonBubbleState();
}

class _LessonBubbleState extends State<_LessonBubble> {
  int index = 0;

  void advance() {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    widget.onAcknowledge?.call(widget.pages[index]);
    if (index + 1 == widget.pages.length) {
      Navigator.pop(context);
    } else {
      widget.onPresent(widget.pages[index + 1].first);
      setState(() => index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.pages[index];
    final lesson = page.first;
    final sheet = context.sheet;
    final padding = MediaQuery.paddingOf(context);
    final overlay = Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, box) {
          final target =
              widget.target(lesson) - Offset(padding.left, padding.top);
          final right = target.dx < box.maxWidth / 2;
          final layout = _BubbleLayout(target, right);
          return Stack(
            children: [
              Positioned(
                left: target.dx - 15,
                top: target.dy - 15,
                child: IgnorePointer(
                  child: Container(
                    key: const ValueKey('lesson-target'),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: sheet.controlInk, width: 2),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomSingleChildLayout(
                  delegate: layout,
                  child: CustomPaint(
                    painter: _BubblePointer(layout, box.biggest, sheet.paper),
                    child: Material(
                      key: const ValueKey('puzzle-lesson'),
                      color: sheet.paper,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Flexible(
                              child: SingleChildScrollView(
                                key: ValueKey(lesson),
                                child: Semantics(
                                  liveRegion: true,
                                  child: _LessonTip(page, widget.maze),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.t('Tap anywhere to continue'),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: sheet.controlInk),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        autofocus: true,
        onTap: advance,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: overlay,
      ),
    );
  }
}

class _BubbleLayout extends SingleChildLayoutDelegate {
  const _BubbleLayout(this.target, this.right);
  final Offset target;
  final bool right;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.min(350, constraints.maxWidth * .65),
        maxHeight: constraints.maxHeight - 16,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (right ? target.dx + 27 : target.dx - childSize.width - 27)
        .clamp(8, size.width - childSize.width - 8)
        .toDouble(),
    (target.dy - childSize.height / 2)
        .clamp(8, size.height - childSize.height - 8)
        .toDouble(),
  );

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.target != target || old.right != right;
}

class _BubblePointer extends CustomPainter {
  const _BubblePointer(this.layout, this.screen, this.color);
  final _BubbleLayout layout;
  final Size screen;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final target =
        layout.target +
        Offset(layout.right ? 14 : -14, 0) -
        layout.getPositionForChild(screen, size);
    final x = layout.right ? 1.0 : size.width - 1;
    final y = target.dy.clamp(14, size.height - 14);
    canvas.drawPath(
      Path()
        ..moveTo(x, y - 7)
        ..lineTo(target.dx, target.dy)
        ..lineTo(x, y + 7)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BubblePointer old) =>
      layout.shouldRelayout(old.layout) ||
      old.screen != screen ||
      old.color != color;
}
