import 'dart:math';

import '../data/ages.dart';
import '../data/content.dart';
import '../data/gen.dart';
import '../data/levels.dart';
import '../models/game.dart';
import '../models/question.dart';

/// "Toán giác quan" for the youngest (2–3 years): seeing more and less
/// without counting, counting to 3, feelings, building a tower big to small,
/// plus the easiest colour, shape and position games. Ideas from everyday
/// activities parents do with toddlers; every question written for the app.
List<Question> toddlerLesson(Random r, {int count = 8}) {
  final g = G(r, Lang.vi, AgeBand.all.first);
  final easy = [
    for (final code in const ['L1_G02', 'L1_G16', 'L1_G06', 'L2_G08'])
      if (allGames.where((x) => x.code == code).firstOrNull case final game?) game.make,
  ];
  return uniqueQuestions([moreOrLess, countToThree, feelings, tower, moreOrLess, countToThree, ...easy], g, count);
}

const _treats = ['🍬', '🍇', '🍪', '🍓', '🎈', '🐟'];

/// Two plates, a clear difference (1–2 against 4–6): which has more / fewer?
Question moreOrLess(G g) {
  final e = g.pick(_treats);
  final few = g.range(1, 2), many = g.range(few + 3, 6);
  final askMore = g.chance(0.6);
  final name = nameOf(g, e);
  return choice(
    g,
    prompt: askMore ? 'Đĩa nào có NHIỀU $name hơn?' : 'Đĩa nào có ÍT $name hơn?',
    speech: askMore ? 'Bé chạm vào đĩa có nhiều $name hơn nhé' : 'Bé chạm vào đĩa có ít $name hơn nhé',
    correct: rep(e, askMore ? many : few),
    wrong: [rep(e, askMore ? few : many)],
    grid: true,
    explain: askMore ? 'Đĩa này có nhiều hơn, nhìn là thấy ngay!' : 'Đĩa này chỉ có một chút thôi.',
  );
}

const _countables = ['🐝', '🐞', '🍉', '🐟', '⭐', '🌸'];

/// How many? 1, 2 or 3.
Question countToThree(G g) {
  final e = g.pick(_countables);
  final n = g.range(1, 3);
  final name = nameOf(g, e);
  return choice(
    g,
    prompt: 'Có mấy $name?',
    speech: 'Bé đếm xem có mấy $name nào',
    stimulus: rep(e, n, sep: ' '),
    correct: '$n',
    wrong: [for (var i = 1; i <= 3; i++) if (i != n) '$i'],
    grid: true,
    explain: n == 1 ? 'Chỉ có 1 thôi.' : 'Đếm nào: ${[for (var i = 1; i <= n; i++) '$i'].join(', ')}. Có $n.',
  );
}

const _faces = [('😀', 'VUI'), ('😢', 'BUỒN'), ('😠', 'TỨC GIẬN'), ('😨', 'SỢ HÃI')];

/// Everyday moments and the feeling they bring.
const _moments = [
  ('Bé được mẹ tặng quà sinh nhật.', '😀'),
  ('Bé được đi chơi công viên với bố.', '😀'),
  ('Que kem của bé rơi xuống đất mất rồi.', '😢'),
  ('Bạn mèo của bé bị lạc, chưa tìm thấy.', '😢'),
  ('Bạn giành mất đồ chơi của bé.', '😠'),
  ('Tháp khối của bé bị bạn xô đổ.', '😠'),
  ('Trời tối, có tiếng sấm thật to.', '😨'),
  ('Một chú chó lạ sủa to ngay cạnh bé.', '😨'),
];

/// Which face is happy / sad…, or how does the child feel when…
Question feelings(G g) {
  if (g.chance(0.5)) {
    final f = g.pick(_faces);
    return choice(
      g,
      prompt: 'Bạn nào đang ${f.$2}?',
      speech: 'Bạn nào đang ${f.$2.toLowerCase()}?',
      correct: f.$1,
      wrong: [for (final x in g.sample(_faces.where((x) => x != f), 2)) x.$1],
      grid: true,
    );
  }
  final m = g.pick(_moments);
  final feel = _faces.firstWhere((f) => f.$1 == m.$2);
  return choice(
    g,
    prompt: '${m.$1} Bé thấy thế nào?',
    correct: m.$2,
    wrong: [for (final x in g.sample(_faces.where((x) => x.$1 != m.$2), 2)) x.$1],
    grid: true,
    explain: 'Lúc đó bé thấy ${feel.$2.toLowerCase()}. Ai cũng có lúc vui, buồn, giận, sợ: hãy kể cho bố mẹ nghe nhé!',
  );
}

const _blocks = ['🟥', '🟦', '🟩', '🟨', '🟧'];

/// Building a tower: the biggest block goes at the bottom, the smallest on top.
Question tower(G g) {
  final e = g.pick(_blocks);
  final bottom = g.chance(0.5);
  return choice(
    g,
    prompt: bottom ? 'Xếp tháp: khối nào đặt DƯỚI CÙNG cho vững?' : 'Xếp tháp: khối nào đặt TRÊN ĐỈNH?',
    speech: bottom ? 'Bé xếp tháp nhé. Khối nào đặt dưới cùng cho vững?' : 'Bé xếp tháp nhé. Khối nào đặt trên đỉnh?',
    correct: bottom ? 'sz:1.4:$e' : 'sz:0.6:$e',
    wrong: ['sz:1.0:$e', bottom ? 'sz:0.6:$e' : 'sz:1.4:$e'],
    grid: true,
    explain: bottom ? 'Khối TO nhất đặt dưới cùng thì tháp không đổ.' : 'Khối NHỎ nhất đặt trên đỉnh.',
  );
}
