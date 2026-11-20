import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'assembly.dart';
import 'assembly_module_symbol.dart';
import 'board_history.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'fabrication_controls.dart';
import 'fabrication_socket.dart';
import 'localization.dart';
import 'night_survey.dart';
import 'optical_bay.dart';
import 'part_guide.dart';
import 'part_symbols.dart';
import 'puzzle_console.dart';
import 'puzzle_result.dart';
import 'sheet_style.dart';
import 'socket_aim.dart';
import 'solution_stars.dart';
import 'splitter_blueprint.dart';
import 'workbench_boards.dart';
import 'workbench_part_dialog.dart';
import 'workbench_part_mark.dart';

part 'assembly_workbench.dart';

class WorkbenchScreen extends StatefulWidget {
  const WorkbenchScreen({
    super.key,
    required this.blueprints,
    required this.onSaveAssembly,
    this.opticalSocket,
    this.teachWorkbench = false,
    this.startWithBlueprints = false,
    this.editingForPuzzle = false,
    this.assemblies = const {},
    this.fixture,
    this.assembly,
    this.assemblyInstalled = false,
    this.brief,
    this.onAssemblyChange,
    this.onBack,
    this.advance,
    this.result,
    this.failureMessage,
  });

  final Set<SplitterBlueprint> blueprints;
  final Future<bool> Function(AssemblyBlueprint) onSaveAssembly;
  final FabricationSocket<SplitterBlueprint>? opticalSocket;
  final bool teachWorkbench;
  final bool startWithBlueprints;
  final bool editingForPuzzle;
  final Set<AssemblyBlueprint> assemblies;
  final AssemblyFixture? fixture;
  final AssemblyBlueprint? assembly;
  final bool assemblyInstalled;
  final PuzzleBrief? brief;
  final void Function(AssemblyBlueprint, {required bool installed})?
  onAssemblyChange;
  final VoidCallback? onBack;
  final PuzzleAdvance? advance;
  final PuzzleResult? result;
  final String? failureMessage;

  @override
  State<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends State<WorkbenchScreen> {
  late final _assemblies = {
    ...widget.assemblies,
    for (final design in widget.blueprints) design.toAssembly(),
  };
  late bool _teaching =
      widget.teachWorkbench ||
      (widget.opticalSocket != null &&
          !widget.startWithBlueprints &&
          !_tutorialComplete);
  late bool _showBlueprints = widget.startWithBlueprints;
  late AssemblyBlueprint? _selectedBlueprint = _blueprints.firstOrNull;

  bool get _tutorialComplete => _assemblies.any((assembly) {
    final design = SplitterBlueprint.fromAssembly(assembly);
    if (design == null) return false;
    final board = aimedWorkbenchBench(
      workbenchDiagonalLatch.board,
      design.inputDirection(),
    );
    return traceOptics(board, [workbenchSocket.fit(design)]).solves(board);
  });

  bool get _freeBench => !_opticalCase && widget.fixture == null;
  bool get _opticalCase =>
      widget.opticalSocket != null || widget.teachWorkbench;

  bool _accepts(AssemblyBlueprint design) {
    if (widget.opticalSocket case final socket?) {
      final fitted = SplitterBlueprint.fromAssembly(design);
      return fitted != null && socket.accepts(fitted);
    }
    if (_opticalCase) return SplitterBlueprint.fromAssembly(design) != null;
    return widget.fixture?.accepts(design) ?? true;
  }

  Iterable<AssemblyBlueprint> get _blueprints => _assemblies.where(_accepts);

  AssemblyBlueprint? _tested;
  bool _testPassed = false;
  bool _saving = false;
  String? _message;

  late var _design = _forSheet(widget.assembly ?? AssemblyBlueprint.blank);
  late AssemblyBlueprint? _mountedAssembly = widget.assemblyInstalled
      ? widget.assembly
      : null;
  bool get _showsFixture => widget.fixture != null && !widget.editingForPuzzle;
  late bool _puzzleView = _showsFixture;
  final _history = BoardHistory<AssemblyBlueprint>();
  AssemblyContact? _source;
  AssemblyContact? _edge;
  int? _part;
  late var _mask = (1 << _feeds.length) - 1;

  void _openTutorial() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WorkbenchScreen(
          blueprints: const {},
          assemblies: _assemblies,
          onSaveAssembly: (blueprint) async {
            final saved = await widget.onSaveAssembly(blueprint);
            if (saved && mounted) setState(() => _assemblies.add(blueprint));
            return saved;
          },
          teachWorkbench: true,
        ),
      ),
    );
  }

  void _test(SplitterBlueprint design) => setState(() {
    final board = workbenchDiagonalLatch.board;
    _tested = _design;
    _testPassed =
        _mask != 0 &&
        traceOptics(board, [workbenchSocket.fit(design)]).solves(board);
    _message = null;
    _source = null;
  });

  Future<void> _customizeAndSave(AssemblyBlueprint candidate) async {
    final customized = await showDialog<WorkbenchPartMark>(
      context: context,
      builder: (context) => WorkbenchPartDialog(
        mark: candidate.mark,
        defaultName: _assemblyLabel(context, candidate),
      ),
    );
    if (!mounted || customized == null) return;
    final design = candidate.withMark(customized);
    final fromBuild = !_showBlueprints;
    setState(() {
      _saving = true;
      _message = null;
      _source = null;
    });
    final saved = await widget.onSaveAssembly(design);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (saved) {
        _assemblies.add(design);
        if (fromBuild && widget.fixture == null) _design = design;
        _selectedBlueprint = design;
        _message = _teaching
            ? context.t('Tutorial complete. Blueprint saved.')
            : context.t('Blueprint saved.');
        _teaching = false;
        _showBlueprints = true;
      } else {
        _message = context.t('The blueprint could not be saved. Try again.');
      }
    });
  }

  void _setLibrary(bool show) => setState(() {
    if (!show && widget.opticalSocket != null && !_tutorialComplete) {
      _teaching = true;
    }
    _puzzleView = false;
    _showBlueprints = show;
    _source = null;
    _message = null;
    if (show) _selectedBlueprint ??= _blueprints.firstOrNull;
  });

  void _showPuzzle() => setState(() {
    _puzzleView = true;
    _showBlueprints = false;
    _source = null;
    _message = null;
  });

  void _loadBlueprint(AssemblyBlueprint design) {
    _commit(_forSheet(design));
    _setLibrary(false);
  }

  void _fitBlueprint(AssemblyBlueprint design) {
    if (widget.opticalSocket case final socket?) {
      final fitted = SplitterBlueprint.fromAssembly(design);
      if (fitted != null && socket.accepts(fitted)) {
        Navigator.pop(context, fitted);
      }
    } else {
      _fitAssembly(design);
    }
  }

  List<double> get _feeds =>
      widget.fixture?.feeds ??
      (_opticalCase ? const [100] : const [100, 80, 60]);
  bool get _canEdit => !_saving && !_showBlueprints && !_puzzleView;
  AssemblyBlueprint _forSheet(AssemblyBlueprint design) {
    if (_opticalCase) return design.withJacks(1, 2);
    final fixture = widget.fixture;
    return fixture == null
        ? design
        : design.withJacks(fixture.feeds.length, fixture.targets.length);
  }

  void _jacks({required bool input, required int delta}) {
    _commit(
      _design.withJacks(
        _design.inputCount + (input ? delta : 0),
        _design.outputCount + (input ? 0 : delta),
      ),
    );
  }

  void _orient(int step, {bool flip = false}) {
    final cell = _part!;
    final orientation = _design.orientation(cell);
    _commit(
      _design.orient(cell, (
        turns: orientation.turns + step,
        flipped: flip ? !orientation.flipped : orientation.flipped,
      )),
    );
  }

  void _tapCell(int cell) {
    if (_design.modules.containsKey(cell)) {
      setState(() {
        _part = cell;
        _edge = null;
        _source = null;
        _message = null;
      });
    } else {
      _choosePart(cell);
    }
  }

  void _selectEdge(AssemblyContact contact) => setState(() {
    _edge = contact;
    _part = null;
    _source = null;
    _message = null;
  });

  void _commit(AssemblyBlueprint next, {bool record = true}) {
    if (_design == next) return;
    if (record) _history.record(_design);
    setState(() {
      _design = next;
      _tested = null;
      if (!next.modules.containsKey(_part)) _part = null;
      if (_edge case final edge? when !next.hasEdgeSocket(edge)) _edge = null;
      _source = null;
      _message = null;
    });
    if (_mountedAssembly == null) {
      widget.onAssemblyChange?.call(next, installed: false);
    }
  }

  void _fitAssembly(AssemblyBlueprint design) {
    if (widget.fixture?.accepts(design) != true) return;
    if (widget.editingForPuzzle) {
      widget.onAssemblyChange?.call(design, installed: true);
      return;
    }
    setState(() {
      _design = design;
      _mountedAssembly = design;
      _mask = (1 << _feeds.length) - 1;
      _puzzleView = true;
      _showBlueprints = false;
      _source = null;
      _edge = null;
      _part = null;
      _message = null;
    });
    widget.onAssemblyChange?.call(design, installed: true);
  }

  Future<void> _choosePart(int mount) async {
    final current = _design.modules[mount];
    final choice = await showDialog<(AssemblyModule?,)>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: context.sheet.paper,
        title: Text(
          current == null ? context.t('Add part') : context.t('Change part'),
        ),
        children: [
          for (final module in AssemblyModule.values)
            _partOption(
              AssemblyModuleSymbol(module: module),
              context.t(module.label),
              context.t(module.rule),
              () => Navigator.pop<(AssemblyModule?,)>(context, (module,)),
              key: ValueKey('assembly-module-${module.name}'),
            ),
          if (current != null)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop<(AssemblyModule?,)>(context, (null,)),
              child: _iconLabel(
                Icons.remove_circle_outline,
                context.t('Remove module'),
                size: 14,
              ),
            ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    final (module,) = choice;
    _commit(_design.place(mount, module));
    setState(() {
      _showBlueprints = false;
      _part = module == null ? null : mount;
      _edge = null;
      _message = null;
    });
  }

  Widget _partOption(
    Widget symbol,
    String name,
    String description,
    VoidCallback onPressed, {
    Key? key,
  }) => SimpleDialogOption(
    key: key,
    onPressed: onPressed,
    child: Row(
      spacing: 12,
      children: [
        SizedBox(width: 42, height: 30, child: symbol),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: draftingLettering(16)),
              Text(description, style: draftingLettering(14)),
            ],
          ),
        ),
      ],
    ),
  );

  int get _nextMount => [
    4,
    3,
    5,
    1,
    7,
    0,
    2,
    6,
    8,
  ].firstWhere((cell) => !_design.modules.containsKey(cell), orElse: () => 4);

  void _socket(AssemblyContact contact, {required bool output}) {
    if (output) {
      setState(() {
        _source = _source == contact ? null : contact;
        _message = null;
      });
      return;
    }
    if (_source case final source?) {
      final next = _design.connect(source, contact);
      if (next == null) {
        setState(
          () => _message = context.t(
            'Choose an input that keeps the circuit free of loops.',
          ),
        );
      } else {
        _commit(next);
        if (_source != null) setState(() => _source = null);
      }
    } else if (_design.wires.any((wire) => wire.to == contact)) {
      _commit(_design.disconnect(contact));
    } else {
      setState(() => _message = context.t('Choose an output socket first.'));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && (!_showsFixture || _puzzleView),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_saving && _showsFixture && !_puzzleView) {
        _showPuzzle();
      }
    },
    child: DraftingScaffold(
      resizeToAvoidBottomInset: false,
      child: DraftingSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConsoleHeader(
              title: _puzzleView
                  ? widget.brief!.title.toUpperCase()
                  : _teaching
                  ? context.t('WORKBENCH TUTORIAL')
                  : context.t('WORKBENCH'),
              caption: _puzzleView || widget.brief?.sheet == null
                  ? null
                  : '${widget.brief!.sheet} · ${widget.brief!.title}',
              onBack: _saving
                  ? null
                  : _showsFixture && !_puzzleView
                  ? _showPuzzle
                  : widget.onBack ?? () => Navigator.pop(context),
              backLabel: _puzzleView
                  ? context.t('Back to puzzles')
                  : widget.fixture != null || widget.opticalSocket != null
                  ? context.t('Return to puzzle')
                  : widget.teachWorkbench
                  ? context.t('Return to workbench')
                  : context.t('Return to title'),
              action: _headerActions(),
            ),
            const SizedBox(height: 4),
            Expanded(child: _assemblyBench()),
          ],
        ),
      ),
    ),
  );

  Widget _assemblyBench() {
    final preview = _puzzleView
        ? _mountedAssembly ?? _forSheet(AssemblyBlueprint.blank)
        : _showBlueprints && _selectedBlueprint != null
        ? _selectedBlueprint!
        : _design;
    final feeds = _feeds.take(preview.inputCount).toList();
    final active = [
      for (final (index, feed) in feeds.indexed)
        if (_mask & (1 << index) != 0) feed else 0.0,
    ];
    final received = context.symbols == PartSymbols.glass
        ? <int, double>{}
        : null;
    final output = preview.evaluate(
      active,
      preview.outputCount,
      receivedByModule: received,
    );
    final optical = _opticalCase
        ? SplitterBlueprint.fromAssembly(_design)
        : null;
    final ready =
        optical != null &&
        _design.evaluate(const [100], 2).every((power) => power > 0);
    final passed = _tested == _design && _testPassed;
    final testResult = !_showBlueprints && _teaching && _tested == _design
        ? (passed ? PuzzleResult.passed : PuzzleResult.failed)
        : null;
    final canSave =
        !_saving &&
        _design.modules.isNotEmpty &&
        _design.wires.isNotEmpty &&
        (_teaching
            ? passed
            : (!_opticalCase || ready) && !_assemblies.contains(_design));
    final grid = LayoutBuilder(
      builder: (context, constraints) => _AssemblyGrid(
        design: preview,
        packed: _puzzleView,
        onInsert: _puzzleView && _mountedAssembly == null
            ? () => _setLibrary(true)
            : null,
        feeds: active,
        output: output,
        receivedByModule: received ?? const {},
        selected: _source,
        selectedPart: _showBlueprints ? null : _part,
        selectedEdge: _showBlueprints ? null : _edge,
        canEdit: _canEdit,
        size: constraints.biggest,
        onCell: _tapCell,
        onChangePart: _choosePart,
        onMove: (from, to) {
          _commit(_design.move(from, to));
          setState(() {
            _part = to;
            _edge = null;
          });
        },
        canEditJacks: widget.fixture == null && !_opticalCase && _canEdit,
        onJack: _jacks,
        onSelectEdge: _selectEdge,
        onSocket: _socket,
      ),
    );
    return _bench(
      preview: grid,
      controls: () => _tests(feeds, output, preview),
      instruction: _teaching ? _tutorialInstruction(ready, testResult) : null,
      tools: _assemblyTools,
      onTest: ready && !_saving && _mask != 0 ? () => _test(optical) : null,
      onSave: canSave ? () => _customizeAndSave(_design) : null,
    );
  }

  Widget _bench({
    required Widget preview,
    required Widget Function() controls,
    required Widget Function() tools,
    Widget? instruction,
    VoidCallback? onTest,
    required VoidCallback? onSave,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        flex: 5,
        child: BoardViewport(
          enabled: !_saving,
          child: SurveyPlayfield(child: preview),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        flex: 4,
        child: _panel(
          controls: controls,
          tools: tools,
          instruction: instruction,
          onTest: onTest,
          onSave: onSave,
        ),
      ),
    ],
  );

  Widget? _headerActions() {
    if (_teaching) return null;
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        if (!_puzzleView)
          Semantics(
            selected: _showBlueprints,
            child: _action(
              context.t('Blueprints'),
              Icons.description_outlined,
              _saving ? null : () => _setLibrary(true),
              selected: _showBlueprints,
            ),
          ),
        if (widget.brief case final brief?)
          SolutionStars(stars: brief.stars)
        else if (_freeBench)
          _action(
            context.t('Tutorial'),
            Icons.school_outlined,
            _saving ? null : _openTutorial,
          ),
        if (!_puzzleView || widget.fixture != null)
          consoleButton(
            tooltip: context.t('Parts guide'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: _saving
                ? null
                : () => showPartGuide(
                    context,
                    puzzleParts: workbenchGuideParts,
                    revealedParts: const {},
                  ),
          ),
        if (widget.advance case final advance? when _puzzleView)
          puzzleAdvanceButton(
            context,
            advance,
            enabled: !_saving && widget.result == PuzzleResult.passed,
          ),
      ],
    );
  }

  Widget _panel({
    required Widget Function() controls,
    required Widget Function() tools,
    required Widget? instruction,
    required VoidCallback? onTest,
    required VoidCallback? onSave,
  }) {
    final body = _showBlueprints ? _blueprintList() : controls();
    final selected = _selectedBlueprint;
    final fitting = widget.opticalSocket != null || widget.fixture != null;
    final canLoad = !_saving && selected != null && _accepts(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_teaching && !_puzzleView) ...[
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: Semantics(
                  selected: !_showBlueprints,
                  child: _action(
                    context.t('Build'),
                    Icons.build_outlined,
                    _saving ? null : () => _setLibrary(false),
                    selected: !_showBlueprints,
                    compact: true,
                  ),
                ),
              ),
              if (_canEdit || _showBlueprints)
                Expanded(
                  child: _action(
                    context.t('Add part'),
                    Icons.add_box_outlined,
                    _saving ? null : () => _choosePart(_nextMount),
                    compact: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(_showBlueprints),
            child: instruction == null
                ? body
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [instruction, body],
                  ),
          ),
        ),
        if (_saving) const LinearProgressIndicator(minHeight: 2),
        if (_showBlueprints)
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: _action(
                  context.t('Customize'),
                  Icons.edit_outlined,
                  _saving || selected == null
                      ? null
                      : () => _customizeAndSave(selected),
                ),
              ),
              Expanded(
                child: _action(
                  context.t(fitting ? 'Fit to puzzle' : 'Load blueprint'),
                  fitting ? Icons.extension_outlined : Icons.download_outlined,
                  !canLoad
                      ? null
                      : () => fitting
                            ? _fitBlueprint(selected)
                            : _loadBlueprint(selected),
                ),
              ),
            ],
          )
        else if (_puzzleView)
          FabricationControls(
            empty: _mountedAssembly == null,
            onWorkbench: () => _setLibrary(false),
            onInsert: () => _setLibrary(true),
          )
        else ...[
          tools(),
          Row(
            spacing: 6,
            children: [
              if (_teaching)
                Expanded(
                  child: _action(
                    context.t('Test'),
                    Icons.play_arrow_outlined,
                    onTest,
                  ),
                ),
              Expanded(
                flex: 2,
                child: _action(
                  context.t('Save blueprint'),
                  Icons.save_outlined,
                  onSave,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _assemblyTools() {
    final socket = _edge;
    final cell = _part;
    VoidCallback? turn(int step) {
      if (!_canEdit) return null;
      if (socket == null) {
        if (cell != null) return () => _orient(step);
        return _hasCaseAims(_design)
            ? () => _commit(_design.turnCase(step))
            : null;
      }
      final aim = _design
          .aim(socket)
          .turn(step, wide: socket.cell == AssemblyBlueprint.outputs);
      return aim == null ? null : () => _commit(_design.aimSocket(socket, aim));
    }

    return _orientationTools(
      socket != null
          ? _edgeLabel(context, socket)
          : cell == null && _hasCaseAims(_design)
          ? context.t('case')
          : context.t('part'),
      turn,
      flip: socket != null || !_canEdit || cell == null
          ? null
          : () => _orient(0, flip: true),
      history:
          _design.modules.isNotEmpty || _history.canUndo || _history.canRedo
          ? ConsoleTools(
              onUndo: !_saving && _history.canUndo
                  ? () => _commit(_history.undo(_design), record: false)
                  : null,
              onRedo: !_saving && _history.canRedo
                  ? () => _commit(_history.redo(_design), record: false)
                  : null,
              onReset: _saving
                  ? null
                  : () => _commit(_forSheet(AssemblyBlueprint.blank)),
            )
          : null,
    );
  }

  Widget _orientationTools(
    String selected,
    VoidCallback? Function(int) turn, {
    VoidCallback? flip,
    Widget? history,
  }) => SizedBox(
    height: consoleButtonSize.height,
    child: Row(
      children: [
        Expanded(
          child: consoleButton(
            tooltip: context.t('Turn {part} left', {'part': selected}),
            onPressed: turn(-1),
            icon: const Icon(Icons.rotate_left),
          ),
        ),
        Expanded(
          child: consoleButton(
            tooltip: context.t('Turn {part} right', {'part': selected}),
            onPressed: turn(1),
            icon: const Icon(Icons.rotate_right),
          ),
        ),
        Expanded(
          child: consoleButton(
            tooltip: context.t('Flip {part}', {'part': selected}),
            onPressed: flip,
            icon: const Icon(Icons.flip),
          ),
        ),
        if (history != null) ...[
          const DraftingCellDivider(),
          Expanded(flex: 3, child: history),
        ],
      ],
    ),
  );

  bool _hasCaseAims(AssemblyBlueprint design) =>
      design.inputCount == 1 && design.outputCount == 2;

  Widget _tests(
    List<double> feeds,
    List<double> output,
    AssemblyBlueprint design,
  ) {
    final fixture = widget.fixture;
    final status =
        _message ??
        (_source == null ? null : context.t('Choose an input socket.')) ??
        (!_puzzleView && fixture?.solves(_design) == true
            ? context.t(
                'The blueprint meets the fixture tests. Save it, then fit it to the puzzle.',
              )
            : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        if (widget.brief case final brief?)
          PuzzleTitleBlock(
            brief: brief,
            canHint: !_saving,
            result: _puzzleView ? widget.result : null,
            failureMessage: _puzzleView ? widget.failureMessage : null,
          ),
        if (!_teaching && fixture == null && design.modules.isEmpty)
          Text(
            context.t(
              'Tap a mount or choose Add part. Fit sockets on the enclosure edge.',
            ),
            style: draftingLettering(14),
          )
        else if (!_teaching &&
            !_puzzleView &&
            design.modules[_part]?.usesFiber == true)
          Text(
            context.t(
              'Tap an output, then an input. Optical sockets connect by fiber.',
            ),
            style: draftingLettering(14),
          ),
        if (_puzzleView || feeds.isNotEmpty || output.isNotEmpty)
          DraftingPartsList(
            rows: [
              if (_puzzleView)
                DraftingPartRow(
                  reference: '—',
                  name: _mountedAssembly == null
                      ? context.t(fixture!.socket.label)
                      : _assemblyName(context, _mountedAssembly!),
                  state: _mountedAssembly == null
                      ? context.t('EMPTY')
                      : context.t('FITTED'),
                  symbol: Icon(
                    _mountedAssembly?.mark.icon?.symbol ??
                        Icons.developer_board_outlined,
                    size: 16,
                  ),
                ),
              if (!_puzzleView && _hasCaseAims(design))
                _selectableReading(
                  key: const ValueKey('assembly-case'),
                  selected: _part == null && _edge == null,
                  onTap: () => setState(() {
                    _part = null;
                    _edge = null;
                    _source = null;
                  }),
                  child: DraftingPartRow(
                    reference: '—',
                    name: context.t('CASE HEADING'),
                    state: context.t(
                      const ['N', 'E', 'S', 'W'][design.caseTurns],
                    ),
                    symbol: const Icon(Icons.explore_outlined, size: 16),
                  ),
                ),
              for (final (index, feed) in feeds.indexed) _feedRow(index, feed),
              for (final (index, value) in output.indexed)
                DraftingPartRow(
                  key: ValueKey('assembly-output-$index'),
                  reference: '${index + 1}',
                  name: context.t('OUTPUT'),
                  state: fixture == null
                      ? powerReading(value)
                      : '${powerReading(value)} / ${powerReading(fixture.targetsFor(_mask)[index])}',
                  tone: value > 0 ? PartTone.lit : PartTone.plain,
                  symbol: const Icon(Icons.output, size: 16),
                ),
            ],
          ),
        if (status case final message? when !_teaching) _status(message),
      ],
    );
  }

  Widget _feedRow(int index, double feed) {
    final active = _mask & (1 << index) != 0;
    return _selectableReading(
      key: ValueKey('assembly-feed-$index'),
      toggled: active,
      onTap: () => setState(() {
        _mask ^= 1 << index;
        _tested = null;
      }),
      child: DraftingPartRow(
        reference: _feedLabel(index),
        name: context.t('TEST INPUT'),
        state: powerReading(active ? feed : 0),
        tone: active ? PartTone.lit : PartTone.plain,
        symbol: Icon(
          active ? Icons.power_outlined : Icons.power_off_outlined,
          size: 16,
        ),
      ),
    );
  }

  Widget _selectableReading({
    Key? key,
    bool selected = false,
    bool? toggled,
    required VoidCallback onTap,
    required DraftingPartRow child,
  }) => Semantics(
    key: key,
    button: true,
    selected: toggled == null ? selected : null,
    toggled: toggled,
    child: Material(
      color: selected
          ? context.sheet.ink.withValues(alpha: .09)
          : Colors.transparent,
      child: InkWell(onTap: _saving ? null : onTap, child: child),
    ),
  );

  Widget _tutorialInstruction(bool ready, PuzzleResult? result) {
    const testGoal =
        'Aim one case output straight and the other diagonally right. Tap Test.';
    final approved = result == PuzzleResult.passed;
    final connected = _design.evaluate(const [100], 2);
    final straight = _design.aim((cell: AssemblyBlueprint.outputs, port: 0));
    final diagonal = _design.aim((cell: AssemblyBlueprint.outputs, port: 1));
    final message = _design.modules.isEmpty
        ? 'Tap a mount inside the case and add an optical splitter.'
        : !_design.wires.any(
            (wire) => wire.from.cell == AssemblyBlueprint.inputs,
          )
        ? 'Tap case input A, then the part’s input socket.'
        : connected.any((power) => power == 0)
        ? 'Connect both part outputs to case outputs 1 and 2.'
        : straight == SocketAim.straight && diagonal == SocketAim.straight
        ? 'Select the label for output 2 and turn it right once.'
        : !ready
        ? 'Aim the two case outputs in different directions.'
        : _mask == 0
        ? 'Turn on test input A.'
        : approved
        ? 'Both latches lit at 50 u each. Save the blueprint.'
        : testGoal;
    final instruction =
        _message ??
        context.t(_source == null ? message : 'Choose an input socket.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        DraftingStampOverlay(
          stamp: approved ? const PuzzleResultStamp.approvalOverlay() : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              DraftingFieldHeading(context.t('GOAL')),
              _status(approved ? context.t(testGoal) : instruction),
            ],
          ),
        ),
        if (approved) _status(instruction),
        if (result == PuzzleResult.failed)
          const PuzzleFailureRow(
            'The latches need 50 u each. Check the case heading and socket aims, then test again.',
          ),
      ],
    );
  }

  Widget _blueprintList() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_message case final message?)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _status(message),
        ),
      if (_blueprints.isEmpty)
        _status(
          widget.opticalSocket == null && widget.fixture == null
              ? context.t('Saved designs appear here.')
              : context.t(
                  'No compatible parts saved. Open Build to fabricate one.',
                ),
        ),
      for (final design in _blueprints)
        _blueprintRow(
          design,
          _assemblyName(context, design),
          Icon(
            design.mark.icon?.symbol ?? Icons.developer_board_outlined,
            size: 28,
          ),
        ),
    ],
  );

  Widget _blueprintRow(AssemblyBlueprint design, String label, Widget symbol) {
    final sheet = context.sheet;
    final selected = _selectedBlueprint == design;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: OutlinedButton(
        key: ValueKey(design),
        onPressed: _saving
            ? null
            : () => setState(() {
                _selectedBlueprint = design;
                _message = null;
              }),
        style: OutlinedButton.styleFrom(
          foregroundColor: sheet.ink,
          side: BorderSide(color: selected ? sheet.ink : sheet.fineRule),
          shape: const RoundedRectangleBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(44, 48),
        ),
        child: Semantics(
          selected: selected,
          child: Row(
            children: [
              SizedBox(width: 40, child: symbol),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: draftingLettering(14, spacing: .2)),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
    String label,
    IconData icon,
    VoidCallback? onPressed, {
    bool selected = false,
    bool compact = false,
  }) {
    final sheet = context.sheet;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? sheet.paper : sheet.ink,
        backgroundColor: selected ? sheet.ink : null,
        shape: const RoundedRectangleBorder(),
        minimumSize: Size(44, compact ? 38 : 44),
        tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      child: _iconLabel(icon, label),
    );
  }

  Widget _iconLabel(IconData icon, String label, {double size = 14}) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 5,
    children: [
      Icon(icon, size: 16),
      Flexible(child: Text(label, style: draftingLettering(size, spacing: .2))),
    ],
  );

  Widget _status(String text) => Semantics(
    liveRegion: true,
    child: Text(text, style: draftingLettering(14, spacing: .2)),
  );
}
