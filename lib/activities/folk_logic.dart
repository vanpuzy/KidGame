import 'dart:math';

// ===================================================================== Ô ăn quan

/// Ô ăn quan on one board, for two players (0 = bottom row, 1 = top row).
///
/// Cells, going round the board (+1 = "clockwise" on screen):
///   0..4   player 0's cells, bottom row, left to right
///   5      the right "quan" cell
///   6..10  player 1's cells, top row, right to left
///   11     the left "quan" cell
///
/// Rules used (the common Northern ones, kept simple for children):
/// * every small cell starts with 5 seeds, each quan cell with one big seed
///   (worth [quanValue]);
/// * a player takes all seeds of a non-empty cell on their side and sows
///   them one by one in the chosen direction;
/// * after the last seed: if the next cell is a small cell with seeds, take
///   them and keep sowing; if it is a quan cell, the turn ends; if it is
///   empty and the one after has seeds, capture those, and keep capturing
///   while "empty, full" repeats; two empty cells end the turn;
/// * a player with no seeds on their side at the start of their turn puts
///   one seed from their winnings in each of their cells (game over if
///   they cannot);
/// * the game ends when both quan cells are empty; seeds left on each side
///   go to that side's player.
class OAnQuan {
  OAnQuan() {
    for (var i = 0; i < 12; i++) {
      seeds[i] = isQuan(i) ? 0 : 5;
    }
    big[5] = big[11] = true;
  }

  OAnQuan.copy(OAnQuan o)
      : turn = o.turn,
        over = o.over {
    seeds.setAll(0, o.seeds);
    big.setAll(0, o.big);
    small.setAll(0, o.small);
    bigs.setAll(0, o.bigs);
  }

  static const quanValue = 10;

  final List<int> seeds = List.filled(12, 0);
  final List<bool> big = List.filled(12, false);

  /// Captured small seeds and big seeds per player.
  final List<int> small = [0, 0];
  final List<int> bigs = [0, 0];

  int turn = 0;
  bool over = false;

  static bool isQuan(int i) => i == 5 || i == 11;
  static int next(int i, int dir) => (i + dir) % 12;
  static List<int> sideOf(int player) => player == 0 ? [0, 1, 2, 3, 4] : [6, 7, 8, 9, 10];

  int score(int p) => small[p] + bigs[p] * quanValue;

  bool canPlay(int cell) => !over && sideOf(turn).contains(cell) && seeds[cell] > 0;

  List<(int, int)> moves() => [
        for (final c in sideOf(turn))
          if (seeds[c] > 0) ...[(c, 1), (c, -1)],
      ];

  int? get winner => !over ? null : (score(0) == score(1) ? null : (score(0) > score(1) ? 0 : 1));

  /// Plays [cell] in direction [dir] (+1 or -1). Calls [onStep] after every
  /// change (seed sown, seeds taken, capture) with the cell concerned and a
  /// short note, so the screen can show the move step by step.
  void play(int cell, int dir, {void Function(int cell, String note)? onStep}) {
    assert(canPlay(cell) && (dir == 1 || dir == -1));
    final me = turn;
    var hand = seeds[cell];
    seeds[cell] = 0;
    var pos = cell;
    onStep?.call(cell, 'take');
    var guard = 0; // a move cannot go round for ever
    while (++guard < 300) {
      while (hand > 0) {
        pos = next(pos, dir);
        seeds[pos]++;
        hand--;
        onStep?.call(pos, 'sow');
      }
      final n = next(pos, dir);
      if (isQuan(n)) break; // never pick up a quan cell
      if (seeds[n] > 0) {
        hand = seeds[n];
        seeds[n] = 0;
        pos = n;
        onStep?.call(n, 'take');
        continue;
      }
      // Empty cell: capture what lies beyond, again and again.
      var empty = n;
      while (true) {
        final target = next(empty, dir);
        if (seeds[target] == 0 && !big[target]) break;
        small[me] += seeds[target];
        seeds[target] = 0;
        if (big[target]) {
          big[target] = false;
          bigs[me]++;
        }
        onStep?.call(target, 'capture');
        final after = next(target, dir);
        if (seeds[after] != 0 || big[after]) break;
        empty = after;
      }
      break;
    }
    _endTurn(onStep);
  }

  void _endTurn(void Function(int, String)? onStep) {
    if (seeds[5] == 0 && !big[5] && seeds[11] == 0 && !big[11]) {
      // Both quan cells taken: each side keeps its own seeds.
      for (final p in [0, 1]) {
        for (final c in sideOf(p)) {
          small[p] += seeds[c];
          seeds[c] = 0;
        }
      }
      over = true;
      onStep?.call(-1, 'end');
      return;
    }
    turn = 1 - turn;
    if (sideOf(turn).every((c) => seeds[c] == 0)) {
      if (small[turn] >= 5) {
        small[turn] -= 5;
        for (final c in sideOf(turn)) {
          seeds[c] = 1;
        }
        onStep?.call(-1, 'refill');
      } else {
        // Cannot sow again: the other player takes what is left.
        for (var i = 0; i < 12; i++) {
          small[1 - turn] += seeds[i];
          seeds[i] = 0;
          if (big[i]) {
            big[i] = false;
            bigs[1 - turn]++;
          }
        }
        over = true;
        onStep?.call(-1, 'end');
      }
    }
  }

  /// The computer's move: the most points now, minus the best answer of
  /// the other player. [r] breaks ties (and plays a bit randomly when
  /// [easy]).
  (int, int) bestMove(Random r, {bool easy = false}) {
    final all = moves()..shuffle(r);
    if (easy && r.nextInt(3) == 0) return all.first;
    var best = all.first;
    var bestScore = -1 << 30;
    for (final m in all) {
      final g = OAnQuan.copy(this)..play(m.$1, m.$2);
      var v = g.score(turn) - score(turn);
      if (!easy && !g.over && g.turn != turn) {
        var reply = 0;
        for (final m2 in g.moves()) {
          final g2 = OAnQuan.copy(g)..play(m2.$1, m2.$2);
          reply = max(reply, g2.score(g.turn) - g.score(g.turn));
        }
        v -= reply;
      }
      if (g.over) v += (g.winner == turn ? 1000 : (g.winner == null ? 0 : -1000));
      if (v > bestScore) {
        bestScore = v;
        best = m;
      }
    }
    return best;
  }
}

// ======================================================================== Cờ gánh

typedef Pt = (int, int);

/// Cờ gánh on a 5×5 board. Pieces move one step along a line. Diagonal
/// lines go through the points whose row + column is even.
///
/// After a move:
/// * gánh: if the piece now stands between two enemy pieces on one line,
///   both become the mover's colour;
/// * vây (chặn): enemy pieces that can no longer move at all (no empty
///   point next to their group) become the mover's colour.
/// A player wins when the other has no pieces left (or cannot move).
class CoGanh {
  CoGanh() {
    for (var c = 0; c < 5; c++) {
      board[(0, c)] = 0;
      board[(4, c)] = 1;
    }
    board[(1, 0)] = board[(1, 4)] = board[(2, 4)] = 0;
    board[(3, 0)] = board[(3, 4)] = board[(2, 0)] = 1;
  }

  CoGanh.copy(CoGanh o)
      : turn = o.turn,
        moveCount = o.moveCount {
    board.addAll(o.board);
  }

  /// Player of each occupied point (0 = red, top, moves first; 1 = blue, bottom).
  final Map<Pt, int> board = {};
  int turn = 0;
  int moveCount = 0;

  static bool onBoard(Pt p) => p.$1 >= 0 && p.$1 < 5 && p.$2 >= 0 && p.$2 < 5;
  static bool hasDiagonals(Pt p) => (p.$1 + p.$2).isEven;

  static const _ortho = [(0, 1), (1, 0), (0, -1), (-1, 0)];
  static const _diag = [(1, 1), (1, -1), (-1, 1), (-1, -1)];

  static List<Pt> neighbours(Pt p) => [
        for (final d in [..._ortho, if (hasDiagonals(p)) ..._diag])
          if (onBoard((p.$1 + d.$1, p.$2 + d.$2))) (p.$1 + d.$1, p.$2 + d.$2),
      ];

  /// Pairs of points on both sides of [p] on one line.
  static List<(Pt, Pt)> lines(Pt p) => [
        for (final d in [(0, 1), (1, 0), if (hasDiagonals(p)) ...[(1, 1), (1, -1)]])
          if (onBoard((p.$1 + d.$1, p.$2 + d.$2)) && onBoard((p.$1 - d.$1, p.$2 - d.$2)))
            ((p.$1 - d.$1, p.$2 - d.$2), (p.$1 + d.$1, p.$2 + d.$2)),
      ];

  int count(int player) => board.values.where((v) => v == player).length;

  List<Pt> targets(Pt from) => [for (final n in neighbours(from)) if (!board.containsKey(n)) n];

  List<(Pt, Pt)> moves([int? player]) => [
        for (final e in board.entries)
          if (e.value == (player ?? turn))
            for (final t in targets(e.key)) (e.key, t),
      ];

  int? get winner {
    if (count(0) == 0 || moves(0).isEmpty && turn == 0) return 1;
    if (count(1) == 0 || moves(1).isEmpty && turn == 1) return 0;
    return null;
  }

  /// Moves a piece; returns the points that changed colour.
  List<Pt> move(Pt from, Pt to) {
    assert(board[from] == turn && !board.containsKey(to) && neighbours(from).contains(to));
    final me = turn, foe = 1 - turn;
    board.remove(from);
    board[to] = me;
    final changed = <Pt>[];
    // Gánh.
    for (final (a, b) in lines(to)) {
      if (board[a] == foe && board[b] == foe) {
        board[a] = me;
        board[b] = me;
        changed.addAll([a, b]);
      }
    }
    // Vây: enemy groups with no empty point next to them.
    final seen = <Pt>{};
    for (final p in [...board.keys]) {
      if (board[p] != foe || seen.contains(p)) continue;
      final group = <Pt>[];
      var free = false;
      final stack = [p];
      seen.add(p);
      while (stack.isNotEmpty) {
        final q = stack.removeLast();
        group.add(q);
        for (final n in neighbours(q)) {
          if (!board.containsKey(n)) {
            free = true;
          } else if (board[n] == foe && seen.add(n)) {
            stack.add(n);
          }
        }
      }
      if (!free) {
        for (final q in group) {
          board[q] = me;
        }
        changed.addAll(group);
      }
    }
    turn = foe;
    moveCount++;
    return changed;
  }

  /// The computer's move: most pieces won, minus the best reply.
  (Pt, Pt) bestMove(Random r, {bool easy = false}) {
    final all = moves()..shuffle(r);
    if (easy && r.nextInt(3) == 0) return all.first;
    var best = all.first;
    var bestScore = -1 << 30;
    for (final m in all) {
      final g = CoGanh.copy(this);
      var v = g.move(m.$1, m.$2).length * 10;
      if (g.count(g.turn) == 0) v += 1000;
      if (!easy) {
        var reply = 0;
        for (final m2 in g.moves()) {
          final g2 = CoGanh.copy(g);
          reply = max(reply, g2.move(m2.$1, m2.$2).length);
        }
        v -= reply * 10;
      }
      // A little preference for the middle of the board.
      v -= ((m.$2.$1 - 2).abs() + (m.$2.$2 - 2).abs());
      if (v > bestScore) {
        bestScore = v;
        best = m;
      }
    }
    return best;
  }
}
