import 'package:dark_port/board_viewport.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

// Fixed screen-space reference frames measured from the shared console.
// Rules and grid dimensions inside these frames belong to the level.
enum PuzzleTestScreen {
  compact(
    Size(568, 320),
    Rect.fromLTRB(21, 20, 294.2, 300),
    Rect.fromLTRB(15, 51.698039, 314, 305),
  ),
  notched(
    Size(874, 402),
    Rect.fromLTRB(65, 41, 556.2, 361),
    Rect.fromLTRB(59, 85.307843, 542.35, 366),
    padding: FakeViewPadding(left: 44, right: 44, bottom: 21),
  ),
  tablet(
    Size(1180, 820),
    Rect.fromLTRB(21, 20, 803.04, 800),
    Rect.fromLTRB(15, 87.098039, 754.45, 805),
    textScale: 1.5,
  );

  const PuzzleTestScreen(
    this.size,
    this.frame,
    this.brassFrame, {
    this.padding = const FakeViewPadding(),
    this.textScale = 1,
  });

  final Size size;
  final Rect frame;
  final Rect brassFrame;
  final FakeViewPadding padding;
  final double textScale;

  Rect boardFor(SheetStyle style) =>
      style == SheetStyle.brass ? brassFrame : frame;
}

final puzzleAppearances = [
  for (final style in SheetStyle.all)
    for (final symbols
        in style.fixedSymbols == null
            ? PartSymbols.standard
            : [PartSymbols.fallback])
      SheetLookChoice(style: style, standardSymbols: symbols),
];

String appearanceName(SheetLookChoice look) => look.style.fixedSymbols == null
    ? '${look.style.id}-${look.symbols.id}'
    : look.style.id;

final boardViewport = find.byType(BoardViewport);
final opticalCanvas = find.byKey(const ValueKey('optical-deck'));
final signalCanvas = find.byKey(const ValueKey('signal-grid'));
final signalField = find.byKey(const ValueKey('signal-playfield'));
final puzzleToolbar = find.byKey(const ValueKey('lesson-toolbar'));
final puzzleTabs = find.byKey(const ValueKey('lesson-readings-tabs'));
final partsTray = find.byKey(const ValueKey('parts-tray'));

Future<void> loadPuzzleFonts() async {
  await (FontLoader('DINish Condensed')
        ..addFont(
          rootBundle.load('assets/drafting/DINishCondensed-Regular.ttf'),
        )
        ..addFont(rootBundle.load('assets/drafting/DINishCondensed-Medium.ttf'))
        ..addFont(
          rootBundle.load('assets/drafting/DINishCondensed-SemiBold.ttf'),
        ))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

void usePuzzleScreen(
  WidgetTester tester,
  Size size, {
  FakeViewPadding padding = const FakeViewPadding(),
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

// Use real renderers and real room commands with in-memory puzzle state.
Widget puzzleTestApp(
  SheetLookChoice look,
  Widget home, {
  double textScale = 1,
}) => SheetLook(
  choice: look,
  // The live settings button reserves toolbar space in the actual console.
  onChanged: (_) {},
  child: MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: const [
      GameStrings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    debugShowCheckedModeBanner: false,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: true,
      ),
      child: HarborWorkshopArtwork(child: child!),
    ),
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: look.style.ink,
        brightness: look.style.brightness,
        surface: look.style.paper,
        onSurface: look.style.ink,
        onSurfaceVariant: look.style.ink,
        primary: look.style.ink,
        onPrimary: look.style.paper,
        error: look.style.stamp,
        surfaceTint: Colors.transparent,
      ),
    ),
    home: home,
  ),
);

Finder puzzleCommand(String tooltip) => find.byWidgetPredicate(
  (widget) => widget is IconButton && widget.tooltip == tooltip,
  description: '$tooltip button',
);

Future<void> tapPuzzle(WidgetTester tester, Finder target) async {
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> selectPuzzleTab(WidgetTester tester, String tab) async {
  await tapPuzzle(
    tester,
    find.descendant(of: puzzleTabs, matching: find.text(tab)),
  );
}

void expectPuzzleRect(Rect actual, Rect expected, String reason) {
  expect(
    actual.topLeft,
    within(distance: .01, from: expected.topLeft),
    reason: '$reason top-left',
  );
  expect(
    actual.bottomRight,
    within(distance: .01, from: expected.bottomRight),
    reason: '$reason bottom-right',
  );
}

void expectInside(Rect inner, Rect outer, String reason) {
  final allowed = outer.inflate(.02);
  expect(
    inner.isFinite &&
        !inner.isEmpty &&
        allowed.contains(inner.topLeft) &&
        allowed.contains(inner.bottomRight),
    isTrue,
    reason: '$reason: $inner must fit in $outer',
  );
}
