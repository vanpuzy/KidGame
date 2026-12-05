import 'package:flutter/material.dart';

import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'coloring.dart';
import 'tracing.dart';

/// Free-play activities in the "Khám phá" tab (colouring, tracing...), next
/// to the question games of the learning path. Each opens its own screen.
class ActivityDef {
  const ActivityDef({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.topic,
    required this.minAge,
    required this.color,
    required this.open,
  });

  final String id;
  final String icon;
  final String title;
  final String description;
  final ActivityTopic topic;

  /// Youngest age it suits (shown as "3+ tuổi").
  final int minAge;
  final Color color;
  final Widget Function() open;
}

/// Sections of the Explore tab.
class ActivityTopic {
  const ActivityTopic(this.id, this.icon, this.name, this.blurb);
  final String id;
  final String icon;
  final String name;
  final String blurb;

  static const creative = ActivityTopic('creative', '🎨', 'Sáng tạo', 'Tô màu, tập tô nét: không có đúng sai, bé tự do sáng tạo.');
}

final allActivities = <ActivityDef>[
  ActivityDef(
    id: 'coloring',
    icon: '🖍️',
    title: 'Tô màu',
    description: 'Chọn màu rồi chạm vào hình để tô.',
    topic: ActivityTopic.creative,
    minAge: 3,
    color: AppColors.pink,
    open: () => const ColoringScreen(),
  ),
  for (final set in traceSets)
    ActivityDef(
      id: 'trace_${set.id}',
      icon: set.icon,
      title: set.title,
      description: set.description,
      topic: ActivityTopic.creative,
      minAge: set.minAge,
      color: set.color,
      open: () => TracingScreen(set: set),
    ),
];

/// Top bar of an activity screen: close, title, and a "read again" button.
class ActivityBar extends StatelessWidget implements PreferredSizeWidget {
  const ActivityBar({super.key, required this.title, this.onSpeak, this.actions = const []});
  final String title;
  final VoidCallback? onSpeak;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 60,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    elevation: 0,
    foregroundColor: AppColors.text,
    leading: IconButton(
      key: const ValueKey('activityClose'),
      icon: const Icon(Icons.close_rounded, size: 30, color: AppColors.greyDark),
      onPressed: () {
        Audio.instance.stop();
        Navigator.of(context).maybePop();
      },
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
    actions: [
      ...actions,
      if (onSpeak != null)
        IconButton(
          tooltip: 'Nghe lại',
          icon: const Icon(Icons.volume_up_rounded, color: AppColors.blue, size: 28),
          onPressed: onSpeak,
        ),
      const SizedBox(width: 6),
    ],
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(2),
      child: ColoredBox(
        color: AppColors.grey,
        child: SizedBox(height: 2, width: double.infinity),
      ),
    ),
  );
}

/// Records the activity and celebrates. Returns true if the child wants
/// another round.
Future<bool> finishActivity(BuildContext context, String id, {required String icon, required String message, int stars = 3}) async {
  final s = AppScope.read(context);
  s.completeActivity(id, stars: stars);
  Audio.instance.sfx('complete');
  Audio.instance.say(message);
  final again = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.3, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: Text(icon, style: const TextStyle(fontSize: 76)),
          ),
          const SizedBox(height: 8),
          Text('⭐' * stars, style: const TextStyle(fontSize: 34)),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            '+2 💎  +5 XP',
            style: TextStyle(fontSize: 15, color: AppColors.textLight, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          ChunkyButton(key: const ValueKey('activityAgain'), label: 'Chơi tiếp', onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          ChunkyButton(label: 'Nghỉ thôi', outlined: true, color: AppColors.blue, onPressed: () => Navigator.pop(ctx, false)),
        ],
      ),
    ),
  );
  return again ?? false;
}
