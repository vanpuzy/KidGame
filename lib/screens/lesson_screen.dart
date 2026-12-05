import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/game.dart';
import '../models/question.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/glyph.dart';
import '../widgets/pressable.dart';
import '../widgets/questions/base.dart';
import '../widgets/stats_bar.dart';
import 'lesson_complete_screen.dart';

/// Plays a list of questions. Wrong answers come back at the end.
/// When [levelId] is null this is a practice session (no hearts lost).
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.questions,
    required this.color,
    this.title = '',
    this.levelId,
    this.gameIndex = 0,
    this.gameCode = '',
    this.replay = false,
  });

  final List<Question> questions;
  final Color color;
  final String title;
  final String? levelId;
  final int gameIndex;
  final String gameCode;
  final bool replay;

  bool get isPractice => levelId == null;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final List<Question> _queue = [...widget.questions];
  late final int _total = widget.questions.length;
  final Set<Question> _failed = {};
  final Map<Question, int> _firstStars = {};
  final Stopwatch _clock = Stopwatch()..start();
  final _rng = Random();

  int _pos = 0;
  int _correct = 0;
  int _combo = 0;
  int _bestCombo = 0;
  bool _ready = false;
  bool _checked = false;
  bool _lastCorrect = false;
  int _lastStars = 0;
  String _praise = '';
  GlobalKey<QuestionViewState> _viewKey = GlobalKey();

  /// The buddy dances in on every new question and reacts to the answer.
  int _dance = 1;
  BuddyMood _mood = BuddyMood.idle;
  late final BuddyKind _buddy = BuddyKind.byName(AppScope.read(context).buddy);

  static const _praisesVi = ['Tuyệt vời!', 'Giỏi quá!', 'Chính xác!', 'Xuất sắc!', 'Đúng rồi!', 'Hay lắm!'];
  static const _praisesEn = ['Awesome!', 'Great job!', 'Correct!', 'Excellent!', 'Well done!', 'Super!'];

  Question get _q => _queue[_pos];
  Lang get _lang => Audio.instance.lang;
  String _t(String vi, String en) => _lang == Lang.en ? en : vi;

  @override
  void initState() {
    super.initState();
    Audio.instance.prefetch(_queue);
    _readQuestion(greet: true);
  }

  @override
  void dispose() {
    Audio.instance.stop();
    super.dispose();
  }

  void _readQuestion({bool slow = false, bool greet = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hi = greet
          ? _t('Chào ${AppScope.read(context).callName}! Mình là ${_buddy.vi}. Cùng chơi nào!',
              'Hi ${AppScope.read(context).callName}! I am ${_buddy.en}. Let us play!')
          : '';
      Audio.instance.sayParts([hi, questionSpeech(_q)], slow: slow);
    });
  }

  void _check() {
    final view = _viewKey.currentState;
    final ok = view?.evaluate() ?? false;
    final stars = starsFor(ok, view?.fumbles ?? 0);
    final s = AppScope.read(context);
    _firstStars.putIfAbsent(_q, () => stars);
    setState(() {
      _checked = true;
      _mood = ok ? BuddyMood.happy : BuddyMood.sad;
      _lastCorrect = ok;
      _lastStars = stars;
      if (ok) {
        _correct++;
        _combo++;
        _bestCombo = max(_bestCombo, _combo);
        _praise = _combo >= 3
            ? _t('$_combo câu đúng liên tiếp!', '$_combo in a row!')
            : (_lang == Lang.en ? _praisesEn : _praisesVi)[_rng.nextInt(6)];
        // Now and then, praise the child by name.
        final name = AppScope.read(context).childName;
        if (name != null && _combo < 3 && _rng.nextInt(3) == 0) {
          _praise = '${_praise.substring(0, _praise.length - 1)}, $name!';
        }
        HapticFeedback.lightImpact();
      } else {
        _combo = 0;
        _failed.add(_q);
        _queue.add(_q);
        HapticFeedback.heavyImpact();
      }
    });
    Audio.instance.sfx(ok ? 'correct' : 'wrong');
    final ans = _q.answerText;
    Audio.instance.say(ok
        ? _praise
        : (ans != null && !Glyph.hasToken(ans)
            ? '${wrongAnswerLead(_lang)} ${speakableToken(ans, _lang)}'
            : _t('Chưa đúng rồi, mình thử lại sau nhé', 'Not quite, we will try again later')));
    if (ok) s.recordCorrect();
    if (!ok && !widget.isPractice) s.loseHeart();
  }

  Future<void> _next() async {
    final s = AppScope.read(context);
    if (!_lastCorrect && !widget.isPractice && s.hearts <= 0) {
      final refilled = await _outOfHearts();
      if (!refilled) return;
    }
    if (_pos + 1 >= _queue.length) {
      _finish();
      return;
    }
    setState(() {
      _pos++;
      _ready = false;
      _checked = false;
      _mood = BuddyMood.idle;
      _dance++;
      _viewKey = GlobalKey();
    });
    _readQuestion();
  }

  void _finish() {
    _clock.stop();
    final s = AppScope.read(context);
    final starSum = _firstStars.values.fold<int>(0, (a, b) => a + b);
    final avg = starSum / _total;
    final gameStars = avg >= 2.5 ? 3 : (avg >= 1.5 ? 2 : 1);
    // Combo bonus: +1 XP for every 5 correct answers in a row (max +3).
    final comboBonus = min(3, _bestCombo ~/ 5);
    final int xp;
    final int gems;
    if (widget.isPractice) {
      xp = 5 + gameStars + comboBonus;
      gems = 2;
      s.completePractice(xp);
    } else {
      xp = (widget.replay ? 5 : 10) + gameStars * 2 + comboBonus;
      gems = gameStars * 2;
      s.completeLesson(widget.levelId!, widget.gameIndex, widget.gameCode, gameStars, xp, gems);
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => LessonCompleteScreen(
        xp: xp,
        gems: gems,
        combo: _bestCombo,
        stars: gameStars,
        accuracy: (_total - _failed.length) / _total,
        time: _clock.elapsed,
        practice: widget.isPractice,
        title: widget.title,
      ),
    ));
  }

  /// Returns true if the player refilled and can continue.
  Future<bool> _outOfHearts() async {
    final s = AppScope.read(context);
    Audio.instance.say(_t('Hết tim rồi! Bé nghỉ một chút nhé', 'Out of hearts! Take a little break'));
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('💔 Hết tim rồi!', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'Bé hãy nghỉ một chút nhé. Tim sẽ tự hồi sau ít phút, hoặc vào mục Luyện tập để nhận thêm tim.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          if (s.gems >= AppState.refillCost)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ChunkyButton(
                label: 'Hồi tim · ${AppState.refillCost} 💎',
                color: AppColors.blue,
                shadow: AppColors.blueDark,
                onPressed: () {
                  s.refillHearts();
                  Navigator.pop(ctx, true);
                },
              ),
            ),
          ChunkyButton(label: 'Thoát', outlined: true, color: AppColors.red, onPressed: () => Navigator.pop(ctx, false)),
        ],
      ),
    );
    if (res != true && mounted) Navigator.of(context).pop();
    return res == true;
  }

  Future<void> _quit() async {
    final leave = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('😢', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 8),
              const Text('Khoan đã, bé sắp xong rồi!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Nếu thoát bây giờ, kết quả sẽ không được lưu.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AppColors.textLight)),
              const SizedBox(height: 22),
              ChunkyButton(label: 'Chơi tiếp', color: AppColors.blue, shadow: AppColors.blueDark, onPressed: () => Navigator.pop(ctx, false)),
              const SizedBox(height: 10),
              ChunkyButton(label: 'Thoát', outlined: true, color: AppColors.red, onPressed: () => Navigator.pop(ctx, true)),
            ],
          ),
        ),
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _quit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              MaxWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 30, color: AppColors.greyDark),
                        onPressed: _quit,
                      ),
                      Expanded(child: ChunkyProgress(value: _correct / _total, color: AppColors.green)),
                      const SizedBox(width: 14),
                      if (widget.isPractice)
                        const Text('🏋️', style: TextStyle(fontSize: 24))
                      else ...[
                        const Text('❤️', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 4),
                        Text('${s.hearts}', style: const TextStyle(color: AppColors.red, fontSize: 18, fontWeight: FontWeight.w800)),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: MaxWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_failed.contains(_q) && !_checked)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(_t('🔁 THỬ LẠI CÂU NÀY', '🔁 TRY THIS ONE AGAIN'),
                                style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 14)),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Buddy(
                              kind: _buddy,
                              size: 96,
                              mood: _mood,
                              dance: _dance,
                              onTap: () => _readQuestion(),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: SpeechBubble(
                                  text: _q.prompt,
                                  trailing: _SpeakButton(onTap: () => _readQuestion(), onSlow: () => _readQuestion(slow: true)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(a),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(_pos),
                            child: buildQuestionView(
                              _q,
                              key: _viewKey,
                              locked: _checked,
                              onReady: (v) => setState(() => _ready = v),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _Footer(
                checked: _checked,
                correct: _lastCorrect,
                stars: _lastStars,
                ready: _ready,
                praise: _praise,
                question: _q,
                lang: _lang,
                onCheck: _check,
                onNext: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({required this.onTap, required this.onSlow});
  final VoidCallback onTap;
  final VoidCallback onSlow;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SizedBox(
            width: 46,
            child: Pressable3D(
              face: AppColors.blue,
              shadow: AppColors.blueDark,
              padding: const EdgeInsets.symmetric(vertical: 7),
              onTap: onTap,
              child: const Center(child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 26)),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 40,
            child: Pressable3D(
              face: Colors.white,
              shadow: AppColors.grey,
              border: AppColors.grey,
              radius: 12,
              depth: 3,
              padding: const EdgeInsets.symmetric(vertical: 2),
              onTap: onSlow,
              child: const Center(child: Text('🐢', style: TextStyle(fontSize: 20))),
            ),
          ),
        ],
      );
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.checked,
    required this.correct,
    required this.stars,
    required this.ready,
    required this.praise,
    required this.question,
    required this.lang,
    required this.onCheck,
    required this.onNext,
  });

  final bool checked;
  final bool correct;
  final int stars;
  final bool ready;
  final String praise;
  final Question question;
  final Lang lang;
  final VoidCallback onCheck;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    if (!checked) {
      return Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.grey, width: 2))),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: MaxWidth(child: ChunkyButton(label: 'Kiểm tra', onPressed: ready ? onCheck : null)),
      );
    }
    final fg = correct ? AppColors.greenDark : AppColors.redDark;
    final answer = question.answerText;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (context, t, child) => FractionalTranslation(translation: Offset(0, t), child: child),
      child: Container(
        width: double.infinity,
        color: correct ? AppColors.greenLight : AppColors.redLight,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(correct ? Icons.check_rounded : Icons.close_rounded, color: fg, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(correct ? praise : (lang == Lang.en ? 'Not quite!' : 'Chưa đúng rồi!'),
                        style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                  if (correct) StarBurst(stars: stars, size: 30),
                ],
              ),
              if (!correct && answer != null) ...[
                const SizedBox(height: 10),
                Text(lang == Lang.en ? 'Correct answer:' : 'Đáp án đúng:', style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Glyph.isToken(answer)
                    ? Glyph(answer, size: 30)
                    : Text(answer, style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
              ],
              if (question.explain != null) ...[
                const SizedBox(height: 6),
                Text('💡 ${question.explain}', style: TextStyle(color: fg, fontSize: 16)),
              ],
              if (correct && stars < 3)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    lang == Lang.en ? 'Fewer changes next time = more stars!' : 'Lần sau làm một lần là đúng sẽ được nhiều sao hơn nhé!',
                    style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 14),
                  ),
                ),
              if (!correct)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(lang == Lang.en ? 'This one will come back so you can try again.' : 'Câu này sẽ quay lại để bé thử lần nữa.',
                      style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 14)),
                ),
              const SizedBox(height: 14),
              ChunkyButton(
                label: correct ? 'Tiếp tục' : 'Đã hiểu',
                color: correct ? AppColors.green : AppColors.red,
                shadow: correct ? AppColors.greenDark : AppColors.redDark,
                onPressed: onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1–3 stars popping in one by one, each with a sparkle sound.
class StarBurst extends StatefulWidget {
  const StarBurst({super.key, required this.stars, this.size = 30, this.sound = true});
  final int stars;
  final double size;
  final bool sound;

  @override
  State<StarBurst> createState() => _StarBurstState();
}

class _StarBurstState extends State<StarBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  int _played = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      final shown = (_c.value * 3.2).floor().clamp(0, widget.stars);
      while (_played < shown) {
        _played++;
        if (widget.sound) Audio.instance.sfx('star');
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var k = 0; k < 3; k++)
              Builder(builder: (context) {
                final t = ((_c.value * 3.2) - k).clamp(0.0, 1.0);
                final on = k < widget.stars;
                return Transform.scale(
                  scale: on ? Curves.elasticOut.transform(t) : 1,
                  child: Opacity(
                    opacity: on ? 1 : 0.3,
                    child: Text(on ? '⭐' : '☆', style: TextStyle(fontSize: widget.size, color: on ? null : AppColors.greyDark)),
                  ),
                );
              }),
          ],
        ),
      );
}
