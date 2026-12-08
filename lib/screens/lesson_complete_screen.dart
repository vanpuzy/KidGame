import 'dart:math';

import 'package:flutter/material.dart';

import '../models/game.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/pressable.dart';
import '../widgets/scene.dart';
import 'lesson_screen.dart' show StarBurst;

class LessonCompleteScreen extends StatefulWidget {
  const LessonCompleteScreen({
    super.key,
    required this.xp,
    this.gems = 0,
    this.combo = 0,
    required this.stars,
    required this.accuracy,
    required this.time,
    required this.practice,
    this.title = '',
  });

  final int xp;
  final int gems;
  final int combo;
  final int stars;
  final double accuracy;
  final Duration time;
  final bool practice;
  final String title;

  @override
  State<LessonCompleteScreen> createState() => _LessonCompleteScreenState();
}

class _LessonCompleteScreenState extends State<LessonCompleteScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  @override
  void initState() {
    super.initState();
    Audio.instance.sfx('complete');
    final en = Audio.instance.lang == Lang.en;
    final msg = switch (widget.stars) {
      3 => en ? 'Amazing! You got 3 stars!' : 'Tuyệt vời! Bé được 3 ngôi sao!',
      2 => en ? 'Well done! 2 stars!' : 'Giỏi lắm! Bé được 2 ngôi sao!',
      _ => en ? 'Good try! 1 star. Play again to get more!' : 'Cố lên! Bé được 1 ngôi sao, chơi lại để được nhiều sao hơn nhé!',
    };
    Future.delayed(const Duration(milliseconds: 900), () => Audio.instance.say(msg));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = widget.time.inMinutes;
    final ss = (widget.time.inSeconds % 60).toString().padLeft(2, '0');
    final headline = switch (widget.stars) {
      3 => 'Hoàn hảo!',
      2 => 'Giỏi lắm!',
      _ => 'Cố lên nào!',
    };
    return Scaffold(
      body: CartoonScene(
        kind: SceneKind.sunset,
        child: SafeArea(
          child: MaxWidth(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c.value)),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Buddy(kind: BuddyKind.byName(AppScope.of(context).buddy), size: 130, mood: BuddyMood.happy, party: true),
                                ScaleTransition(
                                  scale: CurvedAnimation(
                                    parent: _c,
                                    curve: const Interval(0.2, 0.7, curve: Curves.elasticOut),
                                  ),
                                  child: Text(widget.stars == 3 ? '🏆' : '🎉', style: const TextStyle(fontSize: 64)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.93),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Column(
                                children: [
                                  StarBurst(stars: widget.stars, size: 54),
                                  const SizedBox(height: 10),
                                  Text(
                                    headline,
                                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.yellowDark),
                                  ),
                                  if (widget.title.isNotEmpty)
                                    Text(
                                      widget.title,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 17, color: AppColors.textLight),
                                    ),
                                  if (widget.practice)
                                    const Text('Bé được thưởng thêm 1 ❤️', style: TextStyle(fontSize: 17, color: AppColors.textLight)),
                                  if (widget.gems > 0 || widget.combo >= 3) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      [
                                        if (widget.gems > 0) '💎 +${widget.gems}',
                                        if (widget.combo >= 3) '🔥 ${widget.combo} câu đúng liên tiếp',
                                      ].join('   '),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.blue),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatCard(label: 'TỔNG XP', value: '⚡ ${widget.xp}', color: AppColors.yellow),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatCard(
                                    label: 'CHÍNH XÁC',
                                    value: '🎯 ${(widget.accuracy * 100).round()}%',
                                    color: AppColors.green,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatCard(label: 'THỜI GIAN', value: '⏱️ $mm:$ss', color: AppColors.blue),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ChunkyButton(key: const ValueKey('lessonDone'), label: '👉', onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.all(2),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  static final _pieces = List.generate(60, (i) {
    final r = Random(i);
    return (r.nextDouble(), r.nextDouble() * 0.6, r.nextDouble() * 6, r.nextInt(5));
  });
  static const _colors = [AppColors.green, AppColors.blue, AppColors.yellow, AppColors.red, AppColors.purple];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, delay, spin, c) in _pieces) {
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final paint = Paint()..color = _colors[c].withValues(alpha: 1 - p * 0.6);
      canvas.save();
      canvas.translate(x * size.width, -20 + p * (size.height * 0.9));
      canvas.rotate(spin * p * 3);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(2)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
