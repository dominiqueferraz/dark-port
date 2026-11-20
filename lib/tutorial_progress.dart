import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'assembly.dart';
import 'endless_levels.dart';
import 'game_save.dart';
import 'groups/light_group.dart';
import 'optical_bay.dart';
import 'splitter_blueprint.dart';
import 'tutorial.dart';

typedef EndlessResult = ({
  int revision,
  Set<String> stars,
  bool fourCableRecord,
  Map<ParMeasure, int> bestPar,
});

class TutorialProgress {
  TutorialProgress({
    Set<String> completed = const {},
    Map<String, GameSave> boards = const {},
    this.tutorialStarted = true,
    Map<String, GameSave> endlessBoards = const {},
    Map<String, EndlessResult> endlessResults = const {},
    Map<String, int> hintLevels = const {},
    Set<String> opened = const {},
    Set<SplitterBlueprint> blueprints = const {},
    Set<AssemblyBlueprint> assemblies = const {},
  }) : completed = Set.unmodifiable(completed),
       boards = Map.unmodifiable(boards),
       endlessBoards = Map.unmodifiable(endlessBoards),
       endlessResults = Map.unmodifiable(endlessResults),
       hintLevels = Map.unmodifiable(hintLevels),
       blueprints = Set.unmodifiable(blueprints),
       assemblies = Set.unmodifiable(assemblies),
       opened = Set.unmodifiable({
         ...opened,
         ...completed,
         ...boards.keys,
         ...endlessBoards.keys,
         ...endlessResults.keys,
       });

  static const saveVersion = 14;
  static final empty = TutorialProgress(tutorialStarted: false);

  final Set<String> completed;
  final Map<String, GameSave> boards;
  final bool tutorialStarted;
  final Map<String, GameSave> endlessBoards;
  final Map<String, EndlessResult> endlessResults;
  final Map<String, int> hintLevels;
  final Set<String> opened;
  final Set<SplitterBlueprint> blueprints;
  final Set<AssemblyBlueprint> assemblies;

  static TutorialLesson? _lessonFor(String id) =>
      lessonsById[id] ?? endlessLevelsByLessonId[id]?.lesson;

  Iterable<TutorialLesson> get openedLessons => opened.map(_lessonFor).nonNulls;

  TutorialProgress open(TutorialLesson lesson) {
    if (opened.contains(lesson.id) || _lessonFor(lesson.id) != lesson) {
      return this;
    }
    if (lessonsById.containsKey(lesson.id) && !isUnlocked(lesson)) return this;
    final slot = endlessLevelsByLessonId[lesson.id];
    if (slot?.role != null && !isEndlessUnlocked(slot!)) return this;
    return TutorialProgress(
      completed: completed,
      boards: boards,
      tutorialStarted: tutorialStarted,
      endlessBoards: endlessBoards,
      endlessResults: endlessResults,
      hintLevels: hintLevels,
      opened: {...opened, lesson.id},
      blueprints: blueprints,
      assemblies: assemblies,
    );
  }

  TutorialProgress saveBlueprint(SplitterBlueprint blueprint) {
    if (blueprints.contains(blueprint)) return this;
    return _saveLibrary(
      blueprints: {...blueprints, blueprint},
      assemblies: assemblies,
    );
  }

  TutorialProgress saveAssembly(AssemblyBlueprint design) {
    if (assemblies.contains(design)) return this;
    return _saveLibrary(
      blueprints: blueprints,
      assemblies: {...assemblies, design},
    );
  }

  TutorialProgress _saveLibrary({
    required Set<SplitterBlueprint> blueprints,
    required Set<AssemblyBlueprint> assemblies,
  }) {
    return TutorialProgress(
      completed: completed,
      boards: boards,
      tutorialStarted: tutorialStarted,
      endlessBoards: endlessBoards,
      endlessResults: endlessResults,
      hintLevels: hintLevels,
      opened: opened,
      blueprints: blueprints,
      assemblies: assemblies,
    );
  }

  EndlessResult? resultFor(EndlessLevel level) =>
      endlessResults[level.lesson?.id];

  List<SolutionStar> starsFor(EndlessLevel level) {
    final result = resultFor(level);
    final par = level.par;
    final best = par == null ? null : result?.bestPar[par.measure];
    return [
      (
        kind: SolutionStarKind.completion,
        condition: EndlessLevel.completionStarCondition,
        earned: isEndlessComplete(level),
      ),
      if (par != null)
        (
          kind: SolutionStarKind.par,
          condition: EndlessLevel.parStarCondition,
          earned: best != null && best <= par.target,
        ),
      for (final MapEntry(:key, :value) in level.bonusStarConditions.entries)
        (
          kind: SolutionStarKind.bonusRoute,
          condition: value,
          earned: result?.stars.contains(key) == true,
        ),
    ];
  }

  String? _starFor(EndlessLevel level, GameSave board) {
    if (board.lesson != level.lesson || !board.solved) return null;
    if (level.classifyOpticalSolution case final classify?) {
      final trace = board.opticalTrace;
      return trace == null ? null : classify(trace);
    }
    if (board.signal case final signal?) return level.solutionFor(signal);
    return level.solutionIds.singleOrNull;
  }

  bool get tutorialComplete => requiredLessons.every(isComplete);

  TutorialProgress restartTutorial() => TutorialProgress(
    endlessBoards: endlessBoards,
    endlessResults: endlessResults,
    hintLevels: hintLevels,
    opened: opened.where(endlessLevelsByLessonId.containsKey).toSet(),
    blueprints: blueprints,
    assemblies: assemblies,
  );

  bool isEndlessComplete(EndlessLevel level) =>
      endlessBoards[level.lesson?.id]?.solved == true;

  EndlessLevel? nextEndlessLevel(EndlessGroup group, {EndlessLevel? after}) =>
      group.levels
          .where(
            (level) =>
                level.parent == null &&
                (after == null || level.number > after.number) &&
                !isEndlessComplete(level) &&
                (level.role == null || _sectionAllows(level)),
          )
          .firstOrNull;

  bool isEndlessUnlocked(EndlessLevel level) {
    final lesson = level.lesson;
    if (lesson == null || endlessLevelsByLessonId[lesson.id] != level) {
      return false;
    }
    if (isEndlessComplete(level)) return true;
    return level.role == null
        ? level == nextEndlessLevel(level.group)
        : _sectionAllows(level);
  }

  bool _sectionAllows(EndlessLevel level) {
    if (level.parent case final parent?) return isEndlessComplete(parent);
    final main = level.group.levels.where((slot) => slot.parent == null);
    if (level.role == EndlessRole.capstone) {
      return _requiredBoardsSolved(main.where((slot) => slot != level), 2);
    }
    final previous = main
        .takeWhile((slot) => slot.section != level.section)
        .lastOrNull
        ?.section;
    if (previous != null &&
        !_requiredBoardsSolved(
          main.where((slot) => slot.section == previous),
          1,
        )) {
      return false;
    }
    if (level.role == EndlessRole.intro) return true;

    final peers = main.where(
      (slot) => slot.section == level.section && slot != level,
    );
    final intro = peers.where((slot) => slot.role == EndlessRole.intro);
    if (!intro.every(isEndlessComplete)) return false;
    final tests = peers.where((slot) => slot.role == EndlessRole.test);
    return switch (level.role) {
      EndlessRole.test => true,
      EndlessRole.twist => tests.isEmpty || tests.any(isEndlessComplete),
      EndlessRole.review =>
        peers.where((slot) => !isEndlessComplete(slot)).length <= 1,
      _ => false,
    };
  }

  bool _requiredBoardsSolved(
    Iterable<EndlessLevel> levels,
    int allowedUnsolved,
  ) {
    final pending = levels.where((slot) => !isEndlessComplete(slot));
    return pending.length <= allowedUnsolved &&
        pending.every(
          (slot) =>
              slot.role != EndlessRole.intro && slot.role != EndlessRole.twist,
        );
  }

  bool isComplete(TutorialLesson lesson) =>
      isUnlocked(lesson) && completed.contains(lesson.id);

  bool isUnlocked(TutorialLesson lesson) {
    final prerequisite = practiceLessons[lesson];
    if (prerequisite != null) return isComplete(prerequisite);
    for (final required in requiredLessons) {
      if (required == lesson) return true;
      if (!completed.contains(required.id)) return false;
    }
    return false;
  }

  TutorialProgress record(GameSave board) {
    if (!isUnlocked(board.lesson)) return this;
    return TutorialProgress(
      completed: {...completed, if (board.solved) board.lesson.id},
      boards: {...boards, board.lesson.id: board},
      endlessBoards: endlessBoards,
      endlessResults: endlessResults,
      hintLevels: hintLevels,
      opened: opened,
      blueprints: blueprints,
      assemblies: assemblies,
    );
  }

  TutorialProgress revealHint(EndlessLevel slot, int count) {
    final lesson = slot.lesson;
    if (lesson == null ||
        !isEndlessUnlocked(slot) ||
        count > lesson.hints.length ||
        count <= (hintLevels[lesson.id] ?? 0)) {
      return this;
    }
    return TutorialProgress(
      completed: completed,
      boards: boards,
      tutorialStarted: tutorialStarted,
      endlessBoards: endlessBoards,
      endlessResults: endlessResults,
      hintLevels: {...hintLevels, lesson.id: count},
      opened: opened,
      blueprints: blueprints,
      assemblies: assemblies,
    );
  }

  TutorialProgress recordEndless(GameSave board) {
    final id = board.lesson.id;
    final level = endlessLevelsByLessonId[id];
    if (level == null || level.lesson != board.lesson) return this;
    if (level.role != null && !isEndlessUnlocked(level)) return this;
    final saved = endlessBoards[id];
    final previous = resultFor(level);
    final star = _starFor(level, board);
    final record =
        level.isNightLights && star == 'balanced' && board.links.length == 4;
    final par = level.par;
    final bestPar = previous?.bestPar ?? const <ParMeasure, int>{};
    final score = par != null && board.solved
        ? board.parValue(par.measure)
        : null;
    final previousBest = par == null ? null : bestPar[par.measure];
    final improvement =
        score != null && (previousBest == null || score < previousBest)
        ? score
        : null;
    final newCredit =
        improvement != null ||
        (star != null &&
            (previous?.stars.contains(star) != true ||
                (record && previous?.fourCableRecord != true)));
    final fittedAssembly =
        board.assemblyInstalled &&
        board.solved &&
        (saved?.assemblyInstalled != true || saved?.assembly != board.assembly);
    final updateBoard = saved?.solved != true || fittedAssembly;
    if (!updateBoard && !newCredit) return this;
    return TutorialProgress(
      completed: completed,
      boards: boards,
      tutorialStarted: tutorialStarted,
      endlessBoards: {...endlessBoards, if (updateBoard) id: board},
      opened: opened,
      blueprints: blueprints,
      assemblies: assemblies,
      hintLevels: hintLevels,
      endlessResults: {
        ...endlessResults,
        if (newCredit)
          id: (
            revision: level.fixtureRevision,
            stars: Set<String>.unmodifiable({...?previous?.stars, ?star}),
            fourCableRecord: record || previous?.fourCableRecord == true,
            bestPar: Map.unmodifiable({
              ...bestPar,
              if (par != null) par.measure: ?improvement,
            }),
          ),
      },
    );
  }

  Map<String, Object> toJson() => {
    'version': saveVersion,
    'completed': completed.toList(),
    'boards': boards.values.map((board) => board.toJson()).toList(),
    if (opened.isNotEmpty) 'opened': opened.toList(),
    if (hintLevels.isNotEmpty) 'hintLevels': hintLevels,
    if (blueprints.isNotEmpty)
      'blueprints': blueprints.map((blueprint) => blueprint.toJson()).toList(),
    if (assemblies.isNotEmpty)
      'assemblies': assemblies.map((design) => design.toJson()).toList(),
    if (!tutorialStarted) 'tutorialStarted': false,
    if (endlessBoards.isNotEmpty)
      'endlessBoards': endlessBoards.values
          .map((board) => board.toJson())
          .toList(),
    if (endlessResults.isNotEmpty)
      'endlessResults': {
        for (final MapEntry(:key, :value) in endlessResults.entries)
          key: {
            'revision': value.revision,
            'stars': value.stars.toList(),
            if (value.fourCableRecord) 'fourCableRecord': true,
            if (value.bestPar.isNotEmpty)
              'bestPar': {
                for (final score in value.bestPar.entries)
                  score.key.name: score.value,
              },
          },
      },
  };

  factory TutorialProgress.fromJson(Map<String, dynamic> json) {
    if (json['version'] != saveVersion) {
      throw const FormatException('Unsupported progress version.');
    }
    final completed = json['completed'];
    final rows = json['boards'];
    if (completed is! List || rows is! List) {
      throw const FormatException('Invalid tutorial progress.');
    }
    final ids = <String>{};
    for (final id in completed) {
      if (id is! String || !lessonsById.containsKey(id) || !ids.add(id)) {
        throw const FormatException('Invalid completed lesson.');
      }
    }
    final boards = _readBoards(rows, lessonsById.containsKey);
    final endless = _readBoards(
      json['endlessBoards'] ?? const [],
      endlessLevelsByLessonId.containsKey,
    );
    final results = json['endlessResults'] ?? const {};
    _restoreCenteredLightSplit(endless, results);
    final started = json['tutorialStarted'];
    final openedRows = json['opened'] ?? const [];
    if (openedRows is! List) {
      throw const FormatException('Invalid opened puzzles.');
    }
    final opened = <String>{};
    for (final id in openedRows) {
      if (id is! String || _lessonFor(id) == null || !opened.add(id)) {
        throw const FormatException('Invalid opened puzzle.');
      }
    }
    if ((started != null && started is! bool) ||
        (started == false && (ids.isNotEmpty || boards.isNotEmpty))) {
      throw const FormatException('Invalid tutorial state.');
    }
    return TutorialProgress(
      completed: ids,
      boards: boards,
      tutorialStarted: started != false,
      opened: opened,
      endlessBoards: endless,
      hintLevels: _readHintLevels(json['hintLevels'] ?? const {}),
      blueprints: _readBlueprints(json['blueprints'] ?? const []),
      assemblies: _readAssemblies(json['assemblies'] ?? const []),
      endlessResults: _readEndlessResults(results, endless),
    );
  }

  static void _restoreCenteredLightSplit(
    Map<String, GameSave> boards,
    Object results,
  ) {
    final lesson = lightOneMirrorOneSplitter.lesson!;
    if (results is! Map || !results.containsKey(lesson.id)) return;
    // Preserve credit for the previous winning placement after centering the beam.
    if (boards[lesson.id]?.layout case [final splitter, final mirror]
        when splitter.position == const FloorPoint(3.5, 4.5) &&
            mirror.position == const FloorPoint(8.5, 3.5) &&
            !splitter.turned &&
            !mirror.turned) {
      boards[lesson.id] = GameSave(
        lesson,
        layout: [splitter.at(const FloorPoint(3, 4)), mirror],
      );
    }
  }

  static Set<SplitterBlueprint> _readBlueprints(Object data) {
    if (data is! List) {
      throw const FormatException('Invalid Workbench library.');
    }
    return data.map(SplitterBlueprint.fromJson).toSet();
  }

  static Set<AssemblyBlueprint> _readAssemblies(Object data) {
    if (data is! List) throw const FormatException('Invalid assembly library.');
    return data.map(AssemblyBlueprint.fromJson).toSet();
  }

  static Map<String, int> _readHintLevels(Object data) {
    if (data is! Map) throw const FormatException('Invalid hint levels.');
    final levels = <String, int>{};
    for (final MapEntry(:key, :value) in data.entries) {
      final hints = endlessLevelsByLessonId[key]?.lesson?.hints;
      if (key is! String ||
          value is! int ||
          value < 1 ||
          hints == null ||
          value > hints.length) {
        throw const FormatException('Invalid hint level.');
      }
      levels[key] = value;
    }
    return levels;
  }

  static Map<String, EndlessResult> _readEndlessResults(
    Object data,
    Map<String, GameSave> boards,
  ) {
    if (data is! Map) throw const FormatException('Invalid Endless results.');
    final results = <String, EndlessResult>{};
    for (final entry in data.entries) {
      final id = entry.key;
      final level = endlessLevelsByLessonId[id];
      if (id is! String || level == null || boards[id]?.solved != true) {
        throw const FormatException('Unknown completed Endless board.');
      }
      final result = entry.value;
      if (result case {'revision': final int revision, 'stars': final List ids}
          when revision == level.fixtureRevision) {
        final stars = <String>{};
        for (final star in ids) {
          if (star is! String ||
              !level.solutionIds.contains(star) ||
              !stars.add(star)) {
            throw const FormatException('Invalid Solution Star.');
          }
        }
        final record = result['fourCableRecord'];
        final par = level.par;
        final rawPar = result['bestPar'];
        final bestPar = <ParMeasure, int>{};
        if (rawPar != null) {
          if (rawPar is! Map ||
              par == null ||
              rawPar.length != 1 ||
              rawPar[par.measure.name] is! int ||
              (rawPar[par.measure.name] as int) < 0) {
            throw const FormatException('Invalid par score.');
          }
          bestPar[par.measure] = rawPar[par.measure.name] as int;
        }
        if ((stars.isEmpty && bestPar.isEmpty) ||
            (record != null && record != true) ||
            (record == true &&
                (!level.isNightLights || !stars.contains('balanced')))) {
          throw const FormatException('Invalid Endless result.');
        }
        results[id] = (
          revision: level.fixtureRevision,
          stars: Set.unmodifiable(stars),
          fourCableRecord: record == true,
          bestPar: Map.unmodifiable(bestPar),
        );
      } else {
        throw const FormatException('Invalid Endless fixture revision.');
      }
    }
    return results;
  }

  static Map<String, GameSave> _readBoards(
    Object? rows,
    bool Function(String) registered,
  ) {
    if (rows is! List) throw const FormatException('Invalid saved boards.');
    final boards = <String, GameSave>{};
    for (final row in rows) {
      if (row is! Map<String, dynamic> ||
          row['board'] is! String ||
          !registered(row['board'] as String)) {
        throw const FormatException('Invalid saved board.');
      }
      final board = GameSave.fromJson(row);
      if (boards.containsKey(board.lesson.id)) {
        throw const FormatException('Duplicate board.');
      }
      boards[board.lesson.id] = board;
    }
    return boards;
  }
}

class GameStore {
  GameStore({Future<File> Function()? locate}) : _locate = locate ?? _saveFile;

  final Future<File> Function() _locate;
  Future<void> _pending = Future.value();

  static Future<File> _saveFile() async {
    final directory = await getApplicationSupportDirectory();
    return File(
      '${directory.path}/journey-v${TutorialProgress.saveVersion}.json',
    );
  }

  Future<TutorialProgress?> load() async {
    await _pending;
    final file = await _locate();
    if (!await file.exists()) return null;
    return TutorialProgress.fromJson(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  }

  Future<void> write(TutorialProgress save) {
    final encoded = jsonEncode(save.toJson());
    final operation = _pending.then((_) async {
      final file = await _locate();
      await file.parent.create(recursive: true);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(encoded, flush: true);
      await temporary.rename(file.path);
    });
    // A failed write is returned to its caller. Later saves can still retry.
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}
