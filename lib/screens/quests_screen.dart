import 'package:flutter/material.dart';

import '../models/quests.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart' show ChunkyProgress;

/// Daily goal + three daily quests, each with a chest of gems.
class QuestsScreen extends StatelessWidget {
  const QuestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(20),
                  border: const Border(bottom: BorderSide(color: AppColors.orangeDark, width: 5)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nhiệm vụ hằng ngày',
                              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text('Làm xong nhiệm vụ để mở rương kim cương! Còn ${left.inHours} giờ ${left.inMinutes % 60} phút.',
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const Text('🎯', style: TextStyle(fontSize: 56)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _Card(
                child: Row(
                  children: [
                    const Text('⚡', style: TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mục tiêu hôm nay', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: ChunkyProgress(value: s.todayXp / AppState.dailyGoal, color: AppColors.yellow)),
                              const SizedBox(width: 10),
                              Text('${s.todayXp}/${AppState.dailyGoal} XP',
                                  style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final q in s.quests) ...[
                _QuestCard(quest: q),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              _Card(
                child: Row(
                  children: [
                    const Text('🧊', style: TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        s.streakFreezes > 0
                            ? 'Bé có ${s.streakFreezes} băng giữ chuỗi. Nếu lỡ nghỉ 1 ngày, chuỗi 🔥 vẫn được giữ.'
                            : 'Mua băng giữ chuỗi ở Cửa hàng để không mất chuỗi 🔥 khi lỡ nghỉ 1 ngày.',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textLight),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});
  final Quest quest;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.questProgress(quest);
    final done = s.questDone(quest);
    final claimed = s.questClaimed(quest);
    return _Card(
      child: Row(
        children: [
          Text(quest.icon, style: const TextStyle(fontSize: 34)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(quest.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: ChunkyProgress(value: p / quest.target, color: done ? AppColors.green : AppColors.yellow)),
                    const SizedBox(width: 10),
                    Text('$p/${quest.target}', style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _Chest(
            state: claimed ? _ChestState.open : (done ? _ChestState.ready : _ChestState.closed),
            onTap: () => _claim(context),
          ),
        ],
      ),
    );
  }

  void _claim(BuildContext context) {
    final s = AppScope.read(context);
    if (s.questClaimed(quest)) return;
    if (!s.questDone(quest)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Hoàn thành nhiệm vụ để mở rương ${quest.reward} 💎 nhé!')));
      return;
    }
    final won = s.claimQuest(quest);
    if (won > 0) showRewardDialog(context, '🎁', 'Bé nhận được $won 💎!');
  }
}

enum _ChestState { closed, ready, open }

class _Chest extends StatelessWidget {
  const _Chest({required this.state, required this.onTap});
  final _ChestState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: state == _ChestState.ready ? 1.15 : 1,
          duration: const Duration(milliseconds: 250),
          child: Opacity(
            opacity: state == _ChestState.closed ? 0.45 : 1,
            child: Text(state == _ChestState.open ? '✅' : '🎁', style: const TextStyle(fontSize: 38)),
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey, width: 2),
        ),
        child: child,
      );
}

/// Small celebration popup used by chests and the shop.
Future<void> showRewardDialog(BuildContext context, String icon, String text) {
  Audio.instance.sfx('star');
  Audio.instance.say(text.replaceAll('💎', 'kim cương'));
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.3, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: Text(icon, style: const TextStyle(fontSize: 80)),
          ),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          ChunkyButton(label: 'Tuyệt!', onPressed: () => Navigator.pop(ctx)),
        ],
      ),
    ),
  );
}
