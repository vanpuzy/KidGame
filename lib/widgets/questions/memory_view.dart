import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../glyph.dart';
import 'base.dart';

/// Memory cards: flip two; a matching pair stays open.
class MemoryView extends StatefulWidget {
  const MemoryView({super.key, required this.question, required this.locked, required this.onReady});

  final MemoryQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<MemoryView> createState() => _MemoryViewState();
}

class _MemoryViewState extends QuestionViewState<MemoryView> {
  /// (pairIndex, text)
  late final List<(int, String)> _cards;
  final Set<int> _open = {};
  final Set<int> _matched = {};
  int _misses = 0;
  Timer? _t;

  MemoryQuestion get q => widget.question;

  @override
  void initState() {
    super.initState();
    _cards = [
      for (var i = 0; i < q.pairs.length; i++) ...[(i, q.pairs[i].$1), (i, q.pairs[i].$2)],
    ]..shuffle(Random());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  bool evaluate() => _matched.length == _cards.length;

  void _flip(int i) {
    if (widget.locked || _matched.contains(i) || _open.contains(i) || _open.length == 2) return;
    Audio.instance.sayToken(_cards[i].$2);
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    final [a, b] = _open.toList();
    if (_cards[a].$1 == _cards[b].$1) {
      Audio.instance.sfx('correct');
      setState(() {
        _matched.addAll(_open);
        _open.clear();
      });
      if (_matched.length == _cards.length) widget.onReady(true);
    } else {
      _misses++;
      fumbles = max(0, _misses - q.pairs.length);
      _t = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(_open.clear);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const cols = 4;
      final w = ((c.maxWidth - 10 * (cols - 1)) / cols).clamp(50.0, 110.0);
      return Center(
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _cards.length; i++)
              GestureDetector(
                onTap: () => _flip(i),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: _open.contains(i) || _matched.contains(i) ? 1 : 0),
                  duration: const Duration(milliseconds: 260),
                  builder: (context, t, _) {
                    final front = t > 0.5;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateY(pi * t),
                      child: Container(
                        width: w,
                        height: w * 1.2,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: front ? (_matched.contains(i) ? AppColors.greenLight : Colors.white) : AppColors.purple,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: front ? (_matched.contains(i) ? AppColors.green : AppColors.grey) : AppColors.purpleDark,
                            width: 3,
                          ),
                        ),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()..rotateY(front ? pi : 0),
                          child: front
                              ? Glyph(_cards[i].$2, size: w * 0.42)
                              : Text('❔', style: TextStyle(fontSize: w * 0.35)),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    });
  }
}
