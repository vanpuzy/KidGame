import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';

// L3: Làm quen mặt chữ cái & gọi tên sự vật

Question _listenTap(G g) {
  final picks = g.sample(words, 4);
  final w = picks.first;
  return choice(
    g,
    prompt: g.t('🔊 Nghe và chạm vào đúng hình', '🔊 Listen and tap the right picture'),
    speech: g.t('Bé hãy chạm vào ${w.vi}', 'Tap the ${w.en}'),
    correct: w.emoji,
    wrong: picks.skip(1).map((x) => x.emoji).toList(),
    grid: true,
    explain: g.t('Đây là ${w.vi}.', 'This is the ${w.en}.'),
  );
}

const _viLookalike = [['a', 'ă', 'â'], ['o', 'ô', 'ơ'], ['u', 'ư'], ['e', 'ê'], ['d', 'đ']];
const _enLookalike = [['b', 'd', 'p', 'q'], ['m', 'n'], ['u', 'v'], ['c', 'o', 'e']];

Question _hiddenLetters(G g) {
  final group = g.pick(g.en ? _enLookalike : _viLookalike);
  final target = g.pick(group);
  final others = group.where((x) => x != target).toList();
  final n = g.range(3, 5);
  final cells = g.shuffled([
    ...List.filled(n, target),
    for (var i = 0; i < 8; i++) g.pick(others),
    for (var i = 0; i < 12 - n; i++) g.pick(['🌳', '🌲', '🍄', '🌿', '🐿️', '🌼']),
  ]);
  return SelectQuestion(
    prompt: g.t('Tìm tất cả chữ “$target” trốn trong khu rừng', 'Find every letter “$target” hiding in the forest'),
    speech: g.t('Tìm tất cả chữ $target', 'Find every letter $target'),
    cols: 5,
    cells: cells,
    targets: {for (var i = 0; i < cells.length; i++) if (cells[i] == target) i},
  );
}

Question _upperLower(G g) {
  final letters = g.sample(alphabet(g).where((c) => c != 'q').toList(), 4);
  return MatchQuestion(
    prompt: g.t('Nối chữ in hoa với chữ in thường', 'Match the capital letter with the small letter'),
    pairs: [for (final l in letters) (l.toUpperCase(), l)],
  );
}

Question _sortMarks(G g) {
  final groups = g.en
      ? g.pick([['b', 'd', 'p'], ['m', 'n', 'u']])
      : g.pick([['o', 'ô', 'ơ'], ['a', 'ă', 'â'], ['u', 'ư', 'e']]);
  return SortQuestion(
    prompt: g.t('Kéo chữ cái vào đúng giỏ', 'Drag each letter into the right basket'),
    groups: groups,
    items: [for (final l in groups) [l, l.toUpperCase()]],
  );
}

Question _startsWith(G g) {
  final pool = words.where((w) => (g.en ? w.spellEn : w.spellVi) != null || g.en).toList();
  for (var i = 0; i < 50; i++) {
    final w = g.pick(pool);
    final first = onset(g, w.spell(g) ?? w.name(g));
    final others = pool.where((o) {
      final s = o.spell(g) ?? o.name(g);
      return s[0] != first[0];
    }).toList();
    if (others.length < 2) continue;
    final wrong = g.sample(others, 2);
    return choice(
      g,
      prompt: g.t('Hình nào có tên bắt đầu bằng chữ “$first”?', 'Which picture starts with the letter “$first”?'),
      stimulus: first.toUpperCase(),
      correct: w.emoji,
      wrong: wrong.map((x) => x.emoji).toList(),
      grid: true,
      explain: g.t('${capitalize(w.vi)} bắt đầu bằng chữ $first.', '${capitalize(w.en)} starts with $first.'),
    );
  }
  return _listenTap(g);
}

Question _alphabetDots(G g) {
  final abc = alphabet(g);
  final start = g.range(0, 3);
  final labels = [for (var i = 0; i < 7; i++) abc[start + i].toUpperCase()];
  return TapOrderQuestion(
    prompt: g.t('Chạm các chữ cái theo thứ tự ${labels.first} → ${labels.last}', 'Tap the letters in order ${labels.first} → ${labels.last}'),
    labels: labels,
    points: shapePoints('house', 7),
    picture: '🏠',
  );
}

Question _alphabetTrain(G g) {
  final abc = alphabet(g);
  final s = g.range(0, abc.length - 5);
  final seq = abc.sublist(s, s + 5);
  final h = g.range(1, 3);
  return fill(
    g,
    prompt: g.t('Kéo chữ cái còn thiếu lên toa tàu', 'Drag the missing letter onto the train'),
    stimulus: '🚂',
    before: seq.take(h).join('  '),
    after: seq.skip(h + 1).join('  '),
    correct: seq[h],
    wrong: g.sample(abc.where((c) => c != seq[h]).toList(), 2),
  );
}

const _viPairs = [('đ', 'd'), ('b', 'd'), ('p', 'q'), ('m', 'n'), ('o', 'ô'), ('u', 'ư'), ('e', 'ê'), ('a', 'ă')];
const _enPairs = [('b', 'd'), ('p', 'q'), ('m', 'n'), ('u', 'v'), ('i', 'l'), ('c', 'o')];

Question _oddLetter(G g) {
  final (a, b) = g.pick(g.en ? _enPairs : _viPairs);
  final flip = g.chance(0.5);
  final main = flip ? b : a, odd = flip ? a : b;
  final cells = List.filled(6, main, growable: true);
  final k = g.range(0, 5);
  cells[k] = odd;
  return SelectQuestion(
    prompt: g.t('Chạm vào chữ cái khác với các chữ còn lại', 'Tap the letter that is different'),
    cols: 6,
    cells: cells,
    targets: {k},
    explain: g.t('Đó là chữ “$odd”, còn lại là chữ “$main”.', 'It is “$odd”, the others are “$main”.'),
  );
}

const _viMarks = [
  ('a', '^', 'â', 'chữ a đội mũ'),
  ('a', '˘', 'ă', 'chữ a có dấu trăng'),
  ('e', '^', 'ê', 'chữ e đội mũ'),
  ('o', '^', 'ô', 'chữ o đội mũ'),
  ('o', 'râu', 'ơ', 'chữ o có râu'),
  ('u', 'râu', 'ư', 'chữ u có râu'),
  ('d', '—', 'đ', 'chữ d có gạch ngang'),
];

Question _assembleLetter(G g) {
  if (g.en) {
    final picks = g.sample(['A', 'B', 'E', 'F', 'H', 'K', 'M', 'P', 'R', 'T', 'Y'], 4);
    return choice(
      g,
      prompt: 'Only the top half is showing. Which letter is it?',
      stimulus: 'halfT:${picks.first}',
      correct: picks.first,
      wrong: picks.skip(1).toList(),
      grid: true,
    );
  }
  final m = g.pick(_viMarks);
  final wrong = _viMarks.where((x) => x.$1 == m.$1 && x.$3 != m.$3).map((x) => x.$3).toList();
  return choice(
    g,
    prompt: 'Ghép ${m.$4} thành chữ gì?',
    stimulus: '${m.$1}  +  ${m.$2}',
    correct: m.$3,
    wrong: {...wrong, m.$1, if (wrong.isEmpty) 'b'}.toList(),
    grid: true,
  );
}

Question _memoryLetters(G g) {
  final pool = words.where((w) => w.spell(g) != null).toList();
  final used = <String>{};
  final pairs = <(String, String)>[];
  for (final w in g.shuffled(pool)) {
    final o = onset(g, w.spell(g)!);
    if (used.add(o)) pairs.add((o.toUpperCase(), w.emoji));
    if (pairs.length == 4) break;
  }
  return MemoryQuestion(
    prompt: g.t('Lật 2 thẻ để ghép chữ cái với hình bắt đầu bằng chữ đó', 'Flip two cards to match a letter with a picture that starts with it'),
    pairs: pairs,
  );
}

final level03 = LevelDef(
  level: 3,
  name: 'Làm quen mặt chữ & gọi tên sự vật',
  skill: 'Nghe gọi tên, nhận diện chữ cái, chữ hoa - chữ thường',
  color: AppColors.purple,
  shadow: AppColors.purpleDark,
  games: [
    GameDef(code: 'L3_G01', title: 'Nghe gọi tên & chạm đúng', chapter: chapterWords, how: 'Nghe tên đồ vật rồi chạm vào hình', make: _listenTap),
    GameDef(code: 'L3_G02', title: 'Truy tìm chữ cái ẩn', chapter: chapterWords, how: 'Tìm hết chữ cái trốn trong rừng', make: _hiddenLetters),
    GameDef(code: 'L3_G03', title: 'Chữ in hoa - chữ in thường', chapter: chapterWords, how: 'Nối chữ hoa với chữ thường', make: _upperLower),
    GameDef(code: 'L3_G04', title: 'Phân biệt chữ có mũ, có dấu', chapter: chapterWords, how: 'Kéo chữ vào đúng giỏ', make: _sortMarks),
    GameDef(code: 'L3_G05', title: 'Hình bắt đầu bằng chữ...', chapter: chapterWords, how: 'Chọn hình có tên bắt đầu bằng chữ mẫu', make: _startsWith),
    GameDef(code: 'L3_G06', title: 'Nối điểm theo bảng chữ cái', chapter: chapterPattern, how: 'Chạm chữ cái theo thứ tự để hiện hình', make: _alphabetDots, count: 3),
    GameDef(code: 'L3_G07', title: 'Đoàn tàu chữ cái', chapter: chapterPattern, how: 'Kéo chữ còn thiếu vào toa trống', make: _alphabetTrain),
    GameDef(code: 'L3_G08', title: 'Chữ cái khác loại', chapter: chapterObserve, how: 'Chạm chữ bị lẫn vào hàng', make: _oddLetter),
    GameDef(code: 'L3_G09', title: 'Ghép mảnh chữ cái', chapter: chapterWords, how: 'Ghép thân chữ với dấu để thành chữ mới', make: _assembleLetter),
    GameDef(code: 'L3_G10', title: 'Lật thẻ trí nhớ', chapter: chapterWords, how: 'Lật 2 thẻ để ghép chữ với hình', make: _memoryLetters, count: 2),
    GameDef(code: 'L3_G11', title: 'Lật thẻ trí nhớ hình ảnh', chapter: chapterWords, how: 'Lật 2 thẻ giống nhau, nhớ vị trí các thẻ', make: _memoryLetters, count: 2),
    GameDef(code: 'L3_G12', title: 'Nghe tên, chạm hình (khó)', chapter: chapterWords, how: 'Nghe tên rồi chọn đúng hình giữa các hình cùng nhóm', make: _listenTap),
  ],
);
