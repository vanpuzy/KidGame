import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'pressable.dart';

/// 🔥 streak · 💎 gems · ❤️ hearts row at the top of the home screens.
class StatsBar extends StatelessWidget {
  const StatsBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.grey, width: 2)),
      ),
      child: MaxWidth(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('🧠', style: TextStyle(fontSize: 28)),
            _Stat(
              icon: '🔥',
              value: '${s.streak}',
              color: s.practicedToday ? AppColors.orange : AppColors.greyDark,
              onTap: () => _info(context, '🔥 Chuỗi ngày học',
                  'Bé đã học liên tiếp ${s.streak} ngày. Học mỗi ngày để giữ chuỗi nhé!'),
            ),
            _Stat(
              icon: '💎',
              value: '${s.gems}',
              color: AppColors.blue,
              onTap: () => _info(context, '💎 Kim cương',
                  'Hoàn thành bài học để nhận kim cương. Dùng ${AppState.refillCost} 💎 để hồi đầy tim.'),
            ),
            _Stat(
              icon: '❤️',
              value: '${s.hearts}',
              color: AppColors.red,
              onTap: () => showHeartsSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  void _info(BuildContext context, String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17)),
              const SizedBox(height: 24),
              ChunkyButton(label: 'Đã hiểu', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showHeartsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    builder: (ctx) {
      final s = AppScope.of(ctx);
      final next = s.nextHeartIn;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Tim của bé', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < AppState.maxHearts; i++)
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Opacity(
                        opacity: i < s.hearts ? 1 : 0.2,
                        child: const Text('❤️', style: TextStyle(fontSize: 34)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                next == null
                    ? 'Tim đã đầy! Cùng học thôi.'
                    : 'Tim tiếp theo sau ${next.inMinutes + 1} phút.\nLuyện tập cũng giúp hồi 1 tim.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppColors.textLight),
              ),
              const SizedBox(height: 20),
              if (next != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ChunkyButton(
                    label: 'Hồi đầy tim · ${AppState.refillCost} 💎',
                    color: AppColors.blue,
                    shadow: AppColors.blueDark,
                    onPressed: s.gems >= AppState.refillCost
                        ? () {
                            s.refillHearts();
                            Navigator.pop(ctx);
                          }
                        : null,
                  ),
                ),
              ChunkyButton(label: 'Đóng', outlined: true, color: AppColors.blue, onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      );
    },
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.color, this.onTap});
  final String icon;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 6),
              Text(value,
                  style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

/// Rounded Duolingo-style progress bar.
class ChunkyProgress extends StatelessWidget {
  const ChunkyProgress({super.key, required this.value, this.color = AppColors.green, this.height = 16});
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.grey,
            borderRadius: BorderRadius.circular(height),
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutBack,
            width: c.maxWidth * value.clamp(0.0, 1.0),
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
            ),
            child: value <= 0.05
                ? null
                : Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.only(
                          top: height * 0.22, left: height * 0.5, right: height * 0.5),
                      height: height * 0.25,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(height),
                      ),
                    ),
                  ),
          ),
        ),
      );
}
