import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L1: Nhận diện trực quan cơ bản (chưa biết chữ, chưa biết số)

const _sounds = [
  ('🐶', 'gâu gâu', 'woof woof'),
  ('🐱', 'meo meo', 'meow meow'),
  ('🐔', 'cục ta cục tác', 'cluck cluck'),
  ('🦆', 'quạc quạc', 'quack quack'),
  ('🐮', 'ùm bò', 'moo'),
  ('🐷', 'ủn ỉn', 'oink oink'),
  ('🐑', 'be be', 'baa baa'),
  ('🐓', 'ò ó o', 'cock-a-doodle-doo'),
  ('🐸', 'ộp ộp', 'ribbit'),
];

Question _animalSound(G g) {
  final picks = g.sample(_sounds, 4);
  final (e, vi, en) = picks.first;
  final bySound = g.chance(0.5);
  return choice(
    g,
    prompt: bySound
        ? g.t('Con vật nào kêu “$vi”?', 'Which animal says “$en”?')
        : g.t('Bé hãy tìm ${nameOf(g, e)}', 'Find the ${nameOf(g, e)}'),
    correct: e,
    wrong: picks.skip(1).map((p) => p.$1).toList(),
    grid: true,
    explain: g.t('${capitalize(nameOf(g, e))} kêu “$vi”.', 'The ${nameOf(g, e)} says “$en”.'),
  );
}

const _colors = [
  ('🔴', 'Đỏ', 'Red', ['🍎', '🍓', '🍒', '🌹', '🚒', '🍅', '🎈']),
  ('🟡', 'Vàng', 'Yellow', ['🍌', '🌻', '🌼', '⭐', '🐥', '🧀', '🍋']),
  ('🟢', 'Xanh lá', 'Green', ['🥦', '🥒', '🍃', '🐸', '🥬', '🐢', '🍐']),
  ('🔵', 'Xanh dương', 'Blue', ['💙', '📘', '🐳', '💧', '🟦', '🧢']),
];

Question _colorBins(G g) {
  final two = g.sample(_colors, 2);
  return SortQuestion(
    prompt: g.t('Kéo đồ vật vào giỏ cùng màu', 'Drag each thing into the basket of the same colour'),
    groups: [for (final c in two) '${c.$1} ${g.t(c.$2, c.$3)}'],
    items: [for (final c in two) g.sample(c.$4, 3)],
  );
}

const _shapeItems = ['🐘', '🐍', '⚽', '🦒', '🐢', '🦋', '🚗', '🌳', '✈️', '🐌', '🎸', '🔑', '☂️', '🐟', '⭐', '🏠'];

Question _shadows(G g) => MatchQuestion(
      prompt: g.t('Nối mỗi hình với cái bóng của nó', 'Match each picture with its shadow'),
      pairs: [for (final e in g.sample(_shapeItems, 4)) (e, 'sil:$e')],
    );

Question _halves(G g) {
  final picks = g.sample(['🍉', '🚗', '🐟', '🏠', '🍎', '🐢', '🚌', '⚽', '🍕', '🎈'], 4);
  return choice(
    g,
    prompt: g.t('Chọn nửa còn lại của hình', 'Pick the other half of the picture'),
    stimulus: 'halfL:${picks.first}',
    correct: 'halfR:${picks.first}',
    wrong: [for (final e in picks.skip(1)) 'halfR:$e'],
    grid: true,
    explain: g.t('Đó là ${nameOf(g, picks.first)}.', 'It is the ${nameOf(g, picks.first)}.'),
  );
}

const _round = ['⚽', '🍊', '🌕', '⏰', '🍪', '🍩', '🎯', '🪙', '🏀', '🌍'];
const _triangle = ['🍕', '📐', '🔺', '⛺', '🎄', '⚠️'];
const _notRound = ['📏', '📚', '🪜', '🍌', '🧱', '✏️', '📺', '🚪', '📦', '🔑'];

Question _shapes(G g) {
  final tri = g.chance(0.35);
  final good = g.sample(tri ? _triangle : _round, 3);
  final bad = g.sample([..._notRound, if (tri) ..._round.take(4) else ..._triangle.take(3)], 3);
  final cells = g.shuffled([...good, ...bad]);
  return SelectQuestion(
    prompt: tri
        ? g.t('Chạm vào tất cả đồ vật có hình tam giác 🔺', 'Tap everything shaped like a triangle 🔺')
        : g.t('Chạm vào tất cả đồ vật có hình tròn ⚪', 'Tap everything that is round ⚪'),
    cols: 3,
    cells: cells,
    targets: {for (var i = 0; i < cells.length; i++) if (good.contains(cells[i])) i},
  );
}

Question _bigSmall(G g) {
  final e = g.pick(['⚽', '🎈', '🍎', '🐘', '⭐', '🧸', '🌳', '🐟']);
  final scales = g.shuffled(['0.5', '0.8', '1.25']);
  final big = g.chance(0.5);
  return choice(
    g,
    prompt: big
        ? g.t('Chọn ${nameOf(g, e)} to nhất', 'Pick the biggest ${nameOf(g, e)}')
        : g.t('Chọn ${nameOf(g, e)} nhỏ nhất', 'Pick the smallest ${nameOf(g, e)}'),
    correct: 'sz:${big ? '1.25' : '0.5'}:$e',
    wrong: [for (final s in scales) if (s != (big ? '1.25' : '0.5')) 'sz:$s:$e'],
    grid: true,
  );
}

Question _tallLong(G g) {
  final tall = g.chance(0.5);
  final e = tall ? g.pick(['🦒', '🌳', '🏠', '🕯️', '🦩']) : g.pick(['🐍', '🚂', '✏️', '🥖', '🐛']);
  final more = g.chance(0.5);
  final a = tall ? 'st:1:1.5:$e' : 'st:1.6:1:$e';
  final b = tall ? 'st:1:0.75:$e' : 'st:0.8:1:$e';
  final adj = tall ? (more ? g.t('cao hơn', 'taller') : g.t('thấp hơn', 'shorter')) : (more ? g.t('dài hơn', 'longer') : g.t('ngắn hơn', 'shorter'));
  return choice(
    g,
    prompt: g.t('Hình nào $adj?', 'Which one is $adj?'),
    correct: more ? a : b,
    wrong: [more ? b : a],
    grid: true,
  );
}

Question oddOneOutEasy(G g) {
  final c = g.pick(cats);
  final o = otherCat(g, c);
  final odd = g.pick(o.items);
  return choice(
    g,
    prompt: g.t('Hình nào khác loại?', 'Which one does not belong?'),
    correct: odd,
    wrong: g.sample(c.items, 3),
    grid: true,
    explain: g.t('${capitalize(nameOf(g, odd))} không thuộc nhóm ${c.name(g)}.',
        'The ${nameOf(g, odd)} is not one of the ${c.name(g)}.'),
  );
}

const _goTogether = [
  ('🪥', '🧴'), ('🔒', '🔑'), ('🧦', '👟'), ('✏️', '📘'), ('☂️', '🌧️'),
  ('🍳', '🥚'), ('🥄', '🍲'), ('🍼', '👶'), ('🐶', '🦴'), ('🐝', '🍯'), ('🎨', '🖍️'),
];

Question _goTogetherMatch(G g) => MatchQuestion(
      prompt: g.t('Nối những đồ vật đi cùng nhau', 'Match the things that go together'),
      pairs: g.sample(_goTogether, 4),
    );

const _room = ['🛏️', '🪑', '🚪', '📺', '💡', '🧺', '📚', '🕯️', '🖼️', '🪴', '🧦', '⏰'];
const _hidden = ['🎩', '⚽', '🧸', '🎈', '🔑', '🍪', '🦆', '🎁'];

Question _hiddenObjects(G g) {
  final targets = g.sample(_hidden, 3);
  final cells = <String>[
    for (var i = 0; i < 17; i++) g.pick(_room),
    ...targets,
  ];
  final shuffled = g.shuffled(cells);
  final tokens = [
    for (final c in shuffled) 'rot:${g.range(-35, 35)}:$c',
  ];
  return SelectQuestion(
    prompt: g.t('Tìm ${targets.join(' ')} đang trốn trong phòng', 'Find ${targets.join(' ')} hiding in the room'),
    speech: g.t('Bé hãy tìm ${targets.map((e) => nameOf(g, e)).join(', ')} đang trốn trong phòng',
        'Find the ${targets.map((e) => nameOf(g, e)).join(', the ')} hiding in the room'),
    stimulus: targets.join('  '),
    cols: 5,
    cells: tokens,
    targets: {for (var i = 0; i < shuffled.length; i++) if (targets.contains(shuffled[i])) i},
  );
}

final level01 = LevelDef(
  level: 1,
  name: 'Nhận diện trực quan cơ bản',
  skill: 'Quan sát màu sắc, đường nét, nhận diện sự vật quen thuộc',
  color: AppColors.green,
  shadow: AppColors.greenDark,
  games: [
    GameDef(code: 'L1_G01', title: 'Tìm con vật theo tiếng kêu', chapter: chapterObserve, how: 'Nghe tiếng kêu hoặc tên rồi chạm đúng con vật', make: _animalSound),
    GameDef(code: 'L1_G02', title: 'Ghép màu tương ứng', chapter: chapterObserve, how: 'Kéo đồ vật vào giỏ cùng màu', make: _colorBins),
    GameDef(code: 'L1_G03', title: 'Tìm bóng', chapter: chapterObserve, how: 'Nối hình màu với bóng đen tương ứng', make: _shadows),
    GameDef(code: 'L1_G04', title: 'Ghép nửa hình', chapter: chapterObserve, how: 'Chọn nửa còn lại cho hình', make: _halves),
    GameDef(code: 'L1_G05', title: 'Nhận diện hình khối', chapter: chapterObserve, how: 'Chạm các đồ vật có hình giống hình mẫu', make: _shapes),
    GameDef(code: 'L1_G06', title: 'So sánh to - nhỏ', chapter: chapterNumbers, how: 'Chọn vật to nhất hoặc nhỏ nhất', make: _bigSmall),
    GameDef(code: 'L1_G07', title: 'So sánh dài - ngắn, cao - thấp', chapter: chapterNumbers, how: 'Chọn hình cao hơn, dài hơn...', make: _tallLong),
    GameDef(code: 'L1_G08', title: 'Tìm vật khác loại', chapter: chapterObserve, how: 'Chọn 1 hình khác biệt trong 4 hình', make: oddOneOutEasy),
    GameDef(code: 'L1_G09', title: 'Ghép đôi đồ dùng', chapter: chapterLogic, how: 'Nối 2 vật hay đi cùng nhau', make: _goTogetherMatch),
    GameDef(code: 'L1_G10', title: 'Tìm đồ vật bị giấu', chapter: chapterObserve, how: 'Tìm 3 đồ vật trốn trong phòng', make: _hiddenObjects),
    GameDef(code: 'L1_G11', title: 'Soi đèn pin đoán hình', chapter: chapterObserve, how: 'Nhìn phần được soi sáng, đoán đó là hình gì', make: _hiddenObjects),
    GameDef(code: 'L1_G12', title: 'Chạm đúng hình theo tên', chapter: chapterObserve, how: 'Nghe tên rồi chạm vào hình đúng', make: _animalSound),
    GameDef(code: 'L1_G13', title: 'Lật thẻ hình giống nhau', chapter: chapterObserve, how: 'Lật 2 thẻ có hình giống nhau', make: _goTogetherMatch, count: 3),
    GameDef(code: 'L1_G14', title: 'Cái bóng này của ai?', chapter: chapterObserve, how: 'Nhìn bóng đen, chọn hình màu đúng', make: _shadows),
    GameDef(code: 'L1_G15', title: 'Tìm đúng màu', chapter: chapterObserve, how: 'Nghe tên màu rồi chạm vào hình có màu đó', make: _colorBins),
    GameDef(code: 'L1_G16', title: 'Nhận biết hình dạng', chapter: chapterObserve, how: 'Chạm vào hình tròn, vuông, tam giác... được gọi tên', make: _shapes),
    GameDef(code: 'L1_G17', title: 'Sắp xếp theo mẫu', chapter: chapterLogic, how: 'Xếp các hình đúng thứ tự như hàng mẫu', make: _colorBins),
  ],
);
