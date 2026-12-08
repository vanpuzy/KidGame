import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../services/audio.dart';

/// The cartoon friends who play along: drawn in code (no picture files), so
/// every part can move — they bounce, wave, blink, talk while the question is
/// read, cheer on a right answer and droop on a wrong one.
enum BuddyKind {
  owl('Cú Bông', 'Hootie', Color(0xFF9B7BE0), Color(0xFFF1E8FF)),
  cat('Mèo Mướp', 'Kitty', Color(0xFFFFA94D), Color(0xFFFFF1DE)),
  bunny('Thỏ Hồng', 'Bunny', Color(0xFFFFB3D4), Color(0xFFFFF0F6)),
  bear('Gấu Mật', 'Teddy', Color(0xFFC08552), Color(0xFFF6E0C4)),
  dino('Khủng long Bin', 'Dino', Color(0xFF5BCB6B), Color(0xFFE5F9C8)),
  // Hidden friends: shown as dark shapes until the child has the stars.
  pig('Heo Ủn Ỉn', 'Piggy', Color(0xFFFFA8C0), Color(0xFFFFDCE6), unlock: 15),
  frog('Ếch Cốm', 'Froggy', Color(0xFF7ED957), Color(0xFFEFFFD6), unlock: 40),
  panda('Gấu Trúc Tròn', 'Panda', Color(0xFFF7F7F7), Color(0xFFFFFFFF), unlock: 80),
  penguin('Cánh Cụt', 'Penguin', Color(0xFF3D5A80), Color(0xFFFFFFFF), unlock: 130),
  unicorn('Kỳ Lân', 'Unicorn', Color(0xFFEBDDFF), Color(0xFFFFFFFF), unlock: 200),
  dragon('Rồng Nhí', 'Little Dragon', Color(0xFFFF7A59), Color(0xFFFFE08A), unlock: 300);

  const BuddyKind(this.vi, this.en, this.color, this.belly, {this.unlock = 0});
  final String vi;
  final String en;
  final Color color;
  final Color belly;

  /// Stars (all games and activities) needed to meet this friend; 0 for
  /// the friends there from the start.
  final int unlock;

  bool get hidden => unlock > 0;

  static BuddyKind byName(String? n) => values.where((k) => k.name == n).firstOrNull ?? owl;

  /// Hidden friends from the fewest stars to the most.
  static List<BuddyKind> get secret => values.where((k) => k.hidden).toList()..sort((a, b) => a.unlock.compareTo(b.unlock));
}

enum BuddyMood { idle, happy, sad }

enum _Act { none, dance, cheer, sad, poke, wave }

/// One buddy. Change [dance] (any new number) to make it dance in, e.g. on a
/// new question; changing [mood] to happy/sad plays a cheer/sad moment.
class Buddy extends StatefulWidget {
  const Buddy({
    super.key,
    required this.kind,
    this.size = 120,
    this.mood = BuddyMood.idle,
    this.dance = 0,
    this.talking,
    this.listenToVoice = true,
    this.wave = false,
    this.party = false,
    this.silhouette = false,
    this.onTap,
  });

  final BuddyKind kind;

  /// Width; the height is 1.2 × this.
  final double size;
  final BuddyMood mood;
  final int dance;

  /// When it talks. Defaults to the app voice ([Audio.speaking]).
  final ValueListenable<bool>? talking;
  final bool listenToVoice;

  /// Waves hello when it appears.
  final bool wave;

  /// Keeps cheering and dancing (the end-of-lesson party).
  final bool party;

  /// A dark shape only: a hidden friend not met yet.
  final bool silhouette;
  final VoidCallback? onTap;

  @override
  State<Buddy> createState() => _BuddyState();
}

class _BuddyState extends State<Buddy> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);
  double _talk = 0;
  _Act _act = _Act.none;
  double _actStart = 0;
  double _last = 0;

  ValueListenable<bool>? get _voice => widget.talking ?? (widget.listenToVoice ? Audio.instance.speaking : null);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      final t = d.inMicroseconds / 1e6;
      final dt = (t - _last).clamp(0.0, 0.1);
      _last = t;
      final target = (_voice?.value ?? false) ? 1.0 : 0.0;
      _talk += (target - _talk) * min(1.0, dt * 10);
      if (widget.party && t - _actStart > 2.4) {
        _act = _act == _Act.cheer ? _Act.dance : _Act.cheer;
        _actStart = t;
      }
      _time.value = t;
    })
      ..start();
    if (widget.dance != 0 || widget.party) {
      _play(_Act.dance);
    } else if (widget.wave) {
      _play(_Act.wave);
    }
  }

  @override
  void didUpdateWidget(Buddy old) {
    super.didUpdateWidget(old);
    if (widget.dance != old.dance) _play(_Act.dance);
    if (widget.mood != old.mood) {
      if (widget.mood == BuddyMood.happy) _play(_Act.cheer);
      if (widget.mood == BuddyMood.sad) _play(_Act.sad);
    }
  }

  void _play(_Act a) {
    _act = a;
    _actStart = _time.value;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.size;
    return Semantics(
      label: widget.kind.vi,
      button: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap == null
            ? null
            : () {
                _play(_Act.poke);
                Audio.instance.sfx('boing');
                widget.onTap!();
              },
        child: SizedBox(
          width: w,
          height: w * 1.2,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _time,
              builder: (context, _) {
                final paint = CustomPaint(
                  painter: _BuddyPainter(
                    kind: widget.kind,
                    pose: _Pose.at(_time.value, _act, _time.value - _actStart, widget.mood, _talk),
                  ),
                );
                if (!widget.silhouette) return paint;
                return ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF453E5C), BlendMode.srcIn), child: paint);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Where every moving part is at one moment.
class _Pose {
  double dy = 0, sx = 1, sy = 1, tilt = 0, head = 0;
  double armL = 0.3, armR = 0.3, footL = 0, footR = 0;
  double blink = 0, lookX = 0, lookY = 0;
  double mouth = 0, smile = 0.6;
  bool happyEyes = false, sadBrows = false;
  double tear = -1, sparkle = -1, ear = 0, tail = 0;

  static _Pose at(double t, _Act act, double at, BuddyMood mood, double talk) {
    final p = _Pose();
    // Breathing and a slow look around.
    final bob = sin(t * 2.6);
    p.dy = bob * 1.6;
    p.sy = 1 + bob * 0.012;
    p.sx = 1 - bob * 0.012;
    p.armL = 0.3 + sin(t * 2.6) * 0.07;
    p.armR = 0.3 + sin(t * 2.6 + 1) * 0.07;
    p.lookX = sin(t * 0.7) * 1.6;
    p.ear = sin(t * 3.1) * 0.06;
    p.tail = sin(t * 3.4) * 0.35;
    final cyc = t % 3.4;
    if (cyc < 0.14) p.blink = sin(cyc / 0.14 * pi);

    switch (mood) {
      case BuddyMood.happy:
        p.smile = 1;
        p.happyEyes = talk < 0.3;
        p.dy -= (sin(t * 5).abs()) * 2;
      case BuddyMood.sad:
        p.smile = -0.7;
        p.sadBrows = true;
        p.armL = p.armR = 0.08;
        p.dy += 2;
        p.lookY = 2;
        p.ear = -0.25;
      case BuddyMood.idle:
        break;
    }

    // Talking: the mouth opens and closes like syllables, the head nods and
    // one hand explains.
    if (talk > 0.01) {
      final syl = (sin(t * 13) * cos(t * 4.7)).abs();
      p.mouth = talk * (0.25 + 0.75 * syl);
      p.head = talk * sin(t * 3.2) * 0.07;
      p.armR = p.armR * (1 - talk) + talk * (1.2 + sin(t * 5.5) * 0.35);
      p.lookX *= 1 - talk;
      p.happyEyes = false;
    }

    switch (act) {
      case _Act.dance when at < 1.9:
        final k = at / 1.9;
        final hop = sin(at * pi * 3).abs();
        p.dy -= hop * 13 * (1 - k * 0.4);
        p.sy *= 1 - (1 - hop) * 0.1 * (1 - k);
        p.sx *= 1 + (1 - hop) * 0.1 * (1 - k);
        p.tilt = sin(at * pi * 3) * 0.16 * (1 - k);
        p.armL = 2.3 + sin(at * 12) * 0.5;
        p.armR = 2.3 + cos(at * 12) * 0.5;
        p.footL = max(0, sin(at * pi * 6)) * 5;
        p.footR = max(0, -sin(at * pi * 6)) * 5;
        p.smile = max(p.smile, 0.9);
        if (talk < 0.3) p.happyEyes = true;
        p.ear = sin(at * 15) * 0.25;
      case _Act.cheer when at < 2.0:
        final hop = sin(at * pi * 2.5).abs();
        p.dy -= hop * 20 * (1 - at / 2.2);
        p.sy *= 1 - (1 - hop) * 0.12;
        p.sx *= 1 + (1 - hop) * 0.12;
        p.armL = 2.7 + sin(at * 16) * 0.3;
        p.armR = 2.7 - sin(at * 16) * 0.3;
        p.mouth = max(p.mouth, 0.85);
        p.smile = 1;
        p.happyEyes = true;
        p.sparkle = at / 2.0;
        p.ear = sin(at * 18) * 0.3;
        p.tail = sin(at * 14) * 0.6;
      case _Act.sad when at < 1.6:
        final k = at / 1.6;
        p.head = sin(at * 13) * 0.13 * (1 - k);
        p.tear = k;
        p.armL = p.armR = 0.05;
      case _Act.poke when at < 0.6:
        final k = at / 0.6;
        final s = sin(k * pi * 3) * 0.14 * (1 - k);
        p.sy *= 1 - s;
        p.sx *= 1 + s;
        if (k < 0.3) p.blink = 1;
        p.smile = 1;
      case _Act.wave when at < 2.4:
        p.armR = 2.5 + sin(at * 10) * 0.45;
        p.head = sin(at * 3) * 0.08;
        p.smile = 1;
        p.mouth = max(p.mouth, at < 1.2 ? 0.5 : 0);
      default:
        break;
    }
    return p;
  }
}

class _BuddyPainter extends CustomPainter {
  _BuddyPainter({required this.kind, required this.pose});
  final BuddyKind kind;
  final _Pose pose;

  static const _ink = Color(0xFF3A2E39);
  static const _cheek = Color(0x66FF6F91);

  late final Color _line = Color.lerp(kind.color, Colors.black, 0.38)!;
  late final Paint _fill = Paint()..color = kind.color;
  late final Paint _bellyP = Paint()..color = kind.belly;
  late final Paint _stroke = Paint()
    ..color = _line
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  /// Black patches (panda), orange feet (penguin).
  static final Paint _dark = Paint()..color = const Color(0xFF2E2E36);
  bool get _bird => kind == BuddyKind.owl || kind == BuddyKind.penguin;

  late final Paint _thin = Paint()
    ..color = _line
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;

  void _oval(Canvas c, Offset o, double w, double h, Paint fill, {bool line = true}) {
    final r = Rect.fromCenter(center: o, width: w, height: h);
    c.drawOval(r, fill);
    if (line) c.drawOval(r, _stroke);
  }

  void _path(Canvas c, Path p, Paint fill, {bool line = true}) {
    c.drawPath(p, fill);
    if (line) c.drawPath(p, _stroke);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 100;
    canvas.scale(u);
    final p = pose;

    // Shadow on the ground: smaller while in the air.
    final air = (-p.dy).clamp(0.0, 25.0) / 25;
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 116), width: 50 * (1 - air * 0.45), height: 7 * (1 - air * 0.4)),
        Paint()..color = Colors.black.withValues(alpha: 0.12 * (1 - air * 0.5)));

    // Sparkles burst out from behind the buddy.
    if (p.sparkle >= 0) _sparkles(canvas, p.sparkle, p.dy);

    canvas.save();
    canvas.translate(50, 114 + p.dy);
    canvas.rotate(p.tilt);
    canvas.scale(p.sx, p.sy);
    canvas.translate(-50, -114);

    _tailBehind(canvas);

    // Feet.
    final foot = switch (kind) {
      BuddyKind.panda => _dark,
      BuddyKind.penguin => Paint()..color = const Color(0xFFFFA62B),
      _ => Paint()..color = Color.lerp(kind.color, Colors.black, 0.12)!,
    };
    _oval(canvas, Offset(39, 110 - p.footL), 17, 9, foot);
    _oval(canvas, Offset(61, 110 - p.footR), 17, 9, foot);

    // Body and belly.
    _oval(canvas, const Offset(50, 92), 52, 40, _fill);
    _oval(canvas, const Offset(50, 95), 32, 26, _bellyP, line: false);
    if (kind == BuddyKind.owl) {
      final f = Paint()
        ..color = kind.color.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final (x, y) in [(44.0, 90.0), (56.0, 90.0), (50.0, 97.0), (42.0, 102.0), (58.0, 102.0)]) {
        canvas.drawArc(Rect.fromCenter(center: Offset(x, y), width: 7, height: 6), 0.3, pi - 0.6, false, f);
      }
    }

    // Head (tilts around the neck).
    canvas.save();
    canvas.translate(50, 78);
    canvas.rotate(p.head);
    canvas.translate(-50, -78);
    _ears(canvas);
    _oval(canvas, const Offset(50, 50), 70, 62, _fill);
    if (kind == BuddyKind.owl) {
      // Pale face disc.
      _oval(canvas, const Offset(50, 54), 54, 42, _bellyP, line: false);
    }
    if (kind == BuddyKind.bear) _oval(canvas, const Offset(50, 64), 24, 17, _bellyP);
    _headExtras(canvas);
    if (kind == BuddyKind.dino) {
      final dot = Paint()..color = _line;
      canvas.drawCircle(const Offset(46, 59), 1.2, dot);
      canvas.drawCircle(const Offset(54, 59), 1.2, dot);
    }
    _face(canvas);
    canvas.restore();

    // Arms (wings for the owl) in front of the body.
    _arm(canvas, const Offset(29, 84), p.armL, 1);
    _arm(canvas, const Offset(71, 84), p.armR, -1);

    canvas.restore();
  }

  void _arm(Canvas c, Offset shoulder, double angle, double side) {
    final owl = _bird;
    c.save();
    c.translate(shoulder.dx, shoulder.dy);
    c.rotate(side * angle);
    final len = owl ? 21.0 : 18.0, wid = owl ? 13.0 : 11.0;
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(-wid / 2, -3, wid, len), Radius.circular(wid / 2));
    c.drawRRect(r, kind == BuddyKind.panda ? _dark : _fill);
    c.drawRRect(r, _stroke);
    if (!owl && kind != BuddyKind.panda) c.drawCircle(Offset(0, len - 7), 3.4, _bellyP);
    c.restore();
  }

  void _tailBehind(Canvas c) {
    final p = pose;
    switch (kind) {
      case BuddyKind.cat:
        final tail = Paint()
          ..color = kind.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round;
        final end = Offset(90 + p.tail * 6, 74 - p.tail * 4);
        final path = Path()
          ..moveTo(70, 104)
          ..quadraticBezierTo(94, 106, end.dx, end.dy);
        c.drawPath(path, Paint()
          ..color = _line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12.5
          ..strokeCap = StrokeCap.round);
        c.drawPath(path, tail);
      case BuddyKind.pig:
        c.drawPath(
            Path()
              ..moveTo(72, 100)
              ..cubicTo(84, 92 + p.tail * 4, 88, 104, 80, 104)
              ..cubicTo(74, 104, 78, 96, 84, 97),
            Paint()
              ..color = _line
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
      case BuddyKind.unicorn:
        const mane = [Color(0xFFFF8FB1), Color(0xFFFFD36E), Color(0xFF8FD3FF), Color(0xFFB69CFF)];
        for (var i = 0; i < 4; i++) {
          c.drawPath(
              Path()
                ..moveTo(70, 100)
                ..quadraticBezierTo(88 + p.tail * 5, 96 + i * 3.0, 86 + p.tail * 8, 108 + i * 2.0),
              Paint()
                ..color = mane[i]
                ..style = PaintingStyle.stroke
                ..strokeWidth = 4
                ..strokeCap = StrokeCap.round);
        }
      case BuddyKind.dino || BuddyKind.dragon:
        c.save();
        c.translate(70, 104);
        c.rotate(p.tail * 0.3);
        _path(
            c,
            Path()
              ..moveTo(-4, -10)
              ..quadraticBezierTo(14, -6, 26, 4)
              ..quadraticBezierTo(10, 8, -2, 6)
              ..close(),
            _fill);
        c.restore();
      case BuddyKind.bunny:
        _oval(c, const Offset(76, 102), 12, 12, Paint()..color = Colors.white);
      default:
        break;
    }
  }

  void _ears(Canvas c) {
    final p = pose;
    final inner = Paint()..color = const Color(0xFFFF9EBB);
    switch (kind) {
      case BuddyKind.cat:
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 22, 28);
          c.rotate(s * (0.15 + p.ear));
          _path(
              c,
              Path()
                ..moveTo(-11, 8)
                ..lineTo(s * 2, -17)
                ..lineTo(11, 8)
                ..close(),
              _fill);
          c.drawPath(
              Path()
                ..moveTo(-6, 5)
                ..lineTo(s * 1.5, -9)
                ..lineTo(6, 5)
                ..close(),
              inner);
          c.restore();
        }
      case BuddyKind.bunny:
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 13, 28);
          c.rotate(s * (0.18 + p.ear * 1.6));
          _oval(c, const Offset(0, -15), 15, 34, _fill);
          _oval(c, const Offset(0, -14), 7, 23, inner, line: false);
          c.restore();
        }
      case BuddyKind.bear:
        for (final s in [-1.0, 1.0]) {
          _oval(c, Offset(50 + s * 26, 26), 22, 22, _fill);
          _oval(c, Offset(50 + s * 26, 27), 11, 11, _bellyP, line: false);
        }
      case BuddyKind.owl:
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 23, 25);
          c.rotate(s * (0.35 + p.ear));
          _path(
              c,
              Path()
                ..moveTo(-8, 6)
                ..lineTo(s * 3, -13)
                ..lineTo(8, 6)
                ..close(),
              _fill);
          c.restore();
        }
      case BuddyKind.pig:
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 23, 26);
          c.rotate(s * (0.55 + p.ear));
          _path(
              c,
              Path()
                ..moveTo(-9, 8)
                ..lineTo(s * 1, -12)
                ..lineTo(9, 8)
                ..close(),
              _fill);
          c.drawPath(
              Path()
                ..moveTo(-5, 5)
                ..lineTo(s * 0.5, -6)
                ..lineTo(5, 5)
                ..close(),
              inner);
          c.restore();
        }
      case BuddyKind.frog:
        // The eyes sit on two bumps on top of the head.
        for (final s in [-1.0, 1.0]) {
          _oval(c, Offset(50 + s * 15, 31), 28, 26, _fill);
        }
      case BuddyKind.panda:
        for (final s in [-1.0, 1.0]) {
          _oval(c, Offset(50 + s * 26, 26), 22, 22, _dark);
        }
      case BuddyKind.penguin:
        break;
      case BuddyKind.unicorn:
        // Little ears, a golden horn and a rainbow fringe.
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 22, 24);
          c.rotate(s * (0.3 + p.ear));
          _path(
              c,
              Path()
                ..moveTo(-6, 6)
                ..lineTo(s * 2, -12)
                ..lineTo(6, 6)
                ..close(),
              _fill);
          c.restore();
        }
        _path(
            c,
            Path()
              ..moveTo(44, 22)
              ..lineTo(50, -2)
              ..lineTo(56, 22)
              ..close(),
            Paint()..color = const Color(0xFFFFD36E));
      case BuddyKind.dragon:
        final horn = Paint()..color = const Color(0xFFFFC83D);
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 18, 22);
          c.rotate(s * (0.35 + p.ear * 0.5));
          _path(
              c,
              Path()
                ..moveTo(-4, 6)
                ..quadraticBezierTo(s * 2, -6, s * 6, -14)
                ..quadraticBezierTo(s * 4, -2, 4, 6)
                ..close(),
              horn);
          c.restore();
        }
      case BuddyKind.dino:
        final spike = Paint()..color = const Color(0xFFFFC83D);
        for (final (x, y, r) in [(36.0, 24.0, -0.5), (50.0, 18.0, 0.0), (64.0, 24.0, 0.5)]) {
          c.save();
          c.translate(x, y);
          c.rotate(r + p.ear * 0.5);
          _path(
              c,
              Path()
                ..moveTo(-6, 4)
                ..lineTo(0, -9)
                ..lineTo(6, 4)
                ..close(),
              spike);
          c.restore();
        }
    }
  }

  /// Snouts, patches and face discs of the hidden friends, under the eyes.
  void _headExtras(Canvas c) {
    final nostril = Paint()..color = _line;
    switch (kind) {
      case BuddyKind.pig:
        _oval(c, const Offset(50, 61), 24, 15, Paint()..color = const Color(0xFFFF8AAA));
        c.drawOval(Rect.fromCenter(center: const Offset(45.5, 61), width: 4, height: 6), nostril);
        c.drawOval(Rect.fromCenter(center: const Offset(54.5, 61), width: 4, height: 6), nostril);
      case BuddyKind.panda:
        for (final s in [-1.0, 1.0]) {
          c.save();
          c.translate(50 + s * 13, 50);
          c.rotate(s * -0.5);
          c.drawOval(Rect.fromCenter(center: Offset.zero, width: 22, height: 27), _dark);
          c.restore();
        }
        _oval(c, const Offset(50, 60), 9, 6, _dark, line: false);
      case BuddyKind.penguin:
        _path(
            c,
            Path()
              ..moveTo(50, 36)
              ..cubicTo(30, 22, 16, 50, 26, 66)
              ..quadraticBezierTo(50, 84, 74, 66)
              ..cubicTo(84, 50, 70, 22, 50, 36)
              ..close(),
            _bellyP,
            line: false);
      case BuddyKind.unicorn:
        // A rainbow fringe over the forehead.
        const mane = [Color(0xFFB69CFF), Color(0xFF8FD3FF), Color(0xFFFFD36E), Color(0xFFFF8FB1)];
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(28 + i * 5.5, 32 - i * 3.2), 6.5, Paint()..color = mane[i]);
        }
        _oval(c, const Offset(50, 66), 30, 18, Paint()..color = const Color(0xFFFFD9E8));
        c.drawCircle(const Offset(45, 64), 1.6, nostril);
        c.drawCircle(const Offset(55, 64), 1.6, nostril);
      case BuddyKind.dragon:
        _oval(c, const Offset(50, 65), 32, 18, _bellyP);
        c.drawCircle(const Offset(45, 62), 1.6, nostril);
        c.drawCircle(const Offset(55, 62), 1.6, nostril);
        final whisker = Paint()
          ..color = const Color(0xFFFFC83D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (final s in [-1.0, 1.0]) {
          c.drawPath(
              Path()
                ..moveTo(50 + s * 14, 64)
                ..quadraticBezierTo(50 + s * 30, 62 + pose.ear * 20, 50 + s * 36, 72),
              whisker);
        }
      default:
        break;
    }
  }

  void _face(Canvas c) {
    final p = pose;
    final ink = Paint()..color = _ink;
    final inkLine = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final owl = kind == BuddyKind.owl;
    final eyeW = owl ? 20.0 : 17.0, eyeH = owl ? 21.0 : 19.0;
    final eyeY = kind == BuddyKind.frog ? 33.0 : 48.0;

    for (final s in [-1.0, 1.0]) {
      final e = Offset(50 + s * (kind == BuddyKind.frog ? 15 : 13), eyeY);
      if (p.happyEyes) {
        c.drawArc(Rect.fromCenter(center: e.translate(0, 3), width: 13, height: 11), pi + 0.25, pi - 0.5, false, inkLine);
      } else {
        final h = eyeH * (1 - p.blink * 0.92);
        if (owl) _oval(c, e, eyeW + 5, eyeH + 5, Paint()..color = const Color(0xFFFFD36E), line: false);
        c.drawOval(Rect.fromCenter(center: e, width: eyeW, height: h), Paint()..color = Colors.white);
        c.drawOval(Rect.fromCenter(center: e, width: eyeW, height: h), _thin);
        if (p.blink < 0.6) {
          final pup = e.translate(p.lookX, 1.5 + p.lookY);
          c.save();
          c.clipRect(Rect.fromCenter(center: e, width: eyeW, height: h));
          c.drawOval(Rect.fromCenter(center: pup, width: 10, height: 11 * (1 - p.blink)), ink);
          c.drawCircle(pup.translate(-2, -2.6), 2.4, Paint()..color = Colors.white);
          c.restore();
        }
      }
      if (p.sadBrows) {
        c.drawLine(e.translate(-s * 7, -14), e.translate(s * 5, -10), inkLine);
      }
    }

    // Rosy cheeks.
    if (!_bird) {
      _oval(c, const Offset(28, 62), 11, 7, Paint()..color = _cheek, line: false);
      _oval(c, const Offset(72, 62), 11, 7, Paint()..color = _cheek, line: false);
    }

    if (kind == BuddyKind.cat || kind == BuddyKind.bunny) {
      c.drawPath(
          Path()
            ..moveTo(47, 57.5)
            ..lineTo(53, 57.5)
            ..lineTo(50, 61)
            ..close(),
          Paint()..color = const Color(0xFFFF6F91));
    }
    if (kind == BuddyKind.bear) _oval(c, const Offset(50, 59), 9, 6, ink, line: false);
    if (kind == BuddyKind.cat) {
      final wh = Paint()
        ..color = _line.withValues(alpha: 0.7)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      for (final s in [-1.0, 1.0]) {
        c.drawLine(Offset(50 + s * 12, 61), Offset(50 + s * 25, 58), wh);
        c.drawLine(Offset(50 + s * 12, 63.5), Offset(50 + s * 25, 65), wh);
      }
    }

    if (_bird) {
      _beak(c);
    } else {
      _mouth(c, switch (kind) {
        BuddyKind.pig => const Offset(50, 71),
        BuddyKind.unicorn || BuddyKind.dragon => const Offset(50, 70),
        BuddyKind.frog => const Offset(50, 60),
        _ => const Offset(50, 66),
      });
    }

    if (p.tear >= 0 && p.tear < 1) {
      final y = 56 + p.tear * 22;
      final drop = Paint()..color = const Color(0xFF6EC6FF).withValues(alpha: 1 - p.tear * 0.6);
      c.drawPath(
          Path()
            ..moveTo(66, y - 5)
            ..quadraticBezierTo(70.5, y + 1, 66, y + 2.5)
            ..quadraticBezierTo(61.5, y + 1, 66, y - 5)
            ..close(),
          drop);
    }
  }

  void _mouth(Canvas c, Offset m) {
    final p = pose;
    if (p.mouth > 0.06) {
      final h = 3 + p.mouth * 11, w = 11 + p.mouth * 3;
      final r = RRect.fromRectAndCorners(Rect.fromLTWH(m.dx - w / 2, m.dy - 2, w, h),
          topLeft: const Radius.circular(3), topRight: const Radius.circular(3), bottomLeft: Radius.circular(w / 2), bottomRight: Radius.circular(w / 2));
      c.drawRRect(r, Paint()..color = const Color(0xFF8A2A3B));
      c.save();
      c.clipRRect(r);
      c.drawOval(Rect.fromCenter(center: Offset(m.dx, m.dy - 2 + h), width: w * 0.8, height: h * 0.8), Paint()..color = const Color(0xFFFF7E95));
      if (kind == BuddyKind.bunny) c.drawRect(Rect.fromLTWH(m.dx - 3.2, m.dy - 2, 6.4, 4), Paint()..color = Colors.white);
      c.restore();
    } else {
      final line = Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      c.drawPath(
          Path()
            ..moveTo(m.dx - (kind == BuddyKind.frog ? 16 : 6), m.dy)
            ..quadraticBezierTo(m.dx, m.dy + p.smile * (kind == BuddyKind.frog ? 9 : 6), m.dx + (kind == BuddyKind.frog ? 16 : 6), m.dy),
          line);
    }
  }

  void _beak(Canvas c) {
    final p = pose;
    final beak = Paint()..color = const Color(0xFFFF9F1C);
    final edge = Paint()
      ..color = const Color(0xFFC46A00)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    final open = p.mouth * 7;
    final lower = Path()
      ..moveTo(45.5, 62 + open * 0.3)
      ..lineTo(54.5, 62 + open * 0.3)
      ..lineTo(50, 67 + open)
      ..close();
    if (open > 0.5) {
      c.drawOval(Rect.fromCenter(center: Offset(50, 62 + open * 0.5), width: 8, height: open + 2), Paint()..color = const Color(0xFF8A2A3B));
    }
    c.drawPath(lower, beak);
    c.drawPath(lower, edge);
    final upper = Path()
      ..moveTo(44, 57)
      ..lineTo(56, 57)
      ..lineTo(50, 64)
      ..close();
    c.drawPath(upper, beak);
    c.drawPath(upper, edge);
  }

  void _sparkles(Canvas c, double k, double dy) {
    const colors = [Color(0xFFFFC800), Color(0xFF1CB0F6), Color(0xFFFF4B4B), Color(0xFF58CC02), Color(0xFFCE82FF), Color(0xFFFF9600)];
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4 + 0.3;
      final r = 42 + k * 30;
      final o = Offset(50 + cos(a) * r, 60 + dy * 0.5 + sin(a) * r * 0.85);
      final s = 4.5 * (1 - k) + 1.5;
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1 - k).clamp(0, 1));
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(k * 4 + i);
      final star = Path();
      for (var j = 0; j < 10; j++) {
        final rr = j.isEven ? s : s * 0.45;
        final aa = j * pi / 5 - pi / 2;
        if (j == 0) {
          star.moveTo(cos(aa) * rr, sin(aa) * rr);
        } else {
          star.lineTo(cos(aa) * rr, sin(aa) * rr);
        }
      }
      star.close();
      c.drawPath(star, paint);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_BuddyPainter old) => true;
}

/// A comic speech bubble with its tail on the left, toward the buddy. The
/// text types itself out when it changes.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text, this.style, this.trailing, this.color = Colors.white, this.border = const Color(0xFFE5E5E5)});
  final String text;
  final TextStyle? style;
  final Widget? trailing;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final st = style ?? const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.35);
    return CustomPaint(
      painter: _BubblePainter(color, border),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(text),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: (text.length * 28).clamp(200, 1600)),
                builder: (context, k, _) {
                  // Whole characters (an emoji is several code units).
                  final chars = text.characters;
                  final n = (chars.length * k).round();
                  // The hidden rest keeps its place so the bubble never jumps.
                  return Text.rich(
                    TextSpan(style: st, children: [
                      TextSpan(text: chars.take(n).string),
                      TextSpan(text: chars.skip(n).string, style: const TextStyle(color: Colors.transparent)),
                    ]),
                    semanticsLabel: text,
                  );
                },
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ],
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.color, this.border);
  final Color color;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 14.0;
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(tail, 0, size.width - tail, size.height), const Radius.circular(20));
    final ty = min(46.0, size.height / 2);
    final shape = Path.combine(PathOperation.union, Path()..addRRect(body), Path()
      ..moveTo(tail + 1, ty - 9)
      ..lineTo(0, ty + 4)
      ..lineTo(tail + 1, ty + 6)
      ..close());
    canvas.drawPath(shape.shift(const Offset(0, 3)), Paint()..color = border);
    canvas.drawPath(shape, Paint()..color = color);
    canvas.drawPath(
        shape,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.color != color || old.border != border;
}
