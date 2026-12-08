/// All question kinds the game supports.
///
/// Strings in options/cells/stimulus may be "glyph tokens" (see
/// widgets/glyph.dart), e.g. `sil:🐘` (black silhouette) or `clock:4:0`.
sealed class Question {
  const Question({required this.prompt, this.explain, this.speech});

  /// Instruction shown at the top.
  final String prompt;

  /// Optional explanation shown in the feedback panel.
  final String? explain;

  /// What is read aloud. Defaults to [prompt]. Lets "listen & tap" games
  /// show a neutral prompt while saying the target word.
  final String? speech;

  /// Text of the correct answer for the feedback panel (null if not useful).
  String? get answerText;

  /// Used to avoid duplicate questions inside one lesson.
  String get key;
}

/// Multiple choice: pick one option. `grid` shows big picture tiles.
class ChoiceQuestion extends Question {
  const ChoiceQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    this.stimulus,
    required this.options,
    required this.answer,
    this.grid = false,
  });

  final String? stimulus;
  final List<String> options;
  final int answer;
  final bool grid;

  @override
  String get answerText => options[answer];

  @override
  String get key => 'c|$prompt|$stimulus|${([...options]..sort()).join(',')}';
}

/// Word-bank: tap/drag tokens into the right order.
class ArrangeQuestion extends Question {
  const ArrangeQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    this.stimulus,
    required this.answer,
    this.distractors = const [],
    this.separator = ' ',
  });

  final String? stimulus;
  final List<String> answer;
  final List<String> distractors;
  final String separator;

  @override
  String get answerText => answer.join(separator);

  @override
  String get key => 'a|$prompt|$stimulus|${answer.join(',')}';
}

/// Drag the right token into the blank. `inline` glues the blank to the
/// text around it (for letters inside a word).
class FillBlankQuestion extends Question {
  const FillBlankQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    this.stimulus,
    required this.before,
    required this.after,
    required this.options,
    required this.answer,
    this.inline = false,
  });

  final String? stimulus;
  final String before;
  final String after;
  final List<String> options;
  final int answer;
  final bool inline;

  @override
  String get answerText {
    if (inline) return '$before${options[answer]}$after';
    final a = after.trim();
    final glue = a.isEmpty || RegExp(r'^[.,!?;:]').hasMatch(a) ? '' : ' ';
    final b = before.trim();
    return '${b.isEmpty ? '' : '$b '}${options[answer]}$glue$a';
  }

  @override
  String get key => 'f|$prompt|$before|$after|$stimulus';
}

/// Match pairs between two columns.
class MatchQuestion extends Question {
  const MatchQuestion({required super.prompt, super.explain, super.speech, required this.pairs});

  final List<(String, String)> pairs;

  @override
  String? get answerText => null;

  @override
  String get key => 'm|$prompt|${([...pairs.map((p) => p.$1)]..sort()).join(',')}';
}

/// Drag each item into one of 2–3 groups.
class SortQuestion extends Question {
  const SortQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.groups,
    required this.items,
  });

  final List<String> groups;
  final List<List<String>> items;

  @override
  String get answerText => [
        for (var g = 0; g < groups.length; g++) '${groups[g]}: ${items[g].join(', ')}',
      ].join('\n');

  @override
  String get key => 's|${groups.join('/')}|${items.map((l) => ([...l]..sort()).join(',')).join('|')}';
}

/// Tap cells on a grid: find all hidden targets, spot differences, colour
/// a pixel picture, or (with [anyOne]) tap the single wrong item.
class SelectQuestion extends Question {
  const SelectQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    this.stimulus,
    required this.cols,
    required this.cells,
    required this.targets,
    this.reference,
    this.anyOne = false,
    this.reveal = false,
    this.chips = false,
  });

  final String? stimulus;
  final int cols;
  final List<String> cells;
  final Set<int> targets;

  /// Optional picture shown above for "spot the difference".
  final List<String>? reference;

  /// Exactly one tap; correct if it is any of [targets].
  final bool anyOne;

  /// Selected cells get painted (pixel art / colour by number).
  final bool reveal;

  /// Show cells as word chips in a wrap instead of a grid.
  final bool chips;

  @override
  String? get answerText => anyOne
      ? targets.map((i) => cells[i]).join(' / ')
      : null;

  @override
  String get key => 'sel|$prompt|${cells.join(',')}';
}

/// Tap labelled dots in order (dot-to-dot). Lines are drawn as you go.
class TapOrderQuestion extends Question {
  const TapOrderQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.labels,
    required this.points,
    this.closed = true,
    this.picture,
  });

  final List<String> labels;

  /// Positions in 0..1 space, in the correct order.
  final List<(double, double)> points;
  final bool closed;

  /// Emoji shown when the drawing is finished.
  final String? picture;

  @override
  String? get answerText => null;

  @override
  String get key => 'tap|$prompt|${labels.join(',')}|$picture';
}

enum PathRule { open, sequence, greater }

/// Grid maze: tap neighbouring cells to lead the walker to the goal.
class PathQuestion extends Question {
  const PathQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.rows,
    required this.cols,
    required this.cells,
    required this.start,
    required this.goal,
    required this.rule,
    this.sequence = const [],
    this.threshold = 0,
    this.walker = '🐰',
    this.goalIcon = '🥕',
    this.wall = '🌳',
  });

  final int rows;
  final int cols;

  /// Cell content. For [PathRule.open] the [wall] string marks blocked cells.
  final List<String> cells;
  final int start;
  final int goal;
  final PathRule rule;
  final List<String> sequence;
  final int threshold;
  final String walker;
  final String goalIcon;
  final String wall;

  bool allowed(int cell, int step) {
    if (cell == goal) return true;
    switch (rule) {
      case PathRule.open:
        return cells[cell] != wall;
      case PathRule.greater:
        return (int.tryParse(cells[cell]) ?? 0) > threshold;
      case PathRule.sequence:
        return cells[cell] == sequence[(step - 1) % sequence.length];
    }
  }

  @override
  String? get answerText => null;

  @override
  String get key => 'path|$prompt|${cells.join(',')}';
}

/// Several friends, each to its own goal, on one grid: drag a line from each
/// friend to its goal. Lines may not cross, share a square or go through a
/// wall ([wall] cells).
class MultiPathQuestion extends Question {
  const MultiPathQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.rows,
    required this.cols,
    required this.walls,
    required this.pairs,
    this.solution = const [],
    this.wall = '🌳',
  });

  final int rows;
  final int cols;
  final Set<int> walls;

  /// (start cell, goal cell, walker, goal icon) for each friend.
  final List<(int, int, String, String)> pairs;

  /// One way to solve it (made with the puzzle; used by tests).
  final List<List<int>> solution;
  final String wall;

  @override
  String? get answerText => null;

  @override
  String get key => 'multipath|$rows|${pairs.map((p) => '${p.$1}-${p.$2}').join(',')}|${(walls.toList()..sort()).join(',')}';
}

/// Latin-square / sudoku: fill every empty cell so no row or column repeats.
class GridFillQuestion extends Question {
  const GridFillQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.n,
    required this.symbols,
    required this.given,
  });

  final int n;
  final List<String> symbols;
  final List<String?> given;

  @override
  String? get answerText => null;

  @override
  String get key => 'grid|${given.join(',')}';
}

/// Flip cards two at a time to find pairs.
class MemoryQuestion extends Question {
  const MemoryQuestion({required super.prompt, super.explain, super.speech, required this.pairs});

  final List<(String, String)> pairs;

  @override
  String? get answerText => null;

  @override
  String get key => 'mem|${pairs.map((p) => p.$1).join(',')}';
}

class Plate {
  const Plate({required this.label, required this.target, this.start = 0, this.editable = true});
  final String label;
  final int target;
  final int start;
  final bool editable;
}

/// Add/remove items on plates until each has the right amount.
class CounterQuestion extends Question {
  const CounterQuestion({
    required super.prompt,
    super.explain,
    super.speech,
    required this.item,
    required this.plates,
    this.pool,
  });

  final String item;
  final List<Plate> plates;

  /// Limited supply to share out (null = unlimited).
  final int? pool;

  @override
  String? get answerText => null;

  @override
  String get key => 'cnt|$prompt|$item|${plates.map((p) => '${p.start}/${p.target}').join(',')}';
}
