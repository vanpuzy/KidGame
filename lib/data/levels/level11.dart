import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';
import 'level04.dart' show dotsNumbers;
import 'level06.dart' show sign, signWord;

// L11: Số học & bảng số đến 50

Question baseTen(G g, int maxTens) {
  final t = g.range(1, maxTens), u = g.range(0, 9);
  final n = t * 10 + u;
  return choice(
    g,
    prompt: g.t('$t thanh chục và $u khối lẻ là số mấy?', '$t tens and $u ones. What number is it?'),
    stimulus: 'blocks:$t:$u',
    correct: '$n',
    wrong: {'${u * 10 + t}', '${n + 10}', '${n - 1}', '${n + 1}'}.where((x) => x != '$n' && !x.startsWith('-')).take(3).toList(),
    grid: true,
  );
}

Question compareTwoDigit(G g, int max) {
  final a = g.range(10, max);
  final b = g.chance(0.15) ? a : g.chance(0.6) ? ((a ~/ 10) * 10 + g.range(0, 9)).clamp(10, max) : g.range(10, max);
  return fill(
    g,
    prompt: g.t('Kéo dấu >, < hoặc = vào chỗ trống', 'Drag >, < or = into the gap'),
    before: '$a',
    after: '$b',
    correct: sign(a, b),
    wrong: ['>', '<', '='].where((s) => s != sign(a, b)).toList(),
    explain: '${g.t('So sánh hàng chục trước, rồi đến hàng đơn vị.', 'Compare the tens first, then the ones.')} $a ${signWord(g, a, b)} $b',
  );
}

Question _countBy5(G g) {
  final h = g.range(2, 4);
  return choice(
    g,
    prompt: g.t('Mỗi bàn tay có 5 ngón. Số tiếp theo là số mấy?', 'Each hand has 5 fingers. What number comes next?'),
    stimulus: '${[for (var i = 1; i <= h; i++) '${i * 5}'].join(' - ')} - ?\n${rep('✋', h + 1)}',
    correct: '${(h + 1) * 5}',
    wrong: ['${(h + 1) * 5 + 1}', '${h * 5 + 1}', '${(h + 2) * 5}'],
    grid: true,
  );
}

Question hundredCross(G g, int max) {
  final c = g.range(12, max - 11);
  if (c % 10 == 0 || c % 10 == 1) return hundredCross(g, max);
  final dir = g.pick(['u', 'd', 'l', 'r']);
  final ans = switch (dir) { 'u' => c - 10, 'd' => c + 10, 'l' => c - 1, _ => c + 1 };
  return choice(
    g,
    prompt: g.t('Đây là một mảnh của bảng số. Ô có dấu ? là số mấy?', 'This is part of a number chart. What number goes in the ? box?'),
    stimulus: 'cross:$c:$dir',
    correct: '$ans',
    wrong: {'${c + 1}', '${c - 1}', '${c + 10}', '${c - 10}'}.where((x) => x != '$ans').take(3).toList(),
    grid: true,
    explain: g.t('Sang phải +1, sang trái −1, xuống dưới +10, lên trên −10.', 'Right +1, left −1, down +10, up −10.'),
  );
}

Question _tens(G g) {
  final a = g.range(1, 4) * 10;
  final add = g.chance(0.6);
  final b = add ? g.range(1, (50 - a) ~/ 10) * 10 : g.range(1, a ~/ 10) * 10;
  final ans = add ? a + b : a - b;
  return choice(
    g,
    prompt: g.t('Tính nhẩm với các bó chục', 'Work it out with bundles of ten'),
    stimulus: '$a ${add ? '+' : '-'} $b = ?',
    correct: '$ans',
    wrong: {'${ans + 10}', '${(ans - 10).abs()}', '${ans + 1}'}.where((x) => x != '$ans').toList(),
    grid: true,
  );
}

Question biggestOfSix(G g, int max) {
  final nums = g.sample(List.generate(max - 9, (i) => i + 10), 6);
  final big = g.chance(0.5);
  final ans = big ? nums.reduce((a, b) => a > b ? a : b) : nums.reduce((a, b) => a < b ? a : b);
  return choice(
    g,
    prompt: big ? g.t('Chọn số lớn nhất trong đám mây số', 'Pick the biggest number') : g.t('Chọn số bé nhất trong đám mây số', 'Pick the smallest number'),
    correct: '$ans',
    wrong: nums.where((x) => x != ans).map((x) => '$x').toList(),
    grid: true,
  );
}

Question _pictograph(G g) {
  final p = g.sample(names(g), 3);
  final e = g.pick(['🍎', '🍓', '🐟', '⭐']);
  final counts = g.sample([2, 3, 4, 5, 6], 3);
  final most = g.chance(0.5);
  final idx = counts.indexOf(most ? counts.reduce((a, b) => a > b ? a : b) : counts.reduce((a, b) => a < b ? a : b));
  return choice(
    g,
    prompt: most ? g.t('Biểu đồ số ${nameOf(g, e)} hái được. Ai được nhiều nhất?', 'The chart shows how many each child picked. Who has the most?')
        : g.t('Biểu đồ số ${nameOf(g, e)} hái được. Ai được ít nhất?', 'The chart shows how many each child picked. Who has the fewest?'),
    stimulus: [for (var i = 0; i < 3; i++) '${p[i]}: ${rep(e, counts[i])}'].join('\n'),
    correct: p[idx],
    wrong: [for (var i = 0; i < 3; i++) if (i != idx) p[i]],
  );
}

Question _clock(G g) {
  final h = g.range(1, 12);
  final half = g.chance(0.25);
  String label(int hh, bool hf) => hf ? g.t('$hh giờ rưỡi', 'half past $hh') : g.t('$hh giờ', '$hh o’clock');
  final wrongH = g.sample([for (var k = 1; k <= 12; k++) if (k != h) k], 2);
  return choice(
    g,
    prompt: g.t('Đồng hồ chỉ mấy giờ?', 'What time is it?'),
    stimulus: 'clock:$h:${half ? 30 : 0}',
    correct: label(h, half),
    wrong: [label(wrongH[0], half), label(wrongH[1], !half), label(h, !half)],
    grid: true,
    explain: g.t('Kim ngắn chỉ giờ, kim dài chỉ phút.', 'The short hand shows the hour, the long hand the minutes.'),
  );
}

Question _wordProblem(G g) {
  final p = g.sample(names(g), 2);
  final (e, viItem, enItem) = g.pick([('🍬', 'cái kẹo', 'candies'), ('🖍️', 'bút màu', 'crayons'), ('🍎', 'quả táo', 'apples')]);
  final a = g.range(5, 15);
  final sub = g.chance(0.5);
  final b = sub ? g.range(1, a - 1) : g.range(1, 20 - a);
  final res = sub ? a - b : a + b;
  final correct = '$a ${sub ? '-' : '+'} $b = $res';
  return choice(
    g,
    prompt: sub
        ? g.t('${p[0]} có $a $viItem, ${p[0]} cho ${p[1]} $b $viItem. Hỏi ${p[0]} còn mấy $viItem?',
            '${p[0]} has $a $enItem and gives ${p[1]} $b. How many are left?')
        : g.t('${p[0]} có $a $viItem, ${p[1]} cho thêm $b $viItem. Hỏi ${p[0]} có tất cả mấy $viItem?',
            '${p[0]} has $a $enItem and ${p[1]} gives $b more. How many now?'),
    stimulus: e,
    correct: correct,
    wrong: [
      '$a ${sub ? '+' : '-'} $b = ${sub ? a + b : a - b}',
      '${a + 1} ${sub ? '-' : '+'} $b = ${sub ? a + 1 - b : a + 1 + b}',
    ],
  );
}

final level11 = LevelDef(
  level: 11,
  name: 'Số học & bảng số đến 50',
  skill: 'Chục và đơn vị, so sánh, đếm cách 5, đồng hồ',
  color: AppColors.pink,
  shadow: AppColors.pinkDark,
  games: [
    GameDef(code: 'L11_G01', title: 'Chục và đơn vị (đến 50)', chapter: chapterNumbers, how: 'Đếm thanh chục và khối lẻ', make: (g) => baseTen(g, 4)),
    GameDef(code: 'L11_G02', title: 'So sánh số có 2 chữ số', chapter: chapterNumbers, how: 'So hàng chục rồi hàng đơn vị', make: (g) => compareTwoDigit(g, 50)),
    GameDef(code: 'L11_G03', title: 'Đếm cách 5', chapter: chapterPattern, how: '5 - 10 - 15 - ...', make: _countBy5),
    GameDef(code: 'L11_G04', title: 'Mảnh ghép bảng số 1-50', chapter: chapterPattern, how: 'Tìm số liền trước, liền sau, trên, dưới', make: (g) => hundredCross(g, 50)),
    GameDef(code: 'L11_G05', title: 'Cộng trừ số tròn chục', chapter: chapterNumbers, how: 'Gộp hoặc bớt các bó chục', make: _tens),
    GameDef(code: 'L11_G06', title: 'Số lớn nhất / bé nhất', chapter: chapterObserve, how: 'Tìm trong đám mây số', make: (g) => biggestOfSix(g, 50)),
    GameDef(code: 'L11_G07', title: 'Đọc biểu đồ tranh', chapter: chapterNumbers, how: 'So sánh nhiều nhất, ít nhất', make: _pictograph),
    GameDef(code: 'L11_G08', title: 'Xem đồng hồ', chapter: chapterLogic, how: 'Kim ngắn chỉ giờ, kim dài chỉ phút', make: _clock),
    GameDef(code: 'L11_G09', title: 'Đề toán bằng lời', chapter: chapterSentences, how: 'Đọc đề và chọn phép tính đúng', make: _wordProblem),
    GameDef(code: 'L11_G10', title: 'Nối điểm bức tranh lớn', chapter: chapterPattern, how: 'Chạm các số liên tiếp để vẽ hình', make: (g) => dotsNumbers(g, n: 25, shape: g.pick(['fish', 'heart']), pic: g.pick(['🐳', '💖'])),
        // 1 → 50 in two pictures so the dots stay big enough to tap.
        lesson: (g) => [
              dotsNumbers(g, n: 25, shape: 'fish', pic: '🐳'),
              dotsNumbers(g, n: 25, from: 26, shape: 'heart', pic: '💖'),
            ]),
  ],
);
