import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../glyph.dart';
import '../pressable.dart';
import 'base.dart';

/// Sudoku / Latin square: pick a symbol, then tap empty boxes.
class GridFillView extends StatefulWidget {
  const GridFillView({super.key, required this.question, required this.locked, required this.onReady});

  final GridFillQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<GridFillView> createState() => _GridFillViewState();
}

class _GridFillViewState extends QuestionViewState<GridFillView> {
  late final List<String?> _cells = [...widget.question.given];
  int _brush = 0;
  int? _focus;

  GridFillQuestion get q => widget.question;

  bool _conflict(int i) {
    final v = _cells[i];
    if (v == null) return false;
    final r = i ~/ q.n, c = i % q.n;
    for (var k = 0; k < q.n; k++) {
      if (k != c && _cells[r * q.n + k] == v) return true;
      if (k != r && _cells[k * q.n + c] == v) return true;
    }
    return false;
  }

  @override
  bool evaluate() {
    setState(() {});
    return _cells.every((v) => v != null) && !List.generate(_cells.length, (i) => i).any(_conflict);
  }

  void _tapCell(int i) {
    if (widget.locked || q.given[i] != null) return;
    setState(() {
      if (_cells[i] != null) fumbles++;
      _cells[i] = _cells[i] == q.symbols[_brush] ? null : q.symbols[_brush];
      _focus = i;
    });
    Audio.instance.sfx('tap');
    widget.onReady(_cells.every((v) => v != null));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cell = ((c.maxWidth - 16) / q.n).clamp(40.0, 90.0);
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.text, width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var r = 0; r < q.n; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var col = 0; col < q.n; col++) _cell(r * q.n + col, cell),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            Audio.instance.lang.name == 'en' ? 'Pick one, then tap an empty box' : 'Chọn hình rồi chạm vào ô trống',
            style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            children: [
              for (var s = 0; s < q.symbols.length; s++)
                SizedBox(
                  width: 64,
                  child: OptionTile(
                    state: _brush == s ? TileState.selected : TileState.idle,
                    onTap: widget.locked
                        ? null
                        : () {
                            Audio.instance.sayToken(q.symbols[s]);
                            setState(() => _brush = s);
                          },
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(child: Glyph(q.symbols[s], size: 30)),
                  ),
                ),
            ],
          ),
        ],
      );
    });
  }

  Widget _cell(int i, double size) {
    final given = q.given[i] != null;
    final r = i ~/ q.n, c = i % q.n;
    final thickR = q.n == 4 && c == 1, thickB = q.n == 4 && r == 1;
    final bad = (widget.locked || _focus == i) && !given && _conflict(i);
    return GestureDetector(
      onTap: () => _tapCell(i),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: given ? const Color(0xFFF2F2F2) : (bad ? AppColors.redLight : Colors.white),
          border: Border(
            right: BorderSide(color: AppColors.greyDark, width: thickR ? 3 : 1),
            bottom: BorderSide(color: AppColors.greyDark, width: thickB ? 3 : 1),
          ),
        ),
        child: _cells[i] == null
            ? null
            : Glyph(_cells[i]!, size: size * 0.5, color: given ? AppColors.text : AppColors.blueDark),
      ),
    );
  }
}
