import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/kinds.dart';
import '../models/game.dart';
import '../models/question.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/cartoon.dart';
import '../widgets/scene.dart';
import '../widgets/glyph.dart';
import '../widgets/pressable.dart';
import '../widgets/questions/base.dart';
import '../widgets/stats_bar.dart';
import 'lesson_complete_screen.dart';

/// Plays a list of questions. Answers are graded as soon as they are
/// finished (no "Kiểm tra" button): a right answer shows its stars for a few
/// seconds and moves on by itself; a wrong one lets the child try again for
/// one star less. After [maxTries] wrong tries the answer is shown and the
/// question comes back at the end.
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
    this.skill,
    this.activityId,
  });

  final List<Question> questions;
  final Color color;
  final String title;
  final String? levelId;
  final int gameIndex;
  final String gameCode;
  final bool replay;

  /// Skill this lesson trains, for the parents' report; by default the
  /// kind of [gameCode] (QuestionKind ids, or e.g. 'van_hoa').
  final String? skill;

  /// Explore activity this lesson belongs to (counts its plays).
  final String? activityId;

  bool get isPractice => levelId == null;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final List<Question> _queue = [...widget.questions];
  late final int _total = widget.questions.length;
  final Set<Question> _failed = {};
  final Map<Question, int> _firstStars = {};

  /// Questions answered right on the very first try (for the report).
  int _firstTry = 0;
  final Stopwatch _clock = Stopwatch()..start();
  final _rng = Random();

  int _pos = 0;
  int _correct = 0;
  int _combo = 0;
  int _bestCombo = 0;
  bool _checked = false;
  bool _lastCorrect = false;
  int _lastStars = 0;
  String _praise = '';
  GlobalKey<QuestionViewState> _viewKey = GlobalKey();

  /// The buddy dances in on every new question and reacts to the answer.
  int _dance = 1;
  BuddyMood _mood = BuddyMood.idle;
  late final BuddyKind _buddy = BuddyKind.byName(AppScope.read(context).buddy);

  /// The episode title card is showing (it reads the first question when
  /// the curtains open).
  bool _intro = true;
  late final SceneKind _scene = SceneKind.forCode(widget.gameCode.isNotEmpty ? widget.gameCode : widget.title);

  /// Bumped on every right answer: fires a confetti burst.
  int _burst = 0;

  static const maxTries = 3;

  /// Seconds the stars stay up before the next question.
  static const _showStars = Duration(seconds: 3);

  /// Wrong tries on this question (each costs a star).
  int _tries = 0;

  /// "Chưa đúng, thử lại nhé" is showing; bumped to shake the question.
  bool _retrying = false;
  int _shake = 0;
  Timer? _autoCheck;
  Timer? _later;

  /// Stars this question can still give.
  int get _starsLeft => max(1, 3 - _tries);

  static const _praisesVi = ['Tuyệt vời!', 'Giỏi quá!', 'Chính xác!', 'Xuất sắc!', 'Đúng rồi!', 'Hay lắm!'];
  static const _praisesEn = ['Awesome!', 'Great job!', 'Correct!', 'Excellent!', 'Well done!', 'Super!'];

  Question get _q => _queue[_pos];
  Lang get _lang => Audio.instance.lang;
  String _t(String vi, String en) => _lang == Lang.en ? en : vi;

  @override
  void initState() {
    super.initState();
    Audio.instance.prefetch(_queue);
    Audio.instance.music('lesson');
  }

  @override
  void dispose() {
    _autoCheck?.cancel();
    _later?.cancel();
    Audio.instance.stop();
    Audio.instance.music('home');
    super.dispose();
  }

  /// "Cấp 3 · Tập 5" on the title card.
  String get _kicker {
    if (widget.isPractice) return _t('Luyện tập', 'Practice');
    final level = widget.levelId!.replaceAll(RegExp(r'\D'), '');
    return _t('Cấp $level · Tập ${widget.gameIndex + 1}', 'Level $level · Episode ${widget.gameIndex + 1}');
  }

  void _readQuestion({bool slow = false, bool greet = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hi = greet
          ? _t(
              'Chào ${AppScope.read(context).callName}! Mình là ${_buddy.vi}. Cùng chơi nào!',
              'Hi ${AppScope.read(context).callName}! I am ${_buddy.en}. Let us play!',
            )
          : '';
      Audio.instance.sayParts([hi, questionSpeech(_q)], slow: slow);
    });
  }

  /// A view reported a change: grade it by itself once the answer is done.
  void _onReady(bool v) {
    _autoCheck?.cancel();
    final view = _viewKey.currentState;
    if (!v || _checked || _retrying || view == null || !view.complete) return;
    // A short pause so the child sees (and hears) what they picked; every
    // change starts the wait again.
    _autoCheck = Timer(view.settle, () {
      if (mounted && !_checked && !_retrying && (_viewKey.currentState?.complete ?? false)) _check();
    });
  }

  void _check() {
    _autoCheck?.cancel();
    final view = _viewKey.currentState;
    if (view == null || _checked || _retrying) return;
    final ok = view.evaluate();
    final s = AppScope.read(context);
    if (ok) {
      final stars = max(1, starsFor(true, view.fumbles) - _tries);
      if (_tries == 0 && !_firstStars.containsKey(_q)) _firstTry++;
      _firstStars.putIfAbsent(_q, () => stars);
      setState(() {
        _checked = true;
        _mood = BuddyMood.happy;
        _lastCorrect = true;
        _lastStars = stars;
        _correct++;
        _combo++;
        _bestCombo = max(_bestCombo, _combo);
        _praise = _combo >= 3
            ? _t('$_combo câu đúng liên tiếp!', '$_combo in a row!')
            : (_lang == Lang.en ? _praisesEn : _praisesVi)[_rng.nextInt(6)];
        // Now and then, praise the child by name.
        final name = s.childName;
        if (name != null && _combo < 3 && _rng.nextInt(3) == 0) {
          _praise = '${_praise.substring(0, _praise.length - 1)}, $name!';
        }
        _burst++;
      });
      HapticFeedback.lightImpact();
      _combo >= 3 ? Audio.instance.sfx('combo') : Audio.instance.sfxCorrect();
      Audio.instance.say(_praise);
      s.recordCorrect();
      _later = Timer(_showStars, _next);
      return;
    }

    _tries++;
    _combo = 0;
    HapticFeedback.heavyImpact();
    Audio.instance.sfx('wrong');
    if (_tries < maxTries) {
      // Try again on a fresh copy of the question, one star less.
      setState(() {
        _retrying = true;
        _mood = BuddyMood.sad;
        _shake++;
      });
      Audio.instance.say(_t('Chưa đúng rồi. Bé thử lại nhé!', 'Not quite. Try again!'));
      _later = Timer(const Duration(milliseconds: 1600), () {
        if (!mounted) return;
        setState(() {
          _retrying = false;
          _mood = BuddyMood.idle;
          _viewKey = GlobalKey();
        });
      });
      return;
    }

    // Out of tries: show the answer; the question comes back at the end.
    _firstStars.putIfAbsent(_q, () => 0);
    setState(() {
      _checked = true;
      _mood = BuddyMood.sad;
      _lastCorrect = false;
      _lastStars = 0;
      _failed.add(_q);
      _queue.add(_q);
    });
    final ans = _q.answerText;
    Audio.instance.say(
      ans != null && !Glyph.hasToken(ans)
          ? '${wrongAnswerLead(_lang)} ${speakableToken(ans, _lang)}'
          : _t('Đây là đáp án đúng. Lát nữa mình thử lại nhé', 'Here is the right answer. We will try again later'),
    );
    if (!widget.isPractice) s.loseHeart();
    _later = Timer(const Duration(milliseconds: 4500), _next);
  }

  Future<void> _next() async {
    _later?.cancel();
    _autoCheck?.cancel();
    if (!mounted || !_checked) return;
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
      _checked = false;
      _retrying = false;
      _tries = 0;
      _mood = BuddyMood.idle;
      _dance++;
      _viewKey = GlobalKey();
    });
    Audio.instance.sfx('whoosh');
    _readQuestion();
  }

  void _finish() {
    _clock.stop();
    final s = AppScope.read(context);
    final starSum = _firstStars.values.fold<int>(0, (a, b) => a + b);
    final avg = starSum / _total;
    final gameStars = avg >= 2.5 ? 3 : (avg >= 1.5 ? 2 : 1);
    s.recordSkill(widget.skill ?? QuestionKind.idOfGame(widget.gameCode), _firstTry, _total);
    // Combo bonus: +1 XP for every 5 correct answers in a row (max +3).
    final comboBonus = min(3, _bestCombo ~/ 5);
    final int xp;
    final int gems;
    if (widget.isPractice) {
      xp = 5 + gameStars + comboBonus;
      gems = 2;
      if (widget.activityId != null) s.countActivityPlay(widget.activityId!, gameStars);
      s.completePractice(xp);
    } else {
      xp = (widget.replay ? 5 : 10) + gameStars * 2 + comboBonus;
      gems = gameStars * 2;
      s.completeLesson(widget.levelId!, widget.gameIndex, widget.gameCode, gameStars, xp, gems);
    }
    Navigator.of(context).pushReplacement(
      CartoonRoute<void>(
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
      ),
    );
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
        title: const Text(
          '💔 Hết tim rồi!',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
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
              const Text(
                'Nếu thoát bây giờ, kết quả sẽ không được lưu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textLight),
              ),
              const SizedBox(height: 22),
              ChunkyButton(
                label: 'Chơi tiếp',
                color: AppColors.blue,
                shadow: AppColors.blueDark,
                onPressed: () => Navigator.pop(ctx, false),
              ),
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
        body: CartoonScene(
          kind: _scene,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: Column(
                  children: [
                    MaxWidth(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.close_rounded, size: 30, color: _scene.dark ? Colors.white70 : Colors.white),
                              onPressed: _quit,
                            ),
                            Expanded(
                              child: ChunkyProgress(value: _correct / _total, color: AppColors.green),
                            ),
                            const SizedBox(width: 14),
                            _Pill(
                              child: widget.isPractice
                                  ? const Text('🏋️', style: TextStyle(fontSize: 22))
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('❤️', style: TextStyle(fontSize: 20)),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${s.hearts}',
                                          style: const TextStyle(color: AppColors.red, fontSize: 18, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                        child: MaxWidth(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_failed.contains(_q) && !_checked)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: _Pill(
                                    child: Text(
                                      _t('🔁 THỬ LẠI CÂU NÀY', '🔁 TRY THIS ONE AGAIN'),
                                      style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800, fontSize: 14),
                                    ),
                                  ),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Buddy(kind: _buddy, size: 96, mood: _mood, dance: _dance, onTap: () => _readQuestion()),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 18),
                                      child: SpeechBubble(
                                        text: _q.prompt,
                                        trailing: SpeakButton(onTap: () => _readQuestion(), onSlow: () => _readQuestion(slow: true)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              // The question "pops" onto the stage like a new scene.
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 520),
                                switchInCurve: Curves.elasticOut,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, a) => FadeTransition(
                                  opacity: CurvedAnimation(parent: a, curve: const Interval(0, 0.4)),
                                  child: ScaleTransition(
                                    scale: Tween(begin: 0.85, end: 1.0).animate(a),
                                    child: SlideTransition(
                                      position: Tween(begin: const Offset(0.25, 0), end: Offset.zero).animate(a),
                                      child: child,
                                    ),
                                  ),
                                ),
                                child: KeyedSubtree(
                                  key: ValueKey(_pos),
                                  // Shakes "no-no" after a wrong try.
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: _shake.toDouble()),
                                    duration: const Duration(milliseconds: 550),
                                    builder: (context, v, child) {
                                      final f = v - v.floorToDouble();
                                      return Transform.translate(offset: Offset(sin(f * pi * 6) * 12 * (1 - f), 0), child: child);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.96),
                                        borderRadius: BorderRadius.circular(26),
                                        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 5))],
                                      ),
                                      child: buildQuestionView(_q, key: _viewKey, locked: _checked, onReady: _onReady),
                                    ),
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
                      retrying: _retrying,
                      starsLeft: _starsLeft,
                      praise: _praise,
                      question: _q,
                      lang: _lang,
                      wait: _lastCorrect ? _showStars : const Duration(milliseconds: 4500),
                      onNext: _next,
                    ),
                  ],
                ),
              ),
              if (_burst > 0) ConfettiBurst(key: ValueKey(_burst), big: _combo >= 3),
              if (_checked && _lastCorrect)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _next,
                    child: Center(
                      child: _StarsCard(key: ValueKey(_pos), stars: _lastStars, praise: _praise),
                    ),
                  ),
                ),
              if (_intro)
                Positioned.fill(
                  child: EpisodeIntro(
                    kicker: _kicker,
                    title: widget.title.isEmpty ? _t('Cùng chơi nào!', "Let's play!") : widget.title,
                    buddy: _buddy,
                    onOpen: () => _readQuestion(greet: true),
                    onDone: () => setState(() => _intro = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small white chip so things stay readable on the sky.
class _Pill extends StatelessWidget {
  const _Pill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(14)),
    child: child,
  );
}

/// Read again (loudspeaker) and read slowly (turtle).
class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.onTap, required this.onSlow});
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

/// The strip at the bottom. Nothing to press: it shows how many stars this
/// question can still give, "try again" after a wrong answer, and after the
/// answer a bar that runs down to the next question (tap it to go on now).
class _Footer extends StatelessWidget {
  const _Footer({
    required this.checked,
    required this.correct,
    required this.retrying,
    required this.starsLeft,
    required this.praise,
    required this.question,
    required this.lang,
    required this.wait,
    required this.onNext,
  });

  final bool checked;
  final bool correct;
  final bool retrying;
  final int starsLeft;
  final String praise;
  final Question question;
  final Lang lang;
  final Duration wait;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final en = lang == Lang.en;
    if (!checked) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: retrying ? AppColors.redLight : Colors.white,
          border: const Border(top: BorderSide(color: AppColors.grey, width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        child: MaxWidth(
          child: Row(
            children: [
              if (retrying) ...[
                const Text('🙈', style: TextStyle(fontSize: 30)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    en ? 'Not quite! Try again' : 'Chưa đúng rồi! Thử lại nhé',
                    style: const TextStyle(color: AppColors.redDark, fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
              ] else
                const Spacer(),
              // The stars still on offer: one goes grey with each wrong try.
              for (var k = 0; k < 3; k++)
                AnimatedScale(
                  scale: k < starsLeft ? 1 : 0.75,
                  duration: const Duration(milliseconds: 300),
                  child: Opacity(
                    opacity: k < starsLeft ? 1 : 0.25,
                    child: const Text('⭐', style: TextStyle(fontSize: 28)),
                  ),
                ),
              if (!retrying) const Spacer(),
            ],
          ),
        ),
      );
    }
    final fg = correct ? AppColors.greenDark : AppColors.redDark;
    final answer = question.answerText;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onNext,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, t, child) => FractionalTranslation(translation: Offset(0, t), child: child),
        child: Container(
          width: double.infinity,
          color: correct ? AppColors.greenLight : AppColors.redLight,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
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
                      child: Text(
                        correct ? praise : (en ? 'Here is the answer' : 'Đáp án đúng là'),
                        style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Icon(Icons.fast_forward_rounded, color: fg.withValues(alpha: 0.6), size: 30),
                  ],
                ),
                if (!correct && answer != null) ...[
                  const SizedBox(height: 8),
                  Glyph.isToken(answer)
                      ? Glyph(answer, size: 30)
                      : Text(
                          answer,
                          style: TextStyle(color: fg, fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                ],
                if (question.explain != null) ...[
                  const SizedBox(height: 6),
                  Text('💡 ${question.explain}', style: TextStyle(color: fg, fontSize: 16)),
                ],
                const SizedBox(height: 12),
                // Runs down to the next question.
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: wait,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: correct ? AppColors.green : AppColors.red,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The stars a right answer earned, big in the middle of the screen.
class _StarsCard extends StatelessWidget {
  const _StarsCard({super.key, required this.stars, required this.praise});
  final int stars;
  final String praise;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 600),
    curve: Curves.elasticOut,
    builder: (context, t, child) => Transform.scale(scale: t, child: child),
    child: Container(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.yellow, width: 5),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarBurst(stars: stars, size: 64),
          const SizedBox(height: 6),
          Text(
            praise,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.greenDark),
          ),
        ],
      ),
    ),
  );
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
          Builder(
            builder: (context) {
              final t = ((_c.value * 3.2) - k).clamp(0.0, 1.0);
              final on = k < widget.stars;
              return Transform.scale(
                scale: on ? Curves.elasticOut.transform(t) : 1,
                child: Opacity(
                  opacity: on ? 1 : 0.3,
                  child: Text(
                    on ? '⭐' : '☆',
                    style: TextStyle(fontSize: widget.size, color: on ? null : AppColors.greyDark),
                  ),
                ),
              );
            },
          ),
      ],
    ),
  );
}
