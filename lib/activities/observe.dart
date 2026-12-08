import 'dart:math';

import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/content.dart';
import '../data/gen.dart';
import '../models/game.dart';
import '../models/question.dart';
import '../screens/lesson_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';

// ================================================ Quan sát & định hướng
//
// Kinds of worksheet found in the reference books that the app did not have
// yet: left and right, things facing or turned the same way, a secret code
// table, copying lines on a dot grid (and their mirror image), the same
// coloured square, putting things from small to big; and, for the little
// ones, the five senses and day and night. Every picture is an emoji or is
// drawn by code (Glyph tokens dots:, quad:, flip:, rot:, sz:).

bool _hard(G g) => (g.age?.id ?? 1) >= 2;

const _rowThings = ['🐱', '🐶', '🐰', '🐻', '🐸', '🐵', '🍎', '🍌', '🎈', '🚗', '⚽', '🌸', '⭐', '🐟'];

/// Things drawn side-on, so a mirrored one faces the other way.
const _sideways = ['🛴', '🚲', '🐟', '🐌', '🚗', '🐢', '🐇', '🦆', '🐊', '🚂', '🐕', '🐎'];

// ------------------------------------------------------------ Trái – phải

/// A row of pictures: what is just left / right of one of them, or at the
/// far left / right end?
Question leftRight(G g) {
  final n = _hard(g) ? 5 : 4;
  final row = g.sample(_rowThings, n);
  final kind = g.range(0, _hard(g) ? 3 : 1);
  final left = g.r.nextBool();
  final side = left ? 'bên trái' : 'bên phải';
  final arrow = left ? '⬅️' : '➡️';
  late final String prompt, speech, answer;
  if (kind <= 1) {
    final i = left ? g.range(1, n - 1) : g.range(0, n - 2);
    answer = row[left ? i - 1 : i + 1];
    prompt = '$arrow Hình ngay $side của ${row[i]} là hình nào?';
    speech = 'Hình ngay $side của ${nameOf(g, row[i])} là hình nào?';
  } else if (kind == 2) {
    answer = left ? row.first : row.last;
    prompt = '$arrow Hình nào ở ngoài cùng $side?';
    speech = 'Hình nào ở ngoài cùng $side?';
  } else {
    // Two steps from a picture.
    final i = left ? g.range(2, n - 1) : g.range(0, n - 3);
    answer = row[left ? i - 2 : i + 2];
    prompt = 'Đi từ ${row[i]}, bước ${left ? 'sang trái' : 'sang phải'} 2 ô. Bé đến hình nào?';
    speech = 'Đi từ ${nameOf(g, row[i])}, bước ${left ? 'sang trái' : 'sang phải'} hai ô. Bé đến hình nào?';
  }
  final wrong = [...row]..remove(answer);
  return choice(
    g,
    prompt: prompt,
    speech: speech,
    stimulus: 'mat:${row.join(',')};${['⬅️', for (var i = 0; i < n - 2; i++) '_', '➡️'].join(',')}',
    correct: answer,
    wrong: g.sample(wrong, 2),
    grid: true,
    explain: '⬅️ là bên trái, ➡️ là bên phải.',
  );
}

// ------------------------------------------------------------ Cùng hướng

/// A crowd of the same thing facing both ways: tap all that face the same
/// way as the one in the frame.
Question sameWay(G g) {
  final e = g.pick(_sideways);
  final hard = _hard(g);
  final count = hard ? 12 : 8;
  final model = g.r.nextBool() ? e : 'flip:$e';
  final other = model == e ? 'flip:$e' : e;
  final same = g.range(2, count ~/ 2);
  final cells = g.shuffled([for (var i = 0; i < count; i++) i < same ? model : other]);
  return SelectQuestion(
    prompt: 'Chạm vào tất cả các hình quay cùng hướng với hình mẫu.',
    speech: 'Bé chạm vào tất cả các hình quay cùng hướng với hình mẫu nhé',
    stimulus: model,
    cols: 4,
    cells: cells,
    targets: {for (var i = 0; i < count; i++) if (cells[i] == model) i},
    explain: 'Có $same hình quay cùng hướng với hình mẫu.',
  );
}

/// The same picture turned four ways: which one is turned like the model?
Question sameTurn(G g) {
  final e = g.pick(_sideways);
  final angles = g.shuffled([0, 90, 180, 270]);
  final model = angles.first;
  String turned(int a) => a == 0 ? e : 'rot:$a:$e';
  return choice(
    g,
    prompt: 'Hình nào xoay giống hệt hình mẫu?',
    stimulus: turned(model),
    correct: turned(model),
    wrong: [for (final a in angles.skip(1)) turned(a)],
    grid: true,
    explain: 'Bé xem đầu của hình đang quay về phía nào.',
  );
}

// ------------------------------------------------------------ Mật mã

const _codeSymbols = ['❤️', '⭐', '🌙', '🍎', '🐟', '🌸', '☀️', '🎈', '🔺', '🟦'];

/// A code table (picture → number): turn pictures into a number, or a
/// number into pictures.
Question decode(G g) {
  final hard = _hard(g);
  final k = hard ? 4 : 3;
  final syms = g.sample(_codeSymbols, k);
  final len = hard ? g.range(4, 5) : 3;
  final digits = [for (var i = 0; i < len; i++) g.range(1, k)];
  if (digits.toSet().length == 1) digits[0] = digits[0] % k + 1;
  final key = 'mat:${syms.join(',')};${[for (var i = 1; i <= k; i++) '$i'].join(',')}';
  String pics(List<int> d) => d.map((x) => syms[x - 1]).join();
  String nums(List<int> d) => d.join();
  final variants = <List<int>>[];
  final seen = {digits.join()};
  for (var guard = 0; variants.length < 3 && guard < 200; guard++) {
    final v = [...digits];
    if (g.r.nextBool()) {
      final i = g.range(0, len - 2);
      final t = v[i];
      v[i] = v[i + 1];
      v[i + 1] = t;
    } else {
      final i = g.range(0, len - 1);
      v[i] = v[i] % k + 1;
    }
    if (seen.add(nums(v))) variants.add(v);
  }
  final toNumber = g.r.nextBool();
  return choice(
    g,
    prompt: toNumber ? 'Theo bảng mật mã, dãy ${pics(digits)} là số nào?' : 'Theo bảng mật mã, số ${nums(digits)} viết bằng hình nào?',
    speech: toNumber
        ? 'Bé nhìn bảng mật mã, đổi từng hình thành số. Dãy hình này là số nào?'
        : 'Bé nhìn bảng mật mã, đổi từng số thành hình. Số ${digits.join(' ')} viết bằng hình nào?',
    stimulus: key,
    correct: toNumber ? nums(digits) : pics(digits),
    wrong: [for (final v in variants) toNumber ? nums(v) : pics(v)],
    grid: true,
    explain: 'Mỗi hình đổi thành số ở ngay dưới nó.',
  );
}

// ------------------------------------------------------------ Lưới chấm

typedef _Seg = (int, int);

String _dots(int n, Iterable<_Seg> segs) => 'dots:$n:${segs.map((s) => '${s.$1}-${s.$2}').join(',')}';

_Seg _norm(_Seg s) => s.$1 < s.$2 ? s : (s.$2, s.$1);
Set<_Seg> _set(Iterable<_Seg> s) => {for (final x in s) _norm(x)};

/// Mirror left ↔ right, top ↔ bottom, or a quarter turn.
Set<_Seg> _map(int n, Set<_Seg> s, int Function(int r, int c) f) => {
      for (final (a, b) in s) _norm((f(a ~/ n, a % n), f(b ~/ n, b % n))),
    };

/// A line of 3–4 strokes walking between neighbouring dots.
Set<_Seg> _shape(G g, int n, int strokes) {
  while (true) {
    var at = g.range(0, n * n - 1);
    final out = <_Seg>{};
    for (var guard = 0; out.length < strokes && guard < 40; guard++) {
      final r = at ~/ n, c = at % n;
      final dr = g.range(-1, 1), dc = g.range(-1, 1);
      if (dr == 0 && dc == 0) continue;
      final nr = r + dr, nc = c + dc;
      if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue;
      final next = nr * n + nc;
      final s = _norm((at, next));
      if (out.contains(s)) continue;
      out.add(s);
      at = next;
    }
    if (out.length == strokes) return out;
  }
}

String _key(Set<_Seg> s) => (s.map((x) => '${x.$1}-${x.$2}').toList()..sort()).join(',');

/// Lines between dots: find the copy that is exactly the same, or (older
/// children) the mirror image.
Question copyDots(G g) {
  final hard = _hard(g);
  final n = hard ? g.pick([3, 4]) : 3;
  while (true) {
    final shape = _shape(g, n, hard ? 4 : 3);
    final lr = _map(n, shape, (r, c) => r * n + (n - 1 - c));
    final tb = _map(n, shape, (r, c) => (n - 1 - r) * n + c);
    final turn = _map(n, shape, (r, c) => c * n + (n - 1 - r));
    // One stroke moved somewhere else.
    final moved = {...shape}..remove(g.pick(shape.toList()));
    for (var guard = 0; moved.length < shape.length && guard < 40; guard++) {
      final a = g.range(0, n * n - 1), b = g.range(0, n * n - 1);
      final (ar, ac, br, bc) = (a ~/ n, a % n, b ~/ n, b % n);
      if (a != b && (ar - br).abs() <= 1 && (ac - bc).abs() <= 1) moved.add(_norm((a, b)));
    }
    final mirror = hard && g.chance(0.4);
    final answer = mirror ? lr : shape;
    final pool = mirror ? [shape, tb, moved, turn] : [lr, tb, moved, turn];
    final keys = {_key(answer)};
    final wrong = <Set<_Seg>>[];
    for (final w in pool) {
      if (keys.add(_key(w))) wrong.add(w);
    }
    if (wrong.length < 2) continue;
    return choice(
      g,
      prompt: mirror ? 'Hình nào là hình mẫu soi gương (lật trái sang phải)?' : 'Hình nào giống hệt hình mẫu?',
      speech: mirror
          ? 'Bé tưởng tượng đặt một cái gương bên cạnh hình mẫu. Hình trong gương là hình nào?'
          : 'Bé so từng nét với hình mẫu. Hình nào giống hệt hình mẫu?',
      stimulus: _dots(n, shape),
      correct: _dots(n, answer),
      wrong: [for (final w in g.sample(wrong, min(3, wrong.length))) _dots(n, w)],
      grid: true,
      explain: mirror ? 'Soi gương thì bên trái thành bên phải.' : 'Hình đúng có từng nét nằm đúng chỗ như hình mẫu.',
    );
  }
}

// ------------------------------------------------------------ Ô màu

/// A square of four coloured cells: which one is coloured exactly like the
/// model (others are turned, flipped or have two cells swapped)?
Question sameQuad(G g) {
  final c = g.sample('rgbyop'.split(''), 4);
  final m = c.join();
  String at(List<int> order) => order.map((i) => m[i]).join();
  final pool = {
    at([2, 0, 3, 1]), // quarter turn
    at([1, 0, 3, 2]), // mirror
    at([2, 3, 0, 1]), // upside down
    at([3, 2, 1, 0]), // half turn
    at([1, 0, 2, 3]), // two swapped
    at([0, 2, 1, 3]),
  }..remove(m);
  return choice(
    g,
    prompt: 'Ô vuông nào tô màu giống hệt ô mẫu?',
    speech: 'Bé nhìn từng góc của ô mẫu nhé. Ô vuông nào tô màu giống hệt ô mẫu?',
    stimulus: 'quad:$m',
    correct: 'quad:$m',
    wrong: [for (final w in g.sample(pool.toList(), 3)) 'quad:$w'],
    grid: true,
    explain: 'Góc trên bên trái, trên bên phải, dưới bên trái, dưới bên phải đều phải cùng màu.',
  );
}

// ------------------------------------------------------------ Nhỏ → to

/// Put the same picture in order from small to big (or big to small).
Question sizeOrder(G g) {
  final e = g.pick(['🐻', '🎈', '🍎', '⭐', '🐟', '🌸', '🚗', '🐘']);
  final n = _hard(g) ? 5 : 3;
  final sizes = n == 3 ? ['0.55', '0.9', '1.3'] : ['0.45', '0.65', '0.85', '1.05', '1.3'];
  final up = g.r.nextBool();
  final order = [for (final s in up ? sizes : sizes.reversed) 'sz:$s:$e'];
  return ArrangeQuestion(
    prompt: up ? 'Xếp các hình từ NHỎ đến TO' : 'Xếp các hình từ TO đến NHỎ',
    speech: up ? 'Bé xếp các hình từ nhỏ nhất đến to nhất nhé' : 'Bé xếp các hình từ to nhất đến nhỏ nhất nhé',
    answer: order,
    explain: up ? 'Hình nhỏ nhất đứng đầu, to nhất đứng cuối.' : 'Hình to nhất đứng đầu, nhỏ nhất đứng cuối.',
  );
}

// ------------------------------------------------------------ Năm giác quan

/// (part of the body, its name, what it does, [(picture, doing it)]).
const _senses = [
  ('👀', 'đôi mắt', 'nhìn', [('🌈', 'ngắm cầu vồng'), ('📚', 'xem tranh truyện'), ('🚦', 'nhìn đèn giao thông')]),
  ('👂', 'đôi tai', 'nghe', [('🎵', 'nghe bài hát'), ('🔔', 'nghe tiếng chuông'), ('🐦', 'nghe chim hót')]),
  ('👃', 'cái mũi', 'ngửi', [('🌸', 'ngửi mùi hoa'), ('🍞', 'ngửi mùi bánh mì thơm'), ('🍓', 'ngửi mùi dâu thơm')]),
  ('👅', 'cái lưỡi', 'nếm', [('🍋', 'nếm vị chua của quả chanh'), ('🍬', 'nếm vị ngọt của viên kẹo'), ('🧂', 'nếm vị mặn của muối')]),
  ('✋', 'bàn tay', 'sờ', [('🧸', 'sờ gấu bông mềm mại'), ('🧊', 'sờ cục đá lạnh'), ('🐱', 'vuốt bộ lông mèo')]),
];

Question senses(G g) {
  if (g.chance(0.35)) {
    final some = g.sample(_senses, 3);
    return MatchQuestion(
      prompt: 'Nối mỗi bộ phận với việc nó giúp bé làm',
      pairs: [for (final s in some) (s.$1, g.pick(s.$4).$1)],
    );
  }
  final s = g.pick(_senses);
  final (pic, doing) = g.pick(s.$4);
  final others = [..._senses]..remove(s);
  return choice(
    g,
    prompt: 'Bé dùng bộ phận nào để $doing?',
    stimulus: pic,
    correct: s.$1,
    wrong: [for (final o in g.sample(others, 2)) o.$1],
    grid: true,
    explain: 'Bé dùng ${s.$2} để ${s.$3}.',
  );
}

// ------------------------------------------------------------ Ngày – đêm

const _day = ['🏫', '🌻', '🐓', '🌈', '⛱️', '🐝', '🧺'];
const _night = ['🦉', '⭐', '🛌', '🦇', '🌃', '🕯️', '🌙'];

Question dayNight(G g) {
  if (g.chance(0.4)) {
    final night = g.r.nextBool();
    return choice(
      g,
      prompt: night ? 'Hình nào thường thấy vào BAN ĐÊM?' : 'Hình nào thường thấy vào BAN NGÀY?',
      correct: g.pick(night ? _night : _day),
      wrong: g.sample(night ? _day : _night, 2),
      grid: true,
      explain: night ? 'Ban đêm trời tối, có trăng sao, cú mèo đi kiếm ăn, bé đi ngủ.' : 'Ban ngày có ông mặt trời, bé đi học, hoa nở, ong đi lấy mật.',
    );
  }
  return SortQuestion(
    prompt: 'Xếp hình vào ban ngày hay ban đêm',
    speech: 'Bé kéo mỗi hình vào ban ngày hoặc ban đêm nhé',
    groups: const ['☀️ Ban ngày', '🌙 Ban đêm'],
    items: [g.sample(_day, 3), g.sample(_night, 3)],
  );
}

// ------------------------------------------------------------ Bài học

List<Question> observeLesson(Random r, {AgeBand? age, int count = 10}) {
  final g = G(r, Lang.vi, age ?? AgeBand.all[1]);
  return uniqueQuestions([leftRight, leftRight, sameWay, sameTurn, decode, copyDots, copyDots, sameQuad, sizeOrder], g, count);
}

List<Question> sensesLesson(Random r, {int count = 8}) {
  final g = G(r, Lang.vi, AgeBand.all.first);
  return uniqueQuestions([senses, senses, senses, dayNight, dayNight, sizeOrder], g, count);
}

/// Opens a lesson made for the child's age (read once, when it starts).
class AgeLessonScreen extends StatefulWidget {
  const AgeLessonScreen({super.key, required this.build, required this.title, required this.color, required this.skill, required this.activityId});

  final List<Question> Function(AgeBand? age) build;
  final String title;
  final Color color;
  final String skill;
  final String activityId;

  @override
  State<AgeLessonScreen> createState() => _AgeLessonScreenState();
}

class _AgeLessonScreenState extends State<AgeLessonScreen> {
  late final List<Question> _qs = widget.build(AppScope.read(context).age);

  @override
  Widget build(BuildContext context) => LessonScreen(
        questions: _qs,
        color: widget.color,
        title: widget.title,
        skill: widget.skill,
        activityId: widget.activityId,
      );
}

Widget observeScreen() => AgeLessonScreen(
      build: (age) => observeLesson(Random(), age: age),
      title: '👀 Quan sát & định hướng',
      color: AppColors.blue,
      skill: 'khong_gian',
      activityId: 'quan_sat_dinh_huong',
    );
