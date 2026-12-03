import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import '../pressable.dart';
import 'base.dart';

/// Drag items into 2–3 groups (or tap an item, then tap a group).
class SortView extends StatefulWidget {
  const SortView({super.key, required this.question, required this.locked, required this.onReady});

  final SortQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<SortView> createState() => _SortViewState();
}

class _SortViewState extends QuestionViewState<SortView> {
  late final List<(String, int)> _items;
  final Map<int, int> _placed = {};
  int? _selected;

  SortQuestion get q => widget.question;

  static const _colors = [
    (AppColors.blue, AppColors.blueLight),
    (AppColors.orange, Color(0xFFFFF0D9)),
    (AppColors.purple, Color(0xFFF6E8FF)),
  ];

  @override
  void initState() {
    super.initState();
    _items = [
      for (var g = 0; g < q.groups.length; g++)
        for (final s in q.items[g]) (s, g),
    ]..shuffle(Random());
  }

  @override
  bool evaluate() {
    setState(() {});
    return _items.indexed.every((e) => _placed[e.$1] == e.$2.$2);
  }

  void _put(int item, int? group) {
    if (widget.locked) return;
    setState(() {
      if (_placed.containsKey(item) && _placed[item] != group) fumbles++;
      if (group == null) {
        _placed.remove(item);
      } else {
        _placed[item] = group;
      }
      _selected = null;
    });
    Audio.instance.sfx('tap');
    widget.onReady(_placed.length == _items.length);
  }

  TileState _state(int i) {
    if (widget.locked) return _placed[i] == _items[i].$2 ? TileState.correct : TileState.wrong;
    return _selected == i ? TileState.selected : TileState.idle;
  }

  Widget _chip(int i) => WordChip(
        text: _items[i].$1,
        dragData: i,
        draggable: !widget.locked,
        state: _state(i),
        onTap: widget.locked ? null : () => setState(() => _selected = _selected == i ? null : i),
      );

  Widget _bin(int g) {
    final (color, light) = _colors[g % _colors.length];
    return DragTarget<Object>(
      onWillAcceptWithDetails: (d) => d.data is int && !widget.locked,
      onAcceptWithDetails: (d) => _put(d.data as int, g),
      builder: (context, cand, _) => GestureDetector(
        onTap: _selected == null ? () => Audio.instance.say(q.groups[g]) : () => _put(_selected!, g),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 170),
          decoration: BoxDecoration(
            color: cand.isNotEmpty || _selected != null ? light : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color, width: cand.isNotEmpty ? 4 : 2.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(15))),
                child: Text(
                  q.groups[g],
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: q.groups.length > 2 ? 15 : 17),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 8,
                  children: [
                    for (final e in _placed.entries)
                      if (e.value == g) _chip(e.key),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pool = [for (var i = 0; i < _items.length; i++) if (!_placed.containsKey(i)) i];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var g = 0; g < q.groups.length; g++) ...[
              if (g > 0) const SizedBox(width: 10),
              Expanded(child: _bin(g)),
            ],
          ],
        ),
        const SizedBox(height: 24),
        DragTarget<Object>(
          onWillAcceptWithDetails: (d) => d.data is int && _placed.containsKey(d.data) && !widget.locked,
          onAcceptWithDetails: (d) => _put(d.data as int, null),
          builder: (context, _, _) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 70),
            child: pool.isEmpty
                ? const Center(child: Text('👍', style: TextStyle(fontSize: 36)))
                : Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [for (final i in pool) _chip(i)],
                  ),
          ),
        ),
      ],
    );
  }
}
