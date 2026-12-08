import 'dart:math';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../data/content.dart';
import '../data/content_pack.dart';
import '../models/game.dart';
import '../theme.dart';

/// Renders a content string. Plain text/emoji are shown as text; "tokens"
/// draw pictures in code so the app needs no image assets:
///
/// `sil:E` silhouette · `halfL:E` `halfR:E` `halfT:E` `halfB:E` halves ·
/// `flip:E` mirror · `zoom:E` close-up · `sz:F:E` scaled · `st:SX:SY:E`
/// stretched · `rot:DEG:E` rotated · `ov:A,B,C` overlapping outlines ·
/// `clock:H:M` · `tf:N` ten-frame · `blocks:T:U` tens & ones · `dice:N` ·
/// `scale:L:R:TILT` balance · `cubes:2,1;1,3` stacked blocks ·
/// `map:N:r,c:E@r,c;...` robot grid · `mat:a,b;c,d` table ·
/// `dots:N:a-b,c-d` lines between dots of an N×N grid (dots numbered
/// row by row from 0) · `quad:rgby` a square of 2×2 coloured cells ·
/// `cross:C:dir` hundred-chart piece · `shapes:kind:N:seed` overlapping shapes ·
/// `pen:a,b:c,d` a, b inside a fenced pen and c, d outside · `hands:N` fingers ·
/// `img:PATH` picture file · `video:PATH` video (PATH under data/content/ or a URL).
///
/// A plain string that is a key in data/content/media.json with an image
/// (e.g. 🐄) is drawn with that image instead.
class Glyph extends StatelessWidget {
  const Glyph(this.text, {super.key, this.size, this.big = false, this.color});

  final String text;
  final double? size;
  final bool big;
  final Color? color;

  static final _tokenRe = RegExp(
      r'^(sil|halfL|halfR|halfT|halfB|flip|zoom|sz|st|rot|ov|clock|tf|blocks|dice|scale|cubes|dots|quad|map|mat|cross|shapes|pen|hands|img|video):(.*)$',
      dotAll: true);

  static bool isToken(String s) => _tokenRe.hasMatch(s);

  /// Whether a picture token appears anywhere in [s] (e.g. a sorting
  /// answer listing pictures): such text cannot be read aloud.
  static bool hasToken(String s) => _anyTokenRe.hasMatch(s);
  static final _anyTokenRe = RegExp(
      r'(^|[\s,:;.(])(sil|halfL|halfR|halfT|halfB|flip|zoom|sz|st|rot|ov|clock|tf|blocks|dice|scale|cubes|dots|quad|map|mat|cross|shapes|pen|hands|img|video):');

  /// Innermost emoji/text of a wrapper token (for speech and labels).
  static String core(String s) {
    final m = _tokenRe.firstMatch(s);
    if (m == null) return s;
    final kind = m.group(1)!, rest = m.group(2)!;
    switch (kind) {
      case 'sil' || 'halfL' || 'halfR' || 'halfT' || 'halfB' || 'flip' || 'zoom':
        return core(rest);
      case 'sz' || 'rot':
        return core(rest.substring(rest.indexOf(':') + 1));
      case 'st':
        final p = rest.split(':');
        return core(p.sublist(2).join(':'));
      default:
        return '';
    }
  }

  double _plainSize(String t) {
    final emoji = isEmojiText(t);
    final len = t.runes.length;
    if (size != null) return emoji ? size! : size! * 0.6;
    if (emoji) return len <= 2 ? (big ? 48 : 30) : (len <= 5 ? 24 : (len <= 12 ? 18 : 14));
    return big ? (len <= 3 ? 36 : (len <= 8 ? 24 : 18)) : 18;
  }

  @override
  Widget build(BuildContext context) {
    final m = _tokenRe.firstMatch(text);
    if (m == null) {
      final image = ContentPack.current?.media[text.trim()]?.image;
      if (image != null) {
        final side = _plainSize(text) * (isEmojiText(text) ? 1.25 : 2.5);
        return ContentImage(ContentPack.resolve(image), size: side);
      }
      return Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: _plainSize(text), fontWeight: FontWeight.w700, height: 1.2, color: color),
      );
    }
    final s = size ?? (big ? 48.0 : 30.0);
    final kind = m.group(1)!, rest = m.group(2)!;
    Widget inner(String t, [double? sz]) => Glyph(t, size: sz ?? s, big: big);
    switch (kind) {
      case 'sil':
        return ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF2B2B2B), BlendMode.srcIn), child: inner(rest));
      case 'halfL' || 'halfR':
        return ClipRect(
          child: Align(alignment: kind == 'halfL' ? Alignment.centerLeft : Alignment.centerRight, widthFactor: 0.5, child: inner(rest)),
        );
      case 'halfT' || 'halfB':
        return ClipRect(
          child: Align(alignment: kind == 'halfT' ? Alignment.topCenter : Alignment.bottomCenter, heightFactor: 0.5, child: inner(rest)),
        );
      case 'flip':
        return Transform.flip(flipX: true, child: inner(rest));
      case 'zoom':
        return ClipRRect(
          borderRadius: BorderRadius.circular(s * 0.3),
          child: SizedBox(
            width: s * 1.3,
            height: s * 1.3,
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: Transform.scale(scale: 3.2, child: inner(rest)),
            ),
          ),
        );
      case 'sz':
        final i = rest.indexOf(':');
        final f = double.tryParse(rest.substring(0, i)) ?? 1;
        return inner(rest.substring(i + 1), s * f);
      case 'st':
        final p = rest.split(':');
        final sx = double.tryParse(p[0]) ?? 1, sy = double.tryParse(p[1]) ?? 1;
        return SizedBox(
          width: s * 1.2 * sx,
          height: s * 1.2 * sy,
          child: FittedBox(fit: BoxFit.fill, child: inner(p.sublist(2).join(':'))),
        );
      case 'rot':
        final i = rest.indexOf(':');
        final deg = double.tryParse(rest.substring(0, i)) ?? 0;
        return Transform.rotate(angle: deg * pi / 180, child: inner(rest.substring(i + 1)));
      case 'ov':
        return _Overlap(items: rest.split(','), size: s * 1.4);
      case 'clock':
        final p = rest.split(':');
        return CustomPaint(
          size: Size.square(s * 3.2),
          painter: _ClockPainter(int.tryParse(p[0]) ?? 12, int.tryParse(p.length > 1 ? p[1] : '0') ?? 0),
        );
      case 'tf':
        return _TenFrame(n: int.tryParse(rest) ?? 0, cell: s * 0.9);
      case 'blocks':
        final p = rest.split(':');
        return _Blocks(tens: int.tryParse(p[0]) ?? 0, ones: int.tryParse(p[1]) ?? 0, unit: s * 0.32);
      case 'dice':
        return _Dice(n: int.tryParse(rest) ?? 1, size: s * 2.6);
      case 'scale':
        final p = rest.split(':');
        return _Balance(left: p[0], right: p[1], tilt: int.tryParse(p.length > 2 ? p[2] : '0') ?? 0, size: s);
      case 'cubes':
        final rows = rest.split(';').map((r) => r.split(',').map((x) => int.tryParse(x) ?? 0).toList()).toList();
        return CustomPaint(size: Size(s * 5.5, s * 4.2), painter: _CubesPainter(rows));
      case 'dots':
        final p = rest.split(':');
        final n = int.tryParse(p[0]) ?? 3;
        final segs = [
          for (final e in (p.length > 1 ? p[1] : '').split(','))
            if (e.contains('-')) (int.tryParse(e.split('-')[0]) ?? 0, int.tryParse(e.split('-')[1]) ?? 0),
        ];
        return CustomPaint(size: Size.square(s * 2.2), painter: _DotsPainter(n, segs, color ?? const Color(0xFF3B6FD8)));
      case 'quad':
        return CustomPaint(size: Size.square(s * 1.6), painter: _QuadPainter(rest));
      case 'map':
        return _RobotMap(spec: rest, cell: s * 1.4);
      case 'mat':
        final rows = rest.split(';').map((r) => r.split(',')).toList();
        return _Matrix(rows: rows, cell: s * 1.9);
      case 'cross':
        final p = rest.split(':');
        return _Cross(center: int.tryParse(p[0]) ?? 0, missing: p[1], cell: s * 1.8);
      case 'shapes':
        final p = rest.split(':');
        return CustomPaint(
          size: Size.square(s * 4.5),
          painter: _ShapesPainter(p[0], int.tryParse(p[1]) ?? 3, int.tryParse(p.length > 2 ? p[2] : '0') ?? 0),
        );
      case 'pen':
        final p = rest.split(':');
        List<String> items(int i) => p.length > i && p[i].isNotEmpty ? p[i].split(',') : const [];
        return _Pen(inside: items(0), outside: items(1), size: s);
      case 'hands':
        return _Hands(n: int.tryParse(rest) ?? 0, size: s);
      case 'img':
        return ContentImage(ContentPack.resolve(rest), size: big ? s * 3.4 : s * 1.6);
      case 'video':
        return ContentVideo(ContentPack.resolve(rest), width: s * 6.5);
    }
    return Text(text);
  }
}

/// A fenced pen with some things inside and others around it.
class _Pen extends StatelessWidget {
  const _Pen({required this.inside, required this.outside, required this.size});
  final List<String> inside, outside;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget item(String e) => Padding(padding: const EdgeInsets.all(4), child: Text(e, style: TextStyle(fontSize: size * 0.9)));
    final left = outside.take((outside.length + 1) ~/ 2).toList();
    final right = outside.skip(left.length).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(mainAxisSize: MainAxisSize.min, children: [for (final e in left) item(e)]),
        SizedBox(width: size * 0.3),
        Container(
          constraints: BoxConstraints(minWidth: size * 2.6, minHeight: size * 2.4),
          padding: EdgeInsets.all(size * 0.2),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(size * 0.25),
            border: Border.all(color: const Color(0xFFA0642A), width: 5),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            children: [for (final e in inside) item(e)],
          ),
        ),
        SizedBox(width: size * 0.3),
        Column(mainAxisSize: MainAxisSize.min, children: [for (final e in right) item(e)]),
      ],
    );
  }
}

/// Two hands showing [n] (0–10) raised fingers.
class _Hands extends StatelessWidget {
  const _Hands({required this.n, required this.size});
  final int n;
  final double size;

  @override
  Widget build(BuildContext context) {
    final k = n.clamp(0, 10);
    final first = min(k, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: Size(size * 2.2, size * 2.6), painter: _HandPainter(first, mirror: true)),
        if (k > 5) ...[
          SizedBox(width: size * 0.3),
          CustomPaint(size: Size(size * 2.2, size * 2.6), painter: _HandPainter(k - 5)),
        ],
      ],
    );
  }
}

class _HandPainter extends CustomPainter {
  _HandPainter(this.up, {this.mirror = false});
  final int up;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width, h = size.height;
    final skin = Paint()..color = const Color(0xFFFFCC99);
    final line = Paint()
      ..color = const Color(0xFFB9783F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final fw = w * 0.15;
    // Little finger .. index finger, then the thumb; raised in that order
    // from the index finger, like counting on fingers.
    const xs = [0.2, 0.37, 0.54, 0.71];
    const tall = [0.42, 0.55, 0.6, 0.55];
    final palm = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, h * 0.5, w * 0.68, h * 0.46), Radius.circular(w * 0.16));
    for (var i = 0; i < 4; i++) {
      final raised = _raised(i);
      final len = raised ? h * tall[i] : h * 0.12;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * xs[i] - fw / 2 + w * 0.06, h * 0.56 - len, fw, len + h * 0.1),
        Radius.circular(fw / 2),
      );
      canvas.drawRRect(r, skin);
      canvas.drawRRect(r, line);
    }
    canvas.drawRRect(palm, skin);
    canvas.drawRRect(palm, line);
    // Thumb: sticks out to the right when raised, tucked over the palm otherwise.
    final thumbUp = up >= 5;
    canvas.save();
    final pivot = Offset(w * 0.78, h * 0.78);
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(thumbUp ? -0.7 : -1.9);
    final thumb = RRect.fromRectAndRadius(Rect.fromLTWH(-fw / 2, -h * 0.34, fw * 1.1, h * 0.36), Radius.circular(fw / 2));
    canvas.drawRRect(thumb, skin);
    canvas.drawRRect(thumb, line);
    canvas.restore();
  }

  /// Index finger (i = 3) goes up first, then middle, ring, little.
  bool _raised(int i) => up >= 4 - i;

  @override
  bool shouldRepaint(_HandPainter old) => old.up != up || old.mirror != mirror;
}

/// Text to read aloud for a tapped content string ('' = say nothing, e.g.
/// counting pictures where speaking would give the answer away).
String speakableToken(String t, Lang lang) {
  if (Glyph.isToken(t)) {
    if (t.startsWith('clock:')) {
      final p = t.substring(6).split(':');
      final half = p.length > 1 && p[1] == '30';
      return lang == Lang.en ? (half ? 'half past ${p[0]}' : '${p[0]} o’clock') : (half ? '${p[0]} giờ rưỡi' : '${p[0]} giờ');
    }
    final c = Glyph.core(t);
    return c.isEmpty ? '' : speakableToken(c, lang);
  }
  final trimmed = t.trim();
  if (ContentPack.current?.media.containsKey(trimmed) ?? false) return nameIn(lang, trimmed);
  if (isEmojiText(trimmed)) {
    final n = nameIn(lang, trimmed);
    return n;
  }
  return trimmed;
}

class _Overlap extends StatelessWidget {
  const _Overlap({required this.items, required this.size});
  final List<String> items;
  final double size;

  @override
  Widget build(BuildContext context) {
    const offs = [Offset(-0.3, -0.15), Offset(0.28, -0.05), Offset(0, 0.28), Offset(-0.1, 0.1)];
    return SizedBox(
      width: size * 2.4,
      height: size * 2.2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < items.length; i++)
            Transform.translate(
              offset: offs[i % offs.length] * size,
              child: Opacity(
                opacity: 0.55,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(Color(0xFF3C3C3C), BlendMode.srcIn),
                  child: Text(items[i], style: TextStyle(fontSize: size)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.h, this.m);
  final int h, m;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    canvas.drawCircle(c, r, Paint()
      ..color = AppColors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    for (var i = 1; i <= 12; i++) {
      final a = -pi / 2 + i * pi / 6;
      final tp = TextPainter(
        text: TextSpan(text: '$i', style: TextStyle(fontFamily: 'Nunito', color: AppColors.text, fontSize: r * 0.2, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c + Offset(cos(a), sin(a)) * r * 0.78 - Offset(tp.width / 2, tp.height / 2));
    }
    void hand(double angle, double len, double w, Color col) {
      canvas.drawLine(c, c + Offset(cos(angle), sin(angle)) * len, Paint()
        ..color = col
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round);
    }

    hand(-pi / 2 + ((h % 12) + m / 60) * pi / 6, r * 0.45, 7, AppColors.red);
    hand(-pi / 2 + m * pi / 30, r * 0.7, 4, AppColors.text);
    canvas.drawCircle(c, 6, Paint()..color = AppColors.text);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.h != h || old.m != m;
}

class _TenFrame extends StatelessWidget {
  const _TenFrame({required this.n, required this.cell});
  final int n;
  final double cell;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(border: Border.all(color: AppColors.text, width: 3)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < 2; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var c = 0; c < 5; c++)
                    Container(
                      width: cell,
                      height: cell,
                      decoration: BoxDecoration(border: Border.all(color: AppColors.greyDark, width: 1.5)),
                      alignment: Alignment.center,
                      child: r * 5 + c < n
                          ? Container(
                              width: cell * 0.65,
                              height: cell * 0.65,
                              decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                            )
                          : null,
                    ),
                ],
              ),
          ],
        ),
      );
}

class _Blocks extends StatelessWidget {
  const _Blocks({required this.tens, required this.ones, required this.unit});
  final int tens, ones;
  final double unit;

  Widget _cube(Color c) => Container(
        width: unit,
        height: unit,
        margin: const EdgeInsets.all(0.5),
        decoration: BoxDecoration(color: c, border: Border.all(color: Colors.black26, width: 0.5)),
      );

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var t = 0; t < tens; t++)
            Padding(
              padding: EdgeInsets.only(right: unit * 0.4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < 10; i++) _cube(AppColors.blue)]),
            ),
          SizedBox(width: unit),
          SizedBox(
            width: unit * 3.3,
            child: Wrap(
              alignment: WrapAlignment.start,
              children: [for (var i = 0; i < ones; i++) _cube(AppColors.orange)],
            ),
          ),
        ],
      );
}

class _Dice extends StatelessWidget {
  const _Dice({required this.n, required this.size});
  final int n;
  final double size;

  static const _pos = {
    1: [(1, 1)],
    2: [(0, 0), (2, 2)],
    3: [(0, 0), (1, 1), (2, 2)],
    4: [(0, 0), (0, 2), (2, 0), (2, 2)],
    5: [(0, 0), (0, 2), (1, 1), (2, 0), (2, 2)],
    6: [(0, 0), (0, 2), (1, 0), (1, 2), (2, 0), (2, 2)],
  };

  @override
  Widget build(BuildContext context) {
    final dots = _pos[n.clamp(1, 6)]!;
    final d = size / 5;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.18),
        border: Border.all(color: AppColors.text, width: 3),
      ),
      child: Stack(
        children: [
          for (final (r, c) in dots)
            Positioned(
              left: size * (0.18 + c * 0.32) - d / 2 + d * 0.2,
              top: size * (0.18 + r * 0.32) - d / 2 + d * 0.2,
              child: Container(width: d, height: d, decoration: const BoxDecoration(color: AppColors.text, shape: BoxShape.circle)),
            ),
        ],
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.left, required this.right, required this.tilt, required this.size});
  final String left, right;
  final int tilt;
  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size * 6, h = size * 3.6;
    final dy = tilt * size * 0.45;
    Widget pan(String t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.yellow.withValues(alpha: 0.35),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
            border: const Border(bottom: BorderSide(color: AppColors.yellowDark, width: 4)),
          ),
          child: Glyph(t, size: size),
        );
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 0,
            child: CustomPaint(size: Size(size * 1.2, size * 1.4), painter: _TrianglePainter()),
          ),
          Positioned(
            top: h * 0.45,
            child: Transform.rotate(
              angle: atan2(-dy * 2, w * 0.8),
              child: Container(width: w * 0.85, height: 6, color: AppColors.text),
            ),
          ),
          Positioned(left: 0, top: h * 0.45 - size * 1.5 - dy, child: pan(left)),
          Positioned(right: 0, top: h * 0.45 - size * 1.5 + dy, child: pan(right)),
        ],
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(s.width / 2, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(p, Paint()..color = AppColors.greyDark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dots on an N×N grid with lines between some of them.
class _DotsPainter extends CustomPainter {
  _DotsPainter(this.n, this.segs, this.color);
  final int n;
  final List<(int, int)> segs;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.width / n;
    Offset at(int i) => Offset(gap * (i % n + 0.5), gap * (i ~/ n + 0.5));
    final frame = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(gap * 0.25));
    canvas.drawRRect(frame, Paint()..color = Colors.white);
    canvas.drawRRect(frame, Paint()
      ..color = const Color(0xFFD9D9E3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    final line = Paint()
      ..color = color
      ..strokeWidth = gap * 0.16
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in segs) {
      canvas.drawLine(at(a), at(b), line);
    }
    final dot = Paint()..color = const Color(0xFF333344);
    for (var i = 0; i < n * n; i++) {
      canvas.drawCircle(at(i), gap * 0.09, dot);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.n != n || old.segs != segs;
}

/// A square cut into 2×2 cells, one colour letter each (top-left,
/// top-right, bottom-left, bottom-right): r g b y o p k w.
class _QuadPainter extends CustomPainter {
  _QuadPainter(this.spec);
  final String spec;

  static const _colours = {
    'r': Color(0xFFE53935),
    'g': Color(0xFF43A047),
    'b': Color(0xFF1E88E5),
    'y': Color(0xFFFDD835),
    'o': Color(0xFFFB8C00),
    'p': Color(0xFF8E24AA),
    'k': Color(0xFF333333),
    'w': Color(0xFFFFFFFF),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.width / 2;
    for (var i = 0; i < 4 && i < spec.length; i++) {
      final r = Rect.fromLTWH(h * (i % 2), h * (i ~/ 2), h, h);
      canvas.drawRect(r, Paint()..color = _colours[spec[i]] ?? Colors.grey);
    }
    canvas.drawRect(Offset.zero & size, Paint()
      ..color = const Color(0xFF333333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    final mid = Paint()
      ..color = const Color(0xFF333333)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(h, 0), Offset(h, size.height), mid);
    canvas.drawLine(Offset(0, h), Offset(size.width, h), mid);
  }

  @override
  bool shouldRepaint(_QuadPainter old) => old.spec != spec;
}

class _CubesPainter extends CustomPainter {
  _CubesPainter(this.rows);
  final List<List<int>> rows;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = rows.map((r) => r.length).reduce(max);
    final maxH = rows.expand((r) => r).fold<int>(0, max);
    final depth = rows.length;
    final s = min(size.width / (cols + depth * 0.5 + 0.6), size.height / (maxH + depth * 0.5 + 0.6));
    final ox = (size.width - (cols + depth * 0.5) * s) / 2;
    final baseY = size.height - s * 0.3;
    final edge = Paint()
      ..color = const Color(0xFF7A4E1D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // Draw back rows first (r = depth-1 is farthest).
    for (var r = depth - 1; r >= 0; r--) {
      final row = rows[depth - 1 - r];
      for (var c = 0; c < row.length; c++) {
        for (var lvl = 0; lvl < row[c]; lvl++) {
          final x = ox + c * s + r * s * 0.5;
          final y = baseY - lvl * s - r * s * 0.5;
          final front = Rect.fromLTWH(x, y - s, s, s);
          final top = Path()
            ..moveTo(x, y - s)
            ..lineTo(x + s * 0.5, y - s * 1.5)
            ..lineTo(x + s * 1.5, y - s * 1.5)
            ..lineTo(x + s, y - s)
            ..close();
          final side = Path()
            ..moveTo(x + s, y)
            ..lineTo(x + s, y - s)
            ..lineTo(x + s * 1.5, y - s * 1.5)
            ..lineTo(x + s * 1.5, y - s * 0.5)
            ..close();
          canvas.drawRect(front, Paint()..color = const Color(0xFFE8B36A));
          canvas.drawPath(top, Paint()..color = const Color(0xFFF6D29A));
          canvas.drawPath(side, Paint()..color = const Color(0xFFC98E42));
          canvas.drawRect(front, edge);
          canvas.drawPath(top, edge);
          canvas.drawPath(side, edge);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CubesPainter old) => true;
}

class _RobotMap extends StatelessWidget {
  const _RobotMap({required this.spec, required this.cell});
  final String spec;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final p = spec.split(':');
    final n = int.tryParse(p[0]) ?? 4;
    final st = p[1].split(',').map(int.parse).toList();
    final items = <(int, int), String>{};
    for (final e in p.sublist(2).join(':').split(';')) {
      if (!e.contains('@')) continue;
      final at = e.split('@');
      final rc = at[1].split(',').map(int.parse).toList();
      items[(rc[0], rc[1])] = at[0];
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < n; r++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var c = 0; c < n; c++)
                Container(
                  width: cell,
                  height: cell,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (r + c).isEven ? const Color(0xFFF2FBEA) : Colors.white,
                    border: Border.all(color: AppColors.grey, width: 1.5),
                  ),
                  child: Text(
                    r == st[0] && c == st[1] ? '🤖' : (items[(r, c)] ?? ''),
                    style: TextStyle(fontSize: cell * 0.6),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Matrix extends StatelessWidget {
  const _Matrix({required this.rows, required this.cell});
  final List<List<String>> rows;
  final double cell;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in row)
                  Container(
                    width: cell,
                    height: cell,
                    margin: const EdgeInsets.all(2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c == '❓' ? AppColors.blueLight : (c == '_' ? Colors.transparent : Colors.white),
                      borderRadius: BorderRadius.circular(10),
                      border: c == '_' ? null : Border.all(color: c == '❓' ? AppColors.blueBorder : AppColors.grey, width: 2),
                    ),
                    child: c == '_' ? null : Glyph(c, size: cell * 0.5),
                  ),
              ],
            ),
        ],
      );
}

class _Cross extends StatelessWidget {
  const _Cross({required this.center, required this.missing, required this.cell});
  final int center;
  final String missing;
  final double cell;

  @override
  Widget build(BuildContext context) {
    String val(String d, int v) => d == missing ? '❓' : '$v';
    final rows = [
      ['_', val('u', center - 10), '_'],
      [val('l', center - 1), '$center', val('r', center + 1)],
      ['_', val('d', center + 10), '_'],
    ];
    return _Matrix(rows: rows, cell: cell);
  }
}

class _ShapesPainter extends CustomPainter {
  _ShapesPainter(this.kind, this.n, this.seed);
  final String kind;
  final int n, seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);
    const colors = [AppColors.red, AppColors.blue, AppColors.green, AppColors.purple, AppColors.orange];
    for (var i = 0; i < n; i++) {
      final w = size.width * (0.35 + r.nextDouble() * 0.4);
      final cx = size.width * (0.35 + r.nextDouble() * 0.3);
      final cy = size.height * (0.35 + r.nextDouble() * 0.3);
      final p = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5;
      switch (kind) {
        case 'circle':
          canvas.drawCircle(Offset(cx, cy), w / 2, p);
        case 'square':
          canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: w, height: w), p);
        default:
          final path = Path()
            ..moveTo(cx, cy - w / 2)
            ..lineTo(cx + w / 2, cy + w / 2.5)
            ..lineTo(cx - w / 2, cy + w / 2.5)
            ..close();
          canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(_ShapesPainter old) => old.seed != seed || old.n != n;
}

/// A picture from data/content/ (or a URL). Shows the path when missing so
/// a wrong file name is easy to spot.
class ContentImage extends StatelessWidget {
  const ContentImage(this.path, {super.key, required this.size});
  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext context, Object error, StackTrace? st) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          color: AppColors.redLight,
          child: Text('🖼️❌ ${path.split('/').last}',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: AppColors.redDark)),
        );
    return SizedBox(
      width: size,
      height: size,
      child: ContentPack.isUrl(path)
          ? Image.network(path, fit: BoxFit.contain, errorBuilder: broken)
          : Image.asset(path, fit: BoxFit.contain, errorBuilder: broken),
    );
  }
}

/// A video from data/content/ (or a URL): tap to play / pause.
class ContentVideo extends StatefulWidget {
  const ContentVideo(this.path, {super.key, required this.width});
  final String path;
  final double width;

  @override
  State<ContentVideo> createState() => _ContentVideoState();
}

class _ContentVideoState extends State<ContentVideo> {
  late final VideoPlayerController _c = ContentPack.isUrl(widget.path)
      ? VideoPlayerController.networkUrl(Uri.parse(widget.path))
      : VideoPlayerController.asset(widget.path);
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_update);
    _c.initialize().then((_) => _update(), onError: (_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  void _update() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c.removeListener(_update);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final v = _c.value;
    if (_failed || v.hasError) {
      return Container(
        width: w,
        height: w * 0.56,
        alignment: Alignment.center,
        color: AppColors.redLight,
        child: Text('🎬❌ ${widget.path.split('/').last}', style: const TextStyle(color: AppColors.redDark)),
      );
    }
    if (!v.isInitialized) {
      return SizedBox(width: w, height: w * 0.56, child: const Center(child: CircularProgressIndicator()));
    }
    return GestureDetector(
      onTap: () => v.isPlaying ? _c.pause() : _c.play(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: w,
          child: AspectRatio(
            aspectRatio: v.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                VideoPlayer(_c),
                if (!v.isPlaying)
                  Container(
                    color: Colors.black26,
                    alignment: Alignment.center,
                    child: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 64),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
