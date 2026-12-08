import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';
import '../maze.dart';

// L9: Tư duy logic, suy luận & đố mẹo

Question _pictureTrueFalse(G g) {
  final e = g.pick(['🦆', '🐟', '🐱', '🍎', '🎈', '🐞']);
  final n = g.range(2, 6);
  final said = g.chance(0.5) ? n : n + g.pick([-1, 1]);
  return trueFalseQ(
    g,
    prompt: g.t('Nhìn tranh: “Có $said ${nameOf(g, e)}.” Đúng hay sai?', 'Look: “There are $said ${nameOf(g, e)}.” True or false?'),
    stimulus: rep(e, n, sep: ' '),
    answer: said == n,
    explain: g.t('Trong tranh có $n ${nameOf(g, e)}.', 'There are $n in the picture.'),
  );
}

const _stories = [
  (['🥚 Quả trứng', '🐣 Trứng nứt', '🐥 Gà con', '🐓 Gà trống'], ['🥚 Egg', '🐣 Hatching', '🐥 Chick', '🐓 Rooster']),
  (['🌱 Gieo hạt', '💧 Tưới nước', '🌿 Nảy mầm', '🌻 Ra hoa'], ['🌱 Plant a seed', '💧 Water it', '🌿 It sprouts', '🌻 It blooms']),
  (['🥚 Trứng', '🐛 Sâu', '🫘 Kén', '🦋 Bướm'], ['🥚 Egg', '🐛 Caterpillar', '🫘 Cocoon', '🦋 Butterfly']),
  (['⏰ Thức dậy', '🪥 Đánh răng', '🍞 Ăn sáng', '🏫 Đi học'], ['⏰ Wake up', '🪥 Brush teeth', '🍞 Eat breakfast', '🏫 Go to school']),
  (['👶 Em bé', '🧒 Trẻ em', '🧑 Người lớn', '👴 Người già'], ['👶 Baby', '🧒 Child', '🧑 Adult', '👴 Old man']),
  (['🧼 Làm ướt tay', '🫧 Xoa xà phòng', '🚿 Rửa sạch', '🧻 Lau khô'], ['🧼 Wet hands', '🫧 Add soap', '🚿 Rinse', '🧻 Dry']),
];

Question _timeline(G g) {
  final (vi, en) = g.pick(_stories);
  return ArrangeQuestion(
    prompt: g.t('Sắp xếp các bức tranh theo đúng thứ tự', 'Put the pictures in the right order'),
    answer: g.en ? en : vi,
    separator: ' → ',
  );
}

Question compareThree(G g, {bool weight = false}) {
  final p = g.sample(names(g), 3); // p0 > p1 > p2
  final traits = weight
      ? [(g.t('nặng hơn', 'is heavier than'), g.t('nặng nhất', 'heaviest'), g.t('nhẹ nhất', 'lightest'))]
      : [
          (g.t('cao hơn', 'is taller than'), g.t('cao nhất', 'tallest'), g.t('thấp nhất', 'shortest')),
          (g.t('chạy nhanh hơn', 'runs faster than'), g.t('chạy nhanh nhất', 'fastest'), g.t('chạy chậm nhất', 'slowest')),
        ];
  final (more, most, least) = g.pick(traits);
  final s1 = '${p[0]} $more ${p[1]}.', s2 = '${p[1]} $more ${p[2]}.';
  final askMost = g.chance(0.5);
  return choice(
    g,
    prompt: '${g.chance(0.5) ? '$s1 $s2' : '$s2 $s1'}\n${g.t('Ai ${askMost ? most : least}?', 'Who is the ${askMost ? most : least}?')}',
    correct: askMost ? p[0] : p[2],
    wrong: askMost ? [p[1], p[2]] : [p[0], p[1]],
    explain: '${p[0]} → ${p[1]} → ${p[2]}',
  );
}

Question _balance(G g) {
  final a = g.sample(['🐘', '🐻', '🐶', '🐱', '🐰', '🐭'], 3);
  // Keep the real order: list above goes heavy → light, so sort picks by that.
  const order = ['🐘', '🐻', '🐶', '🐱', '🐰', '🐭'];
  a.sort((x, y) => order.indexOf(x) - order.indexOf(y));
  final heavy = g.chance(0.5);
  return choice(
    g,
    prompt: heavy
        ? g.t('Nhìn 2 cái cân. Con nào nặng nhất?', 'Look at the scales. Which animal is the heaviest?')
        : g.t('Nhìn 2 cái cân. Con nào nhẹ nhất?', 'Look at the scales. Which animal is the lightest?'),
    stimulus: 'scale:${a[0]}:${a[1]}:-1||scale:${a[1]}:${a[2]}:-1',
    correct: heavy ? a[0] : a[2],
    wrong: heavy ? [a[1], a[2]] : [a[0], a[1]],
    grid: true,
    explain: g.t('Bên nặng hơn thì chìm xuống.', 'The heavier side goes down.'),
  );
}

const _tricks = [
  ('rot:180:🥤', 'Đổ nước vào chiếc cốc úp ngược này có đựng được không?', 'Can this upside-down cup hold water?', 'Không', 'No', ['Được'], ['Yes'], 'Cốc úp ngược thì nước chảy hết ra ngoài.', 'Water runs out of an upside-down cup.'),
  ('🐓', 'Gà trống đẻ trứng trên mái nhà, quả trứng lăn về bên nào?', 'A rooster lays an egg on a roof. Which way does it roll?', 'Gà trống không đẻ trứng', 'Roosters do not lay eggs', ['Bên trái', 'Bên phải'], ['Left', 'Right'], 'Chỉ gà mái mới đẻ trứng!', 'Only hens lay eggs!'),
  ('🕯️🕯️🕯️', 'Có 3 cây nến đang cháy, bé thổi tắt 1 cây. Cuối cùng còn mấy cây nến?', 'Three candles are burning. You blow one out. How many candles are left?', '3', '3', ['2', '1'], ['2', '1'], 'Thổi tắt nhưng cây nến vẫn còn đó.', 'The candle is still there!'),
  ('🍬 🍬 🍬\n🍬🍬🍬🍬', 'Hàng nào có nhiều kẹo hơn?', 'Which row has more candy?', 'Hàng dưới', 'Bottom row', ['Hàng trên', 'Bằng nhau'], ['Top row', 'Same'], 'Hàng trên dàn rộng nhưng chỉ có 3 cái.', 'The top row is spread out but has only 3.'),
  ('🧺🍎🍎🍎🍎🍎', 'Trong giỏ có 5 quả táo. Bé lấy ra 2 quả. Bé đang cầm mấy quả?', 'There are 5 apples. You take 2. How many do you have?', '2', '2', ['3', '5'], ['3', '5'], 'Bé lấy 2 quả nên bé cầm 2 quả!', 'You took 2, so you have 2!'),
];

Question _trick(G g) {
  final t = g.pick(_tricks);
  return choice(g, prompt: g.t(t.$2, t.$3), stimulus: t.$1, correct: g.t(t.$4, t.$5), wrong: g.en ? t.$7 : t.$6, explain: g.t(t.$8, t.$9));
}

const _lifeRiddles = [
  ('Cái gì càng lau càng ướt?', 'What gets wetter the more it dries?', '🧽 Khăn lau', '🧽 A towel', ['☂️ Cái ô', '👟 Đôi giày'], ['☂️ Umbrella', '👟 Shoes']),
  ('Cái gì càng lấy đi nhiều càng to ra?', 'What gets bigger the more you take away?', '🕳️ Cái hố', '🕳️ A hole', ['🎈 Bóng bay', '🍰 Cái bánh'], ['🎈 Balloon', '🍰 Cake']),
  ('Cái gì có mặt, có kim mà không có mắt?', 'What has a face and hands but no eyes?', '⏰ Đồng hồ', '⏰ A clock', ['🪞 Cái gương', '🧸 Gấu bông'], ['🪞 Mirror', '🧸 Teddy']),
  ('Cái gì có răng mà không cắn?', 'What has teeth but never bites?', '🪮 Cái lược', '🪮 A comb', ['🐶 Con chó', '🦈 Cá mập'], ['🐶 Dog', '🦈 Shark']),
  ('Cái gì đi khắp nơi mà vẫn đứng yên một chỗ?', 'What goes all around town but never moves?', '🛣️ Con đường', '🛣️ A road', ['🚗 Ô tô', '🚲 Xe đạp'], ['🚗 Car', '🚲 Bike']),
];

Question _lifeRiddle(G g) {
  final r = g.pick(_lifeRiddles);
  return choice(g, prompt: g.t(r.$1, r.$2), correct: g.t(r.$3, r.$4), wrong: g.en ? r.$6 : r.$5);
}

Question sudoku(G g, {int n = 3, List<String>? symbols}) {
  final syms = symbols ?? g.sample(['🍎', '🍊', '🍇', '🍌', '🍓'], n);
  final sq = latinSquare(g, n);
  final blanks = g.sample(List.generate(n * n, (i) => i), n == 3 ? 4 : 6).toSet();
  return GridFillQuestion(
    prompt: g.t('Điền vào ô trống sao cho mỗi hàng và mỗi cột không có hình trùng nhau',
        'Fill the empty boxes so no row or column has the same thing twice'),
    n: n,
    symbols: syms,
    given: [for (var i = 0; i < n * n; i++) blanks.contains(i) ? null : syms[sq[i ~/ n][i % n]]],
  );
}

Question _cubes(G g) {
  final rows = g.range(1, 2), cols = g.range(2, 3);
  final h = [for (var i = 0; i < rows * cols; i++) g.range(1, 3)];
  final total = h.reduce((a, b) => a + b);
  final spec = [for (var r = 0; r < rows; r++) h.sublist(r * cols, r * cols + cols).join(',')].join(';');
  return choice(
    g,
    prompt: g.t('Tháp có tất cả bao nhiêu khối? Nhớ đếm cả khối bị che ở dưới nhé!', 'How many blocks in total? Count the hidden ones underneath too!'),
    stimulus: 'cubes:$spec',
    correct: '$total',
    wrong: numberWrongs(g, total, 3, min: 1),
    grid: true,
  );
}

Question _robot(G g) {
  const n = 4;
  final start = (g.range(0, 3), g.range(0, 3));
  final moves = <String>[];
  var (r, c) = start;
  const dirs = {'⬆️': (-1, 0), '⬇️': (1, 0), '⬅️': (0, -1), '➡️': (0, 1)};
  final steps = g.range(2, 4);
  while (moves.length < steps) {
    final d = g.pick(dirs.keys.toList());
    final (dr, dc) = dirs[d]!;
    if (r + dr < 0 || r + dr >= n || c + dc < 0 || c + dc >= n) continue;
    r += dr;
    c += dc;
    moves.add(d);
  }
  if ((r, c) == start) return _robot(g);
  final items = g.sample(['🍎', '⭐', '🎈', '🍪', '🔑', '🎁', '⚽', '🧸'], 4);
  final cellsUsed = <(int, int)>{start, (r, c)};
  final placed = <String, (int, int)>{items[0]: (r, c)};
  for (final it in items.skip(1)) {
    while (true) {
      final p = (g.range(0, 3), g.range(0, 3));
      if (cellsUsed.add(p)) {
        placed[it] = p;
        break;
      }
    }
  }
  final spec = placed.entries.map((e) => '${e.key}@${e.value.$1},${e.value.$2}').join(';');
  return choice(
    g,
    prompt: g.t('Rô-bốt 🤖 đi theo các mũi tên: ${moves.join(' ')}. Rô-bốt dừng ở ô có gì?',
        'The robot 🤖 follows the arrows: ${moves.join(' ')}. Where does it stop?'),
    speech: g.t('Rô-bốt đi theo các mũi tên. Rô-bốt dừng ở ô có gì?', 'The robot follows the arrows. Where does it stop?'),
    stimulus: 'map:$n:${start.$1},${start.$2}:$spec',
    correct: items[0],
    wrong: items.skip(1).toList(),
    grid: true,
  );
}

Question _elimination(G g) {
  final p = g.sample(names(g), 3);
  final things = g.sample([
    ('🔴', g.t('mũ đỏ', 'a red hat')),
    ('🔵', g.t('mũ xanh', 'a blue hat')),
    ('🟡', g.t('mũ vàng', 'a yellow hat')),
    ('🟢', g.t('mũ xanh lá', 'a green hat')),
  ], 3);
  // p[i] has things[i]
  return choice(
    g,
    prompt: g.t(
      'Ba bạn ${p.join(', ')} đội ${things.map((t) => t.$2).join(', ')}.\n${p[0]} đội ${things[0].$2}. ${p[1]} không đội ${things[2].$2}.\nAi đội ${things[2].$2}?',
      '${p.join(', ')} wear ${things.map((t) => t.$2).join(', ')}.\n${p[0]} wears ${things[0].$2}. ${p[1]} does not wear ${things[2].$2}.\nWho wears ${things[2].$2}?',
    ),
    correct: p[2],
    wrong: [p[0], p[1]],
    explain: g.t('${p[0]} đội ${things[0].$2}, nên ${p[1]} đội ${things[1].$2}, còn ${p[2]} đội ${things[2].$2}.',
        '${p[0]} has ${things[0].$2}, so ${p[1]} has ${things[1].$2} and ${p[2]} has ${things[2].$2}.'),
  );
}

final level09 = LevelDef(
  level: 9,
  name: 'Tư duy logic, suy luận & đố mẹo',
  skill: 'Đúng/sai, trình tự, bắc cầu, sudoku, lập trình mũi tên',
  color: AppColors.purple,
  shadow: AppColors.purpleDark,
  games: [
    GameDef(code: 'L9_G01', title: 'Nhìn tranh chọn Đúng/Sai', chapter: chapterLogic, how: 'Xem tranh rồi chọn Đúng hoặc Sai', make: _pictureTrueFalse),
    GameDef(code: 'L9_G02', title: 'Sắp xếp trình tự', chapter: chapterLogic, how: 'Xếp 4 tranh theo thứ tự thời gian', make: _timeline),
    GameDef(code: 'L9_G03', title: 'Ai cao nhất?', chapter: chapterLogic, how: 'Suy luận từ 2 gợi ý so sánh', make: compareThree),
    GameDef(code: 'L9_G04', title: 'Cán cân: ai nặng nhất?', chapter: chapterLogic, how: 'Nhìn 2 cái cân để suy ra', make: _balance),
    GameDef(code: 'L9_G05', title: 'Đố mẹo quan sát', chapter: chapterLogic, how: 'Nhìn kỹ, đừng để bị lừa!', make: _trick),
    GameDef(code: 'L9_G06', title: 'Đố mẹo đời sống', chapter: chapterLogic, how: 'Suy nghĩ thật kỹ rồi chọn', make: _lifeRiddle),
    GameDef(code: 'L9_G07', title: 'Sudoku hình 3×3', chapter: chapterLogic, how: 'Mỗi hàng, mỗi cột không trùng nhau', make: sudoku, count: 3),
    GameDef(code: 'L9_G08', title: 'Đếm khối lập phương', chapter: chapterLogic, how: 'Đếm cả khối bị che khuất', make: _cubes),
    GameDef(code: 'L9_G09', title: 'Mật mã mũi tên', chapter: chapterLogic, how: 'Đi theo mũi tên tìm ô đích', make: _robot),
    GameDef(code: 'L9_G10', title: 'Suy luận loại trừ', chapter: chapterLogic, how: 'Đọc gợi ý để tìm ra chủ nhân', make: _elimination),
    GameDef(code: 'L9_G11', title: 'Sắp xếp theo mẫu', chapter: chapterLogic, how: 'Xếp các hình đúng thứ tự như mẫu', make: _timeline),
    GameDef(code: 'L9_G12', title: 'Sudoku hình 4×4', chapter: chapterLogic, how: 'Mỗi hàng, mỗi cột có đủ 4 hình khác nhau', make: (g) => sudoku(g, n: 4), count: 2),
    GameDef(code: 'L9_G13', title: 'Ghép tranh 4 mảnh', chapter: chapterLogic, how: 'Xếp 4 mảnh theo thứ tự thành bức tranh', make: _timeline),
    GameDef(
      code: 'L9_G14',
      title: 'Mê cung lớn',
      chapter: chapterLogic,
      how: 'Mê cung 5×5 tới 8×8, đưa 2–3 bạn về đích mà không cắt đường nhau',
      make: (g) => mazeFor(g, minSize: 5, maxSize: 8, multi: 0.45),
      lesson: (g) => [
        corridorMaze(g, 5, 5),
        corridorMaze(g, 6, 6),
        multiMaze(g, 5, 2),
        corridorMaze(g, 7, 7),
        multiMaze(g, 6, 3),
        corridorMaze(g, 8, 8),
      ],
      count: 6,
    ),
  ],
);
