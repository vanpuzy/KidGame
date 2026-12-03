import 'dart:math';

import 'package:flutter/material.dart';

import '../data/levels.dart';
import '../models/game.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'lesson_screen.dart';

/// Mixed review of games from unlocked levels, by chapter. Costs no hearts.
class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  /// Games the child has reached (finished levels + the current level so far).
  List<GameDef> _reached(AppState s) {
    final out = <GameDef>[];
    for (final l in allLevels) {
      final done = s.completed(l.id);
      out.addAll(l.games.take(max(done, 1)));
      if (done < l.games.length) break;
    }
    return out;
  }

  void _start(BuildContext context, List<GameDef> games, Color color, String title) {
    final s = AppScope.read(context);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LessonScreen(questions: buildMixedLesson(games, G(Random(), s.lang)), color: color, title: title),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final reached = _reached(s);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Luyện tập', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Ôn lại các trò đã chơi, không mất tim và còn được thưởng ❤️',
                  style: TextStyle(fontSize: 16, color: AppColors.textLight)),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.purple,
                  borderRadius: BorderRadius.circular(20),
                  border: const Border(bottom: BorderSide(color: AppColors.purpleDark, width: 5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: Text('Ôn tập tổng hợp', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                        ),
                        Text('🎲', style: TextStyle(fontSize: 40)),
                      ],
                    ),
                    Text('Câu hỏi ngẫu nhiên từ ${reached.length} trò bé đã mở',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    ChunkyButton(
                      label: 'Bắt đầu',
                      color: Colors.white,
                      shadow: const Color(0xFFE0E0E0),
                      textColor: AppColors.purple,
                      onPressed: () => _start(context, reached, AppColors.purple, 'Ôn tập tổng hợp'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Ôn theo chủ đề', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final ch in allChapters)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Builder(builder: (context) {
                    final games = reached.where((g) => g.chapter == ch).toList();
                    final open = games.isNotEmpty;
                    return OptionTile(
                      state: open ? TileState.idle : TileState.disabled,
                      onTap: open ? () => _start(context, games, AppColors.blue, ch.name) : null,
                      child: Row(
                        children: [
                          Text(open ? ch.icon : '🔒', style: const TextStyle(fontSize: 34)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ch.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                Text(open ? '${games.length} trò đã mở' : 'Chưa mở',
                                    style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: open ? AppColors.blue : AppColors.greyDark, size: 30),
                        ],
                      ),
                    );
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
