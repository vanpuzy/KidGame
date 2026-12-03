import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../gen.dart';
import 'level01.dart' show oddOneOutEasy;
import 'level02.dart' show maze;
import 'level09.dart' show sudoku;
import 'level11.dart' show baseTen, compareTwoDigit, hundredCross;

// L12: Tổng hợp tiền tiểu học (đến 100)

// 6×6 window of the hundred chart; '#' = colour it.
const _pixelShapes = [
  ('❤️', ['.#..#.', '######', '######', '.####.', '..##..', '......']),
  ('➕', ['..##..', '..##..', '######', '######', '..##..', '..##..']),
  ('🙂', ['.#..#.', '.#..#.', '......', '#....#', '.####.', '......']),
  ('⬆️', ['..##..', '.####.', '######', '..##..', '..##..', '..##..']),
];

Question _pixelArt(G g) {
  final (pic, mask) = g.pick(_pixelShapes);
  final r0 = g.range(0, 3), c0 = g.range(0, 3);
  final cells = <String>[];
  final targets = <int>{};
  final nums = <int>[];
  for (var r = 0; r < 6; r++) {
    for (var c = 0; c < 6; c++) {
      final n = (r0 + r) * 10 + (c0 + c) + 1;
      if (mask[r][c] == '#') {
        targets.add(cells.length);
        nums.add(n);
      }
      cells.add('$n');
    }
  }
  return SelectQuestion(
    prompt: g.t('Tô màu các số: ${nums.join(', ')}', 'Colour these numbers: ${nums.join(', ')}'),
    speech: g.t('Tô màu các số trong danh sách để hiện ra hình bí mật', 'Colour the numbers in the list to find the secret picture'),
    cols: 6,
    cells: cells,
    targets: targets,
    reveal: true,
    explain: g.t('Hình bí mật là $pic', 'The secret picture is $pic'),
  );
}

Question _shop(G g) {
  final items = g.sample(['🧸', '⚽', '🪁', '🎈', '🚗', '📚', '🖍️'], 2);
  final a = g.range(1, 5) * 10, b = g.range(1, (100 - a) ~/ 10 > 5 ? 5 : (100 - a) ~/ 10) * 10;
  final s = a + b;
  return choice(
    g,
    prompt: g.t('Mua ${items[0]} giá ${a}k và ${items[1]} giá ${b}k. Cần đưa tờ tiền nào?',
        'Buy ${items[0]} for $a and ${items[1]} for $b. Which note do you need?'),
    stimulus: '${items[0]} ${a}k  +  ${items[1]} ${b}k',
    correct: '💵 ${s}k',
    wrong: ['💵 ${s + 10}k', '💵 ${(s - 10).clamp(10, 100)}k', '💵 ${s + 20}k'].where((x) => x != '💵 ${s}k').toList(),
    grid: true,
    explain: '${a}k + ${b}k = ${s}k',
  );
}

Question _maze50(G g) {
  const rows = 5, cols = 5, start = 0, goal = 24;
  final path = randomPath(g, rows, cols, start, goal, minLen: 9).toSet();
  final cells = [
    for (var i = 0; i < rows * cols; i++)
      if (i == start) '🐭' else if (i == goal) '🧀' else if (path.contains(i) || g.chance(0.2)) '${g.range(51, 99)}' else '${g.range(10, 50)}',
  ];
  return PathQuestion(
    prompt: g.t('Chỉ đi qua các ô có số lớn hơn 50 để chuột tới miếng phô mai', 'Only step on numbers bigger than 50 to get the mouse to the cheese'),
    rows: rows,
    cols: cols,
    cells: cells,
    start: start,
    goal: goal,
    rule: PathRule.greater,
    threshold: 50,
    walker: '🐭',
    goalIcon: '🧀',
  );
}

Question _algebra2(G g) {
  final items = g.sample(['🍎', '🍌', '🍊', '🍇'], 2);
  final va = g.range(2, 6), vb = g.range(1, 6);
  return choice(
    g,
    prompt: g.t('Tìm giá trị của ${items[1]}', 'Find the value of ${items[1]}'),
    stimulus: '${items[0]} + ${items[0]} = ${2 * va}\n${items[0]} + ${items[1]} = ${va + vb}\n${items[1]} = ❓',
    correct: '$vb',
    wrong: numberWrongs(g, vb, 3, min: 0),
    grid: true,
    explain: '${items[0]} = $va, ${items[1]} = ${va + vb} - $va = $vb',
  );
}

const _readings = [
  ('Hôm nay trời nắng đẹp. Nam mặc áo phông đi đá bóng cùng Minh.', 'Trời đang mưa.', false,
      'Today is sunny. Sam wears a T-shirt and plays football with Leo.', 'It is raining.'),
  ('Lan có một chú mèo tên là Mướp. Mướp thích nằm sưởi nắng trên bậu cửa.', 'Mướp là một chú mèo.', true,
      'Lily has a cat called Tiger. Tiger likes lying in the sun by the window.', 'Tiger is a cat.'),
  ('Mẹ mua cho bé 3 quả cam và 2 quả táo. Bé ăn hết 1 quả cam.', 'Bé còn 2 quả cam.', true,
      'Mom buys 3 oranges and 2 apples. I eat 1 orange.', 'There are 2 oranges left.'),
  ('Buổi tối, cả nhà quây quần ăn cơm. Sau đó bố đọc truyện cho bé nghe.', 'Bố đọc truyện vào buổi sáng.', false,
      'In the evening the family eats dinner. Then Dad reads a story.', 'Dad reads the story in the morning.'),
  ('Chú chó Vàng chạy rất nhanh. Chú rùa đi rất chậm.', 'Rùa chạy nhanh hơn chó.', false,
      'Goldie the dog runs fast. The turtle walks slowly.', 'The turtle is faster than the dog.'),
];

Question _reading(G g) {
  final r = g.pick(_readings);
  return trueFalseQ(
    g,
    prompt: g.t('Đọc đoạn văn rồi trả lời: “${r.$2}” Đúng hay sai?', 'Read, then answer: “${r.$5}” True or false?'),
    stimulus: g.t(r.$1, r.$4),
    speech: g.t('${r.$1} Câu sau đúng hay sai: ${r.$2}', '${r.$4} True or false: ${r.$5}'),
    answer: r.$3,
  );
}

/// Escape room: 3 small puzzles give 3 digits, then open the lock.
List<Question> _escapeRoom(G g) {
  final d1 = g.range(1, 9), d2 = g.range(1, 9), d3 = g.range(1, 9);
  final code = '$d1$d2$d3';
  final odd = oddOneOutEasy(g) as ChoiceQuestion;
  final q1 = ChoiceQuestion(
    prompt: g.t('🔐 Mật mã 1: ${odd.prompt} (Đáp án đúng cho số đầu tiên: $d1)', '🔐 Code 1: ${odd.prompt} (The right answer gives the first digit: $d1)'),
    options: odd.options,
    answer: odd.answer,
    grid: true,
  );
  final a = g.range(1, 5);
  final q2 = choice(
    g,
    prompt: g.t('🔐 Mật mã 2: Số tiếp theo là số mấy?', '🔐 Code 2: Which number comes next?'),
    stimulus: '${[for (var i = 3; i >= 1; i--) '${d2 + a * 10 - i}'].join(', ')}, ?',
    correct: '${d2 + a * 10}',
    wrong: numberWrongs(g, d2 + a * 10, 3),
    grid: true,
    explain: g.t('Chữ số hàng đơn vị là $d2.', 'The ones digit is $d2.'),
  );
  final q3 = choice(
    g,
    prompt: g.t('🔐 Mật mã 3: Số nào lớn hơn ${d3 - 1} và bé hơn ${d3 + 1}?', '🔐 Code 3: Which number is bigger than ${d3 - 1} and smaller than ${d3 + 1}?'),
    correct: '$d3',
    wrong: numberWrongs(g, d3, 3, spread: 2),
    grid: true,
  );
  final wrongCodes = <String>{};
  while (wrongCodes.length < 3) {
    final w = '${g.range(1, 9)}${g.range(1, 9)}${g.range(1, 9)}';
    if (w != code) wrongCodes.add(w);
  }
  final q4 = choice(
    g,
    prompt: g.t('🗝️ Mở rương kho báu! Mật mã là: số 1 = $d1, số 2 = chữ số cuối của mật mã 2, số 3 = đáp án mật mã 3',
        '🗝️ Open the treasure chest! Digit 1 = $d1, digit 2 = last digit of code 2, digit 3 = answer of code 3'),
    stimulus: '🧰🔒',
    correct: '🔢 $code',
    wrong: wrongCodes.map((w) => '🔢 $w').toList(),
    grid: true,
    explain: g.t('Mật mã là $code. Kho báu là của bé! 💎', 'The code is $code. The treasure is yours! 💎'),
  );
  return [q1, q2, q3, q4];
}

final level12 = LevelDef(
  level: 12,
  name: 'Tổng hợp tư duy & tiền tiểu học (đến 100)',
  skill: 'Số đến 100, tiền, sudoku 4×4, đọc hiểu, thám tử',
  color: AppColors.red,
  shadow: AppColors.redDark,
  games: [
    GameDef(code: 'L12_G01', title: 'Cấu tạo số đến 100', chapter: chapterNumbers, how: 'Đếm thanh chục và khối lẻ', make: (g) => baseTen(g, 9)),
    GameDef(code: 'L12_G02', title: 'Mảnh ghép bảng 100', chapter: chapterPattern, how: 'Hàng ngang +1, cột dọc +10', make: (g) => hundredCross(g, 100)),
    GameDef(code: 'L12_G03', title: 'Tô màu ẩn hình bảng 100', chapter: chapterObserve, how: 'Tô các số trong danh sách', make: _pixelArt, count: 3),
    GameDef(code: 'L12_G04', title: 'So sánh số đến 100', chapter: chapterNumbers, how: 'Điền dấu >, <, =', make: (g) => compareTwoDigit(g, 99)),
    GameDef(code: 'L12_G05', title: 'Siêu thị nhí', chapter: chapterNumbers, how: 'Cộng giá tiền, chọn tờ tiền đúng', make: _shop),
    GameDef(code: 'L12_G06', title: 'Mê cung số > 50', chapter: chapterLogic, how: 'Chỉ đi qua ô có số lớn hơn 50', make: _maze50, count: 3),
    GameDef(code: 'L12_G07', title: 'Mật mã hình ảnh nâng cao', chapter: chapterPattern, how: 'Suy ra giá trị từng hình', make: _algebra2),
    GameDef(code: 'L12_G08', title: 'Sudoku số 4×4', chapter: chapterLogic, how: 'Điền 1-4, hàng và cột không trùng', make: (g) => sudoku(g, n: 4, symbols: ['1', '2', '3', '4']), count: 2),
    GameDef(code: 'L12_G09', title: 'Đọc hiểu Đúng/Sai', chapter: chapterSentences, how: 'Đọc đoạn văn ngắn rồi trả lời', make: _reading),
    GameDef(code: 'L12_G10', title: 'Thám tử nhí mở kho báu', chapter: chapterLogic, how: 'Giải 3 mật mã để mở rương', make: (g) => maze(g), lesson: _escapeRoom),
  ],
);

