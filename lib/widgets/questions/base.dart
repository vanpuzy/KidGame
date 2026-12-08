import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../glyph.dart';
import '../pressable.dart';
import 'arrange_view.dart';
import 'choice_view.dart';
import 'counter_view.dart';
import 'fill_blank_view.dart';
import 'grid_fill_view.dart';
import 'match_view.dart';
import 'memory_view.dart';
import 'multi_path_view.dart';
import 'path_view.dart';
import 'select_view.dart';
import 'sort_view.dart';
import 'tap_order_view.dart';

/// Every question widget's state can grade itself and counts "fumbles"
/// (undo, re-drag, wrong pair...) which lower the stars.
abstract class QuestionViewState<T extends StatefulWidget> extends State<T> {
  int fumbles = 0;

  /// Grades the current answer and switches the view into "result" mode.
  bool evaluate();

  /// The answer is finished, so the lesson can grade it by itself (no
  /// "Kiểm tra" button). Views where a partial answer can look "ready"
  /// (building a sentence, tapping several cells) override this.
  bool get complete => true;

  /// How long the answer must stay unchanged before it is graded. Views the
  /// child adjusts step by step (counters) wait longer while it is wrong.
  Duration get settle => const Duration(milliseconds: 700);
}

/// Stars for one question: 0 wrong, 3 perfect, fewer with more fumbles.
int starsFor(bool correct, int fumbles) {
  if (!correct) return 0;
  if (fumbles == 0) return 3;
  if (fumbles <= 2) return 2;
  return 1;
}

Widget buildQuestionView(
  Question q, {
  required GlobalKey<QuestionViewState> key,
  required bool locked,
  required ValueChanged<bool> onReady,
}) =>
    switch (q) {
      ChoiceQuestion() => ChoiceView(key: key, question: q, locked: locked, onReady: onReady),
      ArrangeQuestion() => ArrangeView(key: key, question: q, locked: locked, onReady: onReady),
      FillBlankQuestion() => FillBlankView(key: key, question: q, locked: locked, onReady: onReady),
      MatchQuestion() => MatchView(key: key, question: q, locked: locked, onReady: onReady),
      SortQuestion() => SortView(key: key, question: q, locked: locked, onReady: onReady),
      SelectQuestion() => SelectView(key: key, question: q, locked: locked, onReady: onReady),
      TapOrderQuestion() => TapOrderView(key: key, question: q, locked: locked, onReady: onReady),
      PathQuestion() => PathView(key: key, question: q, locked: locked, onReady: onReady),
      MultiPathQuestion() => MultiPathView(key: key, question: q, locked: locked, onReady: onReady),
      GridFillQuestion() => GridFillView(key: key, question: q, locked: locked, onReady: onReady),
      MemoryQuestion() => MemoryView(key: key, question: q, locked: locked, onReady: onReady),
      CounterQuestion() => CounterView(key: key, question: q, locked: locked, onReady: onReady),
    };

/// Framed area showing the picture/sentence of the question. Parts split by
/// `||` are laid out side by side. A `flash~` prefix hides it after 2 s.
class Stimulus extends StatefulWidget {
  const Stimulus(this.text, {super.key});
  final String text;

  @override
  State<Stimulus> createState() => _StimulusState();
}

class _StimulusState extends State<Stimulus> {
  bool _hidden = false;
  Timer? _t;

  bool get _flash => widget.text.startsWith('flash~');

  @override
  void initState() {
    super.initState();
    if (_flash) _t = Timer(const Duration(milliseconds: 1800), () => setState(() => _hidden = true));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Widget _part(String t) {
    if (Glyph.isToken(t)) return Glyph(t, size: 32, big: true);
    final emoji = isEmojiText(t);
    final len = t.runes.length;
    final size = emoji ? (len <= 2 ? 84.0 : (len <= 12 ? 40.0 : 30.0)) : (len <= 12 ? 34.0 : (len <= 60 ? 22.0 : 19.0));
    return Text(
      t,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, height: 1.4, letterSpacing: emoji ? 2 : 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = _flash ? widget.text.substring(6) : widget.text;
    final parts = text.split('||');
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 90),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.grey, width: 2),
      ),
      child: Center(
        child: _hidden
            ? GestureDetector(
                onTap: () => setState(() => _hidden = false),
                child: const Text('🙈', style: TextStyle(fontSize: 70)),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 18,
                    runSpacing: 12,
                    children: [for (final p in parts) _part(p.trim())],
                  ),
                ),
              ),
      ),
    );
  }
}

/// Kept for older call sites: text/emoji/glyph inside a chip.
class TokenText extends StatelessWidget {
  const TokenText(this.text, {super.key, this.big = false});
  final String text;
  final bool big;

  @override
  Widget build(BuildContext context) => Glyph(text, big: big);
}

/// A chip, optionally draggable. Tapping also reads it aloud.
class WordChip extends StatelessWidget {
  const WordChip({
    super.key,
    required this.text,
    this.onTap,
    this.state = TileState.idle,
    this.dragData,
    this.draggable = true,
    this.speak = true,
  });

  final String text;
  final VoidCallback? onTap;
  final TileState state;
  final Object? dragData;
  final bool draggable;
  final bool speak;

  Widget _chip({VoidCallback? tap}) => OptionTile(
        state: state,
        onTap: tap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        radius: 12,
        child: Glyph(text),
      );

  @override
  Widget build(BuildContext context) {
    final tap = onTap == null
        ? null
        : () {
            if (speak) Audio.instance.sayToken(text);
            onTap!();
          };
    final chip = _chip(tap: tap);
    if (dragData == null || !draggable) return chip;
    return Draggable<Object>(
      data: dragData,
      onDragStarted: () {
        if (speak) Audio.instance.sayToken(text);
      },
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.08, child: _chip()),
      ),
      childWhenDragging: ChipPlaceholder(text: text),
      child: chip,
    );
  }
}

/// Grey hole the same size as a chip.
class ChipPlaceholder extends StatelessWidget {
  const ChipPlaceholder({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: AppColors.grey, borderRadius: BorderRadius.circular(12)),
        child: Opacity(
          opacity: 0,
          child: IgnorePointer(
            child: OptionTile(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              radius: 12,
              child: Glyph(text),
            ),
          ),
        ),
      );
}
