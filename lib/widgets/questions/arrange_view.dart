import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../theme.dart';
import 'base.dart';

/// Word bank: tap or drag tokens up to build the answer.
class ArrangeView extends StatefulWidget {
  const ArrangeView({
    super.key,
    required this.question,
    required this.locked,
    required this.onReady,
  });

  final ArrangeQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<ArrangeView> createState() => _ArrangeViewState();
}

class _ArrangeViewState extends QuestionViewState<ArrangeView> {
  late final List<String> _tokens;
  final List<int> _chosen = [];

  ArrangeQuestion get q => widget.question;

  @override
  void initState() {
    super.initState();
    final r = Random();
    _tokens = [...q.answer, ...q.distractors];
    for (var i = 0; i < 10; i++) {
      _tokens.shuffle(r);
      if (!listEquals(_tokens.take(q.answer.length).toList(), q.answer)) break;
    }
  }

  @override
  bool get complete => _chosen.length == q.answer.length;

  @override
  bool evaluate() {
    setState(() {});
    return listEquals(_chosen.map((i) => _tokens[i]).toList(), q.answer);
  }

  void _place(int i, {int? at}) {
    if (widget.locked) return;
    setState(() {
      final old = _chosen.indexOf(i);
      if (old != -1) fumbles++;
      _chosen.remove(i);
      if (at == null) {
        _chosen.add(i);
      } else {
        var pos = at;
        if (old != -1 && old < at) pos--;
        _chosen.insert(pos.clamp(0, _chosen.length), i);
      }
    });
    widget.onReady(_chosen.isNotEmpty);
  }

  void _remove(int i) {
    if (widget.locked) return;
    setState(() {
      _chosen.remove(i);
      fumbles++;
    });
    widget.onReady(_chosen.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final letters = q.separator.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.stimulus != null) ...[Stimulus(q.stimulus!), const SizedBox(height: 20)],
        // Answer area
        DragTarget<Object>(
          onWillAcceptWithDetails: (d) => d.data is int && !widget.locked,
          onAcceptWithDetails: (d) => _place(d.data as int),
          builder: (context, cand, _) => AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 124),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: cand.isNotEmpty ? AppColors.blueLight : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                const Positioned.fill(child: CustomPaint(painter: _LinesPainter())),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  alignment: letters ? WrapAlignment.center : WrapAlignment.start,
                  children: [
                    for (var k = 0; k < _chosen.length; k++)
                      DragTarget<Object>(
                        onWillAcceptWithDetails: (d) =>
                            d.data is int && !widget.locked,
                        onAcceptWithDetails: (d) =>
                            _place(d.data as int, at: k),
                        builder: (context, c, _) => Padding(
                          padding: EdgeInsets.only(left: c.isNotEmpty ? 24 : 0),
                          child: WordChip(
                            text: _tokens[_chosen[k]],
                            dragData: _chosen[k],
                            draggable: !widget.locked,
                            onTap: widget.locked
                                ? null
                                : () => _remove(_chosen[k]),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        // Word bank
        DragTarget<Object>(
          onWillAcceptWithDetails: (d) =>
              d.data is int && _chosen.contains(d.data) && !widget.locked,
          onAcceptWithDetails: (d) => _remove(d.data as int),
          builder: (context, _, _) => Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _tokens.length; i++)
                _chosen.contains(i)
                    ? ChipPlaceholder(text: _tokens[i])
                    : WordChip(
                        text: _tokens[i],
                        dragData: i,
                        draggable: !widget.locked,
                        onTap: widget.locked ? null : () => _place(i),
                      ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.grey
      ..strokeWidth = 2;
    for (var y = 58.0; y < size.height; y += 58) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
