import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../content.dart';
import '../gen.dart';
import 'level06.dart' show sign, signWord;

// L10: Cộng & trừ trực quan trong phạm vi 10–20

Question _numberBond(G g) {
  final e = g.pick(['🍊', '🍎', '🍓', '🍪']);
  final total = g.range(4, 10);
  final left = g.range(1, total - 1);
  return choice(
    g,
    prompt: g.t('Có $total ${nameOf(g, e)}, chia sang đĩa trái $left quả. Đĩa phải có mấy quả?',
        'There are $total. The left plate has $left. How many are on the right plate?'),
    stimulus: '${rep(e, total)}\n🍽️ ${rep(e, left)}  |  🍽️ ❓',
    correct: '${total - left}',
    wrong: numberWrongs(g, total - left, 3, min: 1),
    grid: true,
    explain: '$total = $left + ${total - left}',
  );
}

Question _addAction(G g) {
  final e = g.pick(['🐦', '🦆', '🐟', '🦋']);
  final a = g.range(2, 9), b = g.range(1, 20 - a > 9 ? 9 : 20 - a);
  return choice(
    g,
    prompt: g.t('Có $a ${nameOf(g, e)} đang ở đây, $b ${nameOf(g, e)} nữa tới. Có tất cả bao nhiêu?',
        '$a ${nameOf(g, e)} are here and $b more come. How many in all?'),
    stimulus: '${rep(e, a)}  ➕  ${rep(e, b)}',
    correct: '${a + b}',
    wrong: numberWrongs(g, a + b, 3, min: 1),
    grid: true,
    explain: '$a + $b = ${a + b}',
  );
}

Question _subAction(G g) {
  final a = g.range(4, 15), b = g.range(1, a - 1);
  return choice(
    g,
    prompt: g.t('Có $a quả bóng bay, $b quả bị nổ. Còn lại bao nhiêu quả?', 'There are $a balloons. $b pop. How many are left?'),
    stimulus: '${rep('🎈', a - b)}${rep('💥', b)}',
    correct: '${a - b}',
    wrong: numberWrongs(g, a - b, 3),
    grid: true,
    explain: '$a - $b = ${a - b}',
  );
}

Question _numberBalance(G g) {
  final left = g.range(4, 10);
  final right = g.range(1, left - 1);
  final need = left - right;
  return choice(
    g,
    prompt: g.t('Cần thêm quả cân số mấy vào bên phải để cân thăng bằng?', 'Which weight makes the scale balance?'),
    stimulus: 'scale:$left:$right + ?:-1',
    correct: '$need',
    wrong: numberWrongs(g, need, 3, min: 1),
    grid: true,
    explain: '$right + $need = $left',
  );
}

Question _make10(G g) {
  final n = g.range(1, 9);
  return choice(
    g,
    prompt: g.t('Cần thêm mấy chấm nữa để đầy khung 10 ô?', 'How many more dots to fill the ten-frame?'),
    stimulus: 'tf:$n',
    correct: '${10 - n}',
    wrong: numberWrongs(g, 10 - n, 3, min: 1),
    grid: true,
    explain: '$n + ${10 - n} = 10',
  );
}

Question _exprSign(G g) {
  final a = g.range(1, 9), b = g.range(1, 9);
  final sum = a + b;
  final c = g.chance(0.25) ? sum : sum + g.pick<int>([-3, -2, -1, 1, 2, 3]);
  return fill(
    g,
    prompt: g.t('Tính rồi kéo dấu >, < hoặc = vào chỗ trống', 'Work it out, then drag >, < or ='),
    before: '$a + $b',
    after: '$c',
    correct: sign(sum, c),
    wrong: ['>', '<', '='].where((s) => s != sign(sum, c)).toList(),
    explain: '$a + $b = $sum, $sum ${signWord(g, sum, c)} $c',
  );
}

Question _pictureAlgebra(G g) {
  final items = g.sample(['🍎', '🍊', '🍌', '🍓', '🍇'], 2);
  final va = g.range(1, 5), vb = g.range(1, 5);
  final twice = g.chance(0.3);
  final ans = twice ? va + va + vb : va + vb;
  return choice(
    g,
    prompt: g.t('Mỗi hình có một giá trị. Tính kết quả!', 'Each fruit has a value. Work out the answer!'),
    stimulus: '${items[0]} = $va    ${items[1]} = $vb\n${twice ? '${items[0]} + ${items[0]} + ${items[1]}' : '${items[0]} + ${items[1]}'} = ❓',
    correct: '$ans',
    wrong: numberWrongs(g, ans, 3, min: 1),
    grid: true,
  );
}

Question _bundles(G g) {
  final u = g.range(1, 9);
  return choice(
    g,
    prompt: g.t('1 bó 10 que tính và $u que lẻ là số mấy?', 'One bundle of 10 and $u more. What number is it?'),
    stimulus: 'blocks:1:$u',
    correct: '${10 + u}',
    wrong: ['$u', '${10 + u + 1}', '${10 + u - 1}', '1$u'].where((x) => x != '${10 + u}').toSet().take(3).toList(),
    grid: true,
    explain: '10 + $u = ${10 + u}',
  );
}

Question _share(G g) {
  final k = g.range(2, 3);
  final each = g.range(1, 3);
  final total = k * each;
  final (giver, item) = g.pick([('🐰', '🥕'), ('🐻', '🍯'), ('🐶', '🦴'), ('🐱', '🐟')]);
  return CounterQuestion(
    prompt: g.t('Chia đều $total ${nameOf(g, item)} cho $k bạn ${nameOf(g, giver)}', 'Share $total ${nameOf(g, item)} equally between $k ${nameOf(g, giver)}s'),
    item: item,
    pool: total,
    plates: [for (var i = 0; i < k; i++) Plate(label: giver, target: each)],
    explain: g.t('Mỗi bạn được $each.', 'Each gets $each.'),
  );
}

Question _pairsTo10(G g) {
  final lefts = g.sample([1, 2, 3, 4, 6, 7, 8, 9], 4);
  return MatchQuestion(
    prompt: g.t('Nối 2 quả bóng có tổng bằng 10', 'Match two bubbles that add up to 10'),
    pairs: [for (final l in lefts) ('🫧 $l', '🫧 ${10 - l}')],
  );
}

final level10 = LevelDef(
  level: 10,
  name: 'Cộng & trừ trực quan (10 - 20)',
  skill: 'Tách - gộp, thêm vào, bớt đi, làm tròn 10',
  color: AppColors.orange,
  shadow: AppColors.orangeDark,
  games: [
    GameDef(code: 'L10_G01', title: 'Tách - gộp số', chapter: chapterNumbers, how: 'Tìm số còn lại khi chia 2 phần', make: _numberBond),
    GameDef(code: 'L10_G02', title: 'Thêm vào (phép cộng)', chapter: chapterNumbers, how: 'Đếm số có sẵn và số thêm vào', make: _addAction),
    GameDef(code: 'L10_G03', title: 'Bớt đi (phép trừ)', chapter: chapterNumbers, how: 'Đếm số còn lại sau khi bớt', make: _subAction),
    GameDef(code: 'L10_G04', title: 'Cân bằng cán cân', chapter: chapterNumbers, how: 'Chọn quả cân để 2 bên bằng nhau', make: _numberBalance),
    GameDef(code: 'L10_G05', title: 'Làm tròn 10', chapter: chapterNumbers, how: 'Cần thêm mấy để đủ 10?', make: _make10),
    GameDef(code: 'L10_G06', title: 'So sánh phép tính với số', chapter: chapterNumbers, how: 'Tính rồi điền dấu >, <, =', make: _exprSign),
    GameDef(code: 'L10_G07', title: 'Mật mã hình ảnh', chapter: chapterPattern, how: 'Thay hình bằng số rồi tính', make: _pictureAlgebra),
    GameDef(code: 'L10_G08', title: 'Bó 10 và que lẻ', chapter: chapterNumbers, how: 'Đọc số từ bó chục và que lẻ', make: _bundles),
    GameDef(code: 'L10_G09', title: 'Chia đều cho các bạn', chapter: chapterNumbers, how: 'Chia đều cho mỗi bạn', make: _share, count: 3),
    GameDef(code: 'L10_G10', title: 'Tổng bằng 10', chapter: chapterNumbers, how: 'Nối 2 số có tổng bằng 10', make: _pairsTo10),
  ],
);
