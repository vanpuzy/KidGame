import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L2: Quan sát chi tiết & phân loại nhóm

const _diffPool = ['🐱', '🐶', '🌸', '⭐', '🍎', '🚗', '🎈', '🐟', '🌳', '☀️', '🦋', '🍌', '🏠', '⚽', '🐞', '🍄'];

Question _spotDiff(G g) {
  final base = [for (var i = 0; i < 9; i++) g.pick(_diffPool)];
  final changed = g.sample(List.generate(9, (i) => i), 3).toSet();
  final copy = [
    for (var i = 0; i < 9; i++)
      if (changed.contains(i)) g.pick(_diffPool.where((e) => e != base[i]).toList()) else base[i],
  ];
  return SelectQuestion(
    prompt: g.t('Tìm 3 điểm khác nhau ở tranh dưới', 'Find 3 differences in the bottom picture'),
    reference: base,
    cols: 3,
    cells: copy,
    targets: changed,
  );
}

Question mostOften(G g) {
  final c = g.pick(cats);
  final syms = g.sample(c.items, 3);
  final counts = [g.range(5, 6), g.range(2, 3), 1];
  final seq = g.shuffled([for (var i = 0; i < 3; i++) ...List.filled(counts[i], syms[i])]);
  return choice(
    g,
    prompt: g.t('Hình nào có nhiều nhất?', 'Which picture appears the most?'),
    stimulus: seq.join(' '),
    correct: syms[0],
    wrong: syms.sublist(1),
    grid: true,
    explain: g.t('Có ${counts[0]} ${nameOf(g, syms[0])}.', 'There are ${counts[0]} of them.'),
  );
}

// 3×3 pictures; one tile is cut out.
const _scenes = [
  [['☁️', '☀️', '☁️'], ['🌳', '🏠', '🌳'], ['🌷', '🌷', '🌷']],
  [['🚂', '🚃', '🚃'], ['🛤️', '🛤️', '🛤️'], ['🌼', '🌼', '🌼']],
  [['🌙', '⭐', '⭐'], ['🦉', '🌳', '🦉'], ['🍄', '🌿', '🍄']],
  [['☁️', '🐦', '☁️'], ['⛵', '🌊', '⛵'], ['🐟', '🐠', '🐟']],
  [['🍎', '🍎', '🍎'], ['🍌', '🍌', '🍌'], ['🍇', '🍇', '🍇']],
  [['🔴', '🟡', '🔵'], ['🔴', '🟡', '🔵'], ['🔴', '🟡', '🔵']],
];

Question _puzzlePiece(G g) {
  final s = g.pick(_scenes);
  final r = g.range(0, 2), c = g.range(0, 2);
  final correct = s[r][c];
  final all = s.expand((x) => x).toSet()..remove(correct);
  final extra = g.sample(['🚗', '🐱', '🍕', '🎈', '🐘', '⚽'], 3);
  final wrong = g.sample([...all, ...extra], 2);
  final mat = [
    for (var i = 0; i < 3; i++) [for (var j = 0; j < 3; j++) i == r && j == c ? '❓' : s[i][j]].join(','),
  ].join(';');
  return choice(
    g,
    prompt: g.t('Chọn mảnh ghép còn thiếu của bức tranh', 'Pick the missing piece of the picture'),
    stimulus: 'mat:$mat',
    correct: correct,
    wrong: wrong,
    grid: true,
  );
}

Question _overlap(G g) {
  final pool = ['☕', '🍃', '⭐', '🔑', '🐟', '🍎', '☂️', '🎈', '✏️', '🦋', '🌙', '🐱'];
  final picks = g.sample(pool, 5);
  final inside = picks.take(3).toList();
  final cells = g.shuffled(picks);
  return SelectQuestion(
    prompt: g.t('Hình vẽ chồng lên nhau có những gì? Chạm vào các hình đó', 'Which things are in the tangled drawing? Tap them'),
    stimulus: 'ov:${inside.join(',')}',
    cols: 5,
    cells: cells,
    targets: {for (var i = 0; i < cells.length; i++) if (inside.contains(cells[i])) i},
  );
}

const _attrSorts = [
  ('Biết bay', 'Can fly', ['🐦', '🦋', '🐝', '🦅', '🦜', '🦉'], 'Bơi dưới nước', 'Swims', ['🐟', '🐬', '🐙', '🦀', '🐳', '🦈']),
  ('Để ăn', 'To eat', ['🍎', '🍞', '🍌', '🍪', '🥕', '🍕'], 'Để mặc', 'To wear', ['👕', '👖', '👗', '🧥', '🧦', '🧢']),
  ('Sống trên cạn', 'Lives on land', ['🐘', '🦁', '🐶', '🐮', '🐰', '🦒'], 'Sống dưới nước', 'Lives in water', ['🐟', '🐬', '🐙', '🦀', '🐳', '🐠']),
  ('Để học', 'For school', ['✏️', '📏', '📚', '🖍️', '🎒', '✂️'], 'Để chơi', 'For play', ['⚽', '🧸', '🪁', '🎈', '🏀', '🤖']),
];

Question _sortAttr(G g) {
  final (a, aEn, ia, b, bEn, ib) = g.pick(_attrSorts);
  return SortQuestion(
    prompt: g.t('Xếp vào đúng nhóm', 'Sort into the right group'),
    groups: [g.t(a, aEn), g.t(b, bEn)],
    items: [g.sample(ia, 3), g.sample(ib, 3)],
  );
}

Question _oddSubtle(G g) {
  final c = g.pick(cats);
  final o = otherCat(g, c, sameGroupOk: true);
  final pool = cats.where((x) => x != c && x.group == c.group).toList();
  final other = pool.isEmpty ? o : g.pick(pool);
  final odd = g.pick(other.items);
  return choice(
    g,
    prompt: g.t('Hình nào khác loại? Nhìn kỹ nhé!', 'Which one does not belong? Look closely!'),
    correct: odd,
    wrong: g.sample(c.items, 3),
    grid: true,
    explain: g.t('Ba hình kia là ${c.name(g)}.', 'The other three are ${c.name(g)}.'),
  );
}

Question maze(G g, {int rows = 5, int cols = 5}) {
  final start = 0, goal = rows * cols - 1;
  final path = randomPath(g, rows, cols, start, goal, minLen: rows + cols + 1).toSet();
  final hero = g.pick([('🐰', '🥕'), ('🐶', '🦴'), ('🐝', '🌸'), ('🐭', '🧀'), ('🐒', '🍌')]);
  final cells = [
    for (var i = 0; i < rows * cols; i++)
      if (i == start) hero.$1 else if (i == goal) hero.$2 else if (path.contains(i) || g.chance(0.3)) '' else '🌳',
  ];
  return PathQuestion(
    prompt: g.t('Chạm từng ô để đưa ${hero.$1} tới ${hero.$2}. Không đi vào cây nhé!',
        'Tap the squares to lead ${hero.$1} to ${hero.$2}. Do not walk into the trees!'),
    speech: g.t('Bé hãy chạm từng ô để đưa ${nameOf(g, hero.$1)} tới ${nameOf(g, hero.$2)}',
        'Tap the squares to lead the ${nameOf(g, hero.$1)} to the ${nameOf(g, hero.$2)}'),
    rows: rows,
    cols: cols,
    cells: cells,
    start: start,
    goal: goal,
    rule: PathRule.open,
    walker: hero.$1,
    goalIcon: hero.$2,
  );
}

Question _position(G g) {
  final animals = g.sample(['🐦', '🐱', '🐶', '🐭', '🐰', '🦆', '🐸', '🐞'], 4);
  final center = g.pick(['🏠', '📦', '🌳', '🚗']);
  // above, left, right, below
  final mat = '_,${animals[0]},_;${animals[1]},$center,${animals[2]};_,${animals[3]},_';
  const pos = [('Ở TRÊN', 'ABOVE'), ('BÊN TRÁI', 'to the LEFT of'), ('BÊN PHẢI', 'to the RIGHT of'), ('Ở DƯỚI', 'BELOW')];
  final k = g.range(0, 3);
  return choice(
    g,
    prompt: g.t('Con vật nào ${pos[k].$1} ${nameOf(g, center)}?', 'Which animal is ${pos[k].$2} the ${nameOf(g, center)}?'),
    stimulus: 'mat:$mat',
    correct: animals[k],
    wrong: [for (var i = 0; i < 4; i++) if (i != k) animals[i]],
    grid: true,
  );
}

Question _texture(G g) => MatchQuestion(
      prompt: g.t('Nối họa tiết phóng to với con vật', 'Match the close-up pattern to the animal'),
      pairs: [for (final e in g.sample(['🦓', '🦒', '🐯', '🐞', '🐢', '🐆', '🐄'], 4)) ('zoom:$e', e)],
    );

Question _symmetry(G g) {
  final picks = g.sample(['🦋', '❤️', '🌸', '🐞', '🌼', '🏠', '⭐', '🍄'], 3);
  return choice(
    g,
    prompt: g.t('Chọn nửa còn lại để hình cân đối', 'Pick the matching half to complete the picture'),
    stimulus: 'halfL:${picks[0]}',
    correct: 'halfR:${picks[0]}',
    wrong: ['halfR:${picks[1]}', 'halfR:${picks[2]}', 'halfL:${picks[0]}'],
    grid: true,
  );
}

final level02 = LevelDef(
  level: 2,
  name: 'Quan sát chi tiết & phân loại nhóm',
  skill: 'Tìm điểm khác, ghép mảnh, phân nhóm, mê cung',
  color: AppColors.blue,
  shadow: AppColors.blueDark,
  games: [
    GameDef(code: 'L2_G01', title: 'Tìm điểm khác biệt', chapter: chapterObserve, how: 'So sánh 2 tranh và chạm vào điểm khác', make: _spotDiff),
    GameDef(code: 'L2_G02', title: 'Hình xuất hiện nhiều nhất', chapter: chapterObserve, how: 'Chọn loại hình có nhiều nhất', make: mostOften),
    GameDef(code: 'L2_G03', title: 'Ghép mảnh tranh khuyết', chapter: chapterObserve, how: 'Chọn mảnh ghép lấp vào ô trống', make: _puzzlePiece),
    GameDef(code: 'L2_G04', title: 'Tìm hình chồng chéo', chapter: chapterObserve, how: 'Chọn các vật có trong đám hình vẽ đè nhau', make: _overlap),
    GameDef(code: 'L2_G05', title: 'Xếp nhóm theo thuộc tính', chapter: chapterObserve, how: 'Kéo thẻ vào đúng nhóm', make: _sortAttr),
    GameDef(code: 'L2_G06', title: 'Hình khác loại (khó hơn)', chapter: chapterObserve, how: 'Loại 1 hình khác nhóm dù trông gần giống', make: _oddSubtle),
    GameDef(code: 'L2_G07', title: 'Mê cung', chapter: chapterLogic, how: 'Chạm từng ô để dẫn bạn nhỏ tới đích', make: (g) => maze(g, rows: 4, cols: 4), count: 3),
    GameDef(code: 'L2_G08', title: 'Trên - dưới - trái - phải', chapter: chapterLogic, how: 'Chọn vật theo vị trí được mô tả', make: _position),
    GameDef(code: 'L2_G09', title: 'Họa tiết da lông động vật', chapter: chapterObserve, how: 'Nối họa tiết phóng to với con vật', make: _texture),
    GameDef(code: 'L2_G10', title: 'Ghép hình đối xứng', chapter: chapterObserve, how: 'Chọn nửa còn lại của hình', make: _symmetry),
  ],
);
