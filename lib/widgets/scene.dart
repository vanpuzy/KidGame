import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../services/audio.dart';

/// Living cartoon backdrops, drawn in code: a smiling sun or moon, drifting
/// clouds with faces, birds, rolling hills with swaying flowers, waves with
/// a boat and a jumping fish, twinkling stars. Tapping the sun, the moon, a
/// cloud or the fish makes it react, the way picture-book apps reward
/// curious taps.
enum SceneKind {
  meadow(Color(0xFF7FD3FF), Color(0xFFD9F4FF), Color(0xFF8BD86A), Color(0xFF5FBF4A)),
  sea(Color(0xFF6CC8FF), Color(0xFFE2F7FF), Color(0xFF3FA9F5), Color(0xFF2389D9)),
  sunset(Color(0xFFFF9E7A), Color(0xFFFFE3B3), Color(0xFFB77BD9), Color(0xFF8E5BC2)),
  night(Color(0xFF243A7A), Color(0xFF5B6FB8), Color(0xFF3B5BA0), Color(0xFF2C4682));

  const SceneKind(this.skyTop, this.skyBottom, this.far, this.near);
  final Color skyTop;
  final Color skyBottom;
  final Color far;
  final Color near;

  bool get dark => this == night;

  /// A different backdrop for each game, so every "episode" looks new.
  static SceneKind forCode(String code) {
    if (code.isEmpty) return meadow;
    final h = code.codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0x7fffffff);
    return const [meadow, sea, meadow, sunset, sea, night][h % 6];
  }
}

class CartoonScene extends StatefulWidget {
  const CartoonScene({super.key, this.kind = SceneKind.meadow, this.ground = true, this.child});
  final SceneKind kind;

  /// Hills (or sea) along the bottom.
  final bool ground;
  final Widget? child;

  @override
  State<CartoonScene> createState() => _CartoonSceneState();
}

class _CartoonSceneState extends State<CartoonScene> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);

  /// Times of the last pokes: sun/moon, each cloud, the fish.
  double _sunPoke = -9, _fishPoke = -9;
  final _cloudPoke = List<double>.filled(4, -9);
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  void _tap(TapUpDetails d) {
    final p = d.localPosition;
    final t = _time.value;
    final g = _Geo(_size, t, widget.kind, widget.ground);
    if ((p - g.sun).distance < g.sunR * 1.6) {
      _sunPoke = t;
      Audio.instance.sfx('boing');
      return;
    }
    for (var i = 0; i < 4; i++) {
      final c = g.cloud(i);
      if ((p - c).distance < g.cloudW(i) * 0.6) {
        _cloudPoke[i] = t;
        Audio.instance.sfx('pop');
        return;
      }
    }
    if (widget.kind == SceneKind.sea && widget.ground && p.dy > g.groundY) {
      _fishPoke = t;
      Audio.instance.sfx('pop');
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        _size = c.biggest;
        return GestureDetector(
          // Tap-up only fires when nothing on top (a button, an answer)
          // took the tap, so the sky never steals a child's answer.
          behavior: HitTestBehavior.translucent,
          onTapUp: _tap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _time,
                  builder: (context, _) => CustomPaint(
                    painter: _ScenePainter(
                      kind: widget.kind,
                      ground: widget.ground,
                      t: _time.value,
                      sunPoke: _time.value - _sunPoke,
                      cloudPoke: [for (final c in _cloudPoke) _time.value - c],
                      fishPoke: _time.value - _fishPoke,
                    ),
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        );
      });
}

/// Where things are, shared by the painter and the tap test.
class _Geo {
  _Geo(this.size, this.t, this.kind, this.ground);
  final Size size;
  final double t;
  final SceneKind kind;
  final bool ground;

  double get w => size.width;
  double get h => size.height;
  double get groundY => ground ? h - min(170.0, h * 0.22) : h + 50;
  double get sunR => min(46.0, w * 0.09);
  Offset get sun => Offset(w - sunR * 2.2, sunR * 2.0 + 6);

  static const _cloudSpeed = [14.0, 9.0, 18.0, 11.0];
  static const _cloudY = [0.07, 0.16, 0.26, 0.36];
  double cloudW(int i) => min(160.0, w * 0.28) * (0.75 + (i % 3) * 0.15);
  Offset cloud(int i) {
    final span = w + cloudW(i) * 2;
    final x = (t * _cloudSpeed[i] + i * span / 4) % span - cloudW(i);
    return Offset(x, min(h * _cloudY[i], groundY - 60) + 30);
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.kind,
    required this.ground,
    required this.t,
    required this.sunPoke,
    required this.cloudPoke,
    required this.fishPoke,
  });
  final SceneKind kind;
  final bool ground;
  final double t;
  final double sunPoke;
  final List<double> cloudPoke;
  final double fishPoke;

  static const _ink = Color(0xFF3A2E39);

  @override
  void paint(Canvas canvas, Size size) {
    final g = _Geo(size, t, kind, ground);
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kind.skyTop, kind.skyBottom],
          ).createShader(rect));

    if (kind.dark) _stars(canvas, g);
    _sun(canvas, g);
    for (var i = 0; i < 4; i++) {
      _cloud(canvas, g, i);
    }
    if (!kind.dark) _birds(canvas, g);
    if (!ground) return;
    if (kind == SceneKind.sea) {
      _sea(canvas, g);
    } else {
      _hills(canvas, g);
    }
  }

  void _stars(Canvas c, _Geo g) {
    final r = Random(5);
    for (var i = 0; i < 40; i++) {
      final p = Offset(r.nextDouble() * g.w, r.nextDouble() * g.groundY * 0.8);
      final tw = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * (1.5 + r.nextDouble() * 2) + i));
      c.drawCircle(p, 1.2 + r.nextDouble() * 1.6, Paint()..color = Colors.white.withValues(alpha: tw));
    }
  }

  void _sun(Canvas c, _Geo g) {
    final moon = kind.dark;
    final poke = sunPoke < 1.2 ? sunPoke / 1.2 : -1.0;
    final o = g.sun;
    final r = g.sunR * (poke >= 0 ? 1 + sin(poke * pi * 3) * 0.15 * (1 - poke) : 1);
    c.save();
    c.translate(o.dx, o.dy);
    if (!moon) {
      // Rays turn slowly, and spin fast when tapped.
      c.save();
      c.rotate(t * 0.25 + (poke >= 0 ? Curves.easeOut.transform(poke) * pi * 2 : 0));
      final ray = Paint()..color = const Color(0xFFFFD43B);
      for (var i = 0; i < 12; i++) {
        c.save();
        c.rotate(i * pi / 6);
        final len = r * (0.45 + 0.12 * sin(t * 3 + i));
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-r * 0.09, -r * 1.22 - len, r * 0.18, len), Radius.circular(r * 0.09)), ray);
        c.restore();
      }
      c.restore();
    }
    c.drawCircle(Offset.zero, r * 1.25, Paint()..color = (moon ? Colors.white : const Color(0xFFFFE066)).withValues(alpha: 0.25));
    c.drawCircle(Offset.zero, r, Paint()..color = moon ? const Color(0xFFFFF6C9) : const Color(0xFFFFD43B));
    if (moon) {
      c.drawCircle(Offset(r * 0.35, -r * 0.3), r * 0.16, Paint()..color = const Color(0xFFEDE3A8));
      c.drawCircle(Offset(-r * 0.4, r * 0.35), r * 0.1, Paint()..color = const Color(0xFFEDE3A8));
    }
    // A sleepy or happy face; a big grin when poked.
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.6, r * 0.07)
      ..strokeCap = StrokeCap.round;
    final blink = (t % 4.0) < 0.15;
    for (final s in [-1.0, 1.0]) {
      final e = Offset(s * r * 0.32, -r * 0.12);
      if (moon || blink || poke >= 0) {
        c.drawArc(Rect.fromCenter(center: e, width: r * 0.28, height: r * 0.2), moon ? 0.2 : pi + 0.2, pi - 0.4, false, ink);
      } else {
        c.drawCircle(e, r * 0.08, Paint()..color = _ink);
      }
    }
    c.drawArc(Rect.fromCenter(center: Offset(0, r * 0.18), width: r * (poke >= 0 ? 0.7 : 0.5), height: r * (poke >= 0 ? 0.5 : 0.3)), 0.2,
        pi - 0.4, false, ink);
    c.drawCircle(Offset(-r * 0.55, r * 0.2), r * 0.12, Paint()..color = const Color(0x55FF6F91));
    c.drawCircle(Offset(r * 0.55, r * 0.2), r * 0.12, Paint()..color = const Color(0x55FF6F91));
    c.restore();
  }

  void _cloud(Canvas c, _Geo g, int i) {
    final o = g.cloud(i);
    final w = g.cloudW(i);
    final poke = cloudPoke[i] < 0.8 ? cloudPoke[i] / 0.8 : -1.0;
    final s = poke >= 0 ? 1 + sin(poke * pi * 2.5) * 0.18 * (1 - poke) : 1.0;
    c.save();
    c.translate(o.dx, o.dy + sin(t * 0.8 + i) * 3);
    c.scale(s, 1 / s);
    final fill = Paint()..color = kind.dark ? const Color(0xFF7D8CC4).withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.95);
    final hh = w * 0.38;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, hh * 0.2), width: w, height: hh * 0.75), Radius.circular(hh)), fill);
    c.drawCircle(Offset(-w * 0.2, 0), hh * 0.48, fill);
    c.drawCircle(Offset(w * 0.1, -hh * 0.2), hh * 0.62, fill);
    c.drawCircle(Offset(w * 0.32, hh * 0.05), hh * 0.4, fill);
    // Every other cloud has a little face.
    if (i.isEven && !kind.dark) {
      final eye = Paint()..color = const Color(0xFF6B7A99);
      final shut = poke >= 0 || (t + i) % 5 < 0.15;
      for (final x in [-0.08, 0.14]) {
        if (shut) {
          c.drawLine(Offset(w * x - 3, hh * 0.08), Offset(w * x + 3, hh * 0.08), eye..strokeWidth = 2);
        } else {
          c.drawCircle(Offset(w * x, hh * 0.08), 2.6, eye);
        }
      }
      c.drawArc(Rect.fromCenter(center: Offset(w * 0.03, hh * 0.2), width: 10, height: 7), 0.2, pi - 0.4, false,
          Paint()
            ..color = const Color(0xFF6B7A99)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round);
    }
    c.restore();
  }

  void _birds(Canvas c, _Geo g) {
    final span = g.w + 200;
    for (var i = 0; i < 2; i++) {
      final x = (t * (40 + i * 12) + i * 300) % span - 100;
      final y = g.h * 0.12 + i * 30 + sin(t * 1.3 + i) * 10;
      final flap = sin(t * 9 + i * 2) * 6;
      final p = Paint()
        ..color = const Color(0xFF4A4E69)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      c.drawPath(
          Path()
            ..moveTo(x - 10, y - flap)
            ..quadraticBezierTo(x - 5, y - 4, x, y)
            ..quadraticBezierTo(x + 5, y - 4, x + 10, y - flap),
          p);
    }
  }

  Path _wave(_Geo g, double base, double amp, double len, double phase) {
    final p = Path()..moveTo(0, g.h);
    for (var x = 0.0; x <= g.w + 8; x += 8) {
      p.lineTo(x, base + sin(x / len + phase) * amp);
    }
    return p
      ..lineTo(g.w, g.h)
      ..close();
  }

  void _hills(Canvas c, _Geo g) {
    final y = g.groundY;
    c.drawPath(_wave(g, y, 22, 90, 0.5), Paint()..color = kind.far);
    c.drawPath(_wave(g, y + 40, 16, 70, 2.0), Paint()..color = kind.near);
    // Flowers and grass sway in the wind.
    final r = Random(11);
    const petals = [Color(0xFFFF6F91), Color(0xFFFFD43B), Color(0xFFFFFFFF), Color(0xFFCE82FF)];
    for (var i = 0; i < (g.w / 55).ceil(); i++) {
      final x = i * 55.0 + r.nextDouble() * 30;
      final base = y + 40 + sin(x / 70 + 2.0) * 16 + 14 + r.nextDouble() * 30;
      if (base > g.h) continue;
      final sway = sin(t * 2 + i) * 4;
      final stem = Paint()
        ..color = const Color(0xFF3E9A3A)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      final top = Offset(x + sway, base - 18);
      c.drawLine(Offset(x, base), top, stem);
      if (i % 3 == 0) continue; // just grass
      final col = petals[i % petals.length];
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5 + t * 0.5;
        c.drawCircle(top + Offset(cos(a), sin(a)) * 5, 4, Paint()..color = kind.dark ? col.withValues(alpha: 0.6) : col);
      }
      c.drawCircle(top, 3, Paint()..color = const Color(0xFFFFA94D));
    }
  }

  void _sea(Canvas c, _Geo g) {
    final y = g.groundY;
    c.drawPath(_wave(g, y, 7, 40, t * 1.5), Paint()..color = kind.far);
    // A little boat bobbing on the waves.
    final bx = (t * 12) % (g.w + 120) - 60;
    final by = y + sin(bx / 40 + t * 1.5) * 7 - 4;
    c.save();
    c.translate(bx, by);
    c.rotate(cos(bx / 40 + t * 1.5) * 0.12);
    c.drawPath(
        Path()
          ..moveTo(-26, 0)
          ..lineTo(26, 0)
          ..lineTo(18, 12)
          ..lineTo(-18, 12)
          ..close(),
        Paint()..color = const Color(0xFFE8590C));
    c.drawLine(const Offset(0, 0), const Offset(0, -34), Paint()
      ..color = const Color(0xFF5C3D2E)
      ..strokeWidth = 2.5);
    c.drawPath(
        Path()
          ..moveTo(2, -32)
          ..lineTo(22, -6)
          ..lineTo(2, -6)
          ..close(),
        Paint()..color = Colors.white);
    c.restore();
    // The fish jumps every few seconds, or right away when the sea is tapped.
    final cyc = fishPoke < 1.1 ? fishPoke : (t % 6.0) - 4.9;
    if (cyc >= 0 && cyc < 1.1) {
      final k = cyc / 1.1;
      final fx = g.w * 0.3 + k * 70;
      final fy = y + 20 - sin(k * pi) * 70;
      c.save();
      c.translate(fx, fy);
      c.rotate(-pi / 4 + k * pi / 2);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 16), Paint()..color = const Color(0xFFFFA94D));
      c.drawPath(
          Path()
            ..moveTo(-13, 0)
            ..lineTo(-24, -8)
            ..lineTo(-24, 8)
            ..close(),
          Paint()..color = const Color(0xFFFF922B));
      c.drawCircle(const Offset(8, -2), 2.2, Paint()..color = _ink);
      c.restore();
    }
    c.drawPath(_wave(g, y + 18, 9, 55, -t * 2), Paint()..color = kind.near);
    // Foam on the front wave.
    final foam = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var x = 20.0; x < g.w; x += 90) {
      c.drawCircle(Offset(x, y + 18 + sin(x / 55 - t * 2) * 9 - 2), 3.5, foam);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}
