import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'activity.dart';

// =================================================================== Lật thẻ

/// Card sets for the memory game.
const memoryDecks = {
  'Con vật': ['🐶', '🐱', '🐰', '🐼', '🦁', '🐸', '🐵', '🐧'],
  'Quả': ['🍎', '🍌', '🍇', '🍉', '🍓', '🍊', '🍍', '🥭'],
  'Xe cộ': ['🚗', '🚌', '🚲', '✈️', '🚂', '🚁', '⛵', '🚀'],
};

/// Board sizes: (name, pairs, columns).
const memoryLevels = [('Dễ', 3, 3), ('Vừa', 6, 4), ('Khó', 8, 4)];

class MemoryCardsScreen extends StatefulWidget {
  const MemoryCardsScreen({super.key, this.random});
  final Random? random;

  @override
  State<MemoryCardsScreen> createState() => _MemoryCardsScreenState();
}

class _MemoryCardsScreenState extends State<MemoryCardsScreen> {
  late final Random _r = widget.random ?? Random();
  int _level = 0;
  String _deck = memoryDecks.keys.first;
  List<String> _cards = [];
  final Set<int> _open = {};
  final Set<int> _done = {};
  int _turns = 0;
  bool _busy = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    final age = AppScope.read(context).ageId ?? 1;
    _level = age <= 1 ? 0 : (age <= 3 ? 1 : 2);
    _deal();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Audio.instance.say('Lật hai thẻ giống nhau để ghép đôi nhé!');
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _deal() {
    _hide?.cancel();
    final pairs = memoryLevels[_level].$2;
    final pics = [...memoryDecks[_deck]!]..shuffle(_r);
    setState(() {
      _cards = [...pics.take(pairs), ...pics.take(pairs)]..shuffle(_r);
      _open.clear();
      _done.clear();
      _turns = 0;
      _busy = false;
    });
  }

  void _flip(int i) {
    if (_busy || _open.contains(i) || _done.contains(i)) return;
    Audio.instance.sfx('pop');
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    _turns++;
    final [a, b] = _open.toList();
    if (_cards[a] == _cards[b]) {
      Audio.instance.sfx('star');
      setState(() {
        _done.addAll([a, b]);
        _open.clear();
      });
      if (_done.length == _cards.length) _win();
    } else {
      _busy = true;
      _hide = Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() {
          _open.clear();
          _busy = false;
        });
      });
    }
  }

  Future<void> _win() async {
    final pairs = _cards.length ~/ 2;
    final stars = _turns <= pairs * 1.5 ? 3 : (_turns <= pairs * 2.5 ? 2 : 1);
    final s = AppScope.read(context);
    s.recordSkill('tri_nho', pairs, max(pairs, _turns));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final again = await finishActivity(context, 'lat_the',
        icon: '🃏', message: 'Ghép xong $pairs đôi sau $_turns lượt lật!', stars: stars);
    if (again && mounted) _deal();
  }

  @override
  Widget build(BuildContext context) {
    final cols = memoryLevels[_level].$3;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F0FF),
      appBar: const ActivityBar(title: '🃏 Lật thẻ'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < memoryLevels.length; i++)
                  ChoiceChip(
                    key: ValueKey('memLevel$i'),
                    label: Text('${memoryLevels[i].$1} · ${memoryLevels[i].$2} đôi',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    selected: _level == i,
                    onSelected: (_) {
                      _level = i;
                      _deal();
                    },
                  ),
                for (final d in memoryDecks.keys)
                  ChoiceChip(
                    label: Text(d, style: const TextStyle(fontWeight: FontWeight.w800)),
                    selected: _deck == d,
                    onSelected: (_) {
                      _deck = d;
                      _deal();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Lượt lật: $_turns',
                key: const ValueKey('memTurns'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            MaxWidth(
              width: 520,
              child: GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (var i = 0; i < _cards.length; i++)
                    _FlipCard(
                      key: ValueKey('mem_$i'),
                      face: _cards[i],
                      up: _open.contains(i) || _done.contains(i),
                      done: _done.contains(i),
                      onTap: () => _flip(i),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({super.key, required this.face, required this.up, required this.done, required this.onTap});
  final String face;
  final bool up;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: up ? 1 : 0),
          duration: const Duration(milliseconds: 300),
          builder: (context, v, _) {
            final showFace = v >= 0.5;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateY(pi * v),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(showFace ? pi : 0),
                child: Container(
                  decoration: BoxDecoration(
                    color: showFace ? (done ? AppColors.greenLight : Colors.white) : AppColors.purple,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: showFace ? (done ? AppColors.green : AppColors.grey) : AppColors.purpleDark, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(showFace ? face : '❓', style: const TextStyle(fontSize: 44)),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}

// ============================================================ Nhớ chuỗi màu

/// The four pads: (name, colour).
const colorPads = [
  ('đỏ', Color(0xFFFF4B4B)),
  ('vàng', Color(0xFFFFC800)),
  ('xanh lá', Color(0xFF58CC02)),
  ('xanh dương', Color(0xFF1CB0F6)),
];

class ColorSequenceScreen extends StatefulWidget {
  const ColorSequenceScreen({super.key, this.random, this.showStep = const Duration(milliseconds: 750)});
  final Random? random;
  final Duration showStep;

  /// Longest sequence: reaching it wins the round.
  static const goal = 8;

  @override
  State<ColorSequenceScreen> createState() => _ColorSequenceScreenState();
}

enum _Phase { ready, showing, input, over }

class _ColorSequenceScreenState extends State<ColorSequenceScreen> {
  late final Random _r = widget.random ?? Random();
  final List<int> _seq = [];
  int _pos = 0;
  int? _lit;
  _Phase _phase = _Phase.ready;
  int _best = 0;
  int _rounds = 0;
  int _gen = 0;

  int get _startLen => (AppScope.read(context).ageId ?? 1) <= 1 ? 2 : 3;

  @override
  void dispose() {
    _gen++;
    super.dispose();
  }

  void _start() {
    _seq
      ..clear()
      ..addAll(List.generate(_startLen, (_) => _r.nextInt(colorPads.length)));
    _best = 0;
    _rounds = 0;
    _show();
  }

  Future<void> _show() async {
    final gen = ++_gen;
    setState(() {
      _phase = _Phase.showing;
      _pos = 0;
    });
    Audio.instance.say('Bé nhìn kỹ nhé!');
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    for (final i in _seq) {
      if (!mounted || gen != _gen) return;
      setState(() => _lit = i);
      Audio.instance.say(colorPads[i].$1);
      await Future<void>.delayed(widget.showStep);
      if (!mounted || gen != _gen) return;
      setState(() => _lit = null);
      await Future<void>.delayed(widget.showStep * 0.4);
    }
    if (!mounted || gen != _gen) return;
    setState(() => _phase = _Phase.input);
    Audio.instance.say('Đến lượt bé! Chạm lại đúng thứ tự nhé');
  }

  Future<void> _tap(int i) async {
    if (_phase != _Phase.input) return;
    setState(() => _lit = i);
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted && _lit == i && _phase == _Phase.input) setState(() => _lit = null);
    });
    if (_seq[_pos] != i) {
      Audio.instance.sfx('wrong');
      _rounds++;
      setState(() => _phase = _Phase.over);
      await _end();
      return;
    }
    Audio.instance.sfx('tap');
    _pos++;
    if (_pos < _seq.length) return;
    _rounds++;
    _best = _seq.length;
    Audio.instance.sfx('star');
    if (_seq.length >= ColorSequenceScreen.goal) {
      setState(() => _phase = _Phase.over);
      await _end();
      return;
    }
    Audio.instance.say('Đúng rồi! Thêm một màu nữa nhé');
    _seq.add(_r.nextInt(colorPads.length));
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) _show();
  }

  Future<void> _end() async {
    final s = AppScope.read(context);
    // Rounds remembered right / rounds played.
    final right = max(0, _best - _startLen + 1);
    s.recordSkill('tri_nho', right, max(1, _rounds));
    final stars = _best >= 6 ? 3 : (_best >= 4 ? 2 : 1);
    final again = await finishActivity(context, 'chuoi_mau',
        icon: '🌈', message: _best == 0 ? 'Mình thử lại nhé!' : 'Bé nhớ được dãy $_best màu!', stars: stars);
    if (!mounted) return;
    if (again) {
      _start();
    } else {
      setState(() => _phase = _Phase.ready);
    }
  }

  @override
  Widget build(BuildContext context) {
    final msg = switch (_phase) {
      _Phase.ready => 'Nhớ thứ tự các màu sáng lên, rồi chạm lại giống hệt.',
      _Phase.showing => 'Nhìn kỹ nhé… (${_seq.length} màu)',
      _Phase.input => 'Đến lượt bé: ${_pos + 1}/${_seq.length}',
      _Phase.over => 'Bé nhớ được $_best màu!',
    };
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF0),
      appBar: const ActivityBar(title: '🌈 Nhớ chuỗi màu'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(msg,
                key: const ValueKey('seqStatus'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            MaxWidth(
              width: 420,
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                children: [
                  for (var i = 0; i < colorPads.length; i++)
                    GestureDetector(
                      key: ValueKey('pad_$i'),
                      onTap: () => _tap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: _lit == i ? colorPads[i].$2 : colorPads[i].$2.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: _lit == i ? Colors.white : colorPads[i].$2, width: _lit == i ? 8 : 4),
                          boxShadow: _lit == i ? [BoxShadow(color: colorPads[i].$2, blurRadius: 24)] : const [],
                        ),
                        alignment: Alignment.center,
                        child: Text(colorPads[i].$1,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _lit == i ? Colors.white : AppColors.text.withValues(alpha: 0.6))),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_phase == _Phase.ready || _phase == _Phase.over)
              MaxWidth(
                width: 320,
                child: ChunkyButton(key: const ValueKey('seqStart'), label: '▶️ Bắt đầu', onPressed: _start),
              ),
          ],
        ),
      ),
    );
  }
}
