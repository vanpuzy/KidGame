import 'dart:math';

import 'package:flutter/material.dart';

import '../services/audio.dart';
import 'buddy.dart';

/// Where the child last touched the screen: page changes open from there.
Offset? lastTap;

/// Opens a page like a cartoon "iris": a circle grows from where the child
/// tapped (and shrinks back when the page closes), with a whoosh.
class CartoonRoute<T> extends PageRouteBuilder<T> {
  CartoonRoute({required WidgetBuilder builder, this.sound = true})
      : super(
          transitionDuration: const Duration(milliseconds: 520),
          reverseTransitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (context, anim, _, child) => _Iris(
            t: CurvedAnimation(parent: anim, curve: Curves.easeInOutCubic, reverseCurve: Curves.easeInCubic),
            child: child,
          ),
        );

  final bool sound;

  @override
  TickerFuture didPush() {
    if (sound) Audio.instance.sfx('whoosh');
    return super.didPush();
  }
}

class _Iris extends AnimatedWidget {
  const _Iris({required Animation<double> t, required this.child}) : super(listenable: t);
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    if (t >= 1) return child;
    final size = MediaQuery.sizeOf(context);
    final o = lastTap ?? size.center(Offset.zero);
    final far = [Offset.zero, Offset(size.width, 0), Offset(0, size.height), Offset(size.width, size.height)]
        .map((c) => (c - o).distance)
        .reduce(max);
    final r = far * t;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipPath(clipper: _Circle(o, r), child: child),
        // A bright ring on the edge of the circle.
        IgnorePointer(child: CustomPaint(painter: _Ring(o, r, t))),
      ],
    );
  }
}

class _Circle extends CustomClipper<Path> {
  _Circle(this.o, this.r);
  final Offset o;
  final double r;

  @override
  Path getClip(Size size) => Path()..addOval(Rect.fromCircle(center: o, radius: max(0.1, r)));

  @override
  bool shouldReclip(_Circle old) => old.r != r || old.o != o;
}

class _Ring extends CustomPainter {
  _Ring(this.o, this.r, this.t);
  final Offset o;
  final double r;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (r < 2) return;
    canvas.drawCircle(
        o,
        r,
        Paint()
          ..color = const Color(0xFFFFC800).withValues(alpha: (1 - t) * 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10);
  }

  @override
  bool shouldRepaint(_Ring old) => old.r != r;
}

/// The title card at the start of a game, like the start of a cartoon
/// episode: the curtains are closed, the buddy dances in front of the title,
/// then the curtains open. Tap to skip.
class EpisodeIntro extends StatefulWidget {
  const EpisodeIntro({super.key, required this.kicker, required this.title, required this.buddy, this.onOpen, this.onDone});

  /// Small line above the title, e.g. "Cấp 3 · Tập 5".
  final String kicker;
  final String title;
  final BuddyKind buddy;

  /// When the curtains start to open (time to read the question).
  final VoidCallback? onOpen;
  final VoidCallback? onDone;

  @override
  State<EpisodeIntro> createState() => _EpisodeIntroState();
}

class _EpisodeIntroState extends State<EpisodeIntro> with SingleTickerProviderStateMixin {
  static const _openAt = 0.62;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2900));
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    Audio.instance.sfx('intro');
    _c.addListener(() {
      if (!_opened && _c.value >= _openAt) {
        _opened = true;
        widget.onOpen?.call();
      }
    });
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone?.call();
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// A tap opens the curtains now. (Setting the controller's value would
  /// stop it: the curtains then stayed shut for good.)
  void _skip() {
    if (_c.value < _openAt) _c.forward(from: _openAt);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            final open = ((v - _openAt) / (1 - _openAt)).clamp(0.0, 1.0);
            final o = Curves.easeInCubic.transform(open);
            final card = Curves.elasticOut.transform((v / 0.35).clamp(0.0, 1.0));
            return LayoutBuilder(builder: (context, box) {
              final half = box.maxWidth / 2;
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Curtains.
                  Positioned(left: -half * o, top: 0, bottom: 0, width: half + 1, child: const _Curtain(left: true)),
                  Positioned(right: -half * o, top: 0, bottom: 0, width: half + 1, child: const _Curtain(left: false)),
                  // Valance along the top.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: -60 * o,
                    height: 46,
                    child: CustomPaint(painter: _Valance()),
                  ),
                  // The title card.
                  if (o < 1)
                    Center(
                      child: Opacity(
                        opacity: 1 - o,
                        child: Transform.scale(
                          scale: card * (1 - o * 0.4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Buddy(kind: widget.buddy, size: 140, party: true, listenToVoice: false),
                              const SizedBox(height: 8),
                              Container(
                                constraints: const BoxConstraints(maxWidth: 440),
                                margin: const EdgeInsets.symmetric(horizontal: 24),
                                padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7D6),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: const Color(0xFFFFC800), width: 5),
                                  boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 6))],
                                ),
                                child: Column(
                                  children: [
                                    Text('🎬 ${widget.kicker}',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFFE8590C), letterSpacing: 1)),
                                    const SizedBox(height: 4),
                                    Text(widget.title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF4B2E83), height: 1.2)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            });
          },
        ),
      );
}

class _Curtain extends StatelessWidget {
  const _Curtain({required this.left});
  final bool left;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _CurtainPainter(left));
}

class _CurtainPainter extends CustomPainter {
  _CurtainPainter(this.left);
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFC92A2A));
    // Folds: soft vertical stripes.
    const folds = 6;
    final fw = size.width / folds;
    for (var i = 0; i < folds; i++) {
      final r = Rect.fromLTWH(i * fw, 0, fw, size.height);
      canvas.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(colors: [Color(0x33000000), Color(0x00000000), Color(0x22FFFFFF), Color(0x33000000)])
                .createShader(r));
    }
    // A gold tie-back cord near the inner edge.
    final x = left ? size.width - 18 : 18.0;
    canvas.drawRect(Rect.fromLTWH(x - 3, 0, 6, size.height), Paint()..color = const Color(0x55FFD43B));
  }

  @override
  bool shouldRepaint(_CurtainPainter old) => false;
}

class _Valance extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()..moveTo(0, 0);
    const scallop = 60.0;
    p.lineTo(0, size.height * 0.6);
    for (var x = 0.0; x < size.width; x += scallop) {
      p.quadraticBezierTo(x + scallop / 2, size.height * 1.3, x + scallop, size.height * 0.6);
    }
    p
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFF9C1C1C));
    canvas.drawRect(Rect.fromLTWH(0, size.height * 0.55, size.width, 4), Paint()..color = const Color(0xFFFFC800));
  }

  @override
  bool shouldRepaint(_Valance old) => false;
}

/// A one-shot burst of confetti over the whole screen (right answers).
/// Give it a new key to fire again.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.big = false});
  final bool big;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  late final _pieces = List.generate(widget.big ? 70 : 36, (i) {
    final r = Random(i * 7 + (widget.big ? 1 : 0));
    // Two cannons at the bottom corners, shooting up and in.
    final side = i.isEven ? -1.0 : 1.0;
    return (
      side: side,
      angle: -pi / 2 + side * -(0.15 + r.nextDouble() * 0.55),
      speed: 0.9 + r.nextDouble() * 0.6,
      spin: r.nextDouble() * 10,
      color: _colors[r.nextInt(_colors.length)],
      round: r.nextBool(),
    );
  });
  static const _colors = [Color(0xFF58CC02), Color(0xFF1CB0F6), Color(0xFFFFC800), Color(0xFFFF4B4B), Color(0xFFCE82FF), Color(0xFFFF86D0)];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => _c.isCompleted ? const SizedBox.shrink() : CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c.value, _pieces)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.pieces);
  final double t;
  final List<({double side, double angle, double speed, double spin, Color color, bool round})> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    for (final p in pieces) {
      final start = Offset(p.side < 0 ? 0 : size.width, h * 0.9);
      final v = h * 1.25 * p.speed;
      final pos = start + Offset(cos(p.angle) * v * t, sin(p.angle) * v * t + 0.5 * h * 2.2 * t * t);
      final paint = Paint()..color = p.color.withValues(alpha: (1 - t * t).clamp(0, 1));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * t * 4);
      if (p.round) {
        canvas.drawCircle(Offset.zero, 5, paint);
      } else {
        canvas.drawRect(const Rect.fromLTWH(-6, -3.5, 12, 7), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
