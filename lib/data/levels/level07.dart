import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L7: Quy luật hình, số & bảng chữ cái (phạm vi 20)

const _shapes = ['🔴', '🔵', '🟡', '🟢', '⭐', '❤️', '🔺', '🟣', '🍎', '🍌', '🐱', '🌸'];

Question emojiPattern(G g, List<String> templates) {
  final t = g.pick(templates);
  final syms = g.sample(_shapes, 4);
  String symOf(String ch) => syms['ABC'.indexOf(ch)];
  const len = 7;
  final seq = List.generate(len + 1, (i) => symOf(t[i % t.length]));
  final used = t.split('').toSet().map(symOf).toSet();
  final correct = seq[len];
  final wrong = {...used, syms[3]}..remove(correct);
  return choice(
    g,
    prompt: g.t('Hình tiếp theo là gì?', 'What comes next?'),
    stimulus: [...seq.take(len), '❓'].join(' '),
    correct: correct,
    wrong: wrong.take(3).toList(),
    grid: true,
    explain: g.t('Nhóm hình lặp lại: ', 'The repeating group: ') + t.split('').map(symOf).join(' '),
  );
}

Question _alphabetSkip(G g) {
  final abc = alphabet(g);
  final step = g.range(1, 2);
  final start = g.range(0, abc.length - 1 - 4 * step);
  final seq = [for (var i = 0; i < 5; i++) abc[start + i * step]];
  final ci = start + 4 * step;
  final wrong = <String>{
    if (ci + 1 < abc.length) abc[ci + 1],
    abc[ci - 1],
    abc[(ci + 3) % abc.length],
  }..remove(seq[4]);
  return choice(
    g,
    prompt: g.t('Chữ cái tiếp theo là gì?', 'Which letter comes next?'),
    stimulus: '${seq.take(4).join(' - ')} - ?',
    correct: seq[4],
    wrong: wrong.toList(),
    grid: true,
    explain: step == 1
        ? g.t('Các chữ cái theo thứ tự bảng chữ cái.', 'The letters go in alphabet order.')
        : g.t('Cứ nhảy cóc qua 1 chữ cái.', 'Skip one letter each time.'),
  );
}

Question _letterNumber(G g) {
  final abc = alphabet(g);
  final s = g.range(0, abc.length - 5);
  final n0 = g.range(1, 5);
  final seq = [for (var i = 0; i < 4; i++) '${abc[s + i].toUpperCase()}${n0 + i}'];
  final cur = abc[s + 3].toUpperCase(), nxt = abc[s + 4].toUpperCase();
  return choice(
    g,
    prompt: g.t('Cặp chữ - số tiếp theo là gì?', 'Which letter-number pair comes next?'),
    stimulus: '${seq.take(3).join(' - ')} - ?',
    correct: seq[3],
    wrong: ['$cur${n0 + 4}', '$nxt${n0 + 3}', '${abc[s + 2].toUpperCase()}${n0 + 3}'],
    grid: true,
  );
}

Question _growing(G g) {
  final e = g.pick(['🔵', '⭐', '🍎', '🟩', '❤️']);
  final step = g.range(1, 2);
  final s = g.range(1, 2);
  final ns = [for (var i = 0; i < 4; i++) s + i * step];
  return choice(
    g,
    prompt: g.t('Hình tiếp theo có mấy ${nameOf(g, e)}?', 'How many come next?'),
    stimulus: [...ns.take(3).map((n) => rep(e, n)), '❓'].join('||'),
    correct: rep(e, ns[3]),
    wrong: {rep(e, ns[3] - 1), rep(e, ns[3] + 1), rep(e, ns[2])}.where((x) => x != rep(e, ns[3])).toList(),
    grid: true,
    explain: g.t('Mỗi bước thêm $step hình.', 'Each step adds $step.'),
  );
}

Question _findError(G g) {
  final syms = g.sample(_shapes, 3);
  final t = g.pick(['AB', 'ABC', 'AAB']);
  final cells = [for (var i = 0; i < 8; i++) syms['ABC'.indexOf(t[i % t.length])]];
  final k = g.range(2, 7);
  final wrong = syms.where((s) => s != cells[k]).toList();
  cells[k] = g.chance(0.5) ? g.pick(wrong) : g.pick(_shapes.where((s) => !syms.contains(s)).toList());
  return SelectQuestion(
    prompt: g.t('Dãy hình có quy luật, nhưng 1 hình bị đặt sai. Chạm vào hình đó!', 'One picture breaks the pattern. Tap it!'),
    cols: 8,
    cells: cells,
    targets: {k},
  );
}

Question _rotation(G g) {
  const cw = ['⬆️', '➡️', '⬇️', '⬅️'];
  final dir = g.chance(0.5) ? 1 : 3;
  final s = g.range(0, 3);
  final seq = [for (var i = 0; i < 4; i++) cw[(s + i * dir) % 4]];
  return choice(
    g,
    prompt: g.t('Mũi tên xoay theo quy luật. Mũi tên tiếp theo là gì?', 'The arrow keeps turning. What comes next?'),
    stimulus: '${seq.take(3).join(' ')} ❓',
    correct: seq[3],
    wrong: cw.where((x) => x != seq[3]).toList(),
    grid: true,
  );
}

Question _countdown(G g) {
  final top = g.range(8, 20);
  final seq = [for (var i = 0; i < 6; i++) top - i];
  final h = g.range(1, 4);
  return fill(
    g,
    prompt: g.t('Tên lửa đếm ngược 🚀 Kéo số còn thiếu vào chỗ trống', 'Rocket countdown 🚀 Drag the missing number'),
    stimulus: '🚀',
    before: seq.take(h).join('  '),
    after: seq.skip(h + 1).join('  '),
    correct: '${seq[h]}',
    wrong: numberWrongs(g, seq[h], 2),
  );
}

Question _plusTwo(G g) {
  final s = g.range(0, 10);
  final step = g.pick([2, 2, 3]);
  final seq = [for (var i = 0; i < 5; i++) s + step * i];
  final h = g.range(2, 4);
  return fill(
    g,
    prompt: g.t('Ếch nhảy trên lá súng, mỗi lần nhảy $step bước. Lá còn thiếu là số mấy?', 'The frog jumps $step each time. Which number is missing?'),
    stimulus: '🐸',
    before: seq.take(h).join('  '),
    after: seq.skip(h + 1).join('  '),
    correct: '${seq[h]}',
    wrong: numberWrongs(g, seq[h], 2),
    explain: g.t('Mỗi số hơn số trước $step.', 'Each number is $step more.'),
  );
}

const _matrixSets = [
  [['🔴', '🟥'], ['🔵', '🟦'], ['🟢', '🟩'], ['🟡', '🟨']],
  [['❤️', '📕'], ['💙', '📘'], ['💚', '📗'], ['💛', '📙']],
  [['🐱', '🐈'], ['🐶', '🐕'], ['🐭', '🐁'], ['🐰', '🐇']],
];

Question _matrix(G g) {
  final set = g.pick(_matrixSets);
  final rows = g.sample(set, 2);
  final answer = rows[1][1];
  final wrong = {rows[0][1], rows[1][0], ...set.map((r) => r[1])}..remove(answer);
  return choice(
    g,
    prompt: g.t('Quan sát hàng ngang và cột dọc. Ô còn thiếu là hình nào?', 'Look at the rows and columns. What goes in the empty box?'),
    stimulus: 'mat:${rows[0][0]},${rows[0][1]};${rows[1][0]},❓',
    correct: answer,
    wrong: g.sample(wrong, 3),
    grid: true,
  );
}

final level07 = LevelDef(
  level: 7,
  name: 'Tư duy quy luật hình, số & chữ',
  skill: 'Dãy lặp, dãy tăng tiến, xoay hướng, ma trận',
  color: AppColors.green,
  shadow: AppColors.greenDark,
  games: [
    GameDef(code: 'L7_G01', title: 'Quy luật đơn ABAB', chapter: chapterPattern, how: 'Chọn hình tiếp theo của dãy xen kẽ', make: (g) => emojiPattern(g, ['AB'])),
    GameDef(code: 'L7_G02', title: 'Quy luật kép AAB / ABB / ABC', chapter: chapterPattern, how: 'Tìm cụm lặp 3 phần tử', make: (g) => emojiPattern(g, ['AAB', 'ABB', 'ABC'])),
    GameDef(code: 'L7_G03', title: 'Quy luật bảng chữ cái', chapter: chapterPattern, how: 'Chọn chữ cái tiếp theo', make: _alphabetSkip),
    GameDef(code: 'L7_G04', title: 'Quy luật chữ & số', chapter: chapterPattern, how: 'A1 - B2 - C3 - ?', make: _letterNumber),
    GameDef(code: 'L7_G05', title: 'Quy luật tăng tiến', chapter: chapterPattern, how: 'Số hình tăng dần sau mỗi bước', make: _growing),
    GameDef(code: 'L7_G06', title: 'Tìm lỗi sai trong dãy', chapter: chapterPattern, how: 'Chạm vào hình đặt sai chỗ', make: _findError),
    GameDef(code: 'L7_G07', title: 'Quy luật xoay hướng', chapter: chapterPattern, how: 'Mũi tên xoay, chọn hướng tiếp theo', make: _rotation),
    GameDef(code: 'L7_G08', title: 'Đếm lùi', chapter: chapterPattern, how: 'Điền số còn thiếu khi đếm ngược', make: _countdown),
    GameDef(code: 'L7_G09', title: 'Dãy số cách đều', chapter: chapterPattern, how: 'Điền số theo bước nhảy +2', make: _plusTwo),
    GameDef(code: 'L7_G10', title: 'Ma trận quy luật 2×2', chapter: chapterPattern, how: 'Chọn hình cho ô còn thiếu', make: _matrix),
  ],
);
