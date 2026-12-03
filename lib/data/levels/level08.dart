import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L8: Từ và câu (ghép câu, trái nghĩa, ngữ cảnh)

const _opposites = [
  ('🔥 nóng', '🧊 lạnh', '🔥 hot', '🧊 cold'),
  ('🦒 cao', '🐭 thấp', '🦒 tall', '🐭 short'),
  ('🐘 to', '🐜 nhỏ', '🐘 big', '🐜 small'),
  ('🐰 nhanh', '🐢 chậm', '🐰 fast', '🐢 slow'),
  ('😀 vui', '😢 buồn', '😀 happy', '😢 sad'),
  ('☀️ ngày', '🌙 đêm', '☀️ day', '🌙 night'),
  ('🚪 mở', '🔒 đóng', '🚪 open', '🔒 closed'),
  ('🐍 dài', '🐛 ngắn', '🐍 long', '🐛 short'),
  ('⬆️ lên', '⬇️ xuống', '⬆️ up', '⬇️ down'),
  ('💧 ướt', '🏜️ khô', '💧 wet', '🏜️ dry'),
];

Question _opp(G g) => MatchQuestion(
      prompt: g.t('Nối các cặp từ trái nghĩa', 'Match the opposites'),
      pairs: [for (final o in g.sample(_opposites, 4)) g.en ? (o.$3, o.$4) : (o.$1, o.$2)],
    );

const _fillsVi = [
  ('🐦', 'Con chim đang', 'bay', 'trên bầu trời.', ['bơi', 'bò']),
  ('🐟', 'Đàn cá', 'bơi', 'dưới nước.', ['bay', 'chạy']),
  ('🐱', 'Chú mèo đang', 'trèo', 'lên cây.', ['bơi', 'bay']),
  ('🍋', 'Quả chanh có vị', 'chua', '.', ['ngọt', 'mặn']),
  ('❄️', 'Mùa đông, trời rất', 'lạnh', '.', ['nóng', 'oi bức']),
  ('🐢', 'Con rùa bò rất', 'chậm', '.', ['nhanh', 'cao']),
  ('🌧️', 'Trời mưa, bé mặc', 'áo mưa', 'khi ra ngoài.', ['áo tắm', 'váy']),
  ('👂', 'Tai dùng để', 'nghe', '.', ['nhìn', 'nếm']),
  ('🐝', 'Ong chăm chỉ đi hút', 'mật', 'hoa.', ['sữa', 'nước']),
  ('🐓', 'Gà trống gáy', 'ò ó o', 'mỗi sáng.', ['meo meo', 'gâu gâu']),
];
const _fillsEn = [
  ('🐦', 'The bird is', 'flying', 'in the sky.', ['swimming', 'crawling']),
  ('🐟', 'The fish', 'swim', 'in the water.', ['fly', 'run']),
  ('🐱', 'The cat is', 'climbing', 'the tree.', ['swimming', 'flying']),
  ('🍋', 'A lemon tastes', 'sour', '.', ['sweet', 'salty']),
  ('❄️', 'In winter it is very', 'cold', '.', ['hot', 'sunny']),
  ('🐢', 'The turtle walks very', 'slowly', '.', ['fast', 'high']),
  ('🌧️', 'When it rains, I wear a', 'raincoat', '.', ['swimsuit', 'crown']),
  ('👂', 'We use our ears to', 'hear', '.', ['see', 'taste']),
  ('🐝', 'Bees make', 'honey', '.', ['milk', 'bread']),
  ('🐓', 'The rooster says', 'cock-a-doodle-doo', '.', ['meow', 'woof']),
];

Question fillWord(G g) {
  final (e, b, a, after, wrong) = g.pick(g.en ? _fillsEn : _fillsVi);
  return fill(g, prompt: g.t('Nhìn tranh, kéo từ đúng vào chỗ trống', 'Look at the picture and drag the right word'), stimulus: e, before: b, after: after, correct: a, wrong: wrong);
}

const _sentences = [
  ('🌸', 'Bé tưới hoa', 'I water flowers'),
  ('🍼', 'Bé uống sữa', 'Baby drinks milk'),
  ('⚽', 'Nam đá bóng', 'Tom kicks the ball'),
  ('📚', 'Em đọc sách', 'I read a book'),
  ('🐱', 'Mèo bắt chuột', 'Cats catch mice'),
  ('🌧️', 'Trời mưa to', 'It rains hard'),
  ('🐦', 'Chim hót líu lo', 'Birds sing sweetly'),
  ('🍚', 'Mẹ nấu cơm', 'Mom cooks rice'),
  ('🎨', 'Lan vẽ tranh', 'Lily paints a picture'),
  ('🦷', 'Em đánh răng', 'I brush my teeth'),
];

Question _sentence(G g) {
  final (e, vi, en) = g.pick(_sentences);
  final tokens = (g.en ? en : vi).split(' ');
  return ArrangeQuestion(
    prompt: g.t('Ghép thẻ từ thành câu đúng với bức tranh', 'Put the words in order to match the picture'),
    speech: g.t('Ghép thành câu: ${tokens.join(' ')}', 'Make the sentence: ${tokens.join(' ')}'),
    stimulus: e,
    answer: tokens,
  );
}

const _subjects = [
  ('🐟 Con cá', 'bơi', '🐟 Fish', 'swim'),
  ('🐦 Con chim', 'bay', '🐦 Birds', 'fly'),
  ('👶 Em bé', 'tập đi', '👶 Babies', 'crawl'),
  ('🐸 Con ếch', 'nhảy', '🐸 Frogs', 'hop'),
  ('🐄 Con bò', 'ăn cỏ', '🐄 Cows', 'eat grass'),
  ('🐓 Gà trống', 'gáy', '🐓 Roosters', 'crow'),
  ('🐌 Ốc sên', 'bò chậm', '🐌 Snails', 'crawl slowly'),
];

Question _subjectAction(G g) => MatchQuestion(
      prompt: g.t('Nối con vật với hoạt động của nó', 'Match each one with what it does'),
      pairs: [for (final s in g.sample(_subjects.where((x) => !(g.en && x.$4 == 'crawl')).toList(), 4)) g.en ? (s.$3, s.$4) : (s.$1, s.$2)],
    );

Question _oddWord(G g) {
  final c = g.pick(cats);
  final o = otherCat(g, c);
  String card(String e) => '$e ${nameOf(g, e)}';
  final odd = g.pick(o.items);
  return choice(
    g,
    prompt: g.t('Từ nào không cùng nhóm?', 'Which word does not belong?'),
    correct: card(odd),
    wrong: g.sample(c.items, 3).map(card).toList(),
    explain: g.t('Các từ còn lại đều là ${c.name(g)}.', 'The others are all ${c.name(g)}.'),
  );
}

const _causes = [
  ('Trời đổ mưa to', 'nên bé mặc áo mưa', 'It is raining', 'so I wear a raincoat'),
  ('Bé ăn nhiều kẹo', 'nên bị sâu răng', 'I ate too much candy', 'so my tooth hurts'),
  ('Trời rất nóng', 'nên bé bật quạt', 'It is very hot', 'so I turn on the fan'),
  ('Cây không được tưới', 'nên bị héo', 'The plant got no water', 'so it dried up'),
  ('Trời tối', 'nên bé bật đèn', 'It is dark', 'so I turn on the light'),
  ('Bé bị ngã', 'nên đầu gối bị đau', 'I fell down', 'so my knee hurts'),
];

Question _causeEffect(G g) => MatchQuestion(
      prompt: g.t('Nối vế đầu với vế sau cho hợp lý', 'Match the start of each sentence with its ending'),
      pairs: [for (final c in g.sample(_causes, 3)) g.en ? (c.$3, c.$4) : (c.$1, c.$2)],
    );

const _adjs = [
  ('🍋', 'Quả chanh có vị gì?', 'chua', ['ngọt', 'cay'], 'How does a lemon taste?', 'sour', ['sweet', 'spicy']),
  ('🍬', 'Cái kẹo có vị gì?', 'ngọt', ['đắng', 'mặn'], 'How does candy taste?', 'sweet', ['bitter', 'salty']),
  ('🌶️', 'Quả ớt có vị gì?', 'cay', ['ngọt', 'chua'], 'How does a chili taste?', 'spicy', ['sweet', 'sour']),
  ('🧊', 'Viên đá thế nào?', 'lạnh', ['nóng', 'mềm'], 'How does ice feel?', 'cold', ['hot', 'soft']),
  ('🐘', 'Con voi thế nào?', 'to lớn', ['bé xíu', 'bay được'], 'What is an elephant like?', 'big', ['tiny', 'flying']),
  ('🐜', 'Con kiến thế nào?', 'bé xíu', ['to lớn', 'cao'], 'What is an ant like?', 'tiny', ['huge', 'tall']),
  ('🍅', 'Quả cà chua màu gì?', 'đỏ', ['xanh dương', 'tím'], 'What colour is a tomato?', 'red', ['blue', 'purple']),
  ('🍌', 'Quả chuối chín màu gì?', 'vàng', ['đen', 'xanh dương'], 'What colour is a ripe banana?', 'yellow', ['black', 'blue']),
  ('🧸', 'Gấu bông sờ vào thế nào?', 'mềm', ['cứng', 'nóng'], 'How does a teddy bear feel?', 'soft', ['hard', 'hot']),
];

Question _adjective(G g) {
  final a = g.pick(_adjs);
  return choice(g, prompt: g.t(a.$2, a.$5), stimulus: a.$1, correct: g.t(a.$3, a.$6), wrong: g.en ? a.$7 : a.$4, grid: true);
}

const _wrongVi = [
  (['Con', 'cá', 'đang', 'bay', 'dưới', 'nước'], {3}, 'bơi'),
  (['Mùa', 'đông', 'trời', 'rất', 'nóng'], {4}, 'lạnh'),
  (['Con', 'mèo', 'kêu', 'gâu gâu'], {3}, 'meo meo'),
  (['Bé', 'uống', 'một', 'cái', 'bánh'], {1}, 'ăn'),
  (['Quả', 'chanh', 'rất', 'ngọt'], {3}, 'chua'),
  (['Mặt', 'trời', 'mọc', 'vào', 'ban', 'đêm'], {5}, 'ngày'),
];
const _wrongEn = [
  (['The', 'fish', 'is', 'flying', 'in', 'the', 'water'], {3}, 'swimming'),
  (['In', 'winter', 'it', 'is', 'very', 'hot'], {5}, 'cold'),
  (['The', 'cat', 'says', 'woof'], {3}, 'meow'),
  (['I', 'drink', 'a', 'sandwich'], {1}, 'eat'),
  (['A', 'lemon', 'is', 'very', 'sweet'], {4}, 'sour'),
  (['The', 'sun', 'shines', 'at', 'night'], {4}, 'day'),
];

Question _wrongWord(G g) {
  final (words_, t, fix) = g.pick(g.en ? _wrongEn : _wrongVi);
  return SelectQuestion(
    prompt: g.t('Câu này có 1 từ sai vô lý. Chạm vào từ sai!', 'One word in this sentence is silly. Tap it!'),
    speech: g.t('Câu này có một từ sai: ${words_.join(' ')}', 'One word is silly: ${words_.join(' ')}'),
    cols: words_.length,
    cells: words_,
    targets: t,
    chips: true,
    explain: g.t('Từ đúng là “$fix”.', 'It should be “$fix”.'),
  );
}

const _riddles = [
  ('Con gì kêu meo meo, thích bắt chuột?', 'What says meow and likes to chase mice?', '🐱'),
  ('Con gì có vòi dài, tai to như cái quạt?', 'Who has a long trunk and ears like fans?', '🐘'),
  ('Con gì cổ dài, cao nhất trong rừng?', 'Who has a long neck and is the tallest in the forest?', '🦒'),
  ('Quả gì vỏ vàng, cong cong như trăng khuyết?', 'Which fruit is yellow and curved like the moon?', '🍌'),
  ('Cái gì trên trời, ban ngày chiếu sáng, sưởi ấm mọi nhà?', 'What shines in the sky in the day and keeps us warm?', '☀️'),
  ('Con gì nhỏ xíu, chăm chỉ làm mật?', 'Which little one works hard to make honey?', '🐝'),
  ('Con gì mang nhà trên lưng, đi rất chậm?', 'Who carries a house on its back and moves very slowly?', '🐢'),
  ('Cái gì có bốn chân, không biết đi, để bé ngồi?', 'What has four legs, can not walk, and you sit on it?', '🪑'),
];

Question _riddle(G g) {
  final (vi, en, e) = g.pick(_riddles);
  final wrong = g.sample(['🐱', '🐶', '🐘', '🦒', '🍌', '☀️', '🐝', '🐢', '🪑', '🍎', '🐟'].where((x) => x != e).toList(), 2);
  return choice(g, prompt: g.t(vi, en), correct: e, wrong: wrong, grid: true);
}

const _things = [('quyển sách', 'a book'), ('quả bóng', 'a ball'), ('cái bát', 'a bowl'), ('con diều', 'a kite'), ('bức tranh', 'a picture')];
const _acts = [('đọc sách', 'read a book'), ('đá bóng', 'kick a ball'), ('ăn cơm', 'eat lunch'), ('thả diều', 'fly a kite'), ('vẽ tranh', 'draw a picture')];

Question _thingVsAction(G g) => SortQuestion(
      prompt: g.t('Kéo thẻ từ vào đúng cột', 'Drag each card into the right column'),
      groups: [g.t('Sự vật', 'Things'), g.t('Hoạt động', 'Actions')],
      items: [
        g.sample(_things, 3).map((x) => g.t(x.$1, x.$2)).toList(),
        g.sample(_acts, 3).map((x) => g.t(x.$1, x.$2)).toList(),
      ],
    );

final level08 = LevelDef(
  level: 8,
  name: 'Từ và câu: ghép câu, trái nghĩa, ngữ cảnh',
  skill: 'Hiểu nghĩa từ, ghép câu, nguyên nhân - kết quả',
  color: AppColors.blue,
  shadow: AppColors.blueDark,
  games: [
    GameDef(code: 'L8_G01', title: 'Cặp từ trái nghĩa', chapter: chapterSentences, how: 'Nối 2 từ có nghĩa ngược nhau', make: _opp),
    GameDef(code: 'L8_G02', title: 'Điền từ vào câu', chapter: chapterSentences, how: 'Nhìn tranh, chọn từ điền vào chỗ trống', make: fillWord),
    GameDef(code: 'L8_G03', title: 'Ghép thẻ từ thành câu', chapter: chapterSentences, how: 'Sắp xếp thẻ từ thành câu', make: _sentence),
    GameDef(code: 'L8_G04', title: 'Ai làm gì?', chapter: chapterSentences, how: 'Nối nhân vật với hành động', make: _subjectAction),
    GameDef(code: 'L8_G05', title: 'Từ không cùng nhóm', chapter: chapterSentences, how: 'Chọn từ khác nhóm nghĩa', make: _oddWord),
    GameDef(code: 'L8_G06', title: 'Nguyên nhân - kết quả', chapter: chapterSentences, how: 'Nối nửa đầu câu với nửa sau', make: _causeEffect),
    GameDef(code: 'L8_G07', title: 'Từ miêu tả đặc điểm', chapter: chapterSentences, how: 'Chọn từ miêu tả đúng', make: _adjective),
    GameDef(code: 'L8_G08', title: 'Sửa câu ngây ngô', chapter: chapterSentences, how: 'Tìm từ sai vô lý trong câu', make: _wrongWord),
    GameDef(code: 'L8_G09', title: 'Câu đố đoán tên', chapter: chapterWords, how: 'Nghe câu đố, chọn hình đáp án', make: _riddle),
    GameDef(code: 'L8_G10', title: 'Sự vật hay hoạt động?', chapter: chapterSentences, how: 'Kéo thẻ vào cột Sự vật hoặc Hoạt động', make: _thingVsAction),
  ],
);
