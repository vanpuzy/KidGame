import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/question.dart';
import '../../services/audio.dart';
import '../../theme.dart';
import 'base.dart';

/// Dot-to-dot: tap the labelled dots in order; lines appear as you go.
class TapOrderView extends StatefulWidget {
  const TapOrderView({super.key, required this.question, required this.locked, required this.onReady});

  final TapOrderQuestion question;
  final bool locked;
  final ValueChanged<bool> onReady;

  @override
  State<TapOrderView> createState() => _TapOrderViewState();
}

class _TapOrderViewState extends QuestionViewState<TapOrderView> {
  int _next = 0;
  int? _wrong;

  TapOrderQuestion get q => widget.question;
  bool get _done => _next >= q.labels.length;

  @override
  bool evaluate() => _done;

  void _tap(int i) {
    if (widget.locked || _done) return;
    if (i == _next) {
      Audio.instance.sayToken(q.labels[i]);
      setState(() {
        _next++;
        _wrong = null;
      });
      if (_done) {
        Audio.instance.sfx('correct');
        widget.onReady(true);
      }
    } else {
      HapticFeedback.heavyImpact();
      Audio.instance.sfx('wrong');
      setState(() {
        fumbles++;
        _wrong = i;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final side = c.maxWidth.clamp(200.0, 460.0);
      final dot = q.labels.length > 15 ? 30.0 : 40.0;
      Offset pos(int i) => Offset(q.points[i].$1 * (side - dot) + dot / 2, q.points[i].$2 * (side - dot) + dot / 2);
      return Center(
        child: Container(
          width: side,
          height: side,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.grey, width: 2),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _LinePainter(
                    [for (var i = 0; i < _next; i++) pos(i)],
                    closed: _done && q.closed,
                  ),
                ),
              ),
              if (_done && q.picture != null)
                Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.elasticOut,
                    builder: (context, t, child) => Transform.scale(scale: t, child: child),
                    child: Text(q.picture!, style: TextStyle(fontSize: side * 0.25)),
                  ),
                ),
              for (var i = 0; i < q.labels.length; i++)
                Positioned(
                  left: pos(i).dx - dot / 2,
                  top: pos(i).dy - dot / 2,
                  child: GestureDetector(
                    onTap: () => _tap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: dot,
                      height: dot,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _next ? AppColors.green : (_wrong == i ? AppColors.red : Colors.white),
                        border: Border.all(color: i == _next && !_done ? AppColors.blue : AppColors.greyDark, width: 2.5),
                      ),
                      child: Text(
                        q.labels[i],
                        style: TextStyle(
                          fontSize: dot * 0.42,
                          fontWeight: FontWeight.w800,
                          color: i < _next || _wrong == i ? Colors.white : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.pts, {required this.closed});
  final List<Offset> pts;
  final bool closed;

  @override
  void paint(Canvas canvas, Size size) {
    if (pts.length < 2) return;
    final p = Paint()
      ..color = AppColors.blue
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    if (closed) path.close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.pts.length != pts.length || old.closed != closed;
}
