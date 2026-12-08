import 'dart:math';

import 'package:flutter/material.dart';

import '../screens/lesson_screen.dart';
import '../screens/stage_screen.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'coloring.dart';
import 'culture.dart';
import 'folk_games.dart';
import 'memory_games.dart';
import 'observe.dart';
import 'picture_math.dart';
import 'thinking.dart';
import 'toddler.dart';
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
  static const culture = ActivityTopic('van_hoa', '🏮', 'Văn hóa Việt', 'Tết Nguyên đán, Trung thu, đi chợ: bé học phong tục quê mình.');
  static const memory = ActivityTopic('tri_nho', '🧠', 'Trí nhớ & phản xạ', 'Lật thẻ, nhớ chuỗi màu: luyện trí nhớ và sự tập trung.');
  static const little = ActivityTopic('be_nho', '🧸', 'Cho bé nhỏ 2–3 tuổi', 'Nhiều – ít, đếm tới 3, cảm xúc, xếp tháp: toán giác quan cho bé mới chập chững.');
  static const math = ActivityTopic('toan_hinh', '➕', 'Toán & tư duy bằng hình', 'Cộng, trừ, so sánh bằng tranh; câu đố ma trận, tương tự, đồng hồ, tìm hình khác.');
  static const folk = ActivityTopic('dan_gian', '🎲', 'Trò chơi dân gian', 'Ô ăn quan, cờ gánh: chơi với máy hoặc cùng bạn, bố mẹ.');

  /// Order of the sections in the Explore tab.
  static const all = [math, creative, culture, memory, folk, little];
}

/// Activity in season (Tết from December to February, Trung thu in
/// August–September), shown first and starred in the Explore tab.
String? seasonalActivity([DateTime? now]) {
  final m = (now ?? DateTime.now()).month;
  if (m == 12 || m <= 2) return 'tet';
  if (m == 8 || m == 9) return 'trung_thu';
  return null;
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
  ActivityDef(
    id: 'stage',
    icon: '🎤',
    title: 'Sân khấu ca nhạc',
    description: 'Các bạn nhân vật nhảy múa và hát, chữ chạy theo lời. Đủ sao sẽ gặp bạn bí mật!',
    topic: ActivityTopic.creative,
    minAge: 3,
    color: AppColors.purple,
    open: () => const StageScreen(),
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
  ActivityDef(
    id: 'tet',
    icon: '🧧',
    title: 'Tết Nguyên đán',
    description: 'Bánh chưng, lì xì, hoa đào, mâm ngũ quả: đố vui về ngày Tết.',
    topic: ActivityTopic.culture,
    minAge: 4,
    color: AppColors.red,
    open: () => LessonScreen(
        questions: tetLesson(Random()), color: AppColors.red, title: '🧧 Tết Nguyên đán', skill: 'van_hoa', activityId: 'tet'),
  ),
  ActivityDef(
    id: 'trung_thu',
    icon: '🏮',
    title: 'Tết Trung thu',
    description: 'Trăng rằm, đèn ông sao, chú Cuội, bánh nướng: đố vui đêm Trung thu.',
    topic: ActivityTopic.culture,
    minAge: 4,
    color: AppColors.orange,
    open: () => LessonScreen(
        questions: trungThuLesson(Random()),
        color: AppColors.orange,
        title: '🏮 Tết Trung thu',
        skill: 'van_hoa',
        activityId: 'trung_thu'),
  ),
  ActivityDef(
    id: 'di_cho',
    icon: '🧺',
    title: 'Đi chợ',
    description: 'Mua đúng thứ mẹ dặn rồi trả tiền: tập cộng và đếm tiền.',
    topic: ActivityTopic.culture,
    minAge: 5,
    color: AppColors.green,
    open: () => const MarketScreen(),
  ),
  ActivityDef(
    id: 'giac_quan',
    icon: '🧸',
    title: 'Toán giác quan',
    description: 'Đĩa nào nhiều hơn, có mấy con ong, bạn đang vui hay buồn, khối nào đặt dưới cùng…',
    topic: ActivityTopic.little,
    minAge: 2,
    color: AppColors.orange,
    open: () => LessonScreen(
        questions: toddlerLesson(Random()), color: AppColors.orange, title: '🧸 Toán giác quan', skill: 'quan_sat', activityId: 'giac_quan'),
  ),
  ActivityDef(
    id: 'cong_tru_hinh',
    icon: '➕',
    title: 'Cộng, trừ, so sánh bằng hình',
    description: '2 quả táo bên trái, 3 quả bên phải: có tất cả mấy quả? Bớt đi còn mấy? Bên nào nhiều hơn? Ba mức: đến 5, 10, 20.',
    topic: ActivityTopic.math,
    minAge: 3,
    color: AppColors.orange,
    open: () => const PictureMathScreen(),
  ),
  ActivityDef(
    id: 'cau_do_tu_duy',
    icon: '🧩',
    title: 'Câu đố tư duy',
    description: 'Ma trận 3×3, gà đi với trứng thì bò đi với gì, đồng hồ tiếp theo, bạn nhỏ đi qua các ô, tìm hình khác.',
    topic: ActivityTopic.math,
    minAge: 4,
    color: AppColors.purple,
    open: () => const ThinkingScreen(),
  ),
  ActivityDef(
    id: 'quan_sat_dinh_huong',
    icon: '👀',
    title: 'Quan sát & định hướng',
    description: 'Bên trái, bên phải, hình quay cùng hướng, bảng mật mã, chép hình trên lưới chấm, ô màu giống mẫu, xếp nhỏ đến to.',
    topic: ActivityTopic.math,
    minAge: 3,
    color: AppColors.blue,
    open: observeScreen,
  ),
  ActivityDef(
    id: 'giac_quan_ngay_dem',
    icon: '👂',
    title: 'Năm giác quan, ngày và đêm',
    description: 'Bé dùng mắt, tai, mũi, lưỡi, tay để làm gì? Việc nào ban ngày, việc nào ban đêm?',
    topic: ActivityTopic.little,
    minAge: 3,
    color: AppColors.green,
    open: () => LessonScreen(
        questions: sensesLesson(Random()), color: AppColors.green, title: '👂 Giác quan, ngày và đêm', skill: 'tu_nhien', activityId: 'giac_quan_ngay_dem'),
  ),
  ActivityDef(
    id: 'lat_the',
    icon: '🃏',
    title: 'Lật thẻ',
    description: 'Lật hai thẻ giống nhau để ghép đôi. Ba mức: 3, 6, 8 đôi.',
    topic: ActivityTopic.memory,
    minAge: 3,
    color: AppColors.purple,
    open: () => const MemoryCardsScreen(),
  ),
  ActivityDef(
    id: 'chuoi_mau',
    icon: '🌈',
    title: 'Nhớ chuỗi màu',
    description: 'Các màu sáng lên theo thứ tự, bé chạm lại giống hệt. Dãy dài dần.',
    topic: ActivityTopic.memory,
    minAge: 4,
    color: AppColors.blue,
    open: () => const ColorSequenceScreen(),
  ),
  ActivityDef(
    id: 'o_an_quan',
    icon: '🪨',
    title: 'Ô ăn quan',
    description: 'Rải sỏi, ăn ô, giành quan. Chơi với máy hoặc với bạn.',
    topic: ActivityTopic.folk,
    minAge: 5,
    color: AppColors.orange,
    open: () => const OAnQuanScreen(),
  ),
  ActivityDef(
    id: 'co_ganh',
    icon: '♟️',
    title: 'Cờ gánh',
    description: 'Đi vào giữa hai quân đối thủ để "gánh" cả hai. Chơi với máy hoặc với bạn.',
    topic: ActivityTopic.folk,
    minAge: 6,
    color: AppColors.teal,
    open: () => const CoGanhScreen(),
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
  // The child may not read yet: say what the two picture buttons do.
  Audio.instance.say('$message Chơi tiếp thì chạm vòng tròn, nghỉ thì chạm ngôi nhà nhé!');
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
          // Pictures, not words: 🔄 play again, 🏠 stop.
          Row(
            children: [
              Expanded(
                child: ChunkyButton(key: const ValueKey('activityAgain'), label: '🔄', onPressed: () => Navigator.pop(ctx, true)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChunkyButton(label: '🏠', outlined: true, color: AppColors.blue, onPressed: () => Navigator.pop(ctx, false)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return again ?? false;
}
