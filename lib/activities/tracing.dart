import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'activity.dart';

/// Tracing: follow a dotted line with a finger, from the green dot.
/// Lines, then digits, then capital letters. A shape counts as traced when
/// the finger has passed close to almost all of it without wandering off.
class TraceSet {
  const TraceSet({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.minAge,
    required this.color,
    required this.items,
  });

  final String id;
  final String icon;
  final String title;
  final String description;
  final int minAge;
  final Color color;
  final List<TraceItem> items;
}

/// One shape to trace: strokes drawn on a 100×100 grid, in order.
class TraceItem {
  TraceItem(this.label, this.speech, this.strokes);
  final String label;
  final String speech;
  final List<List<Offset>> strokes;
}

// ------------------------------------------------------------ stroke helpers

List<Offset> _line(List<double> xy) => [for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1])];

/// Points on an elliptical arc; angles in degrees, 0 = right, 90 = down
/// (screen coordinates). Goes backwards when [to] < [from].
List<Offset> _arc(double cx, double cy, double rx, double ry, double from, double to) {
  final n = max(8, ((to - from).abs() / 6).round());
  return [
    for (var i = 0; i <= n; i++)
      Offset(cx + rx * cos((from + (to - from) * i / n) * pi / 180), cy + ry * sin((from + (to - from) * i / n) * pi / 180)),
  ];
}

List<Offset> _join(List<List<Offset>> parts) => [for (final p in parts) ...p];

final _lines = <TraceItem>[
  TraceItem('|', 'nét sổ thẳng', [
    _line([50, 12, 50, 88]),
  ]),
  TraceItem('─', 'nét ngang', [
    _line([12, 50, 88, 50]),
  ]),
  TraceItem('╱', 'nét xiên', [
    _line([20, 85, 80, 15]),
  ]),
  TraceItem('⋀', 'nét núi', [
    _line([10, 80, 30, 25, 50, 80, 70, 25, 90, 80]),
  ]),
  TraceItem('∿', 'nét sóng', [
    [for (var x = 8.0; x <= 92; x += 2) Offset(x, 50 - 22 * sin((x - 8) / 84 * 2 * pi))],
  ]),
  TraceItem('◯', 'nét tròn', [_arc(50, 50, 34, 34, 270, -90)]),
  TraceItem('🌀', 'nét xoắn ốc', [
    [
      for (var a = 0.0; a <= 3 * 360; a += 8)
        Offset(50 + (4 + a / 1080 * 34) * cos(a * pi / 180), 50 + (4 + a / 1080 * 34) * sin(a * pi / 180)),
    ],
  ]),
];

final _digits = <TraceItem>[
  TraceItem('0', 'số không', [_arc(50, 50, 24, 38, 270, -90)]),
  TraceItem('1', 'số một', [
    _line([36, 28, 54, 12, 54, 88]),
  ]),
  TraceItem('2', 'số hai', [
    _join([
      _arc(50, 32, 22, 20, 190, 380),
      _line([26, 88, 76, 88]),
    ]),
  ]),
  TraceItem('3', 'số ba', [
    _join([_arc(50, 31, 20, 19, 200, 450), _arc(50, 69, 22, 19, 270, 520)]),
  ]),
  TraceItem('4', 'số bốn', [
    _line([62, 88, 62, 12, 22, 64, 80, 64]),
  ]),
  TraceItem('5', 'số năm', [
    _join([
      _line([72, 12, 34, 12, 32, 48]),
      _arc(50, 64, 22, 22, 220, 500),
    ]),
  ]),
  TraceItem('6', 'số sáu', [
    _join([
      _line([64, 12, 31, 58]),
      _arc(50, 64, 20, 21, 197, 557),
    ]),
  ]),
  TraceItem('7', 'số bảy', [
    _line([25, 14, 75, 14, 42, 88]),
  ]),
  TraceItem('8', 'số tám', [
    _join([_arc(50, 31, 17, 17, 90, 450), _arc(50, 68, 20, 20, 270, 630)]),
  ]),
  TraceItem('9', 'số chín', [
    _join([
      _arc(50, 34, 20, 20, 0, 360),
      _line([70, 34, 66, 88]),
    ]),
  ]),
];

final _letters = <TraceItem>[
  TraceItem('O', 'chữ o', [_arc(50, 50, 30, 38, 270, -90)]),
  TraceItem('C', 'chữ c', [_arc(52, 50, 30, 38, -40, -320)]),
  TraceItem('L', 'chữ e-lờ', [
    _line([32, 12, 32, 88, 74, 88]),
  ]),
  TraceItem('I', 'chữ i', [
    _line([50, 12, 50, 88]),
  ]),
  TraceItem('T', 'chữ tê', [
    _line([20, 14, 80, 14]),
    _line([50, 14, 50, 88]),
  ]),
  TraceItem('V', 'chữ vê', [
    _line([20, 12, 50, 88, 80, 12]),
  ]),
  TraceItem('U', 'chữ u', [
    _join([
      _line([26, 12, 26, 60]),
      _arc(50, 60, 24, 28, 180, 0),
      _line([74, 60, 74, 12]),
    ]),
  ]),
  TraceItem('H', 'chữ hát', [
    _line([28, 12, 28, 88]),
    _line([72, 12, 72, 88]),
    _line([28, 50, 72, 50]),
  ]),
  TraceItem('A', 'chữ a', [
    _line([18, 88, 50, 12, 82, 88]),
    _line([32, 60, 68, 60]),
  ]),
  TraceItem('E', 'chữ e', [
    _line([72, 12, 30, 12, 30, 88, 72, 88]),
    _line([30, 50, 64, 50]),
  ]),
  TraceItem('M', 'chữ em-mờ', [
    _line([16, 88, 16, 12, 50, 62, 84, 12, 84, 88]),
  ]),
  TraceItem('S', 'chữ ét-xì', [
    _join([_arc(50, 31, 22, 19, -20, -270), _arc(50, 69, 24, 19, -90, 160)]),
  ]),
];

final traceSets = <TraceSet>[
  TraceSet(
    id: 'lines',
    icon: '✏️',
    title: 'Tập tô nét',
    description: 'Nét thẳng, xiên, sóng, tròn: luyện tay trước khi viết.',
    minAge: 3,
    color: AppColors.orange,
    items: _lines,
  ),
  TraceSet(
    id: 'digits',
    icon: '🔢',
    title: 'Tô chữ số',
    description: 'Tô theo nét chấm các số từ 0 đến 9.',
    minAge: 4,
    color: AppColors.blue,
    items: _digits,
  ),
  TraceSet(
    id: 'letters',
    icon: '🔤',
    title: 'Tô chữ cái',
    description: 'Tô chữ in hoa O, C, L, T, A, M… theo đúng thứ tự nét.',
    minAge: 5,
    color: AppColors.purple,
    items: _letters,
  ),
];

// ------------------------------------------------------------ screen

class TracingScreen extends StatefulWidget {
  const TracingScreen({super.key, required this.set});
  final TraceSet set;

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  int _index = 0;

  /// Guide points per stroke, about 2 units apart, and whether each is covered.
  late List<List<Offset>> _guide;
  late List<List<bool>> _hit;

  /// Child's ink, in grid units.
  final List<List<Offset>> _ink = [];
  int _offGuide = 0;
  int _inkPoints = 0;
  bool _won = false;

  /// Where the canvas square sits in the widget.
  Rect _square = Rect.zero;

  TraceItem get _item => widget.set.items[_index];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _guide = [for (final s in _item.strokes) _resample(s, 2)];
    _hit = [for (final g in _guide) List.filled(g.length, false)];
    _ink.clear();
    _offGuide = 0;
    _inkPoints = 0;
    _won = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  void _speak() => Audio.instance.say(traceIntro(_item));

  static List<Offset> _resample(List<Offset> pts, double step) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final out = <Offset>[];
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d <= m.length; d += step) {
        out.add(m.getTangentForOffset(d)!.position);
      }
      out.add(m.getTangentForOffset(m.length)!.position);
    }
    return out;
  }

  Offset _toGrid(Offset local) => (local - _square.topLeft) / _square.width * 100;

  void _addPoint(Offset local) {
    if (_won) return;
    final p = _toGrid(local);
    _ink.last.add(p);
    _inkPoints++;
    var near = false;
    for (var s = 0; s < _guide.length; s++) {
      for (var i = 0; i < _guide[s].length; i++) {
        final d = (_guide[s][i] - p).distance;
        if (d < 8) _hit[s][i] = true;
        if (d < 13) near = true;
      }
    }
    if (!near) _offGuide++;
    setState(() {});
  }

  double get _progress {
    var n = 0, total = 0;
    for (final h in _hit) {
      total += h.length;
      n += h.where((b) => b).length;
    }
    return total == 0 ? 0 : n / total;
  }

  Future<void> _end() async {
    if (_won || _ink.isEmpty) return;
    // Scribbling over the whole board is not tracing.
    if (_inkPoints > 20 && _offGuide / _inkPoints > 0.35) {
      Audio.instance.say('Mình đi theo đường chấm nhé!');
      setState(_load);
      return;
    }
    if (_progress < 0.92) return;
    _won = true;
    Audio.instance.sfx('correct');
    final name = AppScope.read(context).callName;
    final last = _index == widget.set.items.length - 1;
    if (!last) {
      Audio.instance.say(_index.isEven ? 'Giỏi quá!' : 'Đúng rồi, $name!');
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() {
        _index++;
        _load();
      });
      return;
    }
    final again = await finishActivity(
      context,
      'trace_${widget.set.id}',
      icon: widget.set.icon,
      message: '$name tô hết rồi, khéo tay quá!',
    );
    if (!mounted) return;
    if (again) {
      setState(() {
        _index = 0;
        _load();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: ActivityBar(
        title: '${set.icon} ${set.title}',
        onSpeak: _speak,
        actions: [
          IconButton(
            tooltip: 'Tô lại',
            icon: const Icon(Icons.refresh_rounded, size: 28),
            color: AppColors.text,
            onPressed: () => setState(_load),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Which shape of the set: tap to jump.
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                itemCount: set.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => setState(() {
                    _index = i;
                    _load();
                  }),
                  child: Container(
                    width: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == _index ? set.color : (i < _index ? AppColors.greenLight : const Color(0xFFF7F7F7)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: i == _index ? set.color : AppColors.grey, width: 2),
                    ),
                    child: Text(
                      set.items[i].label,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: i == _index ? Colors.white : AppColors.text),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 10,
                  backgroundColor: AppColors.grey,
                  valueColor: AlwaysStoppedAnimation(set.color),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final side = min(c.maxWidth, c.maxHeight);
                    _square = Rect.fromLTWH((c.maxWidth - side) / 2, (c.maxHeight - side) / 2, side, side);
                    return GestureDetector(
                      key: const ValueKey('traceCanvas'),
                      onPanStart: (d) {
                        _ink.add([]);
                        _addPoint(d.localPosition);
                      },
                      onPanUpdate: (d) => _addPoint(d.localPosition),
                      onPanEnd: (_) => _end(),
                      child: CustomPaint(
                        size: c.biggest,
                        painter: _TracePainter(square: _square, guide: _guide, hit: _hit, ink: _ink, color: set.color, won: _won),
                      ),
                    );
                  },
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Đặt ngón tay vào chấm xanh rồi kéo theo đường chấm',
                style: TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({required this.square, required this.guide, required this.hit, required this.ink, required this.color, required this.won});
  final Rect square;
  final List<List<Offset>> guide;
  final List<List<bool>> hit;
  final List<List<Offset>> ink;
  final Color color;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(square, const Radius.circular(24)), Paint()..color = const Color(0xFFF9F9F9));
    canvas
      ..save()
      ..translate(square.left, square.top)
      ..scale(square.width / 100);

    // Wide pale road under the dots.
    final road = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = won ? AppColors.greenLight : const Color(0xFFEDEDED);
    for (final g in guide) {
      final p = Path()..addPolygon(g, false);
      canvas.drawPath(p, road);
    }
    // Dots: grey, coloured once traced.
    for (var s = 0; s < guide.length; s++) {
      for (var i = 0; i < guide[s].length; i += 2) {
        canvas.drawCircle(guide[s][i], 1.3, Paint()..color = hit[s][i] ? color : AppColors.greyDark);
      }
    }
    // Child's ink.
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.85);
    for (final stroke in ink) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 2.5, Paint()..color = pen.color);
      } else if (stroke.length > 1) {
        canvas.drawPath(Path()..addPolygon(stroke, false), pen);
      }
    }
    // Start of each stroke: numbered green dot, and an arrow showing the way.
    for (var s = 0; s < guide.length; s++) {
      final g = guide[s];
      final a = g.first;
      if (g.length > 3) {
        final dir = g[3] - g[0];
        final u = dir / dir.distance;
        final tip = a + u * 12;
        final arrow = Paint()
          ..color = AppColors.green
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(a + u * 7, tip, arrow);
        final side = Offset(-u.dy, u.dx);
        canvas
          ..drawLine(tip, tip - u * 3 + side * 2.4, arrow)
          ..drawLine(tip, tip - u * 3 - side * 2.4, arrow);
      }
      canvas.drawCircle(a, 5, Paint()..color = AppColors.green);
      final tp = TextPainter(
        text: TextSpan(
          text: '${s + 1}',
          style: const TextStyle(fontFamily: 'Nunito', fontSize: 6, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, a - Offset(tp.width / 2, tp.height / 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TracePainter old) => true;
}

/// What the buddy says for each shape to trace.
String traceIntro(TraceItem item) => 'Tô ${item.speech}. Bắt đầu từ chấm xanh nhé!';
