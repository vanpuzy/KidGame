import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/content_pack.dart';
import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../glyph.dart';
import 'base.dart';
import 'multi_path_view.dart' show gridCellAt;

/// Maze on a grid: tap a neighbouring square to step, tap an earlier
/// square on the path to go back.
class PathView extends StatefulWidget {
  const PathView({super.key, required this.question, required this.locked, required this.onReady});

  final PathQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<PathView> createState() => _PathViewState();
}

class _PathViewState extends QuestionViewState<PathView> {
  late final List<int> _path = [widget.question.start];
  int? _bump;
  double _cellSize = 40;
  bool _dragging = false;

  PathQuestion get q => widget.question;
  bool get _arrived => _path.last == q.goal;

  @override
  bool evaluate() {
    setState(() {});
    return _arrived;
  }

  bool _adjacent(int a, int b) {
    final ra = a ~/ q.cols, ca = a % q.cols, rb = b ~/ q.cols, cb = b % q.cols;
    return (ra - rb).abs() + (ca - cb).abs() == 1;
  }

  void _tap(int i) {
    if (widget.locked) return;
    final at = _path.indexOf(i);
    if (at != -1) {
      if (at == _path.length - 1) return;
      setState(() {
        _path.removeRange(at + 1, _path.length);
        fumbles++;
      });
      widget.onReady(_arrived);
      return;
    }
    if (_arrived) return;
    if (_adjacent(_path.last, i) && q.allowed(i, _path.length)) {
      setState(() => _path.add(i));
      if (i == q.goal) {
        Audio.instance.sfx('correct');
        widget.onReady(true);
      } else {
        Audio.instance.sfx('tap');
      }
    } else {
      HapticFeedback.heavyImpact();
      Audio.instance.sfx('wrong');
      setState(() {
        fumbles++;
        _bump = i;
      });
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) setState(() => _bump = null);
      });
    }
  }

  /// Dragging: start on the line (cuts it back there), then slide to the
  /// next squares; sliding back over the line undoes steps.
  void _dragStart(Offset p) {
    final i = gridCellAt(p, rows: q.rows, cols: q.cols, cell: _cellSize);
    _dragging = i != null && _path.contains(i) && !widget.locked;
    if (!_dragging) return;
    final at = _path.indexOf(i!);
    if (at < _path.length - 1) {
      setState(() => _path.removeRange(at + 1, _path.length));
      widget.onReady(_arrived);
    }
  }

  void _dragTo(Offset p) {
    if (!_dragging || widget.locked) return;
    final i = gridCellAt(p, rows: q.rows, cols: q.cols, cell: _cellSize);
    if (i == null || i == _path.last) return;
    if (_path.length >= 2 && _path[_path.length - 2] == i) {
      setState(_path.removeLast);
      widget.onReady(_arrived);
      return;
    }
    if (_path.contains(i) || _bump == i) return;
    if (_adjacent(_path.last, i)) _tap(i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // 4px padding + 3px border on each side, 1px margin around each cell.
        final cell = _cellSize = ((c.maxWidth - 14) / q.cols - 2).clamp(28.0, 80.0);
        return Center(
          child: GestureDetector(
            key: const ValueKey('mazeGrid'),
            // The square under the finger when it touched, not after the slop.
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: (d) => _dragStart(d.localPosition),
            onPanUpdate: (d) => _dragTo(d.localPosition),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF9E6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.green, width: 3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < q.rows; r++)
                    Row(mainAxisSize: MainAxisSize.min, children: [for (var col = 0; col < q.cols; col++) _cell(r * q.cols + col, cell)]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cell(int i, double size) {
    final onPath = _path.contains(i);
    final isWall = q.rule == PathRule.open && q.cells[i] == q.wall;
    final isHead = _path.last == i;
    String label = q.cells[i];
    if (isHead) label = q.walker;
    if (i == q.start && !isHead) label = '👣';
    Color bg = Colors.white;
    if (isWall) bg = const Color(0xFFCDEBB8);
    if (onPath) bg = AppColors.blueLight;
    if (_bump == i) bg = AppColors.redLight;
    if (i == q.goal) bg = const Color(0xFFFFF3C4);
    return GestureDetector(
      onTap: () => _tap(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: size,
        height: size,
        margin: const EdgeInsets.all(1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: onPath ? AppColors.blueBorder : AppColors.grey, width: 2),
        ),
        child: label.startsWith('img:')
            ? ContentImage(ContentPack.resolve(label.substring(4)), size: size * 0.8)
            : Text(
                label,
                style: TextStyle(fontSize: label.runes.length <= 2 && !RegExp(r'\d').hasMatch(label) ? size * 0.55 : size * 0.38, fontWeight: FontWeight.w800),
              ),
      ),
    );
  }
}
