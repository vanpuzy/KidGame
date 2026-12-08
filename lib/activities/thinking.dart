import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/gen.dart';
import '../models/game.dart';
import '../models/question.dart';
import '../screens/lesson_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';

// ========================================================== Câu đố tư duy
//
// Kinds of puzzle found in collections of thinking questions for 4–6 year
// olds (3×3 matrices, "A goes with B, so C goes with…", clocks moving on,
// a thing walking along boxes, one odd picture in a crowd). Only the kinds
// are taken; every picture and question here is made by the app.

bool _hard(G g) => (g.age?.id ?? 1) >= 2;

// ------------------------------------------------------------ Ma trận 3×3

/// Colour × shape: row = colour, column = circle, square, heart.
const _colourShapes = [
  ['🔴', '🟥', '❤️'],
  ['🔵', '🟦', '💙'],
  ['🟢', '🟩', '💚'],
  ['🟡', '🟨', '💛'],
];

const _kinds = [
  ['🍎', '🍌', '🍇'],
  ['🐱', '🐶', '🐰'],
  ['🚗', '🚌', '🚲'],
  ['🌸', '🍄', '⭐'],
];

const _sizes = ['0.55', '0.85', '1.2'];

/// A 3×3 table where every row and every column has each kind once.
/// Easy: one thing changes (which picture). Hard: two things change at
/// once (colour and shape, or picture and size), every pair appears once.
Question matrix3(G g) {
  final hard = _hard(g);
  final String Function(int a, int b) cell;
  if (hard && g.r.nextBool()) {
    final colours = g.sample(_colourShapes, 3);
    final shapes = g.shuffled([0, 1, 2]);
    cell = (a, b) => colours[a][shapes[b]];
  } else if (hard) {
    final kind = g.sample(g.pick(_kinds), 3);
    cell = (a, b) => 'sz:${_sizes[b]}:${kind[a]}';
  } else {
    final kind = g.sample(g.pick(_kinds), 3);
    cell = (a, b) => kind[a];
  }
  // Two orthogonal Latin squares: (r + c) and (r + 2c) mod 3.
  final shift = g.range(0, 2);
  (int, int) at(int r, int c) => ((r + c + shift) % 3, hard ? (r + 2 * c) % 3 : 0);
  final hole = hard ? g.range(0, 8) : 8;
  final hr = hole ~/ 3, hc = hole % 3;
  final (ha, hb) = at(hr, hc);
  final answer = cell(ha, hb);
  final wrong = <String>{
    for (var a = 0; a < 3; a++)
      for (var b = 0; b < (hard ? 3 : 1); b++) cell(a, b),
  }..remove(answer);
  final rows = [
    for (var r = 0; r < 3; r++) [for (var c = 0; c < 3; c++) r == hr && c == hc ? '❓' : cell(at(r, c).$1, at(r, c).$2)].join(','),
  ];
  return choice(
    g,
    prompt: hard
        ? 'Mỗi hàng, mỗi cột có đủ các loại, không lặp lại. Ô ❓ là hình nào?'
        : 'Mỗi hàng có đủ ba hình, không hình nào lặp lại. Ô ❓ là hình nào?',
    speech: hard
        ? 'Bé nhìn từng hàng, từng cột nhé. Mỗi hàng, mỗi cột có đủ các loại, không lặp lại. Ô dấu hỏi là hình nào?'
        : 'Mỗi hàng có đủ ba hình, không hình nào lặp lại. Ô dấu hỏi là hình nào?',
    stimulus: 'mat:${rows.join(';')}',
    correct: answer,
    wrong: g.sample(wrong.toList(), min(3, wrong.length)),
    grid: true,
    explain: hard ? 'Hàng này còn thiếu đúng hình đó, cột này cũng vậy.' : 'Hàng cuối còn thiếu đúng hình đó.',
  );
}

// ------------------------------------------------------------ Tương tự

/// (what links them, [(A, name of A, B, name of B)]).
const _analogies = [
  ('cho ta', [
    ('🐔', 'gà mái', '🥚', 'quả trứng'),
    ('🐄', 'con bò', '🥛', 'cốc sữa'),
    ('🐝', 'con ong', '🍯', 'hũ mật'),
    ('🐑', 'con cừu', '🧶', 'cuộn len'),
  ]),
  ('thích ăn', [
    ('🐰', 'con thỏ', '🥕', 'củ cà rốt'),
    ('🐵', 'con khỉ', '🍌', 'quả chuối'),
    ('🐼', 'gấu trúc', '🎋', 'cây tre'),
    ('🐶', 'con chó', '🦴', 'khúc xương'),
    ('🐱', 'con mèo', '🐟', 'con cá'),
  ]),
  ('mặc vào', [
    ('🦶', 'bàn chân', '🧦', 'đôi tất'),
    ('✋', 'bàn tay', '🧤', 'đôi găng tay'),
    ('👀', 'đôi mắt', '👓', 'cái kính'),
  ]),
  ('lớn lên thành', [
    ('🐛', 'sâu non', '🦋', 'con bướm'),
    ('🌱', 'cây mầm', '🌳', 'cây to'),
    ('🐣', 'gà con', '🐓', 'gà trống'),
    ('👶', 'em bé', '🧒', 'bạn nhỏ'),
  ]),
  ('sống ở', [
    ('🐟', 'con cá', '🌊', 'biển'),
    ('🐧', 'chim cánh cụt', '🧊', 'băng tuyết'),
    ('🐪', 'lạc đà', '🏜️', 'sa mạc'),
    ('🐿️', 'con sóc', '🌳', 'cây to'),
  ]),
  ('dùng với', [
    ('🔑', 'chìa khóa', '🔒', 'ổ khóa'),
    ('🪥', 'bàn chải', '🦷', 'cái răng'),
    ('🥄', 'cái thìa', '🥣', 'bát cháo'),
    ('✏️', 'bút chì', '📒', 'quyển vở'),
  ]),
];

Question analogy(G g) {
  final (link, pairs) = g.pick(_analogies);
  final two = g.sample(pairs, 2);
  final (a, an, b, bn) = two[0];
  final (c, cn, d, dn) = two[1];
  final others = [for (final p in pairs) p.$3]..removeWhere((x) => x == d || x == b);
  final far = [
    for (final (l, ps) in _analogies)
      if (l != link) ...ps.map((p) => p.$3),
  ]..removeWhere((x) => x == d || x == b || x == c);
  final wrong = {...g.sample(others, min(2, others.length)), c};
  while (wrong.length < 3) {
    wrong.add(g.pick(far));
  }
  return choice(
    g,
    prompt: '$a đi với $b. Vậy $c đi với hình nào?',
    speech: '$an đi với $bn. Vậy $cn đi với gì?',
    stimulus: 'mat:$a,$b;$c,❓',
    correct: d,
    wrong: wrong.toList(),
    grid: true,
    explain: '$an $link $bn, $cn $link $dn.',
  );
}

// ------------------------------------------------------------ Đồng hồ

/// Clocks moving on by the same time each step: which clock comes next?
Question clockSequence(G g) {
  final hard = _hard(g);
  final stepMin = hard ? g.pick([60, 120, 30, 90]) : 60;
  final start = g.range(1, 6) * 60;
  String clock(int m) {
    final h = (m ~/ 60 - 1) % 12 + 1;
    return 'clock:$h:${m % 60}';
  }

  final seq = [for (var i = 0; i < 4; i++) start + i * stepMin];
  final next = start + 4 * stepMin;
  final wrong = {clock(next + 60), clock(next - stepMin), clock(next + 30), clock(next - 30)}..remove(clock(next));
  final step = stepMin % 60 == 0 ? '${stepMin ~/ 60} giờ' : (stepMin == 30 ? 'nửa giờ' : '${stepMin ~/ 60} giờ rưỡi');
  return choice(
    g,
    prompt: 'Mỗi đồng hồ chạy thêm cùng một khoảng thời gian. Đồng hồ tiếp theo là cái nào?',
    stimulus: 'mat:${[...seq.map(clock), '❓'].join(',')}',
    correct: clock(next),
    wrong: g.sample(wrong.toList(), 3),
    grid: true,
    explain: 'Mỗi lần kim chạy thêm $step.',
  );
}

// ------------------------------------------------------------ Đi qua các ô

/// A friend walks along a row of boxes (and comes back round to the start);
/// which picture comes next? Hard: two steps at a time, or two friends going
/// opposite ways.
Question walker(G g) {
  final hard = _hard(g);
  final n = hard ? 5 : 4;
  final who = g.sample(['🐱', '🐸', '🐞', '🐥', '🐢', '🦊'], 2);
  final twin = hard && g.r.nextBool();
  final step = hard && !twin ? 2 : 1;
  final a0 = g.range(0, n - 1), b0 = g.range(0, n - 1);
  String frame(int i) {
    final row = List.filled(n, '⬜');
    final a = (a0 + i * step) % n;
    row[a] = who[0];
    if (twin) {
      final b = (b0 - i) % n;
      row[b] = b == a ? '🤝' : who[1];
    }
    return row.join();
  }

  final answer = frame(3);
  final wrong = <String>{frame(2), frame(4), frame(5), frame(1)}..remove(answer);
  // Cells for the table: split each frame back into its boxes.
  String cells(String f) => f.characters.join(',');
  return choice(
    g,
    prompt: twin
        ? '${who[0]} đi sang phải, ${who[1]} đi sang trái, mỗi lần một ô. Hết đường thì quay lại đầu. Hình tiếp theo là gì?'
        : '${who[0]} đi sang phải mỗi lần $step ô. Hết đường thì quay lại ô đầu. Hình tiếp theo là gì?',
    speech: twin
        ? 'Hai bạn đi ngược chiều nhau, mỗi lần một ô. Hết đường thì quay lại đầu. Hình tiếp theo là gì?'
        : 'Bạn nhỏ đi sang phải mỗi lần $step ô. Hết đường thì quay lại ô đầu. Hình tiếp theo là gì?',
    stimulus: 'mat:${[for (var i = 0; i < 3; i++) cells(frame(i))].join(';')}',
    correct: answer,
    wrong: g.sample(wrong.toList(), min(3, wrong.length)),
    explain: 'Mỗi lần đi thêm $step ô.',
  );
}

// ------------------------------------------------------------ Tìm hình khác

/// Look-alikes: (many, the odd one).
const _lookAlikes = [
  ('🐟', '🐠'),
  ('😀', '😃'),
  ('🙂', '🙃'),
  ('🌕', '🌝'),
  ('🍎', '🍅'),
  ('🌷', '🌹'),
  ('🐶', '🐕'),
  ('⭐', '🌟'),
  ('b', 'd'),
  ('6', '9'),
  ('p', 'q'),
  ('3', '8'),
  ('m', 'n'),
  ('E', 'F'),
];

/// One odd picture hides in a crowd of look-alikes: tap it.
Question oddInCrowd(G g) {
  final hard = _hard(g);
  final (many, odd) = g.pick(_lookAlikes);
  final swap = g.r.nextBool();
  final cols = hard ? 6 : 5;
  final count = cols * (hard ? 5 : 4);
  final k = g.range(0, count - 1);
  return SelectQuestion(
    prompt: 'Có một hình khác các hình còn lại. Bé tìm và chạm vào nhé!',
    cols: cols,
    cells: [for (var i = 0; i < count; i++) i == k ? (swap ? many : odd) : (swap ? odd : many)],
    targets: {k},
    anyOne: true,
    explain: swap ? 'Hình $many khác với $odd.' : 'Hình $odd khác với $many.',
  );
}

// ------------------------------------------------------------ Bài học

List<Question> thinkingLesson(Random r, {AgeBand? age, int count = 10}) {
  final g = G(r, Lang.vi, age ?? AgeBand.all[1]);
  return uniqueQuestions([matrix3, matrix3, analogy, analogy, clockSequence, walker, walker, oddInCrowd], g, count);
}

/// Opens a lesson made for the child's age (read once, when it starts).
class ThinkingScreen extends StatefulWidget {
  const ThinkingScreen({super.key});

  @override
  State<ThinkingScreen> createState() => _ThinkingScreenState();
}

class _ThinkingScreenState extends State<ThinkingScreen> {
  late final List<Question> _qs = thinkingLesson(Random(), age: AppScope.read(context).age);

  @override
  Widget build(BuildContext context) => LessonScreen(
        questions: _qs,
        color: AppColors.purple,
        title: '🧩 Câu đố tư duy',
        skill: 'suy_luan',
        activityId: 'cau_do_tu_duy',
      );
}
