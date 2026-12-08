import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/game.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cartoon.dart';
import '../widgets/pressable.dart';
import 'activity.dart';

/// Colouring: pick a colour, tap an area of the picture to fill it.
/// Pictures are drawn in code on a 100×100 grid, so they stay sharp at any
/// size and need no image files.
class ColoringScreen extends StatelessWidget {
  const ColoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const ActivityBar(title: '🖍️ Tô màu'),
      body: LayoutBuilder(
        builder: (context, c) {
          final cols = (c.maxWidth / 170).floor().clamp(2, 5);
          return GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
            children: [
              for (final p in coloringPictures)
                OptionTile(
                  key: ValueKey('pic_${p.id}'),
                  padding: const EdgeInsets.all(10),
                  onTap: () => Navigator.of(context).push(CartoonRoute<void>(builder: (_) => ColoringPage(picture: p))),
                  child: Column(
                    children: [
                      Expanded(
                        child: CustomPaint(painter: _PicturePainter(p, const {}), size: Size.infinite),
                      ),
                      const SizedBox(height: 6),
                      Text(p.vi, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ColoringPage extends StatefulWidget {
  const ColoringPage({super.key, required this.picture});
  final ColoringPicture picture;

  @override
  State<ColoringPage> createState() => _ColoringPageState();
}

class _ColoringPageState extends State<ColoringPage> {
  static const palette = [
    Color(0xFFFF4B4B), Color(0xFFFF9600), Color(0xFFFFD43B), Color(0xFF58CC02), //
    Color(0xFF00CD9C), Color(0xFF1CB0F6), Color(0xFF3B5BDB), Color(0xFFCE82FF),
    Color(0xFFFF86D0), Color(0xFF8D5524), Color(0xFF9E9E9E), Color(0xFF2B2B2B),
    Color(0xFFFFFFFF),
  ];
  static const _names = [
    'màu đỏ',
    'màu cam',
    'màu vàng',
    'màu xanh lá',
    'màu xanh ngọc',
    'màu xanh da trời',
    'màu xanh dương',
    'màu tím',
    'màu hồng',
    'màu nâu',
    'màu xám',
    'màu đen',
    'màu trắng',
  ];

  final Map<int, Color> _fills = {};

  /// Every area coloured: celebrate by itself a moment later.
  Timer? _auto;
  bool _finishing = false;
  final List<(int, Color?)> _history = [];
  int _color = 0;

  ColoringPicture get p => widget.picture;

  String get _intro => coloringIntro(p);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Audio.instance.say(_intro));
  }

  void _tapAt(Offset local, Size size) {
    final side = min(size.width, size.height);
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final pt = (local - origin) / side * 100;
    for (var i = p.regions.length - 1; i >= 0; i--) {
      if (p.regions[i].contains(pt)) {
        final c = palette[_color];
        if (_fills[i] == c) return;
        setState(() {
          _history.add((i, _fills[i]));
          _fills[i] = c;
        });
        Audio.instance.sfx('tap');
        _auto?.cancel();
        if (_fills.length == p.regions.length) _auto = Timer(const Duration(milliseconds: 1500), _done);
        return;
      }
    }
  }

  void _undo() {
    if (_history.isEmpty) return;
    final (i, c) = _history.removeLast();
    setState(() => c == null ? _fills.remove(i) : _fills[i] = c);
  }

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }

  Future<void> _done() async {
    _auto?.cancel();
    if (_finishing || !mounted) return;
    final done = _fills.length / p.regions.length;
    if (done < 0.5) {
      Audio.instance.say('Tô thêm vài chỗ nữa nhé!');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Tô thêm vài chỗ nữa nhé! 🖍️')));
      return;
    }
    final name = AppScope.read(context).callName;
    _finishing = true;
    final again = await finishActivity(context, 'coloring', icon: '🖼️', message: 'Bức tranh đẹp quá, $name!', stars: done >= 0.9 ? 3 : 2);
    _finishing = false;
    if (!mounted) return;
    if (again) {
      setState(() {
        _fills.clear();
        _history.clear();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final en = Audio.instance.lang == Lang.en;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: ActivityBar(
        title: p.vi,
        onSpeak: () => Audio.instance.say(_intro),
        actions: [
          IconButton(
            tooltip: 'Hoàn tác',
            icon: const Icon(Icons.undo_rounded, size: 28),
            color: AppColors.text,
            onPressed: _history.isEmpty ? null : _undo,
          ),
          IconButton(
            tooltip: 'Xóa hết',
            icon: const Icon(Icons.delete_outline_rounded, size: 28),
            color: AppColors.text,
            onPressed: _fills.isEmpty
                ? null
                : () => setState(() {
                    _fills.clear();
                    _history.clear();
                  }),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth > c.maxHeight * 1.1;
            final canvas = Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, cc) => GestureDetector(
                  key: const ValueKey('coloringCanvas'),
                  onTapUp: (d) => _tapAt(d.localPosition, cc.biggest),
                  child: CustomPaint(painter: _PicturePainter(p, _fills), size: cc.biggest),
                ),
              ),
            );
            final colors = Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < palette.length; i++)
                  GestureDetector(
                    key: ValueKey('color_$i'),
                    onTap: () {
                      setState(() => _color = i);
                      if (!en) Audio.instance.say(_names[i]);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: _color == i ? 50 : 40,
                      height: _color == i ? 50 : 40,
                      decoration: BoxDecoration(
                        color: palette[i],
                        shape: BoxShape.circle,
                        border: Border.all(color: _color == i ? AppColors.text : AppColors.grey, width: _color == i ? 4 : 2),
                        boxShadow: _color == i ? const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))] : null,
                      ),
                    ),
                  ),
              ],
            );
            final done = ChunkyButton(key: const ValueKey('coloringDone'), label: '✅', onPressed: _fills.isEmpty ? null : _done);
            if (wide) {
              return Row(
                children: [
                  Expanded(child: canvas),
                  SizedBox(
                    width: 260,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [colors, const SizedBox(height: 24), done]),
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                Expanded(child: canvas),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: colors),
                Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 12), child: done),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PicturePainter extends CustomPainter {
  _PicturePainter(this.p, this.fills);
  final ColoringPicture p;
  final Map<int, Color> fills;

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height);
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..scale(side / 100);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF3A3A3A);
    for (var i = 0; i < p.regions.length; i++) {
      canvas.drawPath(p.regions[i], Paint()..color = fills[i] ?? Colors.white);
      canvas.drawPath(p.regions[i], line);
    }
    final detail = Paint()..color = const Color(0xFF3A3A3A);
    for (final d in p.details) {
      canvas.drawPath(d, d.fillType == PathFillType.evenOdd ? (Paint()..color = detail.color) : (line..strokeWidth = 1.2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PicturePainter old) => true;
}

/// A picture to colour: closed areas (drawn in order, later ones on top)
/// and fixed black details (eyes, smiles).
class ColoringPicture {
  ColoringPicture(this.id, this.vi, this.regions, [this.details = const []]);
  final String id;
  final String vi;
  final List<Path> regions;
  final List<Path> details;
}

// ------------------------------------------------------------ shape helpers

Path _rect(double x, double y, double w, double h, [double r = 0]) =>
    Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));
Path _circle(double cx, double cy, double r) => Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
Path _oval(double cx, double cy, double rx, double ry, [double deg = 0]) {
  final o = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2));
  final m = Matrix4.identity()
    ..translateByDouble(cx, cy, 0, 1)
    ..rotateZ(deg * pi / 180);
  return o.transform(m.storage);
}

Path _poly(List<double> xy) {
  final p = Path()..moveTo(xy[0], xy[1]);
  for (var i = 2; i < xy.length; i += 2) {
    p.lineTo(xy[i], xy[i + 1]);
  }
  return p..close();
}

/// A filled black dot (eyes): marked even-odd so the painter fills it.
Path _dot(double cx, double cy, double r) => _circle(cx, cy, r)..fillType = PathFillType.evenOdd;

/// An open curve (smiles, stems of details).
Path _curve(double x1, double y1, double cx, double cy, double x2, double y2) => Path()
  ..moveTo(x1, y1)
  ..quadraticBezierTo(cx, cy, x2, y2);

Path _star(double cx, double cy, double r1, double r2, [int n = 5]) {
  final pts = <double>[];
  for (var i = 0; i < n * 2; i++) {
    final a = -pi / 2 + i * pi / n;
    final r = i.isEven ? r1 : r2;
    pts
      ..add(cx + r * cos(a))
      ..add(cy + r * sin(a));
  }
  return _poly(pts);
}

/// One triangle ray of a sun at [deg] degrees around ([cx], [cy]).
Path _ray(double cx, double cy, double deg, double r1, double r2, [double spread = 11]) {
  Offset at(double d, double r) => Offset(cx + r * cos(d * pi / 180), cy + r * sin(d * pi / 180));
  final a = at(deg - spread, r1), b = at(deg, r2), c = at(deg + spread, r1);
  return _poly([a.dx, a.dy, b.dx, b.dy, c.dx, c.dy]);
}

/// Several circles merged into one area (clouds, tree crowns).
Path _blob(List<double> xyr) {
  var p = _circle(xyr[0], xyr[1], xyr[2]);
  for (var i = 3; i < xyr.length; i += 3) {
    p = Path.combine(PathOperation.union, p, _circle(xyr[i], xyr[i + 1], xyr[i + 2]));
  }
  return p;
}

/// A half ring (rainbow band): upper half between radii [r1] > [r2].
Path _band(double cx, double cy, double r1, double r2) => Path()
  ..moveTo(cx - r1, cy)
  ..arcTo(Rect.fromCircle(center: Offset(cx, cy), radius: r1), pi, pi, false)
  ..lineTo(cx + r2, cy)
  ..arcTo(Rect.fromCircle(center: Offset(cx, cy), radius: r2), 0, -pi, false)
  ..close();

/// The lower half of a circle (a slice of watermelon).
Path _bowl(double cx, double cy, double r) => Path()
  ..moveTo(cx - r, cy)
  ..arcTo(Rect.fromCircle(center: Offset(cx, cy), radius: r), pi, -pi, false)
  ..close();

/// The upper half of an ellipse (an umbrella).
Path _dome(double cx, double cy, double rx, double ry) => Path()
  ..moveTo(cx - rx, cy)
  ..arcTo(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), pi, pi, false)
  ..close();

final coloringPictures = <ColoringPicture>[
  ColoringPicture('house', 'Ngôi nhà', [
    _rect(0, 82, 100, 18),
    _circle(84, 16, 10),
    _rect(64, 22, 8, 18),
    _rect(20, 48, 56, 36),
    _poly([14, 50, 48, 18, 82, 50]),
    _rect(40, 60, 16, 24, 2),
    _rect(25, 56, 11, 11, 1),
    _rect(61, 56, 11, 11, 1),
    _circle(48, 36, 6),
  ]),
  ColoringPicture(
    'fish',
    'Chú cá',
    [
      _rect(0, 88, 100, 12),
      _poly([22, 50, 4, 32, 4, 68]),
      _oval(50, 50, 32, 20),
      _poly([42, 32, 54, 16, 62, 34]),
      _poly([46, 64, 56, 78, 60, 66]),
      _oval(42, 52, 5, 12),
      _oval(56, 52, 5, 13),
      _circle(88, 22, 4),
      _circle(80, 12, 3),
      _circle(92, 8, 2.5),
    ],
    [_dot(70, 45, 3), _curve(74, 56, 78, 58, 81, 54)],
  ),
  ColoringPicture(
    'flower',
    'Bông hoa',
    [
      _rect(47, 50, 6, 36),
      _oval(36, 66, 11, 5, -30),
      _oval(64, 72, 11, 5, 30),
      for (var i = 0; i < 6; i++) _oval(50 + 15 * cos(i * pi / 3), 34 + 15 * sin(i * pi / 3), 11, 7, i * 60),
      _circle(50, 34, 9),
      _poly([30, 82, 70, 82, 64, 98, 36, 98]),
    ],
    [_dot(47, 32, 1.4), _dot(53, 32, 1.4), _curve(46, 37, 50, 40, 54, 37)],
  ),
  ColoringPicture('car', 'Ô tô', [
    _rect(0, 84, 100, 16),
    _poly([28, 46, 36, 28, 66, 28, 76, 46]),
    _rect(8, 44, 84, 26, 8),
    _poly([36, 44, 41, 32, 50, 32, 50, 44]),
    _poly([54, 44, 54, 32, 63, 32, 70, 44]),
    _circle(28, 72, 11),
    _circle(72, 72, 11),
    _circle(28, 72, 4.5),
    _circle(72, 72, 4.5),
    _rect(86, 50, 6, 7, 2),
  ]),
  ColoringPicture(
    'butterfly',
    'Con bướm',
    [
      _oval(32, 36, 20, 16, -25),
      _oval(68, 36, 20, 16, 25),
      _oval(35, 64, 14, 12, 25),
      _oval(65, 64, 14, 12, -25),
      _circle(29, 34, 6),
      _circle(71, 34, 6),
      _circle(36, 65, 4.5),
      _circle(64, 65, 4.5),
      _oval(50, 52, 4.5, 24),
      _circle(50, 26, 6),
    ],
    [_curve(48, 21, 44, 12, 38, 10), _curve(52, 21, 56, 12, 62, 10), _dot(48, 25, 1.2), _dot(52, 25, 1.2)],
  ),
  ColoringPicture(
    'icecream',
    'Cây kem',
    [
      _poly([30, 52, 70, 52, 50, 96]),
      _circle(38, 46, 13),
      _circle(62, 46, 13),
      _circle(50, 32, 14),
      _circle(50, 14, 5),
      _poly([30, 52, 70, 52, 68, 58, 32, 58]),
    ],
    [_curve(36, 64, 50, 70, 64, 64), _curve(40, 76, 50, 80, 59, 76)],
  ),
  ColoringPicture('rocket', 'Tên lửa', [
    _star(14, 18, 6, 2.6),
    _star(86, 30, 5, 2.2),
    _star(18, 70, 4, 1.8),
    _poly([42, 78, 50, 98, 58, 78]),
    _poly([36, 56, 22, 78, 36, 74]),
    _poly([64, 56, 78, 78, 64, 74]),
    _rect(36, 30, 28, 48, 4),
    _poly([36, 32, 50, 6, 64, 32]),
    _circle(50, 46, 8),
    _rect(36, 66, 28, 6),
  ]),
  ColoringPicture('lantern', 'Đèn ông sao', [
    _rect(48, 66, 4, 34),
    _star(50, 40, 32, 14),
    _circle(50, 40, 10),
    _poly([30, 70, 34, 66, 38, 80, 34, 82]),
    _poly([70, 70, 66, 66, 62, 80, 66, 82]),
  ]),
  ColoringPicture(
    'turtle',
    'Chú rùa',
    [
      _rect(0, 86, 100, 14),
      _oval(82, 62, 10, 8),
      _oval(28, 78, 7, 5),
      _oval(66, 78, 7, 5),
      _oval(14, 66, 6, 3, 20),
      Path()
        ..moveTo(14, 74)
        ..quadraticBezierTo(48, 10, 80, 74)
        ..close(),
      _circle(47, 52, 8),
      _circle(32, 62, 5.5),
      _circle(62, 62, 5.5),
    ],
    [_dot(85, 60, 1.6), _curve(84, 65, 88, 67, 91, 63)],
  ),
  ColoringPicture(
    'cat',
    'Chú mèo',
    [
      _rect(0, 90, 100, 10),
      _oval(80, 64, 5, 17, 25),
      _oval(50, 72, 25, 18),
      _poly([31, 34, 33, 12, 46, 22]),
      _poly([54, 22, 67, 12, 69, 34]),
      _circle(50, 40, 20),
      _oval(40, 88, 8, 5),
      _oval(60, 88, 8, 5),
      _oval(50, 46, 4, 3),
    ],
    [
      _dot(42, 37, 2.4),
      _dot(58, 37, 2.4),
      _curve(45, 52, 50, 55, 55, 52),
      _curve(28, 44, 34, 45, 40, 46),
      _curve(28, 50, 34, 49, 40, 48),
      _curve(72, 44, 66, 45, 60, 46),
      _curve(72, 50, 66, 49, 60, 48),
    ],
  ),
  ColoringPicture(
    'sun',
    'Ông mặt trời',
    [
      for (var i = 0; i < 8; i++) _ray(50, 50, i * 45.0, 27, 47),
      _circle(50, 50, 25),
      _circle(37, 56, 4.5),
      _circle(63, 56, 4.5),
    ],
    [_dot(42, 45, 2.6), _dot(58, 45, 2.6), _curve(42, 58, 50, 66, 58, 58)],
  ),
  ColoringPicture('tree', 'Cây táo', [
    _rect(0, 88, 100, 12),
    _rect(44, 54, 12, 36, 2),
    _blob([50, 30, 22, 30, 44, 16, 70, 44, 16, 40, 52, 14, 60, 52, 14]),
    _circle(38, 30, 4.5),
    _circle(60, 24, 4.5),
    _circle(30, 48, 4.5),
    _circle(52, 42, 4.5),
    _circle(72, 46, 4.5),
    _circle(20, 84, 4.5),
  ]),
  ColoringPicture(
    'boat',
    'Thuyền buồm',
    [
      _rect(0, 76, 100, 24),
      _circle(84, 16, 9),
      _rect(48, 14, 3, 52),
      _poly([46, 18, 46, 60, 18, 60]),
      _poly([54, 24, 54, 60, 78, 60]),
      _poly([51, 14, 63, 18, 51, 22]),
      _poly([12, 64, 88, 64, 76, 82, 24, 82]),
      _circle(36, 72, 3.5),
      _circle(50, 72, 3.5),
      _circle(64, 72, 3.5),
    ],
    [_curve(10, 22, 15, 17, 20, 22), _curve(20, 22, 25, 17, 30, 22), _curve(4, 90, 12, 86, 20, 90), _curve(76, 92, 84, 88, 92, 92)],
  ),
  ColoringPicture(
    'chick',
    'Gà con',
    [
      _rect(0, 86, 100, 14),
      _circle(56, 62, 23),
      _poly([30, 26, 34, 18, 38, 25, 42, 17, 44, 27]),
      _circle(38, 38, 14),
      _oval(60, 64, 12, 8, -15),
      _poly([25, 35, 14, 40, 25, 45]),
    ],
    [
      _dot(34, 35, 2.2),
      _curve(50, 84, 50, 88, 46, 92),
      _curve(62, 84, 62, 88, 66, 92),
      _curve(78, 56, 86, 50, 84, 62),
    ],
  ),
  ColoringPicture(
    'apple',
    'Quả táo',
    [
      _rect(48, 14, 4, 18, 2),
      _oval(64, 20, 12, 6, -25),
      Path()
        ..moveTo(50, 36)
        ..cubicTo(30, 22, 8, 40, 16, 66)
        ..cubicTo(22, 86, 40, 94, 50, 88)
        ..cubicTo(60, 94, 78, 86, 84, 66)
        ..cubicTo(92, 40, 70, 22, 50, 36)
        ..close(),
      _oval(32, 54, 5, 10, 20),
    ],
    [_curve(56, 24, 64, 19, 74, 17)],
  ),
  ColoringPicture('train', 'Tàu hỏa', [
    _rect(0, 84, 100, 16),
    _circle(48, 24, 5),
    _circle(56, 13, 6.5),
    _rect(44, 32, 8, 18, 1),
    _rect(4, 48, 32, 28, 3),
    _rect(38, 48, 30, 28, 3),
    _rect(66, 28, 28, 48, 3),
    _rect(72, 34, 16, 13, 2),
    _rect(10, 54, 9, 9, 1),
    _rect(22, 54, 9, 9, 1),
    _circle(14, 78, 6),
    _circle(28, 78, 6),
    _circle(46, 78, 6),
    _circle(60, 78, 6),
    _circle(80, 77, 8),
  ]),
  ColoringPicture('rainbow', 'Cầu vồng', [
    _band(50, 76, 46, 39),
    _band(50, 76, 39, 32),
    _band(50, 76, 32, 25),
    _band(50, 76, 25, 18),
    _blob([8, 78, 9, 18, 74, 11, 28, 80, 8, 16, 84, 8]),
    _blob([92, 78, 9, 82, 74, 11, 72, 80, 8, 84, 84, 8]),
  ]),
  ColoringPicture(
    'snail',
    'Ốc sên',
    [
      _rect(0, 86, 100, 14),
      _rect(8, 68, 80, 16, 8),
      _circle(54, 52, 24),
      _circle(54, 52, 14),
      _circle(54, 52, 6),
    ],
    [
      _curve(16, 70, 14, 60, 10, 52),
      _curve(22, 70, 22, 60, 24, 52),
      _dot(10, 51, 2.2),
      _dot(24, 51, 2.2),
      _curve(10, 76, 14, 79, 18, 76),
    ],
  ),
  ColoringPicture(
    'umbrella',
    'Cái ô',
    [
      _oval(14, 14, 2.5, 4.5),
      _oval(86, 12, 2.5, 4.5),
      _oval(10, 78, 2.5, 4.5),
      _oval(88, 74, 2.5, 4.5),
      _rect(48, 50, 4, 32),
      _rect(36, 80, 16, 4, 2),
      _dome(50, 50, 40, 34),
      _poly([50, 16, 36, 50, 64, 50]),
      _circle(50, 15, 3),
    ],
  ),
  ColoringPicture('banhchung', 'Bánh chưng', [
    _oval(50, 86, 46, 9),
    _rect(18, 20, 64, 64, 4),
    _rect(29, 31, 42, 42, 2),
    _rect(46, 16, 8, 72, 1),
    _rect(14, 48, 72, 8, 1),
  ]),
  ColoringPicture(
    'pig',
    'Chú heo',
    [
      _rect(0, 88, 100, 12),
      _rect(40, 70, 9, 18, 3),
      _rect(70, 70, 9, 18, 3),
      _oval(60, 58, 30, 20),
      _poly([18, 36, 20, 20, 32, 30]),
      _circle(30, 48, 17),
      _poly([36, 32, 44, 22, 44, 38]),
      _oval(20, 52, 8, 6),
    ],
    [_dot(28, 42, 2.2), _dot(18, 52, 1.5), _dot(23, 52, 1.5), _curve(90, 52, 98, 46, 94, 56), _curve(28, 60, 32, 62, 36, 59)],
  ),
  ColoringPicture(
    'watermelon',
    'Dưa hấu',
    [
      _bowl(50, 40, 44),
      _bowl(50, 40, 38),
      _bowl(50, 40, 33),
    ],
    [
      _dot(36, 50, 2),
      _dot(50, 56, 2),
      _dot(64, 50, 2),
      _dot(43, 62, 2),
      _dot(57, 62, 2),
      _dot(50, 46, 2),
    ],
  ),
];

/// What the buddy says when a picture opens.
String coloringIntro(ColoringPicture p) => 'Mình cùng tô ${p.vi} nhé! Chọn một màu, rồi chạm vào hình để tô.';
