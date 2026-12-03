import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L5: Ghép hình với từ & đánh vần

List<Word> _spellable(G g) => words.where((w) => w.spell(g) != null).toList();

Question _pictureWord(G g) => MatchQuestion(
      prompt: g.t('Nối hình với chữ đúng', 'Match each picture with its word'),
      pairs: [for (final w in g.sample(_spellable(g), 4)) (w.emoji, w.spell(g)!)],
    );

Question _firstLetter(G g) {
  final w = g.pick(_spellable(g));
  final s = w.spell(g)!;
  final o = onset(g, s);
  final opts = g.en ? enAlphabet : const ['b', 'c', 'd', 'g', 'h', 'l', 'm', 'n', 't', 'v', 'x', 's', 'r', 'ch', 'kh', 'nh', 'th'];
  return fill(
    g,
    prompt: g.t('Kéo chữ cái đầu còn thiếu vào ô trống', 'Drag the missing first letter into the box'),
    speech: g.t('${w.vi}. Chữ cái đầu còn thiếu là chữ gì?', '${w.en}. What is the missing first letter?'),
    stimulus: w.emoji,
    before: '',
    after: s.substring(o.length),
    correct: o,
    wrong: g.sample(opts.where((x) => x != o).toList(), 2),
    inline: true,
  );
}

const _enRimes = [('c', 'at', '🐱'), ('d', 'og', '🐶'), ('h', 'at', '🎩'), ('p', 'ig', '🐷'), ('f', 'ox', '🦊'), ('b', 'us', '🚌'), ('s', 'un', '☀️'), ('b', 'ox', '📦'), ('h', 'en', '🐔')];

Question _onsetRime(G g) {
  String on, rime, emoji;
  if (g.en) {
    (on, rime, emoji) = g.pick(_enRimes);
  } else {
    final w = g.pick(_spellable(g));
    final s = w.spell(g)!;
    on = onset(g, s);
    rime = s.substring(on.length);
    emoji = w.emoji;
  }
  final distractOn = g.pick(['b', 'm', 'l', 't', 'n', 'h', 's'].where((x) => x != on).toList());
  final distractRime = g.pick((g.en ? ['ug', 'ip', 'et', 'an'] : ['a', 'ôi', 'em', 'ai', 'ăn']).where((x) => x != rime).toList());
  return ArrangeQuestion(
    prompt: g.t('Ghép âm đầu và vần thành tên của hình', 'Join the sounds to make the word'),
    speech: g.t('Ghép âm đầu và vần để được tiếng ${nameOf(g, emoji)}', 'Join the sounds to make ${nameOf(g, emoji)}'),
    stimulus: emoji,
    answer: [on, rime],
    distractors: [distractOn, distractRime],
    separator: '',
  );
}

const _tones = [
  ('🐮', 'bò', ['bo', 'bó', 'bỏ', 'bọ']),
  ('🐟', 'cá', ['ca', 'cà', 'cả', 'cạ']),
  ('🐔', 'gà', ['ga', 'gá', 'gả', 'gạ']),
  ('🐱', 'mèo', ['meo', 'méo', 'mẻo', 'mẹo']),
  ('🍎', 'táo', ['tao', 'tào', 'tảo', 'tạo']),
  ('🐯', 'hổ', ['hô', 'hồ', 'hố', 'hộ']),
  ('🐢', 'rùa', ['rua', 'rúa', 'rủa', 'rụa']),
  ('🐒', 'khỉ', ['khi', 'khí', 'khì', 'khị']),
  ('🐰', 'thỏ', ['tho', 'thó', 'thò', 'thọ']),
  ('🐴', 'ngựa', ['ngưa', 'ngừa', 'ngứa', 'ngửa']),
];
const _vowels = [('🐱', 'c', 't', 'a'), ('🐶', 'd', 'g', 'o'), ('🐷', 'p', 'g', 'i'), ('🚌', 'b', 's', 'u'), ('🐔', 'h', 'n', 'e'), ('☀️', 's', 'n', 'u'), ('🦊', 'f', 'x', 'o'), ('🎩', 'h', 't', 'a')];

Question _tone(G g) {
  if (g.en) {
    final (e, a, b, v) = g.pick(_vowels);
    return fill(
      g,
      prompt: 'Drag the missing vowel into the word',
      speech: '${nameOf(g, e)}. Which vowel is missing?',
      stimulus: e,
      before: a,
      after: b,
      correct: v,
      wrong: g.sample(['a', 'e', 'i', 'o', 'u'].where((x) => x != v).toList(), 2),
      inline: true,
    );
  }
  final (e, w, wrong) = g.pick(_tones);
  return choice(
    g,
    prompt: 'Chọn chữ có dấu thanh đúng với tên của hình',
    speech: '${nameOf(g, e)}. Chọn chữ có dấu đúng',
    stimulus: e,
    correct: w,
    wrong: g.sample(wrong, 3),
    grid: true,
  );
}

const _viSpell = [
  ('✂️', 'kéo', 'céo'), ('🐟', 'cá', 'ká'), ('🐔', 'gà', 'ghà'), ('🪑', 'ghế', 'gế'),
  ('🦀', 'cua', 'kua'), ('🍬', 'kẹo', 'cẹo'), ('🍊', 'cam', 'kam'), ('🌳', 'cây', 'kây'),
];
const _enSpell = [
  ('🐱', 'cat', 'kat'), ('🐟', 'fish', 'fich'), ('🦆', 'duck', 'duk'), ('🌳', 'tree', 'tre'),
  ('🐸', 'frog', 'frogg'), ('⚽', 'ball', 'bal'), ('🌙', 'moon', 'mune'), ('🚗', 'car', 'kar'),
];

Question _spelling(G g) {
  final (e, ok, bad) = g.pick(g.en ? _enSpell : _viSpell);
  return choice(
    g,
    prompt: g.t('Từ nào viết đúng chính tả?', 'Which word is spelled correctly?'),
    speech: g.t('${nameOf(g, e)}. Từ nào viết đúng?', '${nameOf(g, e)}. Which word is spelled correctly?'),
    stimulus: e,
    correct: ok,
    wrong: [bad],
    grid: true,
  );
}

Question _crossword(G g) {
  final w = g.pick(_spellable(g).where((x) => x.spell(g)!.length >= 3).toList());
  final s = w.spell(g)!;
  final i = g.range(1, s.length - 1);
  final letter = s[i];
  final pool = g.en ? enAlphabet : viAlphabet;
  return fill(
    g,
    prompt: g.t('Điền chữ còn thiếu vào ô chữ', 'Fill in the missing letter'),
    speech: g.t('${w.vi}. Chữ nào còn thiếu?', '${w.en}. Which letter is missing?'),
    stimulus: w.emoji,
    before: s.substring(0, i),
    after: s.substring(i + 1),
    correct: letter,
    wrong: g.sample(pool.where((x) => x != letter).toList(), 3),
    inline: true,
  );
}

const _viRhymes = [('🐱', '✂️'), ('🐟', '🍃'), ('🔪', '⭐'), ('🍍', '🐴'), ('🌳', '☁️'), ('🦀', '🐢'), ('🐍', '🧣'), ('🪑', '🦗'), ('🌸', '📢')];
const _enRhymesPairs = [('🐱', '🎩'), ('🐝', '🌳'), ('⭐', '🚗'), ('🦊', '📦'), ('🌙', '🥄'), ('🍰', '🐍'), ('🐻', '🪑'), ('🐭', '🏠'), ('🐐', '⛵'), ('🧦', '⏰')];

Question _rhymes(G g) => MatchQuestion(
      prompt: g.t('Nối 2 hình có tên cùng vần (chạm vào hình để nghe tên)', 'Match the pictures that rhyme (tap a picture to hear it)'),
      pairs: g.sample(g.en ? _enRhymesPairs : _viRhymes, 4),
    );

Question spellWord(G g) {
  final w = g.pick(_spellable(g));
  final letters = w.spell(g)!.split('');
  final avail = (g.en ? enAlphabet : viAlphabet).where((c) => !letters.contains(c)).toList();
  return ArrangeQuestion(
    prompt: g.t('Xếp các chữ cái thành tên của hình', 'Put the letters in order to spell the word'),
    speech: g.t('Xếp chữ cái thành chữ ${w.spell(g)}', 'Spell the word ${w.spell(g)}'),
    stimulus: w.emoji,
    answer: letters,
    distractors: g.sample(avail, 1),
    separator: '',
  );
}

const _plants = ['🌳', '🌸', '🌻', '🌵', '🌾', '🌷'];
const _objects = ['🪑', '⚽', '✏️', '📚', '🔑', '☂️', '🥄', '🧸'];
const _animals = ['🐶', '🐱', '🐔', '🐘', '🐟', '🐰', '🦆', '🐮'];

Question _sortNouns(G g) {
  String card(String e) => '$e ${nameOf(g, e)}'.trim();
  return SortQuestion(
    prompt: g.t('Xếp các từ chỉ sự vật vào đúng nhóm', 'Sort the words into groups'),
    groups: [g.t('Đồ vật', 'Things'), g.t('Con vật', 'Animals'), g.t('Cây cối', 'Plants')],
    items: [
      g.sample(_objects, 2).map(card).toList(),
      g.sample(_animals, 2).map(card).toList(),
      g.sample(_plants, 2).map(card).toList(),
    ],
  );
}

const _actions = [('🏃 chạy', '🏃 run'), ('🤸 nhảy', '🤸 jump'), ('🍽️ ăn', '🍽️ eat'), ('😴 ngủ', '😴 sleep'), ('🎤 hát', '🎤 sing'), ('🏊 bơi', '🏊 swim'), ('📖 đọc', '📖 read'), ('🎨 vẽ', '🎨 draw')];
const _thingWords = [('🪑 cái ghế', '🪑 chair'), ('⚽ quả bóng', '⚽ ball'), ('🐱 con mèo', '🐱 cat'), ('🥤 cái cốc', '🥤 cup'), ('🌸 bông hoa', '🌸 flower'), ('📚 quyển sách', '📚 book')];

Question _pickActions(G g) {
  final acts = g.sample(_actions, g.range(3, 4)).map((x) => g.t(x.$1, x.$2)).toList();
  final others = g.sample(_thingWords, 6 - acts.length).map((x) => g.t(x.$1, x.$2)).toList();
  final cells = g.shuffled([...acts, ...others]);
  return SelectQuestion(
    prompt: g.t('Chạm vào tất cả từ chỉ hoạt động', 'Tap every action word'),
    cols: 2,
    cells: cells,
    targets: {for (var i = 0; i < cells.length; i++) if (acts.contains(cells[i])) i},
    chips: true,
  );
}

final level05 = LevelDef(
  level: 5,
  name: 'Ghép hình với từ & đánh vần',
  skill: 'Đọc từ đơn, âm đầu, vần, dấu thanh, chính tả',
  color: AppColors.pink,
  shadow: AppColors.pinkDark,
  games: [
    GameDef(code: 'L5_G01', title: 'Ghép hình với từ', chapter: chapterWords, how: 'Nối hình với chữ đúng', make: _pictureWord),
    GameDef(code: 'L5_G02', title: 'Điền chữ cái đầu', chapter: chapterWords, how: 'Kéo chữ cái đầu vào ô trống', make: _firstLetter),
    GameDef(code: 'L5_G03', title: 'Ghép âm đầu và vần', chapter: chapterWords, how: 'Ghép 2 mảnh thành tiếng có nghĩa', make: _onsetRime),
    GameDef(code: 'L5_G04', title: 'Thêm dấu thanh', chapter: chapterWords, how: 'Chọn chữ có dấu thanh đúng', make: _tone),
    GameDef(code: 'L5_G05', title: 'Từ viết đúng chính tả', chapter: chapterWords, how: 'Chọn cách viết đúng', make: _spelling),
    GameDef(code: 'L5_G06', title: 'Ô chữ hình ảnh', chapter: chapterObserve, how: 'Điền chữ còn thiếu vào ô chữ', make: _crossword),
    GameDef(code: 'L5_G07', title: 'Nối từ cùng vần', chapter: chapterPattern, how: 'Nối 2 hình có tên cùng vần', make: _rhymes),
    GameDef(code: 'L5_G08', title: 'Sắp xếp chữ cái', chapter: chapterWords, how: 'Xếp chữ bị xáo trộn thành từ', make: spellWord),
    GameDef(code: 'L5_G09', title: 'Từ chỉ sự vật', chapter: chapterSentences, how: 'Kéo thẻ từ vào đúng nhóm', make: _sortNouns),
    GameDef(code: 'L5_G10', title: 'Từ chỉ hoạt động', chapter: chapterSentences, how: 'Chọn các từ chỉ hành động', make: _pickActions),
  ],
);
