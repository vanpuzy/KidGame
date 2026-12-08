import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'activity.dart';
import 'folk_logic.dart';

/// Who plays the other side.
enum Opponent { computer, friend }

class _ModeBar extends StatelessWidget {
  const _ModeBar({required this.mode, required this.onMode, required this.onNew});
  final Opponent mode;
  final ValueChanged<Opponent> onMode;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          ChoiceChip(
            key: const ValueKey('vsComputer'),
            label: const Text('🤖 Chơi với máy', style: TextStyle(fontWeight: FontWeight.w800)),
            selected: mode == Opponent.computer,
            onSelected: (_) => onMode(Opponent.computer),
          ),
          ChoiceChip(
            key: const ValueKey('vsFriend'),
            label: const Text('👫 Hai bạn', style: TextStyle(fontWeight: FontWeight.w800)),
            selected: mode == Opponent.friend,
            onSelected: (_) => onMode(Opponent.friend),
          ),
          ActionChip(
            key: const ValueKey('newGame'),
            avatar: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Ván mới', style: TextStyle(fontWeight: FontWeight.w800)),
            onPressed: onNew,
          ),
        ],
      );
}

Future<void> _showRules(BuildContext context, String title, List<String> lines) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(l, style: const TextStyle(fontSize: 15, height: 1.3)),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đã hiểu'))],
      ),
    );

// ===================================================================== Ô ăn quan

class OAnQuanScreen extends StatefulWidget {
  const OAnQuanScreen({super.key, this.random});
  final Random? random;

  @override
  State<OAnQuanScreen> createState() => _OAnQuanScreenState();
}

class _OAnQuanScreenState extends State<OAnQuanScreen> {
  late final Random _r = widget.random ?? Random();
  Opponent _mode = Opponent.computer;
  OAnQuan _g = OAnQuan();

  /// Cell picked, waiting for a direction.
  int? _picked;

  /// Cell lit up while a move is shown step by step.
  int? _lit;
  bool _busy = false;
  bool _recorded = false;
  int _gen = 0;

  static const _rules = [
    '🎯 Mỗi bạn có 5 ô ở phía mình. Hai ô to ở hai đầu là ô quan, mỗi ô có 1 viên quan (bằng 10 sỏi).',
    '✋ Đến lượt, bé chạm một ô có sỏi ở phía mình, rồi chọn rải sang trái hay sang phải. Mỗi ô rải 1 viên.',
    '➡️ Rải hết mà ô kế tiếp còn sỏi thì bốc ô đó rải tiếp. Gặp ô quan thì dừng.',
    '🎉 Ô kế tiếp trống mà ô sau nữa có sỏi: bé được ăn hết ô đó! Cứ "một ô trống, một ô có sỏi" là ăn tiếp.',
    '🛑 Hai ô trống liền nhau thì hết lượt.',
    '🏁 Khi cả hai ô quan bị ăn hết thì ván kết thúc. Ai được nhiều sỏi hơn thì thắng.',
  ];

  String get _who => _g.turn == 0 ? 'Bé' : (_mode == Opponent.computer ? 'Máy' : 'Bạn');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Audio.instance.say('Ô ăn quan! Bé chạm một ô có sỏi ở hàng dưới, rồi chọn hướng rải nhé.');
    });
  }

  @override
  void dispose() {
    _gen++;
    super.dispose();
  }

  void _new() {
    _gen++;
    setState(() {
      _g = OAnQuan();
      _picked = null;
      _lit = null;
      _busy = false;
      _recorded = false;
    });
  }

  void _tap(int cell) {
    if (_busy || _g.over) return;
    if (_mode == Opponent.computer && _g.turn == 1) return;
    if (!_g.canPlay(cell)) {
      if (OAnQuan.sideOf(_g.turn).contains(cell)) Audio.instance.say('Ô này hết sỏi rồi, chọn ô khác nhé');
      return;
    }
    Audio.instance.sfx('pop');
    setState(() => _picked = cell);
  }

  Future<void> _play(int cell, int dir) async {
    final gen = _gen;
    // Work the move out on a copy, then show each step.
    final steps = <(OAnQuan, int, String)>[];
    final sim = OAnQuan.copy(_g);
    sim.play(cell, dir, onStep: (c, note) => steps.add((OAnQuan.copy(sim), c, note)));
    setState(() {
      _picked = null;
      _busy = true;
    });
    for (final (state, c, note) in steps) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _g = state;
        _lit = c < 0 ? null : c;
      });
      if (note == 'capture') {
        Audio.instance.sfx('star');
      } else if (note == 'sow') {
        Audio.instance.sfx('tap');
      }
      await Future<void>.delayed(Duration(milliseconds: note == 'capture' ? 700 : 260));
    }
    if (!mounted || gen != _gen) return;
    setState(() {
      _g = sim;
      _lit = null;
      _busy = false;
    });
    if (_g.over) {
      _finish();
    } else if (_mode == Opponent.computer && _g.turn == 1) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted || gen != _gen) return;
      final m = _g.bestMove(_r, easy: (AppScope.read(context).ageId ?? 2) < 3);
      await _play(m.$1, m.$2);
    } else {
      Audio.instance.say('Đến lượt ${_who.toLowerCase() == 'bé' ? AppScope.read(context).callName : _who.toLowerCase()}');
    }
  }

  Future<void> _finish() async {
    if (_recorded) return;
    _recorded = true;
    final w = _g.winner;
    final s = AppScope.read(context);
    final won = w == 0;
    final msg = w == null
        ? 'Hòa rồi! Hai bên bằng điểm.'
        : _mode == Opponent.computer
            ? (won ? '${s.callName} thắng rồi! Giỏi quá!' : 'Máy thắng ván này. Mình chơi lại nhé!')
            : (won ? 'Bạn hàng dưới thắng!' : 'Bạn hàng trên thắng!');
    s.recordSkill('dan_gian', won || _mode == Opponent.friend ? 1 : 0, 1);
    final again = await finishActivity(context, 'o_an_quan',
        icon: won ? '🏆' : '🪨', message: msg, stars: won || _mode == Opponent.friend ? 3 : 2);
    if (again && mounted) _new();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final top = _mode == Opponent.computer ? '🤖 Máy' : '👤 Bạn hàng trên';
    final bottom = '🧒 ${s.callName}';
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EC),
      appBar: ActivityBar(
        title: '🪨 Ô ăn quan',
        actions: [
          IconButton(
            tooltip: 'Luật chơi',
            icon: const Icon(Icons.help_outline_rounded, color: AppColors.orange, size: 28),
            onPressed: () => _showRules(context, 'Luật chơi Ô ăn quan', _rules),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _ModeBar(
              mode: _mode,
              onMode: (m) {
                _mode = m;
                _new();
              },
              onNew: _new,
            ),
            const SizedBox(height: 10),
            _scoreRow(top, 1),
            const SizedBox(height: 8),
            MaxWidth(width: 760, child: AspectRatio(aspectRatio: 2.3, child: _board())),
            const SizedBox(height: 8),
            _scoreRow(bottom, 0),
            const SizedBox(height: 12),
            if (_picked != null) _directions(),
            if (_picked == null)
              Text(
                _g.over
                    ? 'Hết ván!'
                    : _busy
                        ? 'Đang rải sỏi…'
                        : 'Lượt của $_who: chạm một ô có sỏi ở ${_g.turn == 0 ? 'hàng dưới' : 'hàng trên'}',
                key: const ValueKey('oaqStatus'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
          ],
        ),
      ),
    );
  }

  Widget _scoreRow(String name, int p) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: _g.turn == p && !_g.over ? AppColors.yellow.withValues(alpha: 0.35) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _g.turn == p && !_g.over ? AppColors.orange : AppColors.grey, width: 2),
            ),
            child: Text(
              '$name: ${_g.score(p)} điểm${_g.bigs[p] > 0 ? ' (${_g.bigs[p]} quan)' : ''}',
              key: ValueKey('oaqScore$p'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );

  Widget _directions() {
    final cell = _picked!;
    // On the top row +1 goes left on screen.
    final leftDir = cell >= 6 ? 1 : -1;
    return Row(
      children: [
        Expanded(
          child: ChunkyButton(key: const ValueKey('dirLeft'), label: '⬅️', onPressed: () => _play(cell, leftDir)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ChunkyButton(
            label: '✖',
            outlined: true,
            color: AppColors.greyDark,
            onPressed: () => setState(() => _picked = null),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ChunkyButton(key: const ValueKey('dirRight'), label: '➡️', onPressed: () => _play(cell, -leftDir)),
        ),
      ],
    );
  }

  Widget _board() {
    Widget cell(int i, {bool quan = false}) {
      final mine = OAnQuan.sideOf(_g.turn).contains(i);
      final playable = !_busy && !_g.over && _g.canPlay(i) && !(_mode == Opponent.computer && _g.turn == 1);
      final lit = _lit == i, picked = _picked == i;
      return GestureDetector(
        key: ValueKey('oaq_$i'),
        onTap: () => _tap(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: lit
                ? AppColors.yellow.withValues(alpha: 0.6)
                : picked
                    ? AppColors.blueLight
                    : const Color(0xFFF3E2C3),
            borderRadius: quan
                ? (i == 11
                    ? const BorderRadius.horizontal(left: Radius.circular(200))
                    : const BorderRadius.horizontal(right: Radius.circular(200)))
                : BorderRadius.circular(8),
            border: Border.all(
              color: picked ? AppColors.blue : (playable && mine ? AppColors.orange : const Color(0xFF8B5E34)),
              width: picked || (playable && mine) ? 3 : 2,
            ),
          ),
          child: _Seeds(count: _g.seeds[i], big: _g.big[i]),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 3, child: cell(11, quan: true)),
        Expanded(
          flex: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: Row(children: [for (final i in [10, 9, 8, 7, 6]) Expanded(child: cell(i))])),
              Expanded(child: Row(children: [for (final i in [0, 1, 2, 3, 4]) Expanded(child: cell(i))])),
            ],
          ),
        ),
        Expanded(flex: 3, child: cell(5, quan: true)),
      ],
    );
  }
}

/// Seeds in a cell: dots (up to 12), then a number.
class _Seeds extends StatelessWidget {
  const _Seeds({required this.count, required this.big});
  final int count;
  final bool big;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final d = max(6.0, min(c.maxWidth, c.maxHeight) / 6);
          return Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (big)
                    Container(
                      width: d * 2.4,
                      height: d * 2.4,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFF9E9E9E), Color(0xFF424242)]),
                      ),
                    ),
                  if (count > 0 && count <= 12)
                    Padding(
                      padding: const EdgeInsets.all(2),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (var k = 0; k < count; k++)
                            Container(
                              width: d,
                              height: d,
                              decoration: const BoxDecoration(color: Color(0xFF6D4C41), shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              if (count > 12 || count > 0 && c.maxHeight < 40)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                  child: Text('$count', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              if (count > 0 && count <= 12 && c.maxHeight >= 40)
                Positioned(
                  right: 3,
                  bottom: 1,
                  child: Text('$count',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF8B5E34))),
                ),
            ],
          );
        },
      );
}

// ======================================================================== Cờ gánh

class CoGanhScreen extends StatefulWidget {
  const CoGanhScreen({super.key, this.random});
  final Random? random;

  @override
  State<CoGanhScreen> createState() => _CoGanhScreenState();
}

class _CoGanhScreenState extends State<CoGanhScreen> {
  late final Random _r = widget.random ?? Random();
  Opponent _mode = Opponent.computer;
  CoGanh _g = CoGanh();
  Pt? _sel;
  Set<Pt> _flash = {};
  bool _busy = false;
  bool _recorded = false;
  int _gen = 0;

  /// The child plays blue (bottom, player 1); red (top) moves first.
  static const _kid = 1;

  static const _rules = [
    '🎯 Mỗi bên có 8 quân. Bé cầm quân xanh ở dưới, bên đỏ đi trước.',
    '👣 Mỗi lượt đi một quân sang điểm trống bên cạnh, theo đường kẻ (đường chéo chỉ có ở một số điểm).',
    '🧺 Gánh: đi vào giữa hai quân của đối thủ trên cùng một đường thẳng thì hai quân đó thành quân của bé.',
    '🔒 Vây: quân đối thủ bị vây kín, không còn đường đi, cũng thành quân của bé.',
    '🏆 Bên nào hết quân là thua.',
  ];

  bool get _kidTurn => _mode == Opponent.friend || _g.turn == _kid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Audio.instance.say('Cờ gánh! Bé cầm quân xanh. Đi vào giữa hai quân đỏ là gánh được cả hai quân!');
      _maybeComputer();
    });
  }

  @override
  void dispose() {
    _gen++;
    super.dispose();
  }

  void _new() {
    _gen++;
    setState(() {
      _g = CoGanh();
      _sel = null;
      _flash = {};
      _busy = false;
      _recorded = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeComputer());
  }

  Future<void> _maybeComputer() async {
    if (!mounted || _mode != Opponent.computer || _g.turn == _kid || _g.winner != null) return;
    final gen = _gen;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted || gen != _gen) return;
    final m = _g.bestMove(_r, easy: (AppScope.read(context).ageId ?? 2) < 4);
    _move(m.$1, m.$2);
    setState(() => _busy = false);
  }

  void _move(Pt from, Pt to) {
    final changed = _g.move(from, to);
    setState(() {
      _sel = null;
      _flash = changed.toSet();
    });
    if (changed.isNotEmpty) {
      Audio.instance.sfx('star');
      Audio.instance.say(changed.length >= 2 ? 'Gánh được ${changed.length} quân!' : 'Vây được ${changed.length} quân!');
    } else {
      Audio.instance.sfx('tap');
    }
    if (_g.winner != null) {
      _finish();
    } else {
      _maybeComputer();
    }
  }

  void _tap(Pt p) {
    if (_busy || _g.winner != null || !_kidTurn) return;
    final who = _g.board[p];
    if (who == _g.turn) {
      if (_g.targets(p).isEmpty) {
        Audio.instance.say('Quân này chưa đi được, chọn quân khác nhé');
        return;
      }
      Audio.instance.sfx('pop');
      setState(() => _sel = p);
      return;
    }
    final sel = _sel;
    if (sel != null && _g.targets(sel).contains(p)) _move(sel, p);
  }

  Future<void> _finish() async {
    if (_recorded) return;
    _recorded = true;
    final w = _g.winner!;
    final s = AppScope.read(context);
    final won = w == _kid;
    final msg = _mode == Opponent.computer
        ? (won ? '${s.callName} thắng rồi! Giỏi quá!' : 'Máy thắng ván này. Mình chơi lại nhé!')
        : (w == 1 ? 'Bên xanh thắng!' : 'Bên đỏ thắng!');
    s.recordSkill('dan_gian', won || _mode == Opponent.friend ? 1 : 0, 1);
    final again = await finishActivity(context, 'co_ganh',
        icon: won ? '🏆' : '♟️', message: msg, stars: won || _mode == Opponent.friend ? 3 : 2);
    if (again && mounted) _new();
  }

  @override
  Widget build(BuildContext context) {
    final w = _g.winner;
    final turnName = _g.turn == 0 ? (_mode == Opponent.computer ? 'Máy (đỏ)' : 'Bên đỏ') : 'Bên xanh';
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8EC),
      appBar: ActivityBar(
        title: '♟️ Cờ gánh',
        actions: [
          IconButton(
            tooltip: 'Luật chơi',
            icon: const Icon(Icons.help_outline_rounded, color: AppColors.orange, size: 28),
            onPressed: () => _showRules(context, 'Luật chơi Cờ gánh', _rules),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _ModeBar(
              mode: _mode,
              onMode: (m) {
                _mode = m;
                _new();
              },
              onNew: _new,
            ),
            const SizedBox(height: 10),
            Text(
              w != null ? (w == 1 ? 'Bên xanh thắng!' : 'Bên đỏ thắng!') : 'Lượt: $turnName',
              key: const ValueKey('cgStatus'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _g.turn == 0 ? AppColors.redDark : AppColors.blueDark,
              ),
            ),
            Text('🔴 ${_g.count(0)}   ·   🔵 ${_g.count(1)}',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            MaxWidth(width: 480, child: AspectRatio(aspectRatio: 1, child: _board())),
          ],
        ),
      ),
    );
  }

  Widget _board() => LayoutBuilder(
        builder: (context, c) {
          final side = min(c.maxWidth, c.maxHeight);
          final step = side / 5;
          Offset at(Pt p) => Offset(step * (p.$2 + 0.5), step * (p.$1 + 0.5));
          final targets = _sel == null ? const <Pt>[] : _g.targets(_sel!);
          final piece = step * 0.62;
          return Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _GanhBoardPainter(step))),
              for (var r = 0; r < 5; r++)
                for (var col = 0; col < 5; col++)
                  Positioned(
                    left: at((r, col)).dx - step / 2,
                    top: at((r, col)).dy - step / 2,
                    width: step,
                    height: step,
                    child: GestureDetector(
                      key: ValueKey('cg_${r}_$col'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _tap((r, col)),
                      child: Center(
                        child: _g.board.containsKey((r, col))
                            ? AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                width: piece,
                                height: piece,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _g.board[(r, col)] == 0 ? AppColors.red : AppColors.blue,
                                  border: Border.all(
                                    color: _sel == (r, col)
                                        ? AppColors.yellow
                                        : _flash.contains((r, col))
                                            ? Colors.white
                                            : Colors.black26,
                                    width: _sel == (r, col) || _flash.contains((r, col)) ? 5 : 2,
                                  ),
                                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 2))],
                                ),
                              )
                            : targets.contains((r, col))
                                ? Container(
                                    width: piece * 0.45,
                                    height: piece * 0.45,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (_g.turn == 0 ? AppColors.red : AppColors.blue).withValues(alpha: 0.35),
                                    ),
                                  )
                                : null,
                      ),
                    ),
                  ),
            ],
          );
        },
      );
}

class _GanhBoardPainter extends CustomPainter {
  _GanhBoardPainter(this.step);
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF8B5E34)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    Offset at(int r, int c) => Offset(step * (c + 0.5), step * (r + 0.5));
    for (var i = 0; i < 5; i++) {
      canvas.drawLine(at(i, 0), at(i, 4), p);
      canvas.drawLine(at(0, i), at(4, i), p);
    }
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 5; c++) {
        if ((r + c).isOdd) continue;
        if (r < 4 && c < 4) canvas.drawLine(at(r, c), at(r + 1, c + 1), p);
        if (r < 4 && c > 0) canvas.drawLine(at(r, c), at(r + 1, c - 1), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GanhBoardPainter old) => old.step != step;
}
