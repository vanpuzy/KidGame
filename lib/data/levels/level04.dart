import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../gen.dart';

// L4: Nhận biết mặt số 0–10

Question _hiddenDigit(G g) {
  final d = g.range(1, 9);
  final n = g.range(3, 4);
  final cells = g.shuffled([
    ...List.filled(n, '$d'),
    for (var i = 0; i < 6; i++) '${g.pick([for (var k = 0; k <= 9; k++) if (k != d) k])}',
    for (var i = 0; i < 15 - n; i++) g.pick(['🌳', '🌸', '☁️', '🎈', '🐦', '🎠', '🌼']),
  ]);
  return SelectQuestion(
    prompt: g.t('Tìm tất cả số $d đang trốn trong công viên', 'Find every number $d hiding in the park'),
    cols: 5,
    cells: cells,
    targets: {for (var i = 0; i < cells.length; i++) if (cells[i] == '$d') i},
  );
}

Question _numbersVsLetters(G g) => SortQuestion(
      prompt: g.t('Kéo chữ số vào giỏ Số, chữ cái vào giỏ Chữ', 'Put numbers in the Numbers basket and letters in the Letters basket'),
      groups: [g.t('🔢 Số', '🔢 Numbers'), g.t('🔤 Chữ', '🔤 Letters')],
      items: [g.sample(['0', '1', '2', '5', '8', '6', '3'], 3), g.sample(['O', 'I', 'Z', 'S', 'B', 'G', 'E'], 3)],
    );

Question _sixNine(G g) {
  final (a, b) = g.pick([('6', '9'), ('2', '5'), ('1', '7')]);
  // Distinct tilts so no two cards are identical.
  List<String> turned(String d) => [for (final deg in g.sample([-25, -15, -5, 0, 10, 20, 25], 3)) 'rot:$deg:$d'];
  return SortQuestion(
    prompt: g.t('Kéo số $a vào giỏ $a, số $b vào giỏ $b', 'Put every $a in basket $a and every $b in basket $b'),
    groups: [a, b],
    items: [turned(a), turned(b)],
  );
}

// 7×7 masks: '#' cells hold the target number.
const _masks = [
  ('❤️', ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...', '.......']),
  ('⭐', ['...#...', '..###..', '#######', '.#####.', '..###..', '.##.##.', '.#...#.']),
  ('🏠', ['...#...', '..###..', '.#####.', '#######', '.##.##.', '.##.##.', '.##.##.']),
  ('🌳', ['..###..', '.#####.', '#######', '.#####.', '...#...', '...#...', '..###..']),
  ('🐟', ['.......', '.###..#', '#####.#', '#######', '#####.#', '.###..#', '.......']),
];

Question _colorByNumber(G g) {
  final (pic, mask) = g.pick(_masks);
  final t = g.range(1, 3);
  final others = [for (var k = 1; k <= 4; k++) if (k != t) '$k'];
  final cells = <String>[];
  final targets = <int>{};
  for (var r = 0; r < 7; r++) {
    for (var c = 0; c < 7; c++) {
      if (mask[r][c] == '#') {
        targets.add(cells.length);
        cells.add('$t');
      } else {
        cells.add(g.pick(others));
      }
    }
  }
  return SelectQuestion(
    prompt: g.t('Tô màu tất cả ô số $t để hiện ra hình bí mật', 'Colour every square with $t to find the secret picture'),
    cols: 7,
    cells: cells,
    targets: targets,
    reveal: true,
    explain: g.t('Hình bí mật là $pic', 'The secret picture is $pic'),
  );
}

Question dotsNumbers(G g, {int n = 10, String shape = 'boat', String pic = '⛵', int from = 1}) => TapOrderQuestion(
      prompt: g.t('Chạm các số theo thứ tự từ $from đến ${from + n - 1}', 'Tap the numbers in order from $from to ${from + n - 1}'),
      labels: [for (var i = 0; i < n; i++) '${from + i}'],
      points: shapePoints(shape, n),
      picture: pic,
    );

Question _missingNumber(G g) {
  final s = g.range(0, 4);
  final seq = [for (var i = 0; i < 6; i++) s + i];
  final h = g.range(1, 4);
  return fill(
    g,
    prompt: g.t('Kéo số còn thiếu lên toa tàu', 'Drag the missing number onto the train'),
    stimulus: '🚂',
    before: seq.take(h).join('  '),
    after: seq.skip(h + 1).join('  '),
    correct: '${seq[h]}',
    wrong: numberWrongs(g, seq[h], 2),
  );
}

Question sequenceMaze(G g) {
  const rows = 5, cols = 5, start = 0, goal = 24;
  final path = randomPath(g, rows, cols, start, goal, minLen: 9);
  final seq = ['1', '2', '3', '4', '5'];
  final cells = List.generate(rows * cols, (_) => g.pick(seq));
  for (var k = 1; k < path.length - 1; k++) {
    cells[path[k]] = seq[(k - 1) % 5];
  }
  cells[start] = '🐸';
  cells[goal] = '🌺';
  return PathQuestion(
    prompt: g.t('Đưa ếch về lá sen, đi theo thứ tự 1 → 2 → 3 → 4 → 5 → 1...', 'Lead the frog home, stepping 1 → 2 → 3 → 4 → 5 → 1...'),
    rows: rows,
    cols: cols,
    cells: cells,
    start: start,
    goal: goal,
    rule: PathRule.sequence,
    sequence: seq,
    walker: '🐸',
    goalIcon: '🌺',
  );
}

Question _numberSearch(G g) {
  final d = g.range(1, 9);
  final cells = [for (var i = 0; i < 25; i++) '${g.pick([for (var k = 0; k <= 9; k++) if (k != d) k])}'];
  final pos = g.sample(List.generate(25, (i) => i), 4);
  for (final p in pos) {
    cells[p] = '$d';
  }
  return SelectQuestion(
    prompt: g.t('Khoanh tất cả số $d trong bảng (có 4 số)', 'Circle every $d in the grid (there are 4)'),
    cols: 5,
    cells: cells,
    targets: pos.toSet(),
  );
}

const _digitPics = [('0', '🥚'), ('1', '✏️'), ('2', '🦆'), ('3', '👂'), ('4', '🚩'), ('8', '⛄'), ('9', '🎈')];

Question _digitShapes(G g) => MatchQuestion(
      prompt: g.t('Số này trông giống hình gì? Nối lại nhé', 'What does each number look like? Match them'),
      pairs: g.sample(_digitPics, 4),
    );

Question _mostDigit(G g) {
  final ds = g.sample([for (var k = 1; k <= 9; k++) '$k'], 3);
  final cells = g.shuffled([...List.filled(5, ds[0]), ...List.filled(4, ds[1]), ...List.filled(3, ds[2])]);
  final mat = [for (var r = 0; r < 3; r++) cells.sublist(r * 4, r * 4 + 4).join(',')].join(';');
  return choice(
    g,
    prompt: g.t('Số nào xuất hiện nhiều nhất trong bảng?', 'Which number appears the most?'),
    stimulus: 'mat:$mat',
    correct: ds[0],
    wrong: ds.sublist(1),
    grid: true,
    explain: g.t('Số ${ds[0]} xuất hiện 5 lần.', '${ds[0]} appears 5 times.'),
  );
}

final level04 = LevelDef(
  level: 4,
  name: 'Nhận biết mặt số 0 - 10',
  skill: 'Nhận diện ký hiệu số, thứ tự số',
  color: AppColors.orange,
  shadow: AppColors.orangeDark,
  games: [
    GameDef(code: 'L4_G01', title: 'Truy tìm chữ số ẩn', chapter: chapterObserve, how: 'Tìm hết các số trốn trong tranh', make: _hiddenDigit),
    GameDef(code: 'L4_G02', title: 'Phân loại số và chữ', chapter: chapterObserve, how: 'Kéo số vào giỏ Số, chữ vào giỏ Chữ', make: _numbersVsLetters),
    GameDef(code: 'L4_G03', title: 'Cặp số dễ nhầm', chapter: chapterObserve, how: 'Phân biệt 6 và 9, 2 và 5', make: _sixNine),
    GameDef(code: 'L4_G04', title: 'Tô màu theo số', chapter: chapterPattern, how: 'Tô các ô cùng số để hiện hình', make: _colorByNumber, count: 3),
    GameDef(code: 'L4_G05', title: 'Nối điểm 1 đến 10', chapter: chapterPattern, how: 'Chạm số theo thứ tự để vẽ hình', make: (g) => dotsNumbers(g, shape: g.pick(['boat', 'star']), pic: '✨'), count: 3),
    GameDef(code: 'L4_G06', title: 'Điền số còn thiếu', chapter: chapterPattern, how: 'Kéo số bị thiếu vào toa trống', make: _missingNumber),
    GameDef(code: 'L4_G07', title: 'Mê cung 1-2-3-4-5', chapter: chapterPattern, how: 'Đi theo đúng thứ tự 1 → 5 lặp lại', make: sequenceMaze, count: 3),
    GameDef(code: 'L4_G08', title: 'Ma trận truy tìm số', chapter: chapterObserve, how: 'Khoanh tất cả số được yêu cầu', make: _numberSearch),
    GameDef(code: 'L4_G09', title: 'Số giống hình gì?', chapter: chapterWords, how: 'Nối số với hình liên tưởng', make: _digitShapes),
    GameDef(code: 'L4_G10', title: 'Số xuất hiện nhiều nhất', chapter: chapterObserve, how: 'Chọn số lặp lại nhiều lần nhất', make: _mostDigit),
  ],
);
