import 'dart:math';

import 'package:flutter/material.dart';

import '../activities/activity.dart';
import '../data/ages.dart';
import '../data/kinds.dart';
import '../data/levels.dart';
import '../data/profile.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cartoon.dart';
import '../widgets/pressable.dart';
import 'lesson_screen.dart';
import 'onboarding_screen.dart';
import 'parent_screen.dart';

/// "Khám phá": every game as a library, by topic and age, next to the
/// learning path. Free-play activities (colouring, tracing) first, then the
/// question games grouped by skill. Ends with a corner for parents.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  /// Only games that suit the child's age.
  bool _forAge = true;
  final _scroll = ScrollController();
  final Map<String, GlobalKey> _sections = {};

  GlobalKey _key(String id) => _sections.putIfAbsent(id, GlobalKey.new);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Youngest age a question kind suits: from its easiest level.
  static int _kindAge(QuestionKind k) {
    var lv = 99;
    for (final l in allLevels) {
      if (l.games.any((g) => k.games.contains(g.code))) lv = min(lv, l.level);
    }
    return int.tryParse(RegExp(r'\d').firstMatch(AgeBand.forLevel(lv).ages)?.group(0) ?? '') ?? 3;
  }

  static int _childAge(AgeBand? b) => b == null ? 99 : int.parse(RegExp(r'\d').allMatches(b.ages).last.group(0)!);

  Future<void> _openKind(BuildContext context, QuestionKind kind) async {
    final s = AppScope.read(context);
    await loadKind(kind, s.age);
    if (!context.mounted) return;
    final questions = buildKindLesson(kind, s.gen(Random()));
    if (questions.isEmpty) return;
    Navigator.of(context).push(
      CartoonRoute<void>(
        builder: (_) => LessonScreen(questions: questions, color: AppColors.green, title: '${kind.icon} ${kind.name}', skill: kind.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final maxAge = _forAge ? _childAge(s.age) : 99;
    final focus = s.focusKinds;

    final sections = <(String, String, String, String, List<_Card>)>[];
    final season = seasonalActivity();
    final topics = [...ActivityTopic.all];
    // In season (Tết, Trung thu), Văn hóa Việt comes first.
    if (season != null) topics.sort((a, b) => (b == ActivityTopic.culture ? 1 : 0) - (a == ActivityTopic.culture ? 1 : 0));
    for (final t in topics) {
      final cards = [
        for (final a in allActivities)
          if (a.topic == t && a.minAge <= maxAge)
            _Card(
              id: a.id,
              icon: a.icon,
              title: a.title,
              description: a.id == season ? '🎉 Đang mùa! ${a.description}' : a.description,
              age: a.minAge,
              color: a.color,
              star: a.id == season,
              plays: s.activityPlays(a.id),
              onTap: () => Navigator.of(context).push(CartoonRoute<void>(builder: (_) => a.open())),
            ),
      ]..sort((a, b) => (b.star ? 1 : 0) - (a.star ? 1 : 0));
      if (cards.isNotEmpty) sections.add((t.id, t.icon, t.name, t.blurb, cards));
    }
    final colors = [AppColors.green, AppColors.blue, AppColors.orange, AppColors.purple, AppColors.teal, AppColors.pink];
    var ci = 0;
    for (final skill in SkillFocus.all) {
      final cards = <_Card>[];
      for (final id in skill.kinds) {
        final k = QuestionKind.byId(id);
        if (k == null || gamesOfKind(k, s.age).isEmpty && _forAge) continue;
        final age = _kindAge(k);
        if (age > maxAge) continue;
        cards.add(
          _Card(
            id: 'kind_${k.id}',
            icon: k.icon,
            title: k.name,
            description: '${gamesOfKind(k, _forAge ? s.age : null).length} trò · câu hỏi mới mỗi lần chơi',
            age: age,
            color: colors[ci++ % colors.length],
            star: focus.contains(k.id),
            onTap: () => _openKind(context, k),
          ),
        );
      }
      if (cards.isNotEmpty) sections.add((skill.id, skill.icon, skill.vi, skill.note, cards));
    }

    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        MaxWidth(
          width: 1100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Khám phá', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Tất cả trò chơi theo chủ đề. Chơi tự do, không mất tim.',
                style: const TextStyle(fontSize: 15, color: AppColors.textLight),
              ),
              const SizedBox(height: 14),
              // Topic chips: jump to a section.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (id, icon, name, _, _) in sections)
                    ActionChip(
                      key: ValueKey('topic_$id'),
                      avatar: Text(icon),
                      label: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      backgroundColor: const Color(0xFFF7F7F7),
                      side: const BorderSide(color: AppColors.grey, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      onPressed: () {
                        final ctx = _key(id).currentContext;
                        if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350));
                      },
                    ),
                  ActionChip(
                    avatar: const Text('👪'),
                    label: const Text('Bố mẹ', style: TextStyle(fontWeight: FontWeight.w800)),
                    backgroundColor: const Color(0xFFF7F7F7),
                    side: const BorderSide(color: AppColors.grey, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onPressed: () {
                      final ctx = _key('parents').currentContext;
                      if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350));
                    },
                  ),
                ],
              ),
              if (s.age != null)
                SwitchListTile(
                  key: const ValueKey('forAgeSwitch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text('Chỉ hiện trò hợp với bé ${s.age!.ages}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  value: _forAge,
                  activeThumbColor: AppColors.green,
                  onChanged: (v) => setState(() => _forAge = v),
                ),
              for (final (id, icon, name, blurb, cards) in sections) ...[
                const SizedBox(height: 18),
                Row(
                  key: _key(id),
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      '${cards.length} trò',
                      style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                Text(blurb, style: const TextStyle(fontSize: 14, color: AppColors.textLight)),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, c) {
                    final cols = (c.maxWidth / 250).floor().clamp(2, 4);
                    return GridView.count(
                      crossAxisCount: cols,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: cols == 2 ? 0.82 : 1.0,
                      children: cards,
                    );
                  },
                ),
              ],
              const SizedBox(height: 28),
              _ParentCorner(key: _key('parents')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.age,
    required this.color,
    required this.onTap,
    this.plays = 0,
    this.star = false,
  });

  final String id;
  final String icon;
  final String title;
  final String description;
  final int age;
  final Color color;
  final VoidCallback onTap;
  final int plays;

  /// A skill the parent wants trained.
  final bool star;

  @override
  Widget build(BuildContext context) => OptionTile(
    key: ValueKey('card_$id'),
    padding: EdgeInsets.zero,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Container(
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
            child: Stack(
              children: [
                Center(
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(icon, style: const TextStyle(fontSize: 46)),
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      '$age+ tuổi',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
                    ),
                  ),
                ),
                if (star) const Positioned(right: 6, top: 4, child: Text('⭐', style: TextStyle(fontSize: 16))),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.15),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textLight, height: 1.2),
                  ),
                ),
                if (plays > 0)
                  Text(
                    '✅ Đã chơi $plays lần',
                    style: const TextStyle(fontSize: 11, color: AppColors.greenDark, fontWeight: FontWeight.w800),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Tips and settings for grown-ups.
class _ParentCorner extends StatelessWidget {
  const _ParentCorner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget tip(String icon, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title. ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: text),
                ],
              ),
              style: const TextStyle(fontSize: 14, height: 1.3),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFE0A3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('👪 Dành cho bố mẹ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          tip('⏱️', 'Chơi ngắn, nghỉ nhiều', 'Mỗi lần 10–15 phút là đủ với bé 3–6 tuổi. Một trò tô màu hay tập tô chỉ mất 2–3 phút.'),
          tip('🤝', 'Chơi cùng bé', 'Đọc câu hỏi cùng bé, hỏi "Vì sao con chọn hình này?" để bé tập giải thích.'),
          tip('💬', 'Khen sự cố gắng', 'Khen "Con đã thử rất chăm" thay vì chỉ khen đúng. Bé sai cũng không sao, app cho làm lại.'),
          tip('✏️', 'Kết hợp giấy bút', 'Sau khi tô nét trên máy, cho bé viết lại trên giấy để nhớ lâu hơn.'),
          const SizedBox(height: 6),
          ChunkyButton(
            key: const ValueKey('exploreParentCorner'),
            label: '🔒 Báo cáo tuần & giờ chơi',
            color: AppColors.orange,
            shadow: AppColors.orangeDark,
            onPressed: () => openParentCorner(context),
          ),
          const SizedBox(height: 10),
          ChunkyButton(
            key: const ValueKey('editChild'),
            label: 'Sửa thông tin của ${s.callName}',
            outlined: true,
            color: AppColors.orange,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OnboardingScreen(editing: true))),
          ),
        ],
      ),
    );
  }
}
