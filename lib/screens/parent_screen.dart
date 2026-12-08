import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/grade1.dart';
import '../data/kinds.dart';
import '../state/app_state.dart';
import '../state/report.dart';
import '../theme.dart';
import '../widgets/cartoon.dart';
import '../widgets/pressable.dart';
import 'lesson_screen.dart';

/// A sum children of 3–7 cannot do, asked before anything meant for grown-ups
/// (settings, more play time). Returns true when answered right.
Future<bool> parentGate(BuildContext context, {Random? random}) async {
  final r = random ?? Random();
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _GateDialog(a: 6 + r.nextInt(4), b: 6 + r.nextInt(4)),
  );
  return ok ?? false;
}

class _GateDialog extends StatefulWidget {
  const _GateDialog({required this.a, required this.b});
  final int a;
  final int b;

  @override
  State<_GateDialog> createState() => _GateDialogState();
}

class _GateDialogState extends State<_GateDialog> {
  final _ctl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _check() {
    if (int.tryParse(_ctl.text.trim()) == widget.a * widget.b) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = 'Chưa đúng, bố mẹ thử lại nhé');
      _ctl.clear();
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('🔒 Dành cho bố mẹ', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Để vào, bố mẹ hãy nhập kết quả:', style: TextStyle(fontSize: 15)),
              const SizedBox(height: 10),
              Text('${widget.a} × ${widget.b} = ?',
                  key: const ValueKey('gateQuestion'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('gateAnswer'),
                controller: _ctl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                decoration: InputDecoration(errorText: _error, border: const OutlineInputBorder()),
                onSubmitted: (_) => _check(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(key: const ValueKey('gateOk'), onPressed: _check, child: const Text('Vào')),
        ],
      );
}

/// Opens the parents' corner after the gate.
Future<void> openParentCorner(BuildContext context) async {
  if (!await parentGate(context) || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ParentScreen()));
}

/// Góc phụ huynh: weekly report, grade 1 roadmap (GDPT 2018), play time.
class ParentScreen extends StatelessWidget {
  const ParentScreen({super.key, this.now});

  /// For tests: the day the report ends on.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rep = WeeklyReport(s, now);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        title: const Text('👪 Góc phụ huynh', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            key: const ValueKey('shareReport'),
            tooltip: 'Sao chép báo cáo để gửi',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: rep.shareText()));
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(const SnackBar(content: Text('Đã sao chép báo cáo. Dán vào Zalo, Messenger để gửi.')));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          MaxWidth(
            width: 760,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WeekCard(rep: rep, limit: s.dailyLimit),
                const SizedBox(height: 14),
                _SkillsCard(rep: rep),
                const SizedBox(height: 14),
                _TimeCard(),
                const SizedBox(height: 14),
                _OpenAllCard(),
                const SizedBox(height: 14),
                _RoadmapCard(rep: rep),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.grey, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textLight)),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}

String _delta(int now, int before, String unit) {
  if (before == 0) return now == 0 ? '' : 'tuần trước: 0';
  final d = now - before;
  if (d == 0) return 'bằng tuần trước';
  return '${d > 0 ? 'tăng' : 'giảm'} ${d.abs()} $unit so với tuần trước';
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.rep, required this.limit});
  final WeeklyReport rep;
  final int limit;

  @override
  Widget build(BuildContext context) {
    Widget tile(String icon, String value, String label, String note) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                Text(icon, style: const TextStyle(fontSize: 22)),
                FittedBox(child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
                if (note.isNotEmpty)
                  Text(note,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        );
    return _Card(
      title: '📊 Tuần này của ${rep.name}',
      subtitle: '7 ngày gần nhất',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              tile('⏱️', '${rep.minutes}', 'phút chơi', _delta(rep.minutes, rep.prevMinutes, 'phút')),
              const SizedBox(width: 8),
              tile('📅', '${rep.activeDays}/7', 'ngày có chơi', ''),
              const SizedBox(width: 8),
              tile('✅', rep.asked == 0 ? '–' : '${rep.percent}%', 'đúng ngay lần đầu',
                  rep.asked == 0 ? '' : '${rep.right}/${rep.asked} câu'),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Phút chơi mỗi ngày', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          SizedBox(height: 150, child: _MinutesChart(days: rep.week, limit: limit)),
          if (rep.empty) ...[
            const SizedBox(height: 10),
            const Text('Tuần này bé chưa chơi. Báo cáo sẽ có số liệu sau vài lượt chơi.',
                style: TextStyle(color: AppColors.textLight)),
          ],
        ],
      ),
    );
  }
}

/// Minutes per day: one series, thin rounded bars on a baseline, the daily
/// limit as a dashed line, today's value labelled; tap a bar for its value.
class _MinutesChart extends StatelessWidget {
  const _MinutesChart({required this.days, required this.limit});
  final List<(String, DayLog)> days;
  final int limit;

  static const _weekday = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final mins = [for (final (_, d) in days) d.minutes];
    final top = max(10, max(limit, mins.fold(0, max))).toDouble();
    return LayoutBuilder(
      builder: (context, c) {
        const labelH = 20.0, valueH = 18.0;
        final plotH = c.maxHeight - labelH - valueH;
        final slot = c.maxWidth / days.length;
        final barW = min(28.0, slot * 0.45);
        return Stack(
          children: [
            // Baseline.
            Positioned(left: 0, right: 0, top: valueH + plotH, child: Container(height: 1.5, color: AppColors.greyMid)),
            if (limit > 0)
              Positioned(
                left: 0,
                right: 0,
                top: valueH + plotH * (1 - limit / top) - 1,
                child: Row(
                  children: [
                    Expanded(child: CustomPaint(painter: _DashPainter(), size: const Size(double.infinity, 2))),
                    Text(' giới hạn $limit′',
                        style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            for (var i = 0; i < days.length; i++)
              Positioned(
                left: slot * i,
                width: slot,
                top: 0,
                bottom: 0,
                child: Tooltip(
                  message: '${days[i].$1.substring(8)}/${days[i].$1.substring(5, 7)}: ${mins[i]} phút',
                  triggerMode: TooltipTriggerMode.tap,
                  child: Column(
                    children: [
                      SizedBox(
                        height: valueH,
                        child: i == days.length - 1 || (mins[i] > 0 && mins[i] == mins.fold(0, max))
                            ? Text('${mins[i]}′',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.text))
                            : null,
                      ),
                      SizedBox(
                        height: plotH,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: barW,
                            height: mins[i] == 0 ? 0 : max(3, plotH * mins[i] / top),
                            decoration: BoxDecoration(
                              color: limit > 0 && mins[i] > limit ? AppColors.orange : AppColors.green,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        height: labelH,
                        child: Center(
                          child: Text(
                            i == days.length - 1 ? 'Nay' : _weekday[DateTime.parse(days[i].$1).weekday - 1],
                            style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.greyDark
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 1), Offset(min(x + 4, size.width), 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SkillsCard extends StatelessWidget {
  const _SkillsCard({required this.rep});
  final WeeklyReport rep;

  Future<void> _practise(BuildContext context, String id) async {
    final kind = QuestionKind.byId(id);
    if (kind == null) return;
    final s = AppScope.read(context);
    await loadKind(kind, s.age);
    if (!context.mounted) return;
    final questions = buildKindLesson(kind, s.gen(Random()));
    if (questions.isEmpty) return;
    Navigator.of(context).push(CartoonRoute<void>(
      builder: (_) => LessonScreen(questions: questions, color: AppColors.green, title: '${kind.icon} ${kind.name}', skill: kind.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    Widget row(SkillStat k, Color color) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Text(k.icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: k.rate,
                        minHeight: 8,
                        backgroundColor: AppColors.grey,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 78,
                child: Text('${k.percent}% · ${k.total} câu',
                    textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
    final strong = rep.strengths, weak = rep.weaknesses, next = rep.suggestions;
    return _Card(
      title: '🧠 Kỹ năng trong tuần',
      subtitle: 'Tỉ lệ trả lời đúng ngay lần đầu. Cần ít nhất ${WeeklyReport.minQuestions} câu mới đánh giá.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rep.skills.isEmpty)
            const Text('Chưa có số liệu tuần này.', style: TextStyle(color: AppColors.textLight)),
          if (strong.isNotEmpty) ...[
            const Text('🌟 Bé làm tốt', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.greenDark)),
            const SizedBox(height: 6),
            for (final k in strong) row(k, AppColors.green),
          ],
          if (weak.isNotEmpty) ...[
            const SizedBox(height: 4),
            const Text('💪 Cần luyện thêm', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.orangeDark)),
            const SizedBox(height: 6),
            for (final k in weak) row(k, AppColors.orange),
          ],
          if (rep.skills.isNotEmpty && strong.isEmpty && weak.isEmpty)
            const Text('Các kỹ năng đều ở mức khá, hoặc chưa đủ câu để đánh giá.', style: TextStyle(color: AppColors.textLight)),
          if (next.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('👉 Gợi ý luyện tiếp', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            for (final id in next)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF8E6), borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${QuestionKind.skillName(id)?.$2 ?? ''} ${QuestionKind.skillName(id)?.$1 ?? id}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(WeeklyReport.tipFor(id), style: const TextStyle(fontSize: 13, height: 1.3)),
                    if (QuestionKind.byId(id) != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: ValueKey('practise_$id'),
                          onPressed: () => _practise(context, id),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Cho bé luyện ngay'),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final used = (s.todaySeconds / 60).floor();
    final left = s.secondsLeft;
    return _Card(
      title: '⏳ Giới hạn giờ chơi mỗi ngày',
      subtitle: 'Hết giờ, app nhắc bé nghỉ ngơi. Chỉ bố mẹ mới mở thêm được.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in AppState.limitChoices)
                ChoiceChip(
                  key: ValueKey('limit_$m'),
                  label: Text(m == 0 ? 'Không giới hạn' : '$m phút', style: const TextStyle(fontWeight: FontWeight.w800)),
                  selected: s.dailyLimit == m,
                  onSelected: (_) => s.setDailyLimit(m),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            left == null
                ? 'Hôm nay bé đã chơi $used phút.'
                : 'Hôm nay bé đã chơi $used phút, còn ${(left / 60).ceil()} phút'
                    '${s.bonusMinutes > 0 ? ' (đã cho thêm ${s.bonusMinutes} phút)' : ''}.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (s.dailyLimit > 0) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const ValueKey('bonus10'),
                onPressed: () => s.addBonusMinutes(10),
                icon: const Icon(Icons.add_alarm_rounded),
                label: const Text('Cho bé chơi thêm 10 phút hôm nay'),
              ),
            ),
          ],
          const SizedBox(height: 6),
          const Text('Gợi ý: bé 3–5 tuổi chơi 10–15 phút, bé 5–7 tuổi khoảng 20 phút mỗi ngày, chia làm vài lần.',
              style: TextStyle(fontSize: 13, color: AppColors.textLight)),
        ],
      ),
    );
  }
}

/// Free play: open every game on the map, not only the next one.
class _OpenAllCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return _Card(
      title: '🔓 Mở tất cả trò chơi',
      subtitle: 'Tắt: bé chơi lần lượt, xong trò này mới mở trò sau. Bật: bé chọn trò nào cũng được.',
      child: Row(
        children: [
          Expanded(
            child: Text(s.openAll ? 'Đang mở tất cả' : 'Đang chơi lần lượt', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          Switch(key: const ValueKey('openAll'), value: s.openAll, onChanged: s.setOpenAll),
        ],
      ),
    );
  }
}

class _RoadmapCard extends StatelessWidget {
  const _RoadmapCard({required this.rep});
  final WeeklyReport rep;

  @override
  Widget build(BuildContext context) {
    final subjects = {for (final g in grade1Goals) g.subject};
    return _Card(
      title: '🎒 Lộ trình Chuẩn bị vào lớp 1',
      subtitle: 'Các trò trong app gắn với yêu cầu cần đạt lớp 1 của $grade1Source. '
          'Số liệu: câu bé đã làm trong ${AppState.logDays} ngày gần nhất.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final sub in subjects) ...[
            Text('${subjectIcons[sub] ?? ''} $sub', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            for (final g in grade1Goals.where((g) => g.subject == sub)) _GoalRow(goal: g, stat: rep.goalProgress(g)),
            const SizedBox(height: 8),
          ],
          const Divider(),
          Text(
            'Bổ trợ năng lực tư duy: ${thinkingSkills.map((id) => QuestionKind.skillName(id)?.$1 ?? id).join(', ')}.',
            style: const TextStyle(fontSize: 13, color: AppColors.textLight),
          ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal, required this.stat});
  final Grade1Goal goal;
  final SkillStat stat;

  @override
  Widget build(BuildContext context) {
    final status = stat.total == 0
        ? ('Chưa luyện', AppColors.greyDark)
        : stat.total < WeeklyReport.minQuestions
            ? ('Mới bắt đầu', AppColors.blue)
            : stat.rate >= 0.8
                ? ('Đã vững', AppColors.greenDark)
                : ('Đang luyện', AppColors.orangeDark);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.strand, style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w700)),
                Text(goal.goal, style: const TextStyle(fontSize: 14, height: 1.25)),
                const SizedBox(height: 2),
                Text(
                  'Trò luyện: ${goal.skills.map((id) => QuestionKind.skillName(id)?.$1 ?? id).join(', ')}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textLight),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: status.$2, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(status.$1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: status.$2)),
              ),
              if (stat.total > 0)
                Text('${stat.percent}% · ${stat.total} câu',
                    style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
