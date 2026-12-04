import '../../models/game.dart';
import '../../models/question.dart';
import '../../theme.dart';
import '../gen.dart';

// L13: Toán lớp 1 (6-7 tuổi). The questions with pictures (number lines,
// rulers, scales, 3D shapes, calendars, tallies, clocks) come from
// data/content/packs/lop1_L13_*.json (tool/lop1.py); these makers are the
// fallback without them.

List<String> _near(G g, int n) => {n + 1, n + 2, (n - 1).abs(), n + 3}.where((x) => x != n).take(3).map((x) => '$x').toList();

Question _lineAdd(G g) {
  final a = g.range(0, 12), b = g.range(1, 7);
  return choice(g,
      prompt: g.t('Bạn ếch đứng ở số $a, nhảy tới $b bước. Ếch đến số mấy?', 'The frog is on $a and jumps $b steps forward. Where is it?'),
      stimulus: '$a + $b = ?',
      correct: '${a + b}',
      wrong: _near(g, a + b),
      grid: true);
}

Question _lineSub(G g) {
  final a = g.range(5, 20), b = g.range(1, 5);
  return choice(g,
      prompt: g.t('Bạn ếch đứng ở số $a, lùi lại $b bước. Ếch đến số mấy?', 'The frog is on $a and jumps $b steps back. Where is it?'),
      stimulus: '$a - $b = ?',
      correct: '${a - b}',
      wrong: _near(g, a - b),
      grid: true);
}

Question _missing(G g) {
  final a = g.range(1, 10), b = g.range(1, 10);
  return choice(g,
      prompt: g.t('Số nào điền vào dấu ?', 'Which number goes in the ?'),
      stimulus: '$a + ? = ${a + b}',
      correct: '$b',
      wrong: _near(g, b),
      grid: true);
}

Question _mental(G g) {
  final t = g.range(1, 8) * 10, u = g.range(1, 9);
  return choice(g, prompt: g.t('Tính nhẩm', 'Work it out'), stimulus: '$t + $u = ?', correct: '${t + u}', wrong: _near(g, t + u), grid: true);
}

Question _measure(G g) {
  final n = g.range(2, 9);
  return choice(g,
      prompt: g.t('Bút chì dài bằng mấy ô vuông?', 'How many squares long is the pencil?'),
      stimulus: '✏️\n${'🟦' * n}',
      correct: '$n',
      wrong: _near(g, n),
      grid: true);
}

const _heavy = ['🐘', '🦛', '🐄', '🐎', '🍉', '🎃'];
const _light = ['🐜', '🐞', '🐝', '🦋', '🍒', '🍓'];

Question _scale(G g) {
  final h = g.pick(_heavy), l = g.pick(_light);
  return choice(g, prompt: g.t('Vật nào nặng hơn?', 'Which one is heavier?'), correct: h, wrong: [l], grid: true);
}

const _solids = {'⚽': 'khối cầu', '🎲': 'khối lập phương', '🥫': 'khối trụ', '📦': 'khối hộp chữ nhật', '🍦': 'khối nón'};

Question _solid(G g) {
  final e = g.pick(_solids.keys.toList());
  return choice(g,
      prompt: g.t('Đồ vật này có dạng khối gì?', 'What solid shape is this?'),
      stimulus: e,
      correct: _solids[e]!,
      wrong: g.sample(_solids.values.where((x) => x != _solids[e]), 2));
}

const _week = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];

Question _weekday(G g) {
  final i = g.range(0, 6);
  final a = _week[(i + 1) % 7];
  return choice(g,
      prompt: g.t('Hôm nay là ${_week[i]}. Ngày mai là thứ mấy?', 'Today is ${_week[i]}. What day is tomorrow?'),
      correct: a,
      wrong: g.sample(_week.where((x) => x != a), 3),
      grid: true);
}

Question _tally(G g) {
  final n = g.range(3, 12);
  return choice(g,
      prompt: g.t('Mỗi vạch là 1 bạn. Có mấy bạn?', 'Each mark is one child. How many children?'),
      stimulus: '${'𝍸 ' * (n ~/ 5)}${'|' * (n % 5)}',
      correct: '$n',
      wrong: _near(g, n),
      grid: true);
}

Question _story(G g) {
  final a = g.range(5, 15), b = g.range(1, a - 1);
  return choice(g,
      prompt: g.t('Lan có $a quả táo, Lan cho bạn $b quả. Lan còn lại mấy quả táo?', 'Lan has $a apples and gives $b away. How many are left?'),
      correct: '${a - b}',
      wrong: _near(g, a - b),
      grid: true);
}

Question _time(G g) {
  final h = g.range(1, 12);
  return choice(g,
      prompt: g.t('Bây giờ là $h giờ. 1 giờ nữa là mấy giờ?', 'It is $h o\'clock. What time will it be in one hour?'),
      correct: '${h % 12 + 1} giờ',
      wrong: ['${(h + 1) % 12 + 1} giờ', '$h giờ rưỡi', '${(h + 10) % 12 + 1} giờ'],
      grid: true);
}

final level13 = LevelDef(
  level: 13,
  name: 'Toán lớp 1',
  skill: 'Tia số, tính nhẩm, đo độ dài, cân, khối hình, lịch, kiểm đếm, giờ',
  color: AppColors.teal,
  shadow: AppColors.tealDark,
  games: [
    GameDef(code: 'L13_G01', title: 'Cộng trên tia số', chapter: chapterNumbers, how: 'Nhảy tới trên tia số để làm phép cộng', make: _lineAdd),
    GameDef(code: 'L13_G02', title: 'Trừ trên tia số', chapter: chapterNumbers, how: 'Lùi lại trên tia số để làm phép trừ', make: _lineSub),
    GameDef(code: 'L13_G03', title: 'Tìm số còn thiếu', chapter: chapterLogic, how: 'Điền số vào dấu ? trong phép tính', make: _missing),
    GameDef(code: 'L13_G04', title: 'Tính nhẩm đến 100', chapter: chapterNumbers, how: 'Cộng, trừ số có 2 chữ số không nhớ', make: _mental),
    GameDef(code: 'L13_G05', title: 'Đo độ dài bằng ô vuông', chapter: chapterNumbers, how: 'Đếm số ô để đo, so sánh dài - ngắn', make: _measure),
    GameDef(code: 'L13_G06', title: 'Cái cân: nặng hay nhẹ?', chapter: chapterLogic, how: 'Nhìn đĩa cân để biết vật nặng hơn', make: _scale),
    GameDef(code: 'L13_G07', title: 'Khối hình 3D', chapter: chapterObserve, how: 'Khối cầu, lập phương, hộp, trụ, nón', make: _solid),
    GameDef(code: 'L13_G08', title: 'Lịch & ngày trong tuần', chapter: chapterLogic, how: 'Đọc tờ lịch, hôm qua - hôm nay - ngày mai', make: _weekday),
    GameDef(code: 'L13_G09', title: 'Bảng kiểm đếm', chapter: chapterNumbers, how: 'Đếm vạch, bó 5 vạch là 5', make: _tally),
    GameDef(code: 'L13_G10', title: 'Toán có lời văn', chapter: chapterNumbers, how: 'Đọc đề, tính thêm, bớt, nhiều hơn', make: _story),
    GameDef(code: 'L13_G11', title: 'Xem giờ & buổi trong ngày', chapter: chapterLogic, how: 'Giờ đúng, giờ rưỡi, sáng - trưa - chiều - tối', make: _time),
  ],
);

