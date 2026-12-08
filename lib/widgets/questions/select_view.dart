import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../glyph.dart';
import '../pressable.dart';
import 'base.dart';

/// Tap cells: hidden objects, spot the difference, colour by number,
/// pick the odd letter / wrong word.
class SelectView extends StatefulWidget {
  const SelectView({super.key, required this.question, required this.locked, required this.onReady});

  final SelectQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<SelectView> createState() => _SelectViewState();
}

class _SelectViewState extends QuestionViewState<SelectView> {
  final Set<int> _sel = {};

  SelectQuestion get q => widget.question;

  @override
  bool get complete => q.anyOne ? _sel.length == 1 : _sel.length == q.targets.length;

  @override
  bool evaluate() {
    setState(() {});
    if (q.anyOne) return _sel.length == 1 && q.targets.contains(_sel.first);
    return _sel.length == q.targets.length && _sel.containsAll(q.targets);
  }

  void _tap(int i) {
    if (widget.locked) return;
    setState(() {
      if (_sel.contains(i)) {
        _sel.remove(i);
        fumbles++;
      } else {
        if (q.anyOne && _sel.isNotEmpty) {
          _sel.clear();
          fumbles++;
        }
        _sel.add(i);
      }
    });
    if (q.reveal) {
      Audio.instance.sfx('tap');
    } else {
      Audio.instance.sayToken(q.cells[i]);
    }
    widget.onReady(_sel.isNotEmpty);
  }

  TileState _state(int i) {
    final s = _sel.contains(i);
    if (!widget.locked) return s ? TileState.selected : TileState.idle;
    if (q.targets.contains(i)) return s ? TileState.correct : TileState.selected;
    return s ? TileState.wrong : TileState.idle;
  }

  Widget _cell(int i, double w) {
    if (q.reveal) {
      final painted = _sel.contains(i);
      final wrong = widget.locked && painted && !q.targets.contains(i);
      final missed = widget.locked && !painted && q.targets.contains(i);
      return GestureDetector(
        onTap: () => _tap(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: w,
          height: w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: wrong ? AppColors.red : (painted ? AppColors.orange : (missed ? AppColors.yellow.withValues(alpha: 0.5) : Colors.white)),
            border: Border.all(color: AppColors.grey, width: 1),
          ),
          child: Text(q.cells[i],
              style: TextStyle(
                fontSize: w * 0.38,
                fontWeight: FontWeight.w800,
                color: painted ? Colors.white : AppColors.textLight,
              )),
        ),
      );
    }
    return SizedBox(
      width: w,
      child: OptionTile(
        state: _state(i),
        onTap: () => _tap(i),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        radius: 10,
        child: SizedBox(
          height: w * 0.62,
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Glyph(q.cells[i], size: w * 0.45))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.stimulus != null) ...[Stimulus(q.stimulus!), const SizedBox(height: 14)],
        if (q.reference != null) ...[
          _ReferenceGrid(cells: q.reference!, cols: q.cols),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(child: Text('⬇️', style: TextStyle(fontSize: 22))),
          ),
        ],
        if (q.chips)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 10,
            children: [
              for (var i = 0; i < q.cells.length; i++)
                OptionTile(
                  state: _state(i),
                  onTap: () => _tap(i),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  radius: 12,
                  child: Glyph(q.cells[i]),
                ),
            ],
          )
        else
          LayoutBuilder(builder: (context, c) {
            final gap = q.reveal ? 0.0 : 6.0;
            final w = ((c.maxWidth - gap * (q.cols - 1)) / q.cols).clamp(20.0, 84.0);
            return Center(
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [for (var i = 0; i < q.cells.length; i++) _cell(i, w)],
              ),
            );
          }),
      ],
    );
  }
}

class _ReferenceGrid extends StatelessWidget {
  const _ReferenceGrid({required this.cells, required this.cols});
  final List<String> cells;
  final int cols;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = ((c.maxWidth - 6 * (cols - 1)) / cols).clamp(20.0, 84.0);
        return Center(
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.grey, width: 2),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in cells)
                  SizedBox(width: w - 4, height: w * 0.62 + 16, child: Center(child: Glyph(e, size: w * 0.45))),
              ],
            ),
          ),
        );
      });
}
