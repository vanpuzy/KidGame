import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../pressable.dart';
import 'base.dart';

/// Put the right number of items on each plate with ➕ / ➖
/// (or tap an item to take it off).
class CounterView extends StatefulWidget {
  const CounterView({super.key, required this.question, required this.locked, required this.onReady});

  final CounterQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<CounterView> createState() => _CounterViewState();
}

class _CounterViewState extends QuestionViewState<CounterView> {
  late final List<int> _counts = [for (final p in widget.question.plates) p.start];

  CounterQuestion get q => widget.question;

  int get _used => _counts.fold(0, (a, b) => a + b);
  int? get _left => q.pool == null ? null : q.pool! - _used;

  bool get _right =>
      [for (var i = 0; i < q.plates.length; i++) !q.plates[i].editable || _counts[i] == q.plates[i].target].every((x) => x);

  /// Right: graded at once. Not yet: the child may still be counting, so
  /// wait until they stop tapping for a while.
  @override
  Duration get settle => _right ? const Duration(milliseconds: 700) : const Duration(seconds: 3);

  @override
  bool evaluate() {
    setState(() {});
    return _right;
  }

  void _change(int i, int d) {
    if (widget.locked) return;
    if (d > 0 && _left != null && _left! <= 0) return;
    if (_counts[i] + d < 0 || _counts[i] + d > 20) return;
    setState(() => _counts[i] += d);
    Audio.instance.say('${_counts[i]}');
    widget.onReady(true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.pool != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.yellow, width: 2),
            ),
            child: Text(
              _left! > 0 ? List.filled(_left!, q.item).join(' ') : '✅',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30),
            ),
          ),
        for (var i = 0; i < q.plates.length; i++) _plate(i),
      ],
    );
  }

  Widget _plate(int i) {
    final p = q.plates[i];
    final ok = widget.locked && _counts[i] == p.target;
    final bad = widget.locked && p.editable && _counts[i] != p.target;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bad ? AppColors.redLight : (ok && p.editable ? AppColors.greenLight : Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.editable ? AppColors.blueBorder : AppColors.grey, width: 2.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(p.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Wrap(
                spacing: 2,
                runSpacing: 2,
                children: [
                  for (var k = 0; k < _counts[i]; k++)
                    GestureDetector(
                      onTap: p.editable ? () => _change(i, -1) : null,
                      child: Text(q.item, style: const TextStyle(fontSize: 30)),
                    ),
                ],
              ),
            ),
          ),
          if (p.editable && !widget.locked)
            Column(
              children: [
                _btn('➕', () => _change(i, 1)),
                const SizedBox(height: 6),
                _btn('➖', () => _change(i, -1)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _btn(String t, VoidCallback onTap) => SizedBox(
        width: 52,
        child: OptionTile(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Center(child: Text(t, style: const TextStyle(fontSize: 20))),
        ),
      );
}
