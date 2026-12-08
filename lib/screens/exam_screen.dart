import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../activities/activity.dart';
import '../data/exam.dart';
import '../models/game.dart';
import '../models/question.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/cartoon.dart';
import '../widgets/glyph.dart';
import '../widgets/pressable.dart';
import '../widgets/questions/base.dart';
import 'lesson_screen.dart';

/// "Ôn thi vào lớp 1": three levels, ten numbered tests per level, a random
/// test, and reviews by question kind (dạng bài). A test is 10 questions,
/// one try each, then a score out of 10.
class ExamHomeScreen extends StatefulWidget {
  const ExamHomeScreen({super.key});

  @override
  State<ExamHomeScreen> createState() => _ExamHomeScreenState();
}

void _openExam(BuildContext context, String id, String title, List<ExamItem> Function() build) {
  Navigator.of(context).push(CartoonRoute<void>(builder: (_) => ExamRunScreen(id: id, title: title, build: build)));
}

class _ExamHomeScreenState extends State<ExamHomeScreen> {
  ExamLevel? _level;

  /// The first level not yet passed (8/10 in at least half its tests).
  ExamLevel _suggested(AppState s) {
    for (final l in ExamLevel.values) {
      final good = [for (var n = 1; n <= examCount; n++) s.examBest(examId(l, n))].where((x) => x != null && x >= 8).length;
      if (good < examCount ~/ 2) return l;
    }
    return ExamLevel.hard;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final level = _level ?? _suggested(s);
    final done = [for (var n = 1; n <= examCount; n++) s.examBest(examId(level, n))].whereType<int>().toList();
    return LayoutBuilder(
      builder: (context, c) {
        final cols = (min(c.maxWidth, 620) / 110).floor().clamp(3, 5);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            MaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.blueLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.blueBorder, width: 2),
                    ),
                    child: const Row(
                      children: [
                        Text('🎓', style: TextStyle(fontSize: 44)),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ôn thi vào lớp 1',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.blueDark),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Mỗi đề 10 câu: 4 Toán, 3 Tiếng Việt, 2 Tư duy, 1 Tự nhiên – Xã hội. '
                                'Chọn mức độ, làm đề, rồi ôn lại các dạng còn yếu.',
                                style: TextStyle(fontSize: 14, color: AppColors.text, height: 1.3),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _Heading('📶 Mức độ'),
                  Row(
                    children: [
                      for (final l in ExamLevel.values)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: l == ExamLevel.hard ? 0 : 8),
                            child: OptionTile(
                              key: ValueKey('level_${l.n}'),
                              state: l == level ? TileState.selected : TileState.idle,
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                              onTap: () => setState(() => _level = l),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  children: [
                                    Text(l.stars, style: const TextStyle(fontSize: 14)),
                                    Text(l.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Text(
                      '${level.about}. Đã làm ${done.length}/$examCount đề'
                      '${done.isEmpty ? '' : ', ${done.where((x) => x >= 8).length} đề đạt từ 8 điểm'}.',
                      style: const TextStyle(fontSize: 14, color: AppColors.textLight),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Heading('📝 Đề ôn ${level.name.toLowerCase()}'),
                  GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.05,
                    children: [
                      for (var n = 1; n <= examCount; n++)
                        _ExamTile(
                          key: ValueKey('exam_$n'),
                          title: 'Đề $n',
                          best: s.examBest(examId(level, n)),
                          onTap: () => _openExam(context, examId(level, n), 'Đề $n · ${level.name}', () => buildExam(level, n)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ChunkyButton(
                    key: const ValueKey('examRandom'),
                    label: '🎲 Đề ngẫu nhiên',
                    color: AppColors.purple,
                    shadow: AppColors.purpleDark,
                    onPressed: () => _openExam(context, 'random_${level.n}', 'Đề ngẫu nhiên · ${level.name}', () => buildRandomExam(level, Random())),
                  ),
                  const SizedBox(height: 12),
                  ChunkyButton(
                    key: const ValueKey('examTypes'),
                    label: '📚 Ôn theo dạng bài',
                    color: AppColors.teal,
                    shadow: AppColors.tealDark,
                    onPressed: () => Navigator.of(context).push(CartoonRoute<void>(builder: (_) => const ExamTypesScreen())),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Every question kind, by subject, with its level and best score.
class ExamTypesScreen extends StatelessWidget {
  const ExamTypesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const ActivityBar(title: '📚 Ôn theo dạng bài'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final sub in ExamSubject.values)
            MaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  _Heading('${sub.icon} ${sub.name}'),
                  for (final t in examTypes)
                    if (t.subject == sub)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OptionTile(
                          key: ValueKey('type_${t.id}'),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          state: (s.examBest('dang_${t.id}') ?? 0) >= 8 ? TileState.correct : TileState.idle,
                          onTap: () => _openExam(context, 'dang_${t.id}', t.name, () => buildTypeReview(t, Random())),
                          child: Row(
                            children: [
                              SizedBox(width: 50, child: Text(t.level.stars, style: const TextStyle(fontSize: 12))),
                              Expanded(
                                child: Text(t.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                s.examBest('dang_${t.id}') == null ? '' : '${s.examBest('dang_${t.id}')}/10',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: AppColors.greyDark),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 2),
    child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.text)),
  );
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({super.key, required this.title, required this.best, required this.onTap});
  final String title;
  final int? best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = best;
    return OptionTile(
      onTap: onTap,
      padding: const EdgeInsets.all(6),
      state: b != null && b >= 8 ? TileState.correct : TileState.idle,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(
              b == null ? 'Chưa làm' : '$b/10 ${b >= 8 ? '⭐' : ''}',
              style: TextStyle(fontSize: 14, color: b == null ? AppColors.greyDark : null),
            ),
          ],
        ),
      ),
    );
  }
}

/// Doing one test: each question once, then the result.
class ExamRunScreen extends StatefulWidget {
  const ExamRunScreen({super.key, required this.id, required this.title, required this.build});
  final String id;
  final String title;
  final List<ExamItem> Function() build;

  @override
  State<ExamRunScreen> createState() => _ExamRunScreenState();
}

class _ExamRunScreenState extends State<ExamRunScreen> {
  late List<ExamItem> _items;
  final List<bool> _results = [];
  int _pos = 0;
  bool _checked = false;
  bool _lastOk = false;
  bool _finished = false;
  GlobalKey<QuestionViewState> _viewKey = GlobalKey();
  Timer? _autoCheck;

  ExamItem get _item => _items[_pos];
  late final BuddyKind _buddy = BuddyKind.byName(AppScope.read(context).buddy);

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _items = widget.build();
    _results.clear();
    _pos = 0;
    _checked = false;
    _finished = false;
    _viewKey = GlobalKey();
    // The child cannot read yet: every question is read aloud, with its
    // ready-made clips fetched ahead like in a lesson.
    Audio.instance.prefetch([for (final e in _items) e.question]);
    _read();
  }

  @override
  void dispose() {
    _autoCheck?.cancel();
    Audio.instance.stop();
    super.dispose();
  }

  void _read({bool slow = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _finished) return;
      Audio.instance.say(questionSpeech(_item.question), slow: slow);
    });
  }

  void _onReady(bool v) {
    _autoCheck?.cancel();
    final view = _viewKey.currentState;
    if (!v || _checked || view == null || !view.complete) return;
    _autoCheck = Timer(view.settle, () {
      if (mounted && !_checked && (_viewKey.currentState?.complete ?? false)) _check();
    });
  }

  void _check() {
    final view = _viewKey.currentState;
    if (view == null || _checked) return;
    final ok = view.evaluate();
    setState(() {
      _checked = true;
      _lastOk = ok;
      _results.add(ok);
    });
    if (ok) {
      Audio.instance.sfxCorrect();
      Audio.instance.say('Đúng rồi!');
    } else {
      Audio.instance.sfx('wrong');
      // Say the right answer (and why) when it can be read.
      final q = _item.question;
      final ans = q.answerText;
      Audio.instance.sayParts([
        ans != null && !Glyph.hasToken(ans) ? '${wrongAnswerLead(Lang.vi)} ${speakableToken(ans, Lang.vi)}' : 'Chưa đúng rồi.',
        if (q.explain != null) q.explain!,
      ]);
    }
  }

  void _next() {
    if (_pos + 1 >= _items.length) {
      _finish();
      return;
    }
    setState(() {
      _pos++;
      _checked = false;
      _viewKey = GlobalKey();
    });
    _read();
  }

  void _finish() {
    final right = _results.where((x) => x).length;
    final score = examScore(right, _items.length);
    final skills = <String, (int, int)>{};
    for (var i = 0; i < _items.length; i++) {
      final (r, t) = skills[_items[i].skill] ?? (0, 0);
      skills[_items[i].skill] = (r + (_results[i] ? 1 : 0), t + 1);
    }
    AppScope.read(context).finishExam(widget.id, score, skills);
    setState(() => _finished = true);
    Audio.instance.sfx(score >= 8 ? 'complete' : 'pop');
    Audio.instance.say('Bé được $score điểm. ${examVerdict(score)}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: ActivityBar(title: widget.title, onSpeak: _finished ? null : _read),
      body: SafeArea(child: _finished ? _result() : _question()),
    );
  }

  Widget _question() {
    final it = _item;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: MaxWidth(
            child: Row(
              children: [
                Text(
                  'Câu ${_pos + 1}/${_items.length}',
                  key: const ValueKey('examCounter'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (_pos + (_checked ? 1 : 0)) / _items.length,
                      minHeight: 10,
                      backgroundColor: AppColors.grey,
                      color: AppColors.blue,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(it.subject.icon, style: const TextStyle(fontSize: 22)),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: MaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tap the buddy, the loudspeaker or the turtle to hear it again.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Buddy(kind: _buddy, size: 72, onTap: _read),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SpeechBubble(
                            text: it.question.prompt,
                            trailing: SpeakButton(
                              key: const ValueKey('examSpeak'),
                              onTap: _read,
                              onSlow: () => _read(slow: true),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  KeyedSubtree(
                    key: ValueKey('q_$_pos'),
                    child: buildQuestionView(it.question, key: _viewKey, locked: _checked, onReady: _onReady),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_checked) _feedback(it.question),
      ],
    );
  }

  Widget _feedback(Question q) {
    final ans = q.answerText;
    final showAns = !_lastOk && ans != null && !Glyph.hasToken(ans);
    return Container(
      width: double.infinity,
      color: _lastOk ? AppColors.greenLight : AppColors.redLight,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: MaxWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _lastOk ? '🎉 Đúng rồi!' : '💡 Chưa đúng',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _lastOk ? AppColors.greenDark : AppColors.redDark,
              ),
            ),
            if (showAns) Text('Đáp án: $ans', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (q.explain != null) Text(q.explain!, style: const TextStyle(fontSize: 15, color: AppColors.text)),
            const SizedBox(height: 10),
            ChunkyButton(
              key: const ValueKey('examNext'),
              label: _pos + 1 >= _items.length ? 'Xem điểm' : 'Câu tiếp',
              color: _lastOk ? AppColors.green : AppColors.red,
              shadow: _lastOk ? AppColors.greenDark : AppColors.redDark,
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    final right = _results.where((x) => x).length;
    final score = examScore(right, _items.length);
    final wrong = [for (var i = 0; i < _items.length; i++) if (!_results[i]) _items[i]];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(score >= 8 ? '🏆' : (score >= 5 ? '👍' : '💪'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 64)),
              Text(
                '$score/10 điểm',
                key: const ValueKey('examScore'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.blueDark),
              ),
              Text(examVerdict(score), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              for (final sub in ExamSubject.values)
                if (_items.any((e) => e.subject == sub)) _subjectRow(sub),
              if (wrong.isNotEmpty) ...[
                const SizedBox(height: 14),
                const _Heading('🔎 Các câu chưa đúng'),
                for (final w in wrong)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F7F7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.grey, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${w.subject.icon} ${w.question.prompt}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        if (w.question.answerText case final a? when !Glyph.hasToken(a))
                          Text('Đáp án: $a', style: const TextStyle(fontSize: 15, color: AppColors.greenDark, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                ChunkyButton(
                  key: const ValueKey('examReview'),
                  label: '🔁 Ôn lại câu sai',
                  color: AppColors.orange,
                  shadow: AppColors.orangeDark,
                  onPressed: () => Navigator.of(context).push(
                    CartoonRoute<void>(
                      builder: (_) => LessonScreen(
                        questions: [for (final w in wrong) w.question],
                        color: AppColors.orange,
                        title: '🔁 Ôn câu sai',
                        skill: wrong.first.skill,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ChunkyButton(
                key: const ValueKey('examAgain'),
                label: '📝 Làm lại',
                color: AppColors.blue,
                shadow: AppColors.blueDark,
                onPressed: () => setState(_start),
              ),
              const SizedBox(height: 12),
              ChunkyButton(
                key: const ValueKey('examDone'),
                label: 'Xong',
                outlined: true,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _subjectRow(ExamSubject sub) {
    var r = 0, t = 0;
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].subject != sub) continue;
      t++;
      if (_results[i]) r++;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 34, child: Text(sub.icon, style: const TextStyle(fontSize: 22))),
          Expanded(
            flex: 3,
            child: Text(sub.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: t == 0 ? 0 : r / t,
                minHeight: 12,
                backgroundColor: AppColors.grey,
                color: r == t ? AppColors.green : (r * 2 >= t ? AppColors.yellow : AppColors.red),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$r/$t', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
