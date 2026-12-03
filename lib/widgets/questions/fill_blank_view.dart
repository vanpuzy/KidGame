import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../theme.dart';
import '../pressable.dart';
import 'base.dart';

/// Drag (or tap) a word into the blank.
class FillBlankView extends StatefulWidget {
  const FillBlankView({
    super.key,
    required this.question,
    required this.locked,
    required this.onReady,
  });

  final FillBlankQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<FillBlankView> createState() => _FillBlankViewState();
}

class _FillBlankViewState extends QuestionViewState<FillBlankView> {
  int? _sel;
  bool? _result;

  FillBlankQuestion get q => widget.question;

  @override
  bool evaluate() {
    setState(() => _result = _sel == q.answer);
    return _result!;
  }

  void _select(int? i) {
    if (widget.locked) return;
    if (_sel != null) fumbles++;
    setState(() => _sel = i);
    widget.onReady(i != null);
  }

  List<Widget> _words(String s) => [
        for (final w in s.trim().split(RegExp(r'\s+')))
          if (w.isNotEmpty)
            Text(w, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
      ];

  @override
  Widget build(BuildContext context) {
    final blank = DragTarget<Object>(
      onWillAcceptWithDetails: (d) => d.data is int && !widget.locked,
      onAcceptWithDetails: (d) => _select(d.data as int),
      builder: (context, cand, _) {
        if (_sel == null) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 96,
            height: 50,
            decoration: BoxDecoration(
              color: cand.isNotEmpty ? AppColors.blueLight : AppColors.grey.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cand.isNotEmpty ? AppColors.blueBorder : AppColors.greyMid,
                width: 2,
              ),
            ),
          );
        }
        return WordChip(
          text: q.options[_sel!],
          dragData: _sel,
          draggable: !widget.locked,
          state: _result == null
              ? TileState.selected
              : (_result! ? TileState.correct : TileState.wrong),
          onTap: widget.locked ? null : () => _select(null),
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.stimulus != null) ...[Stimulus(q.stimulus!), const SizedBox(height: 20)],
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.grey, width: 2),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.center,
            spacing: q.inline ? 2 : 8,
            runSpacing: 12,
            children: q.inline
                ? [
                    if (q.before.isNotEmpty) Text(q.before, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
                    blank,
                    if (q.after.isNotEmpty) Text(q.after, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
                  ]
                : [..._words(q.before), blank, ..._words(q.after)],
          ),
        ),
        const SizedBox(height: 32),
        DragTarget<Object>(
          onWillAcceptWithDetails: (d) => d.data is int && !widget.locked,
          onAcceptWithDetails: (_) => _select(null),
          builder: (context, _, _) => Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < q.options.length; i++)
                _sel == i
                    ? ChipPlaceholder(text: q.options[i])
                    : WordChip(
                        text: q.options[i],
                        dragData: i,
                        draggable: !widget.locked,
                        onTap: widget.locked ? null : () => _select(i),
                      ),
            ],
          ),
        ),
      ],
    );
  }
}
