import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L6: Đếm tương ứng 1–1 & so sánh lượng (1–10)

const countables = ['🍎', '🐟', '⭐', '🎈', '🐥', '🌸', '🚗', '🦋', '🍓', '🐞', '🍪', '🧁'];

Question _countMatch(G g) {
  final e = g.pick(countables);
  final ns = g.sample(List.generate(10, (i) => i + 1), 4);
  return MatchQuestion(
    prompt: g.t('Đếm số hình rồi nối với số đúng', 'Count the pictures and match the number'),
    pairs: [for (final n in ns) (rows5(e, n), '$n')],
  );
}

Question _iSpy(G g) {
  final two = g.sample(countables, 3);
  final n = g.range(2, 9);
  final items = g.shuffled([
    ...List.filled(n, two[0]),
    ...List.filled(g.range(2, 5), two[1]),
    ...List.filled(g.range(1, 4), two[2]),
  ]);
  return choice(
    g,
    prompt: g.t('Có bao nhiêu ${nameOf(g, two[0])} ${two[0]}?', 'How many ${nameOf(g, two[0])} ${two[0]} can you see?'),
    stimulus: items.join(' '),
    correct: '$n',
    wrong: numberWrongs(g, n, 3, min: 1),
    grid: true,
  );
}

Question _subitize(G g) {
  final n = g.range(1, 6);
  return choice(
    g,
    prompt: g.t('Nhìn nhanh! Có mấy chấm?', 'Quick look! How many dots?'),
    stimulus: 'flash~dice:$n',
    correct: '$n',
    wrong: numberWrongs(g, n, 3, min: 1),
    grid: true,
  );
}

String sign(int a, int b) => a > b ? '>' : (a < b ? '<' : '=');

String signWord(G g, int a, int b) =>
    a > b ? g.t('lớn hơn', 'is greater than') : (a < b ? g.t('bé hơn', 'is less than') : g.t('bằng', 'equals'));

Question _groupSigns(G g) {
  final e = g.pick(countables);
  final a = g.range(1, 9);
  final b = g.chance(0.2) ? a : g.range(1, 9);
  return fill(
    g,
    prompt: g.t('Đếm 2 bên rồi kéo dấu >, < hoặc = vào giữa', 'Count both sides, then drag >, < or = into the middle'),
    before: rep(e, a),
    after: rep(e, b),
    correct: sign(a, b),
    wrong: ['>', '<', '='].where((s) => s != sign(a, b)).toList(),
    explain: '$a ${signWord(g, a, b)} $b',
  );
}

Question _crocodile(G g) {
  final a = g.range(1, 10);
  var b = g.range(1, 10);
  if (b == a) b = a == 10 ? 9 : a + 1;
  return fill(
    g,
    prompt: g.t('Cá sấu 🐊 luôn há miệng về phía số lớn hơn. Kéo dấu đúng vào giữa', 'The crocodile 🐊 always opens its mouth to the bigger number. Drag the right sign'),
    stimulus: '🐊',
    before: '$a',
    after: '$b',
    correct: sign(a, b),
    wrong: [sign(a, b) == '>' ? '<' : '>'],
    explain: '$a ${signWord(g, a, b)} $b',
  );
}

Question _makeEqual(G g) {
  final e = g.pick(['🎩', '🧁', '🎈', '🍎', '⭐', '🐟']);
  final a = g.range(3, 8);
  var b = g.range(1, 9);
  if (b == a) b = a - 2;
  return CounterQuestion(
    prompt: g.t('Thêm hoặc bớt ở hàng dưới để 2 hàng bằng nhau', 'Add or take away on the bottom row so both rows are equal'),
    item: e,
    plates: [
      Plate(label: g.t('Hàng trên', 'Top row'), start: a, target: a, editable: false),
      Plate(label: g.t('Hàng dưới', 'Bottom row'), start: b, target: a),
    ],
  );
}

Question _takeN(G g) {
  final n = g.range(2, 9);
  final e = g.pick(['🍪', '🍓', '🍬', '🥕', '🍩']);
  return CounterQuestion(
    prompt: g.t('Đĩa ghi số $n. Bé hãy đặt đúng $n ${nameOf(g, e)} lên đĩa', 'The plate says $n. Put exactly $n ${nameOf(g, e)} on it'),
    item: e,
    plates: [Plate(label: '🍽️ $n', target: n)],
  );
}

Question _tenFrame(G g) {
  final n = g.range(1, 10);
  final hands = g.chance(0.5);
  return choice(
    g,
    prompt: hands
        ? g.t('Bạn nhỏ giơ mấy ngón tay?', 'How many fingers are up?')
        : g.t('Khung 10 ô có mấy chấm?', 'How many dots are in the ten-frame?'),
    stimulus: hands ? 'hands:$n' : 'tf:$n',
    correct: '$n',
    wrong: numberWrongs(g, n, 3, min: 1),
    grid: true,
  );
}

Question _overlapShapes(G g) {
  final kind = g.pick(['tri', 'circle', 'square']);
  final n = g.range(2, 5);
  final name = switch (kind) {
    'tri' => g.t('hình tam giác', 'triangles'),
    'circle' => g.t('hình tròn', 'circles'),
    _ => g.t('hình vuông', 'squares'),
  };
  return choice(
    g,
    prompt: g.t('Có bao nhiêu $name chồng lên nhau?', 'How many $name are overlapping?'),
    stimulus: 'shapes:$kind:$n:${g.range(0, 99)}',
    correct: '$n',
    wrong: numberWrongs(g, n, 3, min: 1),
    grid: true,
  );
}

Question orderNumbers(G g, {int max = 10, int count = 4, bool? ascending}) {
  final nums = g.sample(List.generate(max, (i) => i + 1), count);
  final asc = ascending ?? g.chance(0.5);
  nums.sort((a, b) => asc ? a - b : b - a);
  return ArrangeQuestion(
    prompt: asc ? g.t('Xếp các số từ bé đến lớn', 'Put the numbers in order from smallest to biggest')
        : g.t('Xếp các số từ lớn đến bé', 'Put the numbers in order from biggest to smallest'),
    answer: nums.map((e) => '$e').toList(),
    separator: ' → ',
  );
}

final level06 = LevelDef(
  level: 6,
  name: 'Đếm 1–1 & so sánh lượng (1 - 10)',
  skill: 'Đếm, so sánh, điền dấu >, <, = trong phạm vi 10',
  color: AppColors.teal,
  shadow: AppColors.tealDark,
  games: [
    GameDef(code: 'L6_G01', title: 'Đếm & nối với số', chapter: chapterNumbers, how: 'Đếm hình rồi nối với số', make: _countMatch),
    GameDef(code: 'L6_G02', title: 'Đếm trong tranh', chapter: chapterNumbers, how: 'Đếm từng loại trong tranh', make: _iSpy),
    GameDef(code: 'L6_G03', title: 'Nhìn nhanh đoán số', chapter: chapterNumbers, how: 'Nhìn thoáng chấm tròn rồi chọn số', make: _subitize),
    GameDef(code: 'L6_G04', title: 'Điền dấu >, <, =', chapter: chapterNumbers, how: 'Đếm 2 nhóm và kéo dấu vào giữa', make: _groupSigns),
    GameDef(code: 'L6_G05', title: 'Cá sấu ăn số lớn', chapter: chapterNumbers, how: 'Miệng cá sấu há về số lớn hơn', make: _crocodile),
    GameDef(code: 'L6_G06', title: 'Thêm bớt cho bằng nhau', chapter: chapterNumbers, how: 'Thêm/bớt để 2 hàng bằng nhau', make: _makeEqual, count: 3),
    GameDef(code: 'L6_G07', title: 'Lấy đủ số lượng', chapter: chapterNumbers, how: 'Đặt đúng số bánh lên đĩa', make: _takeN, count: 4),
    GameDef(code: 'L6_G08', title: 'Ngón tay & khung 10 ô', chapter: chapterNumbers, how: 'Đếm ngón tay hoặc chấm trong khung 10 ô', make: _tenFrame),
    GameDef(code: 'L6_G09', title: 'Đếm hình chồng nhau', chapter: chapterObserve, how: 'Đếm các hình vẽ đè lên nhau', make: _overlapShapes),
    GameDef(code: 'L6_G10', title: 'Xếp số từ bé đến lớn', chapter: chapterNumbers, how: 'Kéo thẻ số theo thứ tự', make: (g) => orderNumbers(g, ascending: true)),
  ],
);
