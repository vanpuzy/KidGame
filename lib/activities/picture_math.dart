import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/gen.dart';
import '../data/levels/level06.dart' show sign, signWord;
import '../models/game.dart';
import '../models/question.dart';
import '../screens/lesson_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'activity.dart';

// ======================================================= Cộng trừ bằng hình
//
// Addition and subtraction with pictures: two groups side by side with ➕
// between, things flying / swimming / being eaten away for ➖, matching a
// picture to its sum and a sum to its picture, the missing group, and
// comparing: which side has more, >, <, = between groups and sums.
// Three ranges: up to 5, 10 and 20.

/// (emoji, name with its classifier, classifier, what happens when some go away).
const _things = [
  ('🍎', 'quả táo', 'quả', 'bé ăn mất'),
  ('🍓', 'quả dâu', 'quả', 'bé ăn mất'),
  ('🍪', 'cái bánh quy', 'cái', 'bạn Gấu ăn mất'),
  ('🎈', 'quả bóng bay', 'quả', 'bay mất'),
  ('🐦', 'con chim', 'con', 'bay đi'),
  ('🐟', 'con cá', 'con', 'bơi đi'),
  ('🦆', 'con vịt', 'con', 'đi về nhà'),
  ('🐸', 'con ếch', 'con', 'nhảy đi'),
  ('🐞', 'con bọ rùa', 'con', 'bò đi'),
  ('⭐', 'ngôi sao', 'ngôi', 'tắt mất'),
];

/// The three ranges: (title, the biggest number).
const pictureMathLevels = [('Đến 5', 5), ('Đến 10', 10), ('Đến 20', 20)];

/// One group of [n] pictures. Big groups go in rows of five, easier to count.
String _group(String e, int n) => n > 10 ? rows5(e, n) : rep(e, n);

/// Two groups with [op] between, on one line while they are small.
String _pair(String e, int a, String op, int b, int max) =>
    max > 10 ? '${_group(e, a)}\n$op\n${_group(e, b)}' : '${rep(e, a)}  $op  ${rep(e, b)}';

/// a + b with a, b ≥ 1 and a + b ≤ [max]; small sums are more common at 5.
(int, int) _addends(G g, int max) {
  final lo = max <= 5 ? 2 : (max <= 10 ? 3 : 8);
  final sum = g.range(lo, max);
  final a = g.range(1, sum - 1);
  return (a, sum - a);
}

Question addPictures(G g, int max) {
  final t = g.pick(_things);
  final (a, b) = _addends(g, max);
  final s = a + b;
  return choice(
    g,
    prompt: 'Bên trái có $a ${t.$2}, bên phải có $b ${t.$2}. Có tất cả mấy ${t.$3}?',
    stimulus: _pair(t.$1, a, '➕', b, max),
    correct: '$s',
    wrong: numberWrongs(g, s, max <= 5 ? 2 : 3, min: 1, spread: 2),
    grid: true,
    explain: '$a + $b = $s',
  );
}

Question takeAway(G g, int max) {
  final t = g.pick(_things);
  final (b, rest) = _addends(g, max);
  final a = b + rest;
  return choice(
    g,
    prompt: 'Có $a ${t.$2}, $b ${t.$3} ${t.$4}. Còn lại mấy ${t.$3}?',
    stimulus: _pair(t.$1, a, '➖', b, max),
    correct: '$rest',
    wrong: numberWrongs(g, rest, max <= 5 ? 2 : 3, min: 0, spread: 2),
    grid: true,
    explain: '$a - $b = $rest',
  );
}

/// The picture is given: which sum tells it?
Question whichSum(G g, int max) {
  final t = g.pick(_things);
  final plus = g.chance(0.6);
  final (x, y) = _addends(g, max);
  final a = plus ? x : x + y, b = plus ? y : x;
  final op = plus ? '+' : '-';
  String sum(int p, int q) => '$p $op $q';
  final wrong = <String>{
    sum(a, b + 1),
    if (plus || a > b + 1) sum(a + (plus ? 1 : 0), plus ? b : b + 1),
    if (b > 1) sum(a, b - 1),
    if (plus) '$a - $b' else '$a + $b',
  }..remove(sum(a, b));
  return choice(
    g,
    prompt: plus ? 'Phép tính nào đúng với tranh?' : 'Có $a ${t.$2}, $b ${t.$3} ${t.$4}. Phép tính nào đúng?',
    speech: plus ? 'Bé đếm hai nhóm rồi chọn phép tính đúng với tranh nhé' : null,
    stimulus: _pair(t.$1, a, plus ? '➕' : '➖', b, max),
    correct: sum(a, b),
    wrong: g.sample(wrong.toList(), min(3, wrong.length)),
    explain: '${sum(a, b)} = ${plus ? a + b : a - b}',
  );
}

/// The sum is given: which picture shows it?
Question whichPicture(G g, int max) {
  final t = g.pick(_things);
  final top = min(max, 8);
  final (a, b) = _addends(g, top);
  String pic(int p, int q) => '${rep(t.$1, p)} ➕ ${rep(t.$1, q)}';
  final wrong = <String>{
    pic(a, b + 1),
    pic(a + 1, b),
    if (a > 1) pic(a - 1, b),
    if (b > 1) pic(a, b - 1),
  }..remove(pic(a, b));
  return choice(
    g,
    prompt: 'Tranh nào là $a + $b?',
    speech: 'Tranh nào là $a cộng $b?',
    correct: pic(a, b),
    wrong: g.sample(wrong.toList(), 2),
    explain: '$a ${t.$2} và $b ${t.$2}',
  );
}

/// One group is hidden: how many are behind the box?
Question missingGroup(G g, int max) {
  final t = g.pick(_things);
  final (a, b) = _addends(g, max);
  final s = a + b;
  return choice(
    g,
    prompt: 'Có tất cả $s ${t.$2}. Bên trái có $a ${t.$3}. Trong hộp 🎁 có mấy ${t.$3}?',
    stimulus: '${_group(t.$1, a)}  ➕  🎁\n= $s',
    correct: '$b',
    wrong: numberWrongs(g, b, 3, min: 1, spread: 2),
    grid: true,
    explain: '$a + $b = $s',
  );
}

/// Two groups, maybe of two kinds: which side has more / fewer, or the same?
Question moreSide(G g, int max) {
  final two = g.sample(_things, 2).toList();
  final l = two[0], r = two[1];
  final top = min(max, 10);
  final a = g.range(1, top);
  final b = g.chance(0.2) ? a : g.pick([for (var i = 1; i <= top; i++) if (i != a && (i - a).abs() <= (top <= 5 ? 4 : 3)) i]);
  final askMore = g.r.nextBool();
  const left = '⬅️ Bên trái', right = 'Bên phải ➡️', same = '🟰 Bằng nhau';
  final correct = a == b ? same : ((a > b) == askMore ? left : right);
  return choice(
    g,
    prompt: askMore ? 'Bên nào NHIỀU hơn?' : 'Bên nào ÍT hơn?',
    speech: '${askMore ? 'Bên nào nhiều hơn' : 'Bên nào ít hơn'}? Nếu hai bên bằng nhau thì bé chọn bằng nhau nhé',
    stimulus: '${_group(l.$1, a)}  |  ${_group(r.$1, b)}',
    correct: correct,
    wrong: [left, right, same].where((o) => o != correct).toList(),
    explain: a == b ? 'Hai bên đều có $a.' : 'Bên trái có $a, bên phải có $b: $a ${signWord(g, a, b)} $b.',
  );
}

/// Count both groups, then put >, < or = between them.
Question compareSign(G g, int max) {
  final t = g.pick(_things);
  final top = min(max, 10);
  final a = g.range(1, top);
  final b = g.chance(0.2) ? a : g.range(1, top);
  return fill(
    g,
    prompt: 'Đếm hai bên rồi kéo dấu >, < hoặc = vào giữa',
    before: _group(t.$1, a),
    after: _group(t.$1, b),
    correct: sign(a, b),
    wrong: ['>', '<', '='].where((x) => x != sign(a, b)).toList(),
    explain: '$a ${signWord(g, a, b)} $b',
  );
}

/// A sum against a number: work out the sum, then compare.
Question compareSum(G g, int top) {
  final (a, b) = _addends(g, top);
  final s = a + b;
  final int c = g.chance(0.25) ? s : (s + g.pick(const [-2, -1, 1, 2])).clamp(1, top).toInt();
  final plus = g.chance(0.6);
  final left = plus ? '$a + $b' : '$s - $a';
  final value = plus ? s : b;
  final int right = plus ? c : (b + g.pick(const [-1, 1, 0])).clamp(0, top).toInt();
  return fill(
    g,
    prompt: 'Tính rồi kéo dấu >, < hoặc = vào giữa',
    speech: 'Bé tính $left, rồi so sánh với $right nhé'.replaceAll('+', 'cộng').replaceAll(' - ', ' trừ '),
    before: left,
    after: '$right',
    correct: sign(value, right),
    wrong: ['>', '<', '='].where((x) => x != sign(value, right)).toList(),
    explain: '$left = $value, mà $value ${signWord(g, value, right)} $right',
  );
}

/// A lesson of [count] questions for the range up to [max].
List<Question> pictureMathLesson(Random r, int max, {int count = 10, AgeBand? age}) {
  final g = G(r, Lang.vi, age ?? AgeBand.all.first);
  Question Function(G) at(Question Function(G, int) f) => (g) => f(g, max);
  final makers = [
    at(addPictures),
    at(addPictures),
    at(takeAway),
    at(takeAway),
    at(whichSum),
    at(whichPicture),
    at(moreSide),
    at(compareSign),
    if (max > 5) at(missingGroup),
    if (max > 5) at(compareSum),
  ];
  return uniqueQuestions(makers, g, count);
}

/// The range that fits the child's age: Mầm → 5, Chồi → 10, older → 20.
int pictureMathLevelFor(int? ageId) => (ageId ?? 0) <= 0 ? 0 : (ageId! <= 1 ? 1 : 2);

class PictureMathScreen extends StatelessWidget {
  const PictureMathScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final suggested = pictureMathLevelFor(AppScope.of(context).ageId);
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6E5),
      appBar: const ActivityBar(title: '➕ Cộng trừ, so sánh bằng hình'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Đếm hai nhóm hình rồi gộp lại, bớt đi, hoặc so sánh bên nào nhiều hơn.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            for (var i = 0; i < pictureMathLevels.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  key: ValueKey('picMath$i'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    final (title, max) = pictureMathLevels[i];
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => LessonScreen(
                        questions: pictureMathLesson(Random(), max, age: AppScope.read(context).age),
                        color: AppColors.orange,
                        title: '➕ Cộng trừ · $title',
                        skill: 'tinh_toan',
                        activityId: 'cong_tru_hinh',
                      ),
                    ));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: i == suggested ? AppColors.orange : const Color(0xFFEADBC8), width: i == suggested ? 3 : 1.5),
                    ),
                    child: Row(
                      children: [
                        Text(['🍎➕🍎', '🐟➕🐟🐟', '🔟➕🐞'][i], style: const TextStyle(fontSize: 30)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Cộng, trừ, so sánh ${pictureMathLevels[i].$1.toLowerCase()}',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                              if (i == suggested)
                                const Text('Hợp với tuổi của bé', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        const Icon(Icons.play_circle_fill, color: AppColors.orange, size: 40),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
