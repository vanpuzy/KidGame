import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../glyph.dart';
import '../pressable.dart';
import 'base.dart';

/// Tap one tile on each side (or drag left → right) to match pairs.
class MatchView extends StatefulWidget {
  const MatchView({
    super.key,
    required this.question,
    required this.locked,
    required this.onReady,
  });

  final MatchQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends QuestionViewState<MatchView> {
  late final List<int> _left;
  late final List<int> _right;
  int? _selL;
  int? _selR;
  final Set<int> _matched = {};
  int? _justMatched;
  int? _wrongL;
  int? _wrongR;
  Timer? _timer;

  MatchQuestion get q => widget.question;

  @override
  void initState() {
    super.initState();
    final r = Random();
    _left = List.generate(q.pairs.length, (i) => i)..shuffle(r);
    _right = List.generate(q.pairs.length, (i) => i)..shuffle(r);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  bool evaluate() => _matched.length == q.pairs.length;

  void _try() {
    final l = _selL, r = _selR;
    if (l == null || r == null) return;
    _timer?.cancel();
    if (l == r) {
      HapticFeedback.lightImpact();
      Audio.instance.sfx('tap');
      _matched.add(l);
      _justMatched = l;
      _timer = Timer(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _justMatched = null);
      });
      if (_matched.length == q.pairs.length) widget.onReady(true);
    } else {
      HapticFeedback.heavyImpact();
      fumbles++;
      Audio.instance.sfx('wrong');
      _wrongL = l;
      _wrongR = r;
      _timer = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _wrongL = _wrongR = null);
      });
    }
    _selL = _selR = null;
  }

  void _tapL(int i) {
    if (widget.locked || _matched.contains(i)) return;
    Audio.instance.sayToken(q.pairs[i].$1);
    setState(() {
      _selL = _selL == i ? null : i;
      _try();
    });
  }

  void _tapR(int i) {
    if (widget.locked || _matched.contains(i)) return;
    Audio.instance.sayToken(q.pairs[i].$2);
    setState(() {
      _selR = _selR == i ? null : i;
      _try();
    });
  }

  TileState _state(int i, bool left) {
    if (_justMatched == i) return TileState.correct;
    if (_matched.contains(i)) return TileState.disabled;
    if ((left ? _wrongL : _wrongR) == i) return TileState.wrong;
    if ((left ? _selL : _selR) == i) return TileState.selected;
    return TileState.idle;
  }

  Widget _tile(String text, TileState s, VoidCallback onTap) => OptionTile(
        state: s,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Glyph(text))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (final i in _left)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Builder(builder: (context) {
                    final tile = _tile(q.pairs[i].$1, _state(i, true), () => _tapL(i));
                    if (_matched.contains(i) || widget.locked) return tile;
                    return Draggable<Object>(
                      data: 'L$i',
                      onDragStarted: () => setState(() => _selL = i),
                      feedback: Material(
                        color: Colors.transparent,
                        child: SizedBox(
                          width: 140,
                          child: _tile(q.pairs[i].$1, TileState.selected, () {}),
                        ),
                      ),
                      child: tile,
                    );
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (final j in _right)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DragTarget<Object>(
                    onWillAcceptWithDetails: (d) =>
                        d.data is String &&
                        (d.data as String).startsWith('L') &&
                        !_matched.contains(j),
                    onAcceptWithDetails: (d) {
                      final i = int.parse((d.data as String).substring(1));
                      setState(() {
                        _selL = i;
                        _selR = j;
                        _try();
                      });
                    },
                    builder: (context, cand, _) => _tile(
                      q.pairs[j].$2,
                      cand.isNotEmpty ? TileState.selected : _state(j, false),
                      () => _tapR(j),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
