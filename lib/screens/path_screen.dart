import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/curriculum.dart';
import '../data/kinds.dart' show loadGames;
import '../data/levels.dart';
import '../models/game.dart';
import '../services/audio.dart';
import '../services/piper/piper.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/cartoon.dart';
import '../widgets/scene.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart';
import 'lesson_screen.dart';
import 'quests_screen.dart' show showRewardDialog;

/// done: finished · current: next to play · open: below the child's age,
/// free to play in any order · locked: not reached yet.
enum NodeStatus { done, current, open, locked }

/// The zig-zag learning path: 14 levels of 10+ games.
class PathScreen extends StatefulWidget {
  const PathScreen({super.key});

  @override
  State<PathScreen> createState() => _PathScreenState();
}

class _PathScreenState extends State<PathScreen> {
  final _scroll = ScrollController();
  final _keys = [for (final _ in allLevels) GlobalKey()];
  bool _jumped = false;

  /// First level not finished, but never below the child's age: easier
  /// levels stay open to play freely.
  int _currentLevel(AppState s) {
    final ageStart = (s.age?.firstLevel ?? 1) - 1;
    for (var l = ageStart; l < allLevels.length; l++) {
      if (s.completed(allLevels[l].id) < allLevels[l].games.length) return l;
    }
    return allLevels.length;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final current = _currentLevel(s);
    if (!_jumped && current > 0 && current < allLevels.length) {
      _jumped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _keys[current].currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 400));
      });
    }
    return CartoonScene(
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(top: 16, bottom: 140),
        child: MaxWidth(
          width: 560,
          child: Column(
            children: [
              if (s.lang == Lang.vi && s.voiceOn) const _VoiceBanner(),
              for (var l = 0; l < allLevels.length; l++)
                _LevelSection(
                  key: _keys[l],
                  index: l,
                  level: allLevels[l],
                  onLocked: () {
                    final ctx = current < allLevels.length ? _keys[current].currentContext : null;
                    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 500));
                  },
                  statusOf: (i) {
                    final done = s.completed(allLevels[l].id);
                    if (i < done) return NodeStatus.done;
                    if (l < current || s.openAll) return NodeStatus.open;
                    if (l == current && i == done) return NodeStatus.current;
                    return NodeStatus.locked;
                  },
                ),
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 64)),
                    Text(
                      current == allLevels.length
                          ? 'Bé đã hoàn thành cả ${allGames.length} trò chơi! Siêu quá!'
                          : 'Hoàn thành ${allLevels.length} cấp độ để nhận cúp!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when this device cannot read Vietnamese aloud yet.
class _VoiceBanner extends StatelessWidget {
  const _VoiceBanner();

  @override
  Widget build(BuildContext context) {
    final a = Audio.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([a.piper.status, a.voicesChanged]),
      builder: (context, _) {
        final st = a.piper.status.value;
        if (a.usesServer || st.state == PiperState.ready || a.hasDeviceVoice(Lang.vi)) return const SizedBox.shrink();
        final web = st.state == PiperState.unsupported;
        final downloading = st.state == PiperState.downloading;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4E0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.yellow, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                web
                    ? '🔇 Trình duyệt này chưa có giọng tiếng Việt. Hãy mở app bằng Microsoft Edge để bé nghe đọc câu hỏi.'
                    : downloading
                    ? '⬇️ Đang tải giọng đọc tiếng Việt… ${(st.progress * 100).round()}%'
                    : '🔇 Máy chưa có giọng đọc tiếng Việt. Tải giọng miễn phí ($piperModelMb MB, chỉ 1 lần) để bé nghe đọc câu hỏi.',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (downloading) ...[
                const SizedBox(height: 8),
                ChunkyProgress(value: st.progress, color: AppColors.blue, height: 10),
              ] else if (!web) ...[
                const SizedBox(height: 10),
                ChunkyButton(
                  label: st.state == PiperState.error ? 'Thử tải lại' : 'Tải giọng đọc',
                  color: AppColors.blue,
                  shadow: AppColors.blueDark,
                  onPressed: () async {
                    await a.piper.download();
                    if (a.piper.ready) a.say('Xin chào! Giọng đọc tiếng Việt đã sẵn sàng.');
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LevelSection extends StatelessWidget {
  const _LevelSection({super.key, required this.index, required this.level, required this.statusOf, this.onLocked});
  final VoidCallback? onLocked;
  final int index;
  final LevelDef level;
  final NodeStatus Function(int) statusOf;

  static const _offsets = [0.0, -55.0, -85.0, -55.0, 0.0, 55.0, 85.0, 55.0];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final mirror = index.isOdd ? -1.0 : 1.0;
    final stars = level.games.fold<int>(0, (a, g) => a + s.starsOf(g.code));
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          decoration: BoxDecoration(
            color: level.color,
            borderRadius: BorderRadius.circular(16),
            border: Border(bottom: BorderSide(color: level.shadow, width: 4)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'CẤP ĐỘ ${level.level}',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 1),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)),
                          child: Text(
                            AgeBand.forLevel(level.level).label,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.displayName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                    ),
                    if (level.displayNote.isNotEmpty)
                      Text(
                        level.displayNote,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w700, fontSize: 13, fontStyle: FontStyle.italic),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      level.displaySkill,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  const Text('⭐', style: TextStyle(fontSize: 26)),
                  Text(
                    '$stars/${level.games.length * 3}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                for (var i = 0; i < level.games.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Transform.translate(
                      offset: Offset(_offsets[i % _offsets.length] * mirror, 0),
                      child: _GameNode(level: level, index: i, status: statusOf(i), buddyOnRight: _offsets[i % _offsets.length] * mirror <= 0, onLocked: onLocked),
                    ),
                  ),
                  // A treasure chest halfway through and at the end of each level.
                  if (i == 4 || i == level.games.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ChestNode(id: '${level.id}_chest$i', unlocked: statusOf(i) == NodeStatus.done),
                    ),
                ],
              ],
            ),
            for (final (top, side) in [(110.0, 1.0), (560.0, -1.0)])
              Positioned(
                top: top,
                right: side * mirror > 0 ? 24 : null,
                left: side * mirror < 0 ? 24 : null,
                child: _Bobbing(child: Text(allChapters[(index * 2 + (side > 0 ? 0 : 1)) % allChapters.length].icon, style: const TextStyle(fontSize: 64))),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _GameNode extends StatelessWidget {
  const _GameNode({required this.level, required this.index, required this.status, this.buddyOnRight = true, this.onLocked});
  final LevelDef level;
  final int index;
  final NodeStatus status;

  /// A locked game was tapped: show the one to play now.
  final VoidCallback? onLocked;

  /// The buddy waits beside the next game, on the side with more room.
  final bool buddyOnRight;

  GameDef get game => level.games[index];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final locked = status == NodeStatus.locked;
    final done = status == NodeStatus.done;
    final stars = s.starsOf(game.code);
    final node = SizedBox(
      width: 76,
      child: Pressable3D(
        face: locked ? AppColors.grey : (done ? AppColors.yellow : level.color),
        shadow: locked ? AppColors.greyMid : (done ? AppColors.yellowDark : level.shadow),
        radius: 40,
        depth: 7,
        padding: const EdgeInsets.symmetric(vertical: 12),
        onTap: () => _open(context),
        child: Center(
          child: Opacity(
            opacity: locked ? 0.45 : 1,
            child: Text(game.chapter.icon, style: const TextStyle(fontSize: 34)),
          ),
        ),
      ),
    );
    final starRow = SizedBox(
      height: 22,
      child: done || stars > 0
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (var k = 0; k < 3; k++) Text(k < stars ? '⭐' : '☆', style: TextStyle(fontSize: 16, color: k < stars ? null : AppColors.greyMid))],
            )
          : null,
    );

    if (status != NodeStatus.current) {
      return Center(child: Column(children: [node, starRow]));
    }
    return Center(
      child: Column(
        children: [
          _Bobbing(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey, width: 2),
              ),
              child: Text(
                level.level == 1 && index == 0 ? 'BẮT ĐẦU' : 'CHƠI TIẾP',
                style: TextStyle(color: level.color, fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: level.color.withValues(alpha: 0.35), width: 6),
                ),
                child: node,
              ),
              Positioned(
                bottom: -6,
                left: buddyOnRight ? null : -78,
                right: buddyOnRight ? -78 : null,
                child: IgnorePointer(child: Buddy(kind: BuddyKind.byName(s.buddy), size: 66, wave: true, listenToVoice: false)),
              ),
            ],
          ),
          starRow,
        ],
      ),
    );
  }

  void _open(BuildContext context) {
    if (status == NodeStatus.locked) {
      // The child cannot read yet: say it, and show the game to play now.
      Audio.instance.say('Trò này còn đang khóa. Bé chơi trò đang sáng trước nhé!');
      onLocked?.call();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('🔒 Trò này còn khóa: chơi xong trò đang sáng để mở. Bố mẹ có thể mở tất cả trong Góc phụ huynh.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          duration: Duration(seconds: 4),
        ));
      return;
    }
    final stars = AppScope.read(context).starsOf(game.code);
    Audio.instance.say(game.title);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: MaxWidth(
          width: 520,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: level.color,
              borderRadius: BorderRadius.circular(20),
              border: Border(bottom: BorderSide(color: level.shadow, width: 5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(game.chapter.icon, style: const TextStyle(fontSize: 40)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            game.fullTitle,
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${game.chapter.name} · Trò ${index + 1}/${level.games.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '🎮 ${game.mechanic}',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                if (game.example != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      '💡 Ví dụ: ${game.example}',
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (stars > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Kỷ lục: ${'⭐' * stars}${'☆' * (3 - stars)}',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 18),
                ChunkyButton(
                  label: status == NodeStatus.done ? 'Chơi lại' : 'Bắt đầu',
                  color: Colors.white,
                  shadow: const Color(0xFFE0E0E0),
                  textColor: level.color,
                  onPressed: () {
                    Navigator.pop(ctx);
                    startGame(context, level, index);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> startGame(BuildContext context, LevelDef level, int index) async {
  final s = AppScope.read(context);
  if (s.hearts <= 0) {
    await showHeartsSheet(context);
    return;
  }
  if (!context.mounted) return;
  final game = level.games[index];
  // This game's book questions are fetched the first time it is played.
  await loadGames([game]);
  if (!context.mounted) return;
  final questions = buildGameLesson(game, s.gen(Random()));
  Navigator.of(context).push(
    CartoonRoute<void>(
      builder: (_) => LessonScreen(
        questions: questions,
        color: level.color,
        title: game.title,
        levelId: level.id,
        gameIndex: index,
        gameCode: game.code,
        replay: s.completed(level.id) > index,
      ),
    ),
  );
}

/// Treasure chest on the path: opens once for a few gems.
class _ChestNode extends StatelessWidget {
  const _ChestNode({required this.id, required this.unlocked});
  final String id;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final opened = s.chestOpened(id);
    final ready = unlocked && !opened;
    final chest = GestureDetector(
      onTap: () {
        if (opened) return;
        if (!unlocked) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('🎁 Chơi xong các trò phía trên để mở rương nhé!')));
          return;
        }
        final won = s.openChest(id);
        if (won > 0) showRewardDialog(context, '💎', 'Rương báu có $won 💎!');
      },
      child: Opacity(
        opacity: unlocked ? 1 : 0.4,
        child: Text(opened ? '📭' : '🎁', style: const TextStyle(fontSize: 52)),
      ),
    );
    return Center(child: ready ? _Bobbing(child: chest) : chest);
  }
}

/// Gentle up/down floating animation.
class _Bobbing extends StatefulWidget {
  const _Bobbing({required this.child});
  final Widget child;

  @override
  State<_Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<_Bobbing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(offset: Offset(0, -6 * Curves.easeInOut.transform(_c.value)), child: child),
    child: widget.child,
  );
}
