import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import 'base.dart';

/// Colours of the friends' paths, in order.
const pathColors = [Color(0xFF1CB0F6), Color(0xFFFF9600), Color(0xFFCE82FF), Color(0xFF58CC02)];

/// Maps a finger on a grid of square cells to a cell index. The grid is
/// drawn with [inset] around it and 1px margin around each cell.
int? gridCellAt(Offset p, {required int rows, required int cols, required double cell, double inset = 7}) {
  final step = cell + 2;
  final col = ((p.dx - inset) / step).floor(), row = ((p.dy - inset) / step).floor();
  if (row < 0 || col < 0 || row >= rows || col >= cols) return null;
  return row * cols + col;
}

/// Several friends to their own goals: drag from a friend (or the end of
/// its line) to draw its way, back over the line to undo. Lines may not
/// cross or touch walls.
class MultiPathView extends StatefulWidget {
  const MultiPathView({super.key, required this.question, required this.locked, required this.onReady});

  final MultiPathQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<MultiPathView> createState() => _MultiPathViewState();
}

class _MultiPathViewState extends QuestionViewState<MultiPathView> {
  MultiPathQuestion get q => widget.question;
  late final List<List<int>> _paths = [
    for (final p in q.pairs) [p.$1],
  ];
  int? _active;
  int? _bump;
  double _cell = 40;

  bool _arrived(int i) => _paths[i].last == q.pairs[i].$2;
  bool get _done => [for (var i = 0; i < _paths.length; i++) _arrived(i)].every((x) => x);

  @override
  bool get complete => _done;

  @override
  bool evaluate() {
    setState(() {});
    return _done;
  }

  bool _adjacent(int a, int b) {
    final ra = a ~/ q.cols, ca = a % q.cols, rb = b ~/ q.cols, cb = b % q.cols;
    return (ra - rb).abs() + (ca - cb).abs() == 1;
  }

  /// Who owns a cell: a friend's line, start or goal (-1: nobody).
  int _owner(int c) {
    for (var i = 0; i < q.pairs.length; i++) {
      if (q.pairs[i].$1 == c || q.pairs[i].$2 == c || _paths[i].contains(c)) return i;
    }
    return -1;
  }

  void _grab(int c) {
    if (widget.locked) return;
    final i = _owner(c);
    if (i < 0) return;
    final at = _paths[i].indexOf(c);
    setState(() {
      _active = i;
      // Grabbing the goal of an unfinished line does nothing; grabbing a
      // square of the line cuts it back there.
      if (at >= 0 && at < _paths[i].length - 1) _paths[i].removeRange(at + 1, _paths[i].length);
    });
    widget.onReady(_done);
  }

  void _moveTo(int c) {
    final i = _active;
    if (widget.locked || i == null) return;
    final path = _paths[i];
    if (path.last == c) return;
    // Back over the line: undo the last step.
    if (path.length >= 2 && path[path.length - 2] == c) {
      setState(path.removeLast);
      widget.onReady(_done);
      return;
    }
    if (_arrived(i)) return;
    // A fast finger may skip squares: walk there one square at a time.
    var guard = 0;
    while (path.last != c && guard++ < 20) {
      final r = path.last ~/ q.cols, col = path.last % q.cols, tr = c ~/ q.cols, tc = c % q.cols;
      final step = col != tc ? path.last + (tc > col ? 1 : -1) : path.last + (tr > r ? q.cols : -q.cols);
      if (!_canEnter(i, step)) {
        _blocked(step);
        return;
      }
      setState(() => path.add(step));
      if (step == q.pairs[i].$2) {
        Audio.instance.sfx('correct');
        widget.onReady(_done);
        return;
      }
      Audio.instance.sfx('tap');
    }
  }

  bool _canEnter(int i, int c) {
    if (!_adjacent(_paths[i].last, c) || q.walls.contains(c) || _paths[i].contains(c)) return false;
    final o = _owner(c);
    return o == -1 || (o == i && c == q.pairs[i].$2);
  }

  void _blocked(int c) {
    if (_bump == c) return;
    HapticFeedback.heavyImpact();
    Audio.instance.sfx('wrong');
    setState(() {
      fumbles++;
      _bump = c;
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted && _bump == c) setState(() => _bump = null);
    });
  }

  int? _cellAt(Offset p) => gridCellAt(p, rows: q.rows, cols: q.cols, cell: _cell);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        _cell = ((c.maxWidth - 14) / q.cols - 2).clamp(28.0, 76.0);
        final side = q.cols * (_cell + 2) + 14;
        return Center(
          child: GestureDetector(
            key: const ValueKey('mazeGrid'),
            // The square under the finger when it touched, not after the slop.
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: (d) {
              final cell = _cellAt(d.localPosition);
              if (cell == null) return;
              if (_owner(cell) >= 0) {
                _grab(cell);
              } else {
                _moveTo(cell);
              }
            },
            onPanStart: (d) {
              final cell = _cellAt(d.localPosition);
              if (cell != null) _grab(cell);
            },
            onPanUpdate: (d) {
              final cell = _cellAt(d.localPosition);
              if (cell != null) _moveTo(cell);
            },
            child: Container(
              width: side,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF9E6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.green, width: 3),
              ),
              child: Stack(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var r = 0; r < q.rows; r++)
                        Row(mainAxisSize: MainAxisSize.min, children: [for (var col = 0; col < q.cols; col++) _square(r * q.cols + col)]),
                    ],
                  ),
                  // The lines, through the middle of each square.
                  Positioned.fill(
                    child: IgnorePointer(child: CustomPaint(painter: _Lines(_paths, q.cols, _cell))),
                  ),
                  // Friends on top of their lines.
                  for (var i = 0; i < q.pairs.length; i++) _token(i),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Offset _topLeft(int c) => Offset((c % q.cols) * (_cell + 2) + 1, (c ~/ q.cols) * (_cell + 2) + 1);

  Widget _token(int i) {
    final at = _topLeft(_paths[i].last);
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 90),
      left: at.dx,
      top: at.dy,
      width: _cell,
      height: _cell,
      child: IgnorePointer(
        child: Center(
          child: Text(q.pairs[i].$3, style: TextStyle(fontSize: _cell * 0.58)),
        ),
      ),
    );
  }

  Widget _square(int c) {
    final owner = _owner(c);
    final isWall = q.walls.contains(c);
    final goalOf = q.pairs.indexWhere((p) => p.$2 == c);
    final startOf = q.pairs.indexWhere((p) => p.$1 == c);
    Color bg = Colors.white;
    Color border = AppColors.grey;
    if (isWall) bg = const Color(0xFFCDEBB8);
    if (owner >= 0) {
      final col = pathColors[owner % pathColors.length];
      if (_paths[owner].contains(c) || goalOf >= 0) {
        bg = col.withValues(alpha: 0.16);
        border = col.withValues(alpha: 0.7);
      }
      if (goalOf >= 0 && _arrived(goalOf)) bg = col.withValues(alpha: 0.35);
      if (_active == owner && !widget.locked) border = col;
    }
    if (_bump == c) bg = AppColors.redLight;
    String label = '';
    if (isWall) label = q.wall;
    // The goal shows what the friend is going to; the start, faded, where it was.
    if (goalOf >= 0 && !_arrived(goalOf)) label = q.pairs[goalOf].$4;
    return Container(
      width: _cell,
      height: _cell,
      margin: const EdgeInsets.all(1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 2),
      ),
      child: startOf >= 0 && _paths[startOf].length > 1
          ? Opacity(
              opacity: 0.3,
              child: Text(q.pairs[startOf].$3, style: TextStyle(fontSize: _cell * 0.45)),
            )
          : Text(label, style: TextStyle(fontSize: _cell * 0.55)),
    );
  }
}

class _Lines extends CustomPainter {
  _Lines(this.paths, this.cols, this.cell);
  final List<List<int>> paths;
  final int cols;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < paths.length; i++) {
      final p = paths[i];
      if (p.length < 2) continue;
      final path = Path();
      for (var k = 0; k < p.length; k++) {
        final o = Offset((p[k] % cols) * (cell + 2) + 1 + cell / 2, (p[k] ~/ cols) * (cell + 2) + 1 + cell / 2);
        k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = pathColors[i % pathColors.length].withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.22
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Lines old) => true;
}
