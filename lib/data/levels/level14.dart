import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../gen.dart';

// L14: Tiếng Việt & Tự nhiên - Xã hội lớp 1 (6-7 tuổi). The questions come
// from data/content/packs/lop1_L14_*.json (tool/lop1.py); these makers are
// the fallback without them.

const _living = ['🐶', '🐱', '🌳', '🌸', '🐟', '🐦', '🍄', '🐛'];
const _things = ['🚗', '⚽', '🪑', '📚', '✏️', '🧸', '☂️', '⏰'];

Question _living1(G g) {
  final ask = g.chance(0.5);
  return choice(g,
      prompt: ask ? g.t('Hình nào là vật sống?', 'Which one is alive?') : g.t('Hình nào là vật không sống?', 'Which one is not alive?'),
      correct: g.pick(ask ? _living : _things),
      wrong: g.sample(ask ? _things : _living, 3),
      grid: true);
}

const _cover = {'🐦': 'lông vũ', '🐔': 'lông vũ', '🦆': 'lông vũ', '🐱': 'lông mao', '🐻': 'lông mao', '🐰': 'lông mao', '🐟': 'vảy', '🐊': 'vảy'};

Question _cover1(G g) {
  final e = g.pick(_cover.keys.toList());
  return choice(g,
      prompt: g.t('Cơ thể con vật này được bao phủ bởi gì?', 'What covers this animal\'s body?'),
      stimulus: e,
      correct: _cover[e]!,
      wrong: ['lông vũ', 'lông mao', 'vảy'].where((x) => x != _cover[e]).toList());
}

const _homes = {'🐄': 'Vật nuôi', '🐖': 'Vật nuôi', '🐓': 'Vật nuôi', '🐅': 'Hoang dã', '🦁': 'Hoang dã', '🐘': 'Hoang dã', '🐬': 'Dưới nước', '🐙': 'Dưới nước'};

Question _home(G g) {
  final e = g.pick(_homes.keys.toList());
  return choice(g,
      prompt: g.t('Con vật này thuộc nhóm nào?', 'Which group is this animal in?'),
      stimulus: e,
      correct: _homes[e]!,
      wrong: ['Vật nuôi', 'Hoang dã', 'Dưới nước'].where((x) => x != _homes[e]).toList());
}

const _plant = [
  ('Bộ phận nào của cây hút nước từ đất?', 'Rễ'),
  ('Bộ phận nào của cây có hạt ở bên trong?', 'Quả'),
  ('Bộ phận nào giữ cho cây đứng thẳng?', 'Thân'),
  ('Bộ phận nào của cây thường có màu xanh?', 'Lá'),
];

Question _plant1(G g) {
  final (q, a) = g.pick(_plant);
  return choice(g, prompt: q, correct: a, wrong: g.sample(['Rễ', 'Thân', 'Lá', 'Hoa', 'Quả'].where((x) => x != a), 2));
}

const _wear = {'❄️': '🧥', '☀️': '🩳', '🌧️': '☂️'};

Question _weather(G g) {
  final w = g.pick(_wear.keys.toList());
  return choice(g,
      prompt: g.t('Thời tiết thế này, bé nên mặc hoặc mang gì?', 'In this weather, what should you wear or take?'),
      stimulus: w,
      correct: _wear[w]!,
      wrong: _wear.values.where((x) => x != _wear[w]).toList(),
      grid: true);
}

const _rooms = {'🛁': 'Phòng tắm', '🪥': 'Phòng tắm', '🛏️': 'Phòng ngủ', '🍳': 'Nhà bếp', '🥄': 'Nhà bếp', '🛋️': 'Phòng khách', '📺': 'Phòng khách'};

Question _room(G g) {
  final e = g.pick(_rooms.keys.toList());
  return choice(g,
      prompt: g.t('Đồ vật này thường ở phòng nào?', 'Which room is this usually in?'),
      stimulus: e,
      correct: _rooms[e]!,
      wrong: g.sample({..._rooms.values}.where((x) => x != _rooms[e]), 2));
}

const _rhyme = [('🐟', 'c', 'á'), ('🐄', 'b', 'ò'), ('🍎', 't', 'áo'), ('🏠', 'nh', 'à'), ('🌙', 'tr', 'ăng'), ('⭐', 's', 'ao'), ('🐱', 'm', 'èo')];

Question _rhyme1(G g) {
  final (e, o, r) = g.pick(_rhyme);
  return fill(g,
      prompt: g.t('$e Điền vần còn thiếu', '$e Fill in the missing rhyme'),
      before: o,
      after: '',
      correct: r,
      wrong: g.sample(_rhyme.map((x) => x.$3).where((x) => x != r), 2),
      inline: true);
}

const _punct = [('Bạn tên là gì', '?'), ('Hôm nay trời đẹp', '.'), ('Ôi, bông hoa đẹp quá', '!'), ('Nhà bạn ở đâu', '?'), ('Em thích ăn táo', '.')];

Question _punct1(G g) {
  final (s, p) = g.pick(_punct);
  return fill(g,
      prompt: g.t('Chọn dấu câu thích hợp', 'Choose the right punctuation mark'),
      before: s,
      after: '',
      correct: p,
      wrong: ['.', '?', '!'].where((x) => x != p).toList(),
      inline: true);
}

const _steps = [
  ['Bé thức dậy', 'Bé đánh răng', 'Bé ăn sáng', 'Bé đi học'],
  ['Gieo hạt', 'Tưới nước', 'Hạt nảy mầm', 'Cây ra hoa'],
];

Question _order(G g) {
  final s = g.pick(_steps);
  return ArrangeQuestion(prompt: g.t('Sắp xếp các việc theo đúng thứ tự', 'Put the steps in order'), answer: s, separator: ' → ');
}

const _words = ['MÈO', 'CHÓ', 'HOA', 'NHÀ', 'SAO', 'CÁ'];
const _letters = ['B', 'D', 'E', 'G', 'I', 'K', 'L', 'P', 'Q', 'R', 'T', 'U', 'V', 'X', 'Y'];

Question _search(G g) {
  final w = g.pick(_words);
  final letters = w.split('');
  final cells = [for (var i = 0; i < 16; i++) g.pick(_letters)];
  final row = g.range(0, 3), col = g.range(0, 4 - letters.length);
  final targets = <int>{};
  for (var i = 0; i < letters.length; i++) {
    cells[row * 4 + col + i] = letters[i];
    targets.add(row * 4 + col + i);
  }
  return SelectQuestion(prompt: g.t('Tìm và chạm vào các chữ của từ $w', 'Find and tap the letters of $w'), cells: cells, targets: targets, cols: 4);
}

const _feel = {'😄': 'vui', '😢': 'buồn', '😠': 'tức giận', '😨': 'sợ hãi', '😲': 'ngạc nhiên'};

Question _feel1(G g) {
  final e = g.pick(_feel.keys.toList());
  return choice(g,
      prompt: g.t('Khuôn mặt nào đang ${_feel[e]}?', 'Which face shows this feeling: ${_feel[e]}?'),
      correct: e,
      wrong: g.sample(_feel.keys.where((x) => x != e), 3),
      grid: true);
}

final level14 = LevelDef(
  level: 14,
  name: 'Tiếng Việt & Tự nhiên - Xã hội lớp 1',
  skill: 'Vật sống, con vật, cây, thời tiết, đồ trong nhà, vần, dấu câu, kể chuyện, cảm xúc',
  color: AppColors.pink,
  shadow: AppColors.pinkDark,
  games: [
    GameDef(code: 'L14_G01', title: 'Vật sống - vật không sống', chapter: chapterWorld, how: 'Phân biệt vật sống và đồ vật', make: _living1),
    GameDef(code: 'L14_G02', title: 'Con vật: lông, vảy và chân', chapter: chapterWorld, how: 'Lông vũ, lông mao hay vảy? Mấy chân?', make: _cover1),
    GameDef(code: 'L14_G03', title: 'Vật nuôi, hoang dã, dưới nước', chapter: chapterWorld, how: 'Xếp con vật theo nơi sống', make: _home),
    GameDef(code: 'L14_G04', title: 'Bộ phận của cây', chapter: chapterWorld, how: 'Rễ, thân, lá, hoa, quả', make: _plant1),
    GameDef(code: 'L14_G05', title: 'Thời tiết & bốn mùa', chapter: chapterWorld, how: 'Mặc gì khi trời nắng, mưa, rét; các mùa trong năm', make: _weather),
    GameDef(code: 'L14_G06', title: 'Đồ vật trong nhà', chapter: chapterWorld, how: 'Đồ vật nào ở phòng nào', make: _room),
    GameDef(code: 'L14_G07', title: 'Điền vần, âm đầu', chapter: chapterWords, how: 'Ghép âm đầu với vần thành tiếng', make: _rhyme1),
    GameDef(code: 'L14_G08', title: 'Dấu chấm, chấm hỏi, chấm than', chapter: chapterSentences, how: 'Chọn dấu câu, xếp từ thành câu', make: _punct1),
    GameDef(code: 'L14_G09', title: 'Việc gì trước, việc gì sau?', chapter: chapterSentences, how: 'Sắp xếp các việc, câu chuyện theo thứ tự', make: _order),
    GameDef(code: 'L14_G10', title: 'Tìm từ ẩn trong bảng chữ', chapter: chapterWords, how: 'Tìm từ theo hàng ngang hoặc hàng dọc', make: _search),
    GameDef(code: 'L14_G11', title: 'Cảm xúc của bé', chapter: chapterWorld, how: 'Nhận biết cảm xúc, ứng xử với bạn bè', make: _feel1),
  ],
);
