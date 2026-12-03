import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../theme.dart';
import '../../services/audio.dart';
import '../glyph.dart';
import '../pressable.dart';
import 'base.dart';

class ChoiceView extends StatefulWidget {
  const ChoiceView({
    super.key,
    required this.question,
    required this.locked,
    required this.onReady,
  });

  final ChoiceQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends QuestionViewState<ChoiceView> {
  int? _sel;

  ChoiceQuestion get q => widget.question;

  @override
  bool evaluate() {
    setState(() {});
    return _sel == q.answer;
  }

  void _tap(int i) {
    if (widget.locked) return;
    Audio.instance.sayToken(q.options[i]);
    setState(() => _sel = i);
    widget.onReady(true);
  }

  TileState _state(int i) {
    if (!widget.locked) return _sel == i ? TileState.selected : TileState.idle;
    if (i == q.answer) return TileState.correct;
    if (i == _sel) return TileState.wrong;
    return TileState.disabled;
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (q.stimulus != null) ...[Stimulus(q.stimulus!), const SizedBox(height: 20)],
    ];
    if (q.grid) {
      final cols = q.options.length == 3 ? 3 : 2;
      children.add(LayoutBuilder(builder: (context, c) {
        const gap = 12.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < q.options.length; i++)
              SizedBox(
                width: w,
                child: OptionTile(
                  state: _state(i),
                  onTap: () => _tap(i),
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: isEmojiText(q.options[i]) || Glyph.isToken(q.options[i]) ? 64 : 48),
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Glyph(q.options[i], big: true))),
                  ),
                ),
              ),
          ],
        );
      }));
    } else {
      for (var i = 0; i < q.options.length; i++) {
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OptionTile(
            state: _state(i),
            onTap: () => _tap(i),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.grey, width: 2),
                  ),
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.greyDark)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(q.options[i],
                      style: const TextStyle(fontSize: 19, height: 1.3)),
                ),
              ],
            ),
          ),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
