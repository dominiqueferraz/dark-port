import 'dart:async';

import 'package:flutter/material.dart';

import 'achievements.dart';
import 'achievements_screen.dart';
import 'assembly.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'endless_picker.dart';
import 'fabrication_socket.dart';
import 'game_audio.dart';
import 'game_save.dart';
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_deck.dart';
import 'optical_room.dart';
import 'part_guide.dart';
import 'puzzle_announcements.dart';
import 'puzzle_console.dart';
import 'puzzle_result.dart';
import 'settings_screen.dart';
import 'sheet_style.dart';
import 'signal_room.dart';
import 'splitter_blueprint.dart';
import 'tutorial.dart';
import 'tutorial_picker.dart';
import 'tutorial_progress.dart';
import 'workbench_screen.dart';

enum _TutorialChoice { review, restart }

class GameShell extends StatefulWidget {
  const GameShell({
    super.key,
    required this.store,
    this.settingsLoaded = true,
    this.audioEnabled = true,
  });

  final GameStore store;
  final bool settingsLoaded;
  final bool audioEnabled;

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  TutorialProgress? _progress;
  GameSave? _board;
  bool _replaying = false;
  bool _showLessonGuide = false;
  bool _showOpticalSection = false;
  var _panelTab = PuzzlePanelTab.puzzle;
  bool _loading = true;
  bool _title = true;
  bool _endless = false;
  EndlessGroup? _endlessGroup;
  EndlessLevel? _endlessFocus;
  bool _startingTutorial = false;
  bool _tutorialStartFailed = false;
  bool _loadFailed = false;
  int _writeRevision = 0;
  int _lessonSession = 0;
  TutorialLesson? _pickerFocus;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final progress = await widget.store.load();
      if (!mounted) return;
      setState(() {
        _progress = progress;
        _error = null;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Your saved progress could not be read.';
        _loadFailed = true;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _write(TutorialProgress progress) async {
    final revision = ++_writeRevision;
    try {
      await widget.store.write(progress);
      if (!mounted) return false;
      if (revision == _writeRevision) setState(() => _error = null);
      return true;
    } catch (_) {
      if (!mounted) return false;
      if (revision == _writeRevision) {
        setState(() => _error = 'Progress could not be saved on this device.');
      }
      return false;
    }
  }

  void _changed(GameSave board) {
    final previousBoard = _board!;
    final previous = _progress;
    setState(() {
      _board = board;
      if (_endless || !_replaying) {
        final progress = previous ?? TutorialProgress(tutorialStarted: false);
        _progress = _endless
            ? progress.recordEndless(board)
            : progress.record(board);
      }
    });
    final progress = _progress;
    if (progress != null && !identical(previous, progress)) {
      unawaited(_write(progress));
    }

    if (!board.solved) {
      final failure = _puzzleFailure(board, previous: previousBoard);
      if (failure != null) {
        unawaited(
          _presentPuzzleAnnouncement(
            board,
            result: PuzzleResult.failed,
            failureMessage: failure,
          ),
        );
      }
      return;
    }

    final level = _endless ? endlessLevelsByLessonId[board.lesson.id] : null;
    final before = level == null ? null : previous?.resultFor(level)?.stars;
    final after = level == null ? null : progress?.resultFor(level)?.stars;
    final completionEarned =
        level != null &&
        previous?.isEndlessComplete(level) != true &&
        progress?.isEndlessComplete(level) == true;
    final starConditions = [
      if (completionEarned) EndlessLevel.completionStarCondition,
      if (level != null)
        for (final entry in level.bonusStarConditions.entries)
          if (after?.contains(entry.key) == true &&
              before?.contains(entry.key) != true)
            entry.value,
    ];
    final achievements = [
      if (level != null)
        for (final achievement in Achievement.values)
          if (achievement.isEarned(progress) && !achievement.isEarned(previous))
            achievement,
    ];
    final newlySolved = !previousBoard.solved;
    if (newlySolved || starConditions.isNotEmpty || achievements.isNotEmpty) {
      unawaited(
        _presentPuzzleAnnouncement(
          board,
          result: newlySolved ? PuzzleResult.passed : null,
          stars: level == null
              ? const []
              : progress?.starsFor(level) ?? const [],
          starConditions: starConditions,
          achievements: achievements,
        ),
      );
    }
  }

  Future<void> _presentPuzzleAnnouncement(
    GameSave board, {
    required PuzzleResult? result,
    String? failureMessage,
    List<SolutionStar> stars = const [],
    List<String> starConditions = const [],
    List<Achievement> achievements = const [],
  }) async {
    await showPuzzleAnnouncement(
      context,
      scenario: board.lesson.title,
      result: result,
      failureMessage: failureMessage,
      stars: stars,
      starConditions: starConditions,
      achievements: achievements,
    );
    if (mounted && result != null && identical(_board, board)) {
      setState(() => _panelTab = PuzzlePanelTab.puzzle);
    }
  }

  String? _puzzleFailure(GameSave board, {GameSave? previous}) {
    if (board.alarmFailed && previous?.alarmFailed != true) {
      return 'The alarm blocker’s signal no longer meets its target. Undo or reset the room.';
    }
    if (board.opticsAlarmFailed && previous?.opticsAlarmFailed != true) {
      return 'Alarm line interrupted. Undo or reset to try again.';
    }
    if (board.lesson is AssemblyLesson &&
        board.assemblyInstalled &&
        (previous?.assemblyInstalled != true ||
            board.assembly != previous?.assembly)) {
      return 'The fitted assembly missed its targets. Fit another blueprint to try again.';
    }
    return null;
  }

  Future<void> _startTutorial() async {
    setState(() => _startingTutorial = true);
    final fresh = (_progress ?? TutorialProgress.empty).restartTutorial();
    final saved = await _write(fresh);
    if (!mounted) return;
    setState(() {
      _startingTutorial = false;
      _tutorialStartFailed = !saved;
      if (saved) {
        _progress = fresh;
        _title = false;
        _board = null;
        _loadFailed = false;
        _pickerFocus = null;
      }
    });
  }

  Future<void> _openTutorial() async {
    final replay = _progress?.tutorialComplete == true;
    if (_progress?.tutorialStarted == true && !replay) {
      setState(() => _title = false);
      return;
    }
    if (replay || _loadFailed) {
      final choice = await showDialog<_TutorialChoice>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: context.sheet.paper,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: context.sheet.ink, width: 1.6),
          ),
          title: Text(
            replay
                ? context.t('Want to run the tutorial again?')
                : context.t('Replace unreadable save?'),
            style: draftingLettering(16, color: context.sheet.ink, spacing: .4),
          ),
          content: Text(
            replay
                ? context.t(
                    'Start from the first lesson again. Your Endless progress and blueprints will be kept.',
                  )
                : context.t('This replaces the saved progress on this device.'),
            style: draftingLettering(13, color: context.sheet.ink, spacing: .2),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: context.sheet.ink),
              child: Text(context.t('Cancel')),
            ),
            if (replay)
              TextButton(
                onPressed: () => Navigator.pop(context, _TutorialChoice.review),
                child: Text(context.t('View lessons')),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, _TutorialChoice.restart),
              style: TextButton.styleFrom(foregroundColor: context.sheet.stamp),
              child: Text(
                replay ? context.t('Run again') : context.t('Replace save'),
              ),
            ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      if (choice == _TutorialChoice.review) {
        setState(() => _title = false);
        return;
      }
    }
    await _startTutorial();
  }

  void _openEndless() => setState(() {
    _title = false;
    _endless = true;
    if (_tutorialStartFailed) {
      _tutorialStartFailed = false;
      _error = null;
    }
  });

  void _openLesson(TutorialLesson lesson) {
    final progress = _progress!;
    if (!progress.isUnlocked(lesson)) return;
    _openBoard(
      lesson,
      saved: progress.boards[lesson.id],
      replay: progress.isComplete(lesson),
    );
  }

  void _openEndlessLevel(EndlessLevel level) {
    final lesson = level.lesson;
    final progress = _progress ?? TutorialProgress.empty;
    if (lesson == null || !progress.isEndlessUnlocked(level)) return;
    final saved = progress.endlessBoards[lesson.id];
    _openBoard(
      lesson,
      saved: saved,
      replay: saved?.solved == true,
      endlessLevel: level,
    );
  }

  void _openBoard(
    TutorialLesson lesson, {
    GameSave? saved,
    required bool replay,
    EndlessLevel? endlessLevel,
  }) {
    final previous = _progress ?? TutorialProgress(tutorialStarted: false);
    final progress = previous.open(lesson);
    setState(() {
      _progress = progress;
      _endlessFocus = endlessLevel;
      _replaying = replay;
      _showLessonGuide =
          (endlessLevel == null || endlessLevel.role == EndlessRole.intro) &&
          !previous.opened.contains(lesson.id);
      _showOpticalSection =
          lesson is OpticalLesson && lesson.wiredFeeds.isNotEmpty;
      _board = replay ? GameSave(lesson) : saved ?? GameSave(lesson);
      _panelTab = PuzzlePanelTab.puzzle;
      _lessonSession++;
    });
    if (!identical(progress, previous)) unawaited(_write(progress));
  }

  void _startLesson() => setState(() => _showLessonGuide = false);

  void _revealHint(EndlessLevel level, int count) {
    final previous = _progress ?? TutorialProgress.empty;
    final progress = previous.revealHint(level, count);
    if (identical(progress, previous)) return;
    setState(() => _progress = progress);
    unawaited(_write(progress));
  }

  void _openEndlessGroup(EndlessGroup group) => setState(() {
    _endlessGroup = group;
    _endlessFocus = null;
  });

  void _showEndlessGroups() => setState(() {
    _endlessGroup = null;
    _endlessFocus = null;
  });

  void _showPicker() => setState(() {
    final lesson = _board?.lesson;
    _pickerFocus =
        !_endless && (_replaying || practiceLessons.containsKey(lesson))
        ? lesson
        : null;
    _board = null;
  });

  Future<SplitterBlueprint?> _openWorkbench({
    FabricationSocket<SplitterBlueprint>? socket,
    bool insert = false,
  }) => Navigator.of(context).push<SplitterBlueprint>(
    MaterialPageRoute(
      builder: (_) => WorkbenchScreen(
        blueprints: {
          ...?_progress?.blueprints,
          if (insert && _endlessFocus == EndlessLevel.routingDiagonal)
            SplitterBlueprint(SplitterPort.straight, SplitterPort.right45),
        },
        opticalSocket: socket,
        startWithBlueprints: insert,
        assemblies: _progress?.assemblies ?? const {},
        onSaveAssembly: _saveAssembly,
      ),
    ),
  );

  Future<AssemblyBlueprint?> _openWiredWorkbench(
    AssemblyFixture fixture, {
    required bool insert,
  }) => Navigator.of(context).push<AssemblyBlueprint>(
    MaterialPageRoute(
      builder: (context) => WorkbenchScreen(
        blueprints: _progress?.blueprints ?? const {},
        assemblies: _progress?.assemblies ?? const {},
        fixture: fixture,
        startWithBlueprints: insert,
        editingForPuzzle: true,
        assembly: _board?.assembly,
        assemblyInstalled: _board?.assemblyInstalled ?? false,
        onSaveAssembly: _saveAssembly,
        onAssemblyChange: (design, {required installed}) {
          if (installed) Navigator.pop(context, design);
        },
      ),
    ),
  );

  Future<bool> _saveAssembly(AssemblyBlueprint design) =>
      _saveWorkbench((progress) => progress.saveAssembly(design));

  Future<bool> _saveWorkbench(
    TutorialProgress Function(TutorialProgress) change,
  ) async {
    final previous = _progress ?? TutorialProgress(tutorialStarted: false);
    final progress = change(previous);
    if (identical(progress, previous)) return true;
    if (!await _write(progress) || !mounted) return false;
    setState(() => _progress = progress);
    return true;
  }

  PuzzleAdvance? _puzzleAdvance(GameSave board) {
    final level = endlessLevelsByLessonId[board.lesson.id];
    final VoidCallback? openNext;
    final String finishLabel;
    if (level != null) {
      final next = level.role == null
          ? level.group.levels
                .where(
                  (candidate) =>
                      candidate.number > level.number &&
                      candidate.lesson != null,
                )
                .firstOrNull
          : _progress?.nextEndlessLevel(level.group, after: level);
      openNext = next == null ? null : () => _openEndlessLevel(next);
      finishLabel = 'Finish group';
    } else {
      final index = requiredLessons.indexOf(board.lesson);
      if (_replaying || index < 0) return null;
      final next = requiredLessons
          .skip(index + 1)
          .where((lesson) => !_progress!.isComplete(lesson))
          .firstOrNull;
      openNext = next == null ? null : () => _openLesson(next);
      finishLabel = 'Finish tutorial';
    }
    return (
      label: openNext == null ? finishLabel : 'Next',
      icon: openNext == null ? Icons.check : Icons.arrow_forward,
      proceed: () {
        if (_board != board || !board.solved) return;
        (openNext ?? _showPicker)();
      },
    );
  }

  Widget _lessonRoom(GameSave board) {
    final lesson = board.lesson;
    final endlessLevel = endlessLevelsByLessonId[lesson.id];
    final result = endlessLevel == null
        ? null
        : _progress?.resultFor(endlessLevel);
    final par = endlessLevel?.par;
    final brief = PuzzleBrief(
      title: context.t(lesson.title),
      sheet: endlessLevel == null
          ? sheetOfSet(lesson)
          : endlessLevel.group.sheetNumber(endlessLevel),
      objective: context.t(lesson.objective),
      goal: context.t(lesson.goal),
      notes: [for (final note in lesson.notes) context.t(note)],
      hints: [for (final hint in lesson.hints) context.t(hint)],
      hintLevel: _progress?.hintLevels[lesson.id] ?? 0,
      onRevealHint: endlessLevel == null
          ? null
          : (count) => _revealHint(endlessLevel, count),
      par: par == null
          ? null
          : (
              measure: par.measure,
              target: par.target,
              best: result?.bestPar[par.measure],
            ),
      stars: endlessLevel == null
          ? const []
          : (_progress ?? TutorialProgress.empty).starsFor(endlessLevel),
      achievements: [
        for (final achievement in Achievement.values)
          if (endlessLevel != null && achievement.blueprint == endlessLevel)
            (achievement: achievement, earned: achievement.isEarned(_progress)),
      ],
    );
    final failure = board.solved ? null : _puzzleFailure(board);
    final navigation = PuzzleNavigation(
      backLabel: _endless
          ? context.t('Back to puzzles')
          : context.t('Back to tutorial'),
      onBack: _showPicker,
      onOpenSettings: _openSettings,
      advance: _puzzleAdvance(board),
      result: board.solved
          ? PuzzleResult.passed
          : failure != null
          ? PuzzleResult.failed
          : null,
      failureMessage: failure,
      panel: (
        selected: _panelTab,
        select: (tab) => setState(() => _panelTab = tab),
      ),
      onStartLesson: _showLessonGuide ? _startLesson : null,
      circuits: board.opticalBoard != null && board.signal != null
          ? (
              opticalSelected: _showOpticalSection,
              selectOptical: (optical) =>
                  setState(() => _showOpticalSection = optical),
            )
          : null,
    );
    final revealedParts = {
      for (final revealed
          in _progress?.openedLessons ?? const <TutorialLesson>[])
        ...switch (revealed) {
          OpticalLesson(:final board, :final wiredBoard) => {
            ...opticalGuideParts(board),
            if (wiredBoard != null) ...signalGuideParts(wiredBoard),
          },
          WiredLesson(:final board) => signalGuideParts(board),
          AssemblyLesson() => workbenchGuideParts,
        },
    };
    switch (lesson) {
      case AssemblyLesson():
        return WorkbenchScreen(
          key: ValueKey(_lessonSession),
          blueprints: _progress?.blueprints ?? const {},
          assemblies: _progress?.assemblies ?? const {},
          onSaveAssembly: _saveAssembly,
          fixture: lesson.fixture,
          assembly: board.assembly,
          assemblyInstalled: board.assemblyInstalled,
          brief: brief,
          onAssemblyChange: (design, {required installed}) => _changed(
            GameSave(lesson, assembly: design, assemblyInstalled: installed),
          ),
          onBack: _showPicker,
          advance: navigation.advance,
          result: navigation.result,
          failureMessage: navigation.failureMessage,
        );
      case OpticalLesson():
        final signal = board.signal;
        final optical = OpticalRoom(
          level: lesson.board,
          layout: board.layout,
          brief: brief,
          navigation: navigation,
          revealedParts: revealedParts,
          openWorkbench:
              lesson.board.initial.any(
                (optic) => optic.fabricationSocket != null,
              )
              ? (socket, {required insert}) =>
                    _openWorkbench(socket: socket, insert: insert)
              : null,
          otherSectionSolved: signal?.solved ?? true,
          otherSectionParts: signal == null
              ? const {}
              : signalGuideParts(signal.board),
          onChange: (layout) => _changed(
            signal == null
                ? GameSave(lesson, layout: layout)
                : GameSave.fromSignal(lesson, _board!.signal!, layout: layout),
          ),
        );
        if (signal == null) {
          return KeyedSubtree(key: ValueKey(_lessonSession), child: optical);
        }
        return IndexedStack(
          key: ValueKey(_lessonSession),
          index: _showOpticalSection ? 1 : 0,
          sizing: StackFit.expand,
          children: [
            SignalRoom(
              boardState: signal,
              brief: brief,
              navigation: navigation,
              revealedParts: revealedParts,
              otherSectionSolved: board.opticsSolved,
              otherSectionParts: opticalGuideParts(lesson.board),
              onChange: (state) => _changed(
                GameSave.fromSignal(lesson, state, layout: _board!.layout),
              ),
            ),
            optical,
          ],
        );
      case WiredLesson():
        final fixture = lesson.board.fabrication;
        return SignalRoom(
          key: ValueKey(_lessonSession),
          boardState: board.signal!,
          brief: brief,
          navigation: navigation,
          revealedParts: revealedParts,
          openAssembly: fixture == null
              ? null
              : ({required insert}) =>
                    _openWiredWorkbench(fixture, insert: insert),
          onChange: (state) => _changed(GameSave.fromSignal(lesson, state)),
        );
    }
  }

  void _openSettings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(onResetProgress: _resetProgress),
    ),
  );

  Future<bool> _resetProgress() async {
    final fresh = TutorialProgress.empty;
    try {
      await widget.store.write(fresh);
    } catch (_) {
      return false;
    }
    if (!mounted) return false;
    setState(() {
      _progress = fresh;
      _board = null;
      _title = true;
      _endless = false;
      _endlessGroup = null;
      _endlessFocus = null;
      _pickerFocus = null;
      _loadFailed = false;
      _tutorialStartFailed = false;
      _error = null;
    });
    return true;
  }

  void _retry() {
    if (_tutorialStartFailed) {
      unawaited(_startTutorial());
    } else if (_loadFailed) {
      unawaited(_load());
    } else if (_progress case final progress?) {
      unawaited(_write(progress));
    }
  }

  void _openTitle() => setState(() {
    _title = true;
    _endless = false;
    _endlessGroup = null;
    _endlessFocus = null;
    _pickerFocus = null;
  });

  @override
  Widget build(BuildContext context) {
    final console = _console(context);
    if (!widget.audioEnabled) return console;
    return GameAudio(
      onBoard: widget.settingsLoaded && !_title && _board != null,
      settings: SheetLook.of(context).audio,
      child: console,
    );
  }

  Widget _console(BuildContext context) {
    final board = _board;
    final group = _endlessGroup;
    final safeArea = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: _title && !_startingTutorial,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_title && !_startingTutorial) {
          if (board != null) {
            if (_showLessonGuide) {
              _startLesson();
            } else {
              _showPicker();
            }
          } else if (group != null) {
            _showEndlessGroups();
          } else {
            _openTitle();
          }
        }
      },
      child: Stack(
        children: [
          AbsorbPointer(
            absorbing: _startingTutorial,
            child: _title
                ? _titleConsole()
                : board != null
                ? _lessonRoom(board)
                : _endless
                ? group == null
                      ? EndlessGroups(
                          onBack: _openTitle,
                          onOpen: _openEndlessGroup,
                        )
                      : EndlessPicker(
                          group: group,
                          onBack: _showEndlessGroups,
                          onOpen: _openEndlessLevel,
                          progress: _progress,
                          focus: _endlessFocus,
                        )
                : TutorialPicker(
                    progress: _progress!,
                    onBack: _openTitle,
                    onOpen: _openLesson,
                    focusLesson: _pickerFocus,
                  ),
          ),
          if (_error != null)
            Positioned(
              left: safeArea.left + 12,
              right: safeArea.right + 12,
              top: safeArea.top + 4,
              child: Material(
                color: context.sheet.paper,
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 4, 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t(_error!),
                          style: draftingLettering(
                            12,
                            color: context.sheet.stamp,
                            spacing: .2,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _startingTutorial || _loading
                            ? null
                            : _retry,
                        child: Text(context.t('Retry')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_startingTutorial)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  Widget _titleConsole() => DraftingScaffold(
    child: DraftingSheet(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Expanded(flex: 6, child: _TitleViewport(height: 250)),
                const SizedBox(width: 32),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _titleHeading(),
                      const SizedBox(height: 22),
                      _titleMenu(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _titleHeading() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'DARK PORT',
        style: draftingLettering(40, spacing: 6, weight: FontWeight.w400),
      ),
      const SizedBox(height: 8),
      Text(
        context.t('PUZZLES IN LIGHT AND SIGNAL'),
        style: draftingLettering(13, color: context.sheet.faint, spacing: 1.5),
      ),
    ],
  );

  Widget _titleMenu() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_loading)
        Padding(
          padding: const EdgeInsets.all(20),
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: context.sheet.ink,
          ),
        )
      else ...[
        _action(context.t('Play'), _loadFailed ? null : _openEndless),
        _action(context.t('Tutorial'), _openTutorial),
        if (!_loadFailed) ...[
          _action(
            context.t('Achievements'),
            () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AchievementsScreen(progress: _progress),
              ),
            ),
          ),
          _action(context.t('Workbench'), () => unawaited(_openWorkbench())),
        ],
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 4,
        children: [
          TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              backgroundColor: context.sheet.paper,
              showDragHandle: true,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: context.sheet.ink, width: 1.2),
              ),
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DARK PORT',
                        style: draftingLettering(
                          22,
                          color: context.sheet.ink,
                          spacing: 4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.t(
                          'Route light and wired signals through puzzles and hands-on lessons.',
                        ),
                        style: draftingLettering(
                          14,
                          color: context.sheet.ink,
                          spacing: .2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.t('Your progress is saved on this device.'),
                        style: draftingLettering(
                          12,
                          color: context.sheet.faint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            child: Text(
              context.t('About'),
              style: draftingLettering(
                14,
                color: context.sheet.ink,
                spacing: .6,
              ),
            ),
          ),
          TextButton(
            onPressed: _loading ? null : _openSettings,
            child: Text(
              context.t('Settings'),
              style: draftingLettering(
                14,
                color: context.sheet.ink,
                spacing: .6,
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _action(String label, VoidCallback? onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        iconAlignment: IconAlignment.end,
        style: OutlinedButton.styleFrom(
          foregroundColor: context.sheet.ink,
          side: BorderSide(color: context.sheet.ink, width: .9),
          shape: const RoundedRectangleBorder(),
          minimumSize: const Size(44, 48),
          alignment: Alignment.centerLeft,
        ),
        icon: const Icon(Icons.arrow_forward, size: 16),
        label: Text(
          label,
          style: draftingLettering(16, spacing: .6, weight: FontWeight.w600),
        ),
      ),
    ),
  );
}

/// The cover figure: First reflection as a solved drawing.
class _TitleViewport extends StatelessWidget {
  const _TitleViewport({required this.height});

  final double height;

  static final _layout = [
    reflectionLesson.initial.first,
    reflectionLesson.initial.last.at(const FloorPoint(1.05, -.27)).rotate(),
  ];
  static final _trace = traceOptics(reflectionLesson, _layout);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: LayoutBuilder(
                builder: (context, constraints) => OpticalDeck(
                  geometry: OpticalDeckGeometry(
                    reflectionLesson,
                    constraints.biggest,
                  ),
                  layout: _layout,
                  trace: _trace,
                  held: null,
                  dropSpot: null,
                  validDrop: false,
                  opened: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.t('FIG. 1  FIRST REFLECTION'),
            style: draftingLettering(
              11,
              color: context.sheet.faint,
              spacing: 1.6,
            ),
          ),
        ],
      ),
    ),
  );
}
