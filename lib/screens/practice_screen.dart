import 'dart:math';

import 'package:flutter/material.dart';

import '../data/curriculum.dart';
import '../data/kinds.dart';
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
    final ageStart = s.age?.firstLevel ?? 1;
    for (final l in allLevels) {
      final done = s.completed(l.id);
      if (l.level < ageStart) {
        out.addAll(l.games); // below the child's age: all open
        continue;
      }
      out.addAll(l.games.take(max(done, 1)));
      if (done < l.games.length) break;
    }
    return out;
  }

  void _start(BuildContext context, List<GameDef> games, Color color, String title) {
    final s = AppScope.read(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(questions: buildMixedLesson(games, s.gen(Random())), color: color, title: title),
      ),
    );
  }

  void _startKind(BuildContext context, QuestionKind kind) {
    final s = AppScope.read(context);
    final questions = buildKindLesson(kind, s.gen(Random()));
    if (questions.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(questions: questions, color: AppColors.green, title: '${kind.icon} ${kind.name}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final reached = _reached(s);
    final kinds = [
      for (final k in allKinds)
        if (gamesOfKind(k, s.age).isNotEmpty) k,
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Luyện tập', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                'Ôn lại các trò đã chơi, không mất tim và còn được thưởng ❤️',
                style: TextStyle(fontSize: 16, color: AppColors.textLight),
              ),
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
                          child: Text(
                            'Ôn tập tổng hợp',
                            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text('🎲', style: TextStyle(fontSize: 40)),
                      ],
                    ),
                    Text(
                      'Câu hỏi ngẫu nhiên từ ${reached.length} trò bé đã mở',
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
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
              const Text('Chơi theo loại câu hỏi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              if (s.age != null)
                Text(
                  'Các loại hợp với bé ${s.age!.ages}',
                  style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 12),
              GridView(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 136,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final k in kinds)
                    OptionTile(
                      key: ValueKey('kind_${k.id}'),
                      padding: const EdgeInsets.all(8),
                      onTap: () => _startKind(context, k),
                      // Scales down instead of overflowing on small screens / big fonts.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 150,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(k.icon, style: const TextStyle(fontSize: 34)),
                              const SizedBox(height: 4),
                              Text(
                                k.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                              Builder(
                                builder: (context) {
                                  final n = bookQuestionCount(k, s.lang, s.age);
                                  return Text(
                                    n > 0 ? '📚 $n câu từ sách' : '✨ câu tự sinh',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w600),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Ôn theo chủ đề', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final ch in allChapters)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Builder(
                    builder: (context) {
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
                                  if (ch.focus.isNotEmpty) Text(ch.focus, style: const TextStyle(fontSize: 13, color: AppColors.textLight)),
                                  Text(
                                    open ? '${games.length} trò đã mở' : 'Chưa mở',
                                    style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: open ? AppColors.blue : AppColors.greyDark, size: 30),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
