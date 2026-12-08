import 'dart:math';

import '../models/game.dart';
import '../models/question.dart';
import 'gen.dart';

/// "Ôn thi vào lớp 1": a system of question kinds (dạng bài) in four
/// subjects, each at one of three levels, and review tests built from them.
///
/// The kinds follow what grade-1 entrance practice usually asks (counting,
/// comparing, + and − within 10 and 20, patterns, letters, sounds, tone
/// marks, spelling rules, sentences, everyday knowledge and manners), plus
/// grade-1 maths up to 100 as the hardest level. Every question here is
/// written for this app.
///
/// A numbered test ("Đề 3" of a level) always has the same questions, so a
/// child can do it again and beat the old score; "Đề ngẫu nhiên" and the
/// reviews by kind are new each time.

enum ExamSubject {
  toan('toan', 'Toán', '🔢'),
  tiengViet('tieng_viet', 'Tiếng Việt', '📖'),
  tuDuy('tu_duy', 'Tư duy', '🧠'),
  xaHoi('xa_hoi', 'Tự nhiên – Xã hội', '🌿');

  const ExamSubject(this.id, this.name, this.icon);
  final String id;
  final String name;
  final String icon;
}

/// The three levels.
enum ExamLevel {
  easy(1, 'Làm quen', 'Phạm vi 10, có hình minh hoạ'),
  medium(2, 'Vững vàng', 'Phạm vi 20, đọc âm, vần, dấu thanh'),
  hard(3, 'Thử thách', 'Phạm vi 100, chính tả, câu, suy luận');

  const ExamLevel(this.n, this.name, this.about);
  final int n;
  final String name;
  final String about;

  String get stars => '⭐' * n;
}

/// One question of a test, with its subject and the report skill
/// (a QuestionKind id) it counts for.
class ExamItem {
  const ExamItem(this.subject, this.skill, this.question);
  final ExamSubject subject;
  final String skill;
  final Question question;
}

/// A question kind (dạng bài): what it asks, its level and its maker.
class ExamType {
  const ExamType(this.id, this.subject, this.level, this.name, this.make);
  final String id;
  final ExamSubject subject;
  final ExamLevel level;
  final String name;
  final ExamItem Function(G g) make;
}

const _e = ExamLevel.easy, _m = ExamLevel.medium, _h = ExamLevel.hard;
const _sToan = ExamSubject.toan, _sTv = ExamSubject.tiengViet, _sTd = ExamSubject.tuDuy, _sXh = ExamSubject.xaHoi;

/// Every kind, by subject then level.
final examTypes = <ExamType>[
  ExamType('dem', _sToan, _e, 'Đếm số lượng', _count),
  ExamType('lon_be', _sToan, _e, 'Số lớn nhất, bé nhất', _biggest),
  ExamType('dien_dau', _sToan, _e, 'So sánh: điền dấu >, <, =', _compareSign),
  ExamType('cong_tranh', _sToan, _e, 'Phép cộng theo tranh', _addStory),
  ExamType('tru_tranh', _sToan, _e, 'Phép trừ theo tranh', _subStory),
  ExamType('tinh_10', _sToan, _e, 'Cộng, trừ trong phạm vi 10', _calc),
  ExamType('hinh', _sToan, _e, 'Nhận dạng hình', _shapeName),
  ExamType('cao_thap', _sToan, _e, 'Cao – thấp, to – nhỏ', _sizes),
  ExamType('o_giua', _sToan, _e, 'Vị trí: ở giữa', _middle),
  ExamType('lien_sau', _sToan, _m, 'Số liền trước, liền sau', _beforeAfter),
  ExamType('day_so', _sToan, _m, 'Số còn thiếu trong dãy', _missingNumber),
  ExamType('tach_gop', _sToan, _m, 'Tách – gộp số', _split),
  ExamType('so_o_giua', _sToan, _m, 'Số ở giữa: a < ? < b', _between),
  ExamType('so_sanh_tong', _sToan, _m, 'So sánh phép tính với số', _compareSums),
  ExamType('tinh_20', _sToan, _m, 'Cộng, trừ trong phạm vi 20', _calc20),
  ExamType('thu_tu', _sToan, _m, 'Thứ tự: thứ nhất, thứ hai…', _ordinal),
  ExamType('xem_gio', _sToan, _m, 'Xem giờ đúng', _clock),
  ExamType('tim_so', _sToan, _h, 'Tìm số trong phép tính', _missingTerm),
  ExamType('chuc_dv', _sToan, _h, 'Chục và đơn vị', _tensOnes),
  ExamType('doc_so', _sToan, _h, 'Đọc, viết số đến 100', _readNumber),
  ExamType('tron_chuc', _sToan, _h, 'Số tròn chục', _roundTens),
  ExamType('lap_so', _sToan, _h, 'Lập số có hai chữ số', _digitsMake),
  ExamType('dung_sai', _sToan, _h, 'Phép tính đúng hay sai', _trueFalse),
  ExamType('lap_phep', _sToan, _h, 'Lập phép tính từ ba số', _threeNumbers),
  ExamType('loi_van', _sToan, _h, 'Toán có lời văn', _story100),
  ExamType('do_dai', _sToan, _h, 'Đo độ dài (cm)', _lengthCm),
  ExamType('tuan_le', _sToan, _h, 'Tuần lễ và ngày', _weekPlus),
  ExamType('kim_gio', _sToan, _h, 'Kim đồng hồ', _bedtime),
  ExamType('nhan_chu', _sTv, _e, 'Nhận biết chữ cái', _whichLetter),
  ExamType('nghe_chon', _sTv, _e, 'Nghe và chọn hình', _listen),
  ExamType('chu_dau', _sTv, _e, 'Chữ cái đầu của tên', _firstSound),
  ExamType('nguyen_am', _sTv, _m, 'Nguyên âm, phụ âm', _vowel),
  ExamType('dien_am', _sTv, _m, 'Điền âm còn thiếu', _missingSound),
  ExamType('tu_hinh', _sTv, _m, 'Chọn từ đúng với hình', _wordForPicture),
  ExamType('dau_thanh', _sTv, _m, 'Dấu thanh', _toneMark),
  ExamType('tim_van', _sTv, _m, 'Tìm vần của tiếng', _vowelPart),
  ExamType('dem_tieng', _sTv, _m, 'Đếm tiếng trong câu', _countWords),
  ExamType('cung_van', _sTv, _h, 'Tiếng cùng vần', _rhyme),
  ExamType('chinh_ta', _sTv, _h, 'Chính tả c/k, g/gh, ng/ngh', _spelling),
  ExamType('xep_cau', _sTv, _h, 'Xếp từ thành câu', _sentence),
  ExamType('dien_tu', _sTv, _h, 'Điền từ vào câu', _wordInSentence),
  ExamType('quy_luat_hinh', _sTd, _e, 'Quy luật hình', _nextInPattern),
  ExamType('to_dan', _sTd, _e, 'Hình to dần, nhỏ dần', _sizeSequence),
  ExamType('khac_nhom', _sTd, _e, 'Hình khác nhóm', _oddOne),
  ExamType('nhieu_it', _sTd, _e, 'Nhiều hơn, ít hơn', _moreSide),
  ExamType('quy_luat_so', _sTd, _m, 'Quy luật dãy số', _numberPattern),
  ExamType('sap_xep', _sTd, _m, 'Sắp xếp số theo thứ tự', _bigToSmall),
  ExamType('suy_luan', _sTd, _h, 'Suy luận: ai cao nhất?', _tallest),
  ExamType('tu_nhien', _sXh, _e, 'Cơ thể, con vật, thời tiết', _nature),
  ExamType('ung_xu', _sXh, _e, 'Ứng xử và an toàn', _manners),
  ExamType('thu_ngay', _sXh, _m, 'Các ngày trong tuần', _tomorrow),
];

ExamType? examTypeById(String id) => examTypes.where((t) => t.id == id).firstOrNull;

/// Questions per subject in one test (10 in all).
const examPlan = {ExamSubject.toan: 4, ExamSubject.tiengViet: 3, ExamSubject.tuDuy: 2, ExamSubject.xaHoi: 1};

/// Numbered tests per level.
const examCount = 10;

/// Saved-score id of test [number] of [level].
String examId(ExamLevel level, int number) => 'L${level.n}_de_$number';

/// The questions of test [number] (1..[examCount]) of [level]; the same
/// every time.
List<ExamItem> buildExam(ExamLevel level, int number) => _build(Random(level.n * 100003 + number * 7919 + 17), level);

/// A new random test of [level].
List<ExamItem> buildRandomExam(ExamLevel level, Random r) => _build(r, level);

/// [count] questions of one kind.
List<ExamItem> buildTypeReview(ExamType t, Random r, {int count = 10}) => _fill(G(r, Lang.vi), [t], count);

/// A test of [level]: kinds of that level and below; about two in three
/// questions from the level itself, when the subject has kinds there.
List<ExamItem> _build(Random r, ExamLevel level) {
  final g = G(r, Lang.vi);
  final out = <ExamItem>[];
  for (final MapEntry(key: subject, value: n) in examPlan.entries) {
    final mine = [for (final t in examTypes) if (t.subject == subject && t.level.n <= level.n) t];
    final top = [for (final t in mine) if (t.level == level) t];
    final lower = [for (final t in mine) if (t.level != level) t];
    final nTop = top.isEmpty ? 0 : (lower.isEmpty ? n : max(1, (n * 2 / 3).round()));
    final items = [..._fill(g, top, nTop), ..._fill(g, lower, n - nTop)];
    out.addAll(items.length < n ? _fill(g, mine, n) : items);
  }
  return out;
}

/// [n] different questions from [types], taking the kinds in turn.
List<ExamItem> _fill(G g, List<ExamType> types, int n) {
  if (types.isEmpty || n <= 0) return [];
  final order = g.shuffled(types);
  final out = <ExamItem>[];
  final seen = <String>{};
  var i = 0, guard = 0;
  while (out.length < n && guard++ < 300) {
    final item = order[i++ % order.length].make(g);
    if (seen.add(item.question.key)) out.add(item);
  }
  return out;
}

ExamItem _toan(String skill, Question q) => ExamItem(ExamSubject.toan, skill, q);
ExamItem _tv(String skill, Question q) => ExamItem(ExamSubject.tiengViet, skill, q);
ExamItem _td(String skill, Question q) => ExamItem(ExamSubject.tuDuy, skill, q);
ExamItem _xh(String skill, Question q) => ExamItem(ExamSubject.xaHoi, skill, q);

// ------------------------------------------------------------ Toán

const _things = [
  ('🍎', 'quả táo'),
  ('🐟', 'con cá'),
  ('⭐', 'ngôi sao'),
  ('🎈', 'quả bóng bay'),
  ('🐥', 'chú gà con'),
  ('🌸', 'bông hoa'),
  ('🚗', 'chiếc ô tô'),
  ('🦋', 'con bướm'),
  ('🍓', 'quả dâu'),
  ('🐞', 'con bọ rùa'),
];

ExamItem _count(G g) {
  final (e, name) = g.pick(_things);
  final n = g.range(4, 10);
  return _toan(
    'dem',
    choice(g, prompt: 'Có bao nhiêu $name?', stimulus: rows5(e, n), correct: '$n', wrong: numberWrongs(g, n, 3, min: 1), grid: true),
  );
}

ExamItem _beforeAfter(G g) {
  final n = g.range(2, 19);
  final after = g.r.nextBool();
  final ans = after ? n + 1 : n - 1;
  return _toan(
    'dem',
    choice(
      g,
      prompt: after ? 'Số liền sau của $n là số nào?' : 'Số liền trước của $n là số nào?',
      correct: '$ans',
      wrong: {after ? n - 1 : n + 1, n, ans + (after ? 1 : -1)}.where((x) => x != ans && x >= 0).map((x) => '$x').toList(),
      grid: true,
      explain: after ? 'Đếm tiếp: $n, $ans.' : 'Đếm lùi: $n, $ans.',
    ),
  );
}

ExamItem _compareSign(G g) {
  final a = g.range(0, 10), b = g.range(0, 10);
  final sign = a > b ? '>' : (a < b ? '<' : '=');
  return _toan(
    'so_sanh',
    fill(
      g,
      prompt: 'Điền dấu >, < hoặc = vào chỗ trống',
      before: '$a',
      after: '$b',
      correct: sign,
      wrong: const ['>', '<', '='],
      speech: 'Điền dấu lớn hơn, bé hơn hoặc bằng: $a và $b',
      explain: a == b ? '$a bằng $b.' : (a > b ? '$a lớn hơn $b.' : '$a bé hơn $b.'),
    ),
  );
}

ExamItem _biggest(G g) {
  final nums = g.sample(List.generate(21, (i) => i), 4);
  final big = g.r.nextBool();
  final ans = big ? nums.reduce(max) : nums.reduce(min);
  return _toan(
    'so_sanh',
    ChoiceQuestion(
      prompt: big ? 'Số nào lớn nhất?' : 'Số nào bé nhất?',
      options: [for (final n in nums) '$n'],
      answer: nums.indexOf(ans),
      grid: true,
    ),
  );
}

ExamItem _addStory(G g) {
  final (e, name) = g.pick(_things);
  final a = g.range(1, 6), b = g.range(1, 10 - a);
  final unit = name.split(' ').first;
  return _toan(
    'tinh_toan',
    choice(
      g,
      prompt: 'Có $a $name, thêm $b $unit nữa. Có tất cả mấy $unit?',
      stimulus: '${rep(e, a)} ➕ ${rep(e, b)}',
      correct: '${a + b}',
      wrong: numberWrongs(g, a + b, 3, min: 1),
      grid: true,
      explain: '$a + $b = ${a + b}',
    ),
  );
}

ExamItem _subStory(G g) {
  final stories = [
    ('🎈', 'quả bóng bay', 'bay mất', 'quả'),
    ('🍪', 'cái bánh', 'bé ăn mất', 'cái'),
    ('🐦', 'con chim', 'bay đi', 'con'),
    ('🍬', 'cái kẹo', 'bé cho bạn', 'cái'),
  ];
  final (e, name, verb, unit) = g.pick(stories);
  final a = g.range(4, 10), b = g.range(1, a - 1);
  return _toan(
    'tinh_toan',
    choice(
      g,
      prompt: 'Có $a $name, $verb $b $unit. Còn lại mấy $unit?',
      stimulus: rep(e, a),
      correct: '${a - b}',
      wrong: numberWrongs(g, a - b, 3, min: 0),
      grid: true,
      explain: '$a - $b = ${a - b}',
    ),
  );
}

ExamItem _calc(G g) {
  final plus = g.r.nextBool();
  final a = g.range(1, 9);
  final b = plus ? g.range(0, 10 - a) : g.range(0, a);
  final ans = plus ? a + b : a - b;
  final op = plus ? '+' : '-';
  return _toan(
    'tinh_toan',
    fill(
      g,
      prompt: 'Tính',
      before: '$a $op $b =',
      after: '',
      correct: '$ans',
      wrong: numberWrongs(g, ans, 3),
      speech: 'Tính: $a ${plus ? 'cộng' : 'trừ'} $b bằng mấy?',
    ),
  );
}

ExamItem _split(G g) {
  final n = g.range(4, 10);
  final a = g.range(1, n - 1);
  return _toan(
    'tinh_toan',
    fill(
      g,
      prompt: '$n gồm $a và mấy?',
      stimulus: 'tf:$n',
      before: '$n gồm $a và',
      after: '',
      correct: '${n - a}',
      wrong: numberWrongs(g, n - a, 3, min: 0),
      explain: '$a + ${n - a} = $n',
    ),
  );
}

ExamItem _missingNumber(G g) {
  final up = g.r.nextInt(3) > 0;
  final start = up ? g.range(0, 16) : g.range(4, 20);
  final seq = [for (var i = 0; i < 4; i++) up ? start + i : start - i];
  final hole = g.range(1, 3);
  return _toan(
    'dem',
    fill(
      g,
      prompt: 'Số nào còn thiếu?',
      before: '${seq.take(hole).join(', ')},',
      after: ', ${seq.skip(hole + 1).join(', ')}',
      correct: '${seq[hole]}',
      wrong: numberWrongs(g, seq[hole], 3, min: 0, spread: 2),
      speech: 'Số nào còn thiếu trong dãy số?',
    ),
  );
}

const _shapes = [('🔺', 'hình tam giác'), ('🟦', 'hình vuông'), ('🔵', 'hình tròn'), ('⭐', 'ngôi sao')];

ExamItem _shapeName(G g) {
  final pick = g.pick(_shapes);
  final opts = g.shuffled(_shapes);
  return _toan(
    'mau_hinh',
    ChoiceQuestion(prompt: 'Đâu là ${pick.$2}?', options: [for (final s in opts) s.$1], answer: opts.indexOf(pick), grid: true),
  );
}

ExamItem _clock(G g) {
  final h = g.range(1, 12);
  return _toan(
    'thoi_gian',
    choice(
      g,
      prompt: 'Đồng hồ chỉ mấy giờ?',
      stimulus: 'clock:$h:0',
      correct: '$h giờ',
      wrong: [for (final x in numberWrongs(g, h, 3, min: 1)) if (int.parse(x) <= 12) '$x giờ', '${h % 12 + 1} giờ'],
      explain: 'Kim ngắn chỉ số $h, kim dài chỉ số 12: $h giờ.',
    ),
  );
}

const _animals = ['🐶', '🐱', '🐰', '🐻', '🐼', '🐸', '🐵', '🐷'];

ExamItem _middle(G g) {
  final three = g.sample(_animals, 3);
  return _toan(
    'khong_gian',
    ChoiceQuestion(prompt: 'Bạn nào đứng ở giữa?', stimulus: three.join('  '), options: g.shuffled(three), answer: -1, grid: true),
  ).fixAnswer(three[1]);
}

ExamItem _ordinal(G g) {
  final row = g.sample(_animals, 5);
  final k = g.range(1, 4);
  const names = ['thứ nhất', 'thứ hai', 'thứ ba', 'thứ tư'];
  return _toan(
    'khong_gian',
    ChoiceQuestion(
      prompt: 'Đếm từ trái sang phải: bạn ${names[k - 1]} là ai?',
      stimulus: row.join(' '),
      options: g.shuffled(row.take(4)),
      answer: -1,
      grid: true,
    ),
  ).fixAnswer(row[k - 1]);
}

extension on ExamItem {
  /// Points the choice at [correct] after the options were shuffled.
  ExamItem fixAnswer(String correct) {
    final q = question as ChoiceQuestion;
    return ExamItem(
      subject,
      skill,
      ChoiceQuestion(
        prompt: q.prompt,
        stimulus: q.stimulus,
        options: q.options,
        answer: q.options.indexOf(correct),
        grid: q.grid,
        explain: q.explain,
        speech: q.speech,
      ),
    );
  }
}

// ------------------------------------------------------------ Tiếng Việt

/// Words a child knows, split into first sound and the rest (vần + dấu).
const _words = [
  ('🐔', 'g', 'à', 'a'),
  ('🐄', 'b', 'ò', 'o'),
  ('🐟', 'c', 'á', 'a'),
  ('🐱', 'm', 'èo', 'eo'),
  ('🌸', 'h', 'oa', 'oa'),
  ('🐘', 'v', 'oi', 'oi'),
  ('🚗', 'x', 'e', 'e'),
  ('🍃', 'l', 'á', 'a'),
  ('🏠', 'nh', 'à', 'a'),
  ('🐰', 'th', 'ỏ', 'o'),
  ('🐒', 'kh', 'ỉ', 'i'),
  ('🐐', 'd', 'ê', 'ê'),
  ('🍇', 'nh', 'o', 'o'),
  ('🦀', 'c', 'ua', 'ua'),
  ('🐢', 'r', 'ùa', 'ua'),
  ('🦐', 't', 'ôm', 'ôm'),
  ('🍦', 'k', 'em', 'em'),
  ('🍬', 'k', 'ẹo', 'eo'),
];

const _lookAlike = [
  ['o', 'ô', 'ơ', 'a'],
  ['a', 'ă', 'â', 'o'],
  ['e', 'ê', 'c', 'o'],
  ['u', 'ư', 'n', 'v'],
  ['d', 'đ', 'b', 'p'],
  ['b', 'd', 'p', 'q'],
  ['m', 'n', 'h', 'u'],
  ['i', 't', 'l', 'k'],
  ['g', 'q', 'y', 'p'],
  ['s', 'x', 'r', 'v'],
];

ExamItem _whichLetter(G g) {
  final set = g.pick(_lookAlike);
  final target = g.pick(set);
  return _tv(
    'chu_so',
    ChoiceQuestion(prompt: 'Đâu là chữ $target?', speech: 'Bé chạm vào chữ $target', options: g.shuffled(set), answer: -1, grid: true),
  ).fixAnswer(target);
}

ExamItem _firstSound(G g) {
  final w = g.pick(_words);
  final others = {for (final x in _words) x.$2}..remove(w.$2);
  return _tv(
    'danh_van',
    choice(
      g,
      prompt: 'Tên của hình này bắt đầu bằng chữ nào?',
      stimulus: w.$1,
      correct: w.$2,
      wrong: g.sample(others, 3),
      grid: true,
      explain: '${w.$2}${w.$3}: chữ đầu là ${w.$2}.',
    ),
  );
}

ExamItem _missingSound(G g) {
  final w = g.pick(_words);
  final others = {for (final x in _words) x.$2}..remove(w.$2);
  return _tv(
    'danh_van',
    fill(
      g,
      prompt: 'Điền chữ còn thiếu',
      stimulus: w.$1,
      before: '',
      after: w.$3,
      correct: w.$2,
      wrong: g.sample(others, 2),
      inline: true,
    ),
  );
}

ExamItem _rhyme(G g) {
  final w = g.pick(_words);
  final same = [for (final x in _words) if (x.$4 == w.$4 && x != w) x];
  if (same.isEmpty) return _vowelPart(g);
  final right = g.pick(same);
  final wrong = g.sample([for (final x in _words) if (x.$4 != w.$4) x], 2);
  String word((String, String, String, String) x) => '${x.$2}${x.$3}';
  return _tv(
    'danh_van',
    choice(
      g,
      prompt: 'Tiếng nào có cùng vần với tiếng "${word(w)}"?',
      correct: word(right),
      wrong: [for (final x in wrong) word(x)],
      explain: '${word(w)} và ${word(right)} cùng có vần ${w.$4}.',
    ),
  );
}

ExamItem _vowelPart(G g) {
  final w = g.pick([for (final x in _words) if (x.$4.length >= 2) x]);
  final others = {for (final x in _words) x.$4}..remove(w.$4);
  return _tv(
    'danh_van',
    choice(
      g,
      prompt: 'Tiếng "${w.$2}${w.$3}" có vần gì?',
      stimulus: w.$1,
      correct: w.$4,
      wrong: g.sample(others, 2),
      grid: true,
    ),
  );
}

/// c/k, g/gh, ng/ngh: the spelling rules of grade 1.
const _spellings = [
  ('🍦', 'k', 'c', 'em', 'Trước e, ê, i viết k.'),
  ('✂️', 'k', 'c', 'éo', 'Trước e, ê, i viết k.'),
  ('🐟', 'c', 'k', 'á', 'Trước a, o, u viết c.'),
  ('🦀', 'c', 'k', 'ua', 'Trước a, o, u viết c.'),
  ('🐔', 'g', 'gh', 'à', 'Trước a, o, u viết g.'),
  ('🪑', 'gh', 'g', 'ế', 'Trước e, ê, i viết gh.'),
  ('😴', 'ng', 'ngh', 'ủ', 'Trước a, o, u viết ng.'),
  ('👂', 'ngh', 'ng', 'e', 'Trước e, ê, i viết ngh.'),
];

ExamItem _spelling(G g) {
  final (e, right, wrong, rest, why) = g.pick(_spellings);
  return _tv(
    'danh_van',
    fill(g, prompt: 'Chọn chữ đúng', stimulus: e, before: '', after: rest, correct: right, wrong: [wrong], inline: true, explain: why),
  );
}

const _sentences = [
  'Bé đi học',
  'Mẹ đi chợ',
  'Bé chào cô giáo',
  'Bố đọc báo',
  'Con mèo bắt chuột',
  'Bé tưới cây',
  'Gà mẹ gọi gà con',
  'Em yêu bà',
  'Bé đánh răng',
  'Chú chó vẫy đuôi',
];

ExamItem _sentence(G g) {
  final s = g.pick(_sentences);
  return _tv('cau', ArrangeQuestion(prompt: 'Xếp các tiếng thành câu đúng', answer: s.split(' ')));
}

ExamItem _countWords(G g) {
  final s = g.pick(_sentences);
  final n = s.split(' ').length;
  return _tv(
    'cau',
    choice(g, prompt: 'Câu "$s." có mấy tiếng?', correct: '$n', wrong: numberWrongs(g, n, 2, min: 2, spread: 2), grid: true),
  );
}

const _listenWords = [
  ('🍎', 'quả táo'),
  ('🍌', 'quả chuối'),
  ('🐘', 'con voi'),
  ('🐔', 'con gà'),
  ('🚲', 'xe đạp'),
  ('📚', 'quyển sách'),
  ('✏️', 'bút chì'),
  ('☂️', 'cái ô'),
  ('🌙', 'mặt trăng'),
  ('🐢', 'con rùa'),
];

ExamItem _listen(G g) {
  final four = g.sample(_listenWords, 4);
  final pick = four.first;
  final opts = g.shuffled(four);
  return _tv(
    'nghe_goi_ten',
    ChoiceQuestion(
      prompt: 'Nghe và chạm vào hình đúng',
      speech: 'Bé chạm vào ${pick.$2}',
      options: [for (final o in opts) o.$1],
      answer: opts.indexOf(pick),
      grid: true,
      explain: 'Đó là ${pick.$2}.',
    ),
  );
}

// ------------------------------------------------------------ Tư duy

const _patternSets = [
  ['🔴', '🔵', '🟡'],
  ['🍎', '🍌', '🍇'],
  ['🐶', '🐱', '🐰'],
  ['⭐', '🌙', '☀️'],
  ['🚗', '🚲', '✈️'],
];

ExamItem _nextInPattern(G g) {
  final set = g.pick(_patternSets);
  final unit = switch (g.range(0, 3)) {
    0 => [set[0], set[1]],
    1 => [set[0], set[1], set[1]],
    2 => [set[0], set[0], set[1]],
    _ => [set[0], set[1], set[2]],
  };
  final shown = [for (var i = 0; i < unit.length * 2 + 1; i++) unit[i % unit.length]];
  final ans = unit[shown.length % unit.length];
  return _td(
    'quy_luat',
    ChoiceQuestion(prompt: 'Hình tiếp theo là hình nào?', stimulus: '${shown.join(' ')} ❓', options: set, answer: set.indexOf(ans), grid: true),
  );
}

ExamItem _numberPattern(G g) {
  final step = g.pick([1, 2, 2, 5, -1, -2]);
  final start = step > 0 ? g.range(0, 6) : g.range(10, 20);
  final seq = [for (var i = 0; i < 5; i++) start + step * i];
  return _td(
    'quy_luat',
    fill(
      g,
      prompt: 'Số tiếp theo là số nào?',
      before: '${seq.take(4).join(', ')},',
      after: '',
      correct: '${seq[4]}',
      wrong: numberWrongs(g, seq[4], 3, min: 0),
      explain: step > 0 ? 'Mỗi lần thêm $step.' : 'Mỗi lần bớt ${-step}.',
    ),
  );
}

const _groups = [
  ('quả', ['🍎', '🍌', '🍇', '🍊', '🍓', '🍉']),
  ('con vật', ['🐶', '🐱', '🐰', '🐻', '🐘', '🐔']),
  ('xe cộ', ['🚗', '🚌', '🚲', '🚂', '✈️', '🚢']),
  ('quần áo', ['👕', '👖', '👗', '🧦', '🧥', '👒']),
  ('đồ dùng học tập', ['✏️', '📚', '🎒', '📏', '🖍️', '✂️']),
];

ExamItem _oddOne(G g) {
  final two = g.sample(_groups, 2);
  final three = g.sample(two[0].$2, 3);
  final odd = g.pick(two[1].$2);
  final opts = g.shuffled([...three, odd]);
  return _td(
    'phan_loai',
    ChoiceQuestion(
      prompt: 'Hình nào không cùng nhóm với các hình còn lại?',
      options: opts,
      answer: opts.indexOf(odd),
      grid: true,
      explain: 'Ba hình kia đều là ${two[0].$1}.',
    ),
  );
}

ExamItem _moreSide(G g) {
  final (e, name) = g.pick(_things);
  final a = g.range(2, 8);
  var b = g.range(2, 8);
  if (b == a) b = a + 1;
  final unit = name.split(' ').first;
  final more = g.r.nextBool();
  return _td(
    'so_sanh',
    ChoiceQuestion(
      prompt: more ? 'Bên nào có nhiều $unit hơn?' : 'Bên nào có ít $unit hơn?',
      stimulus: '${rep(e, a)}||${rep(e, b)}',
      options: const ['⬅️ Bên trái', 'Bên phải ➡️'],
      answer: (more ? a > b : a < b) ? 0 : 1,
      explain: 'Bên trái có $a, bên phải có $b.',
    ),
  );
}

const _kids = ['An', 'Bình', 'Chi', 'Dũng', 'Hoa', 'Lan', 'Minh', 'Nam'];

ExamItem _tallest(G g) {
  final p = g.sample(_kids, 3);
  final (word, top, low) = g.pick([('cao', 'cao nhất', 'thấp nhất'), ('nhanh', 'nhanh nhất', 'chậm nhất'), ('lớn', 'lớn nhất', 'nhỏ nhất')]);
  final askTop = g.r.nextBool();
  return _td(
    'suy_luan',
    ChoiceQuestion(
      prompt: '${p[0]} $word hơn ${p[1]}. ${p[1]} $word hơn ${p[2]}. Ai ${askTop ? top : low}?',
      options: g.shuffled(p),
      answer: -1,
    ),
  ).fixAnswer(askTop ? p[0] : p[2]);
}

ExamItem _bigToSmall(G g) {
  final nums = g.sample(List.generate(g.r.nextBool() ? 21 : 51, (i) => i), 4);
  final up = g.r.nextBool();
  final sorted = [...nums]..sort();
  final ans = up ? sorted : sorted.reversed.toList();
  return _td(
    'so_sanh',
    ArrangeQuestion(
      prompt: up ? 'Xếp các số theo thứ tự từ bé đến lớn' : 'Xếp các số theo thứ tự từ lớn đến bé',
      answer: [for (final n in ans) '$n'],
      separator: ', ',
    ),
  );
}

// ------------------------------------------------------------ Tự nhiên – Xã hội

/// (question, right, wrongs, explanation, grid of pictures).
const _natureBank = [
  ('Con vật nào sống dưới nước?', '🐟', ['🐄', '🐔', '🐱'], 'Cá sống dưới nước, thở bằng mang.', true),
  ('Con vật nào biết bay?', '🐦', ['🐶', '🐢', '🐷'], 'Chim có cánh nên biết bay.', true),
  ('Con vật nào cho chúng ta sữa?', '🐄', ['🐔', '🐟', '🐸'], 'Bò sữa cho sữa, bé uống sữa mau lớn.', true),
  ('Bé nhìn mọi vật bằng gì?', '👀', ['👂', '👃', '👅'], 'Mắt giúp ta nhìn.', true),
  ('Bé nghe âm thanh bằng gì?', '👂', ['👀', '👃', '✋'], 'Tai giúp ta nghe.', true),
  ('Bé ngửi mùi hoa thơm bằng gì?', '👃', ['👂', '👀', '🦶'], 'Mũi giúp ta ngửi.', true),
  ('Trời mưa, bé cần mang theo gì?', '☂️', ['🕶️', '🩳', '🏖️'], 'Mang ô hoặc áo mưa để không bị ướt.', true),
  ('Trời lạnh, bé nên mặc gì?', '🧥', ['🩳', '👙', '🩴'], 'Mặc áo ấm để không bị ốm.', true),
  ('Đèn giao thông màu nào báo phải dừng lại?', '🔴', ['🟢', '🟡', '🔵'], 'Đèn đỏ thì dừng lại, đèn xanh mới được đi.', true),
  ('Khi qua đường, bé cần làm gì?', 'Nắm tay người lớn', ['Chạy thật nhanh', 'Vừa đi vừa chơi'], 'Luôn nắm tay người lớn khi qua đường.', false),
  ('Trước khi ăn, bé cần làm gì?', 'Rửa tay sạch', ['Xem ti vi', 'Đi ngủ'], 'Rửa tay bằng xà phòng để sạch vi khuẩn.', false),
  ('Buổi sáng thức dậy, bé làm gì đầu tiên?', 'Đánh răng, rửa mặt', ['Ăn kẹo', 'Chơi điện thoại'], 'Đánh răng, rửa mặt cho sạch sẽ.', false),
  ('Được bạn cho quà, bé nói gì?', 'Cảm ơn bạn', ['Xin lỗi bạn', 'Không nói gì'], 'Nhận quà thì nói lời cảm ơn.', false),
  ('Lỡ làm rơi đồ của bạn, bé nói gì?', 'Xin lỗi bạn', ['Cảm ơn bạn', 'Tại bạn đấy'], 'Làm sai thì xin lỗi.', false),
  ('Cây cần gì để lớn lên?', 'Nước và ánh nắng', ['Kẹo và bánh', 'Đồ chơi'], 'Cây cần nước, ánh sáng, không khí và đất.', false),
  ('Một tuần có mấy ngày?', '7 ngày', ['5 ngày', '10 ngày'], 'Thứ Hai đến Chủ nhật: 7 ngày.', false),
  ('Thấy đám cháy, cần gọi số điện thoại nào?', '114', ['113', '115'], 'Gọi 114 để báo cháy (113 là công an, 115 là cấp cứu).', false),
  ('Vật nào là vật sống?', '🌳', ['🪨', '🚗', '🧸'], 'Cây lớn lên, cần nước và thức ăn: cây là vật sống.', true),
  ('Đồ dùng nào dùng để học?', '✏️', ['🍳', '🧹', '🛏️'], 'Bút chì dùng để viết, vẽ.', true),
  ('Mặt trời mọc vào lúc nào?', 'Buổi sáng', ['Buổi tối', 'Nửa đêm'], 'Mặt trời mọc vào buổi sáng và lặn vào buổi chiều tối.', false),
  ('Ai dạy bé học ở trường?', 'Thầy cô giáo', ['Bác sĩ', 'Chú công an'], 'Thầy cô dạy bé ở trường.', false),
  ('Bé bị đau, bị ốm thì ai khám cho bé?', 'Bác sĩ', ['Cô giáo', 'Chú lái xe'], 'Bác sĩ khám bệnh, chữa bệnh.', false),
];

ExamItem _nature(G g) {
  final (prompt, right, wrongs, why, grid) = g.pick(_natureBank);
  return _xh('tu_nhien', choice(g, prompt: prompt, correct: right, wrong: wrongs, explain: why, grid: grid));
}

const _weekdays = ['thứ Hai', 'thứ Ba', 'thứ Tư', 'thứ Năm', 'thứ Sáu', 'thứ Bảy', 'Chủ nhật'];

ExamItem _tomorrow(G g) {
  final d = g.range(0, 6);
  final next = g.r.nextBool();
  final ans = _weekdays[(d + (next ? 1 : 6)) % 7];
  return _xh(
    'thoi_gian',
    choice(
      g,
      prompt: 'Hôm nay là ${_weekdays[d]}. ${next ? 'Ngày mai' : 'Hôm qua'} là thứ mấy?',
      correct: ans[0].toUpperCase() + ans.substring(1),
      wrong: [
        for (final x in g.sample([for (final w in _weekdays) if (w != ans) w], 2)) x[0].toUpperCase() + x.substring(1),
      ],
    ),
  );
}

// ------------------------------------------------------------ more kinds
// Kinds seen in grade-1 entrance practice (a < ? < b, 7 + ? = 9, comparing
// sums, sizes, vowels, tone marks...). The questions are our own.

ExamItem _between(G g) {
  final a = g.range(0, 17);
  final b = a + 2;
  return _toan(
    'so_sanh',
    fill(
      g,
      prompt: 'Số nào điền vào chỗ trống cho đúng?',
      before: '$a <',
      after: '< $b',
      correct: '${a + 1}',
      wrong: ['$a', '$b', '${b + 1}'],
      speech: 'Số nào lớn hơn $a và bé hơn $b?',
      explain: '$a < ${a + 1} < $b',
    ),
  );
}

ExamItem _missingTerm(G g) {
  final plus = g.r.nextBool();
  final a = g.range(1, plus ? 15 : 20);
  final x = plus ? g.range(0, 20 - a) : g.range(0, a);
  final c = plus ? a + x : a - x;
  return _toan(
    'tinh_toan',
    fill(
      g,
      prompt: 'Điền số còn thiếu',
      before: '$a ${plus ? '+' : '-'}',
      after: '= $c',
      correct: '$x',
      wrong: numberWrongs(g, x, 3, min: 0),
      speech: '$a ${plus ? 'cộng' : 'trừ'} mấy bằng $c?',
      explain: '$a ${plus ? '+' : '-'} $x = $c',
    ),
  );
}

ExamItem _compareSums(G g) {
  final a = g.range(1, 6), b = g.range(0, 10 - a);
  final c = g.range(max(0, a + b - 2), min(10, a + b + 2));
  final sum = a + b;
  final sign = sum > c ? '>' : (sum < c ? '<' : '=');
  return _toan(
    'so_sanh',
    fill(
      g,
      prompt: 'Điền dấu >, < hoặc =',
      before: '$a + $b',
      after: '$c',
      correct: sign,
      wrong: const ['>', '<', '='],
      speech: 'So sánh $a cộng $b với $c',
      explain: '$a + $b = $sum, nên $a + $b $sign $c.',
    ),
  );
}

ExamItem _calc20(G g) {
  final plus = g.r.nextBool();
  final a = plus ? g.range(10, 17) : g.range(11, 20);
  final b = plus ? g.range(1, 19 - a) : g.range(1, a - 10);
  final ans = plus ? a + b : a - b;
  return _toan(
    'tinh_toan',
    fill(
      g,
      prompt: 'Tính',
      before: '$a ${plus ? '+' : '-'} $b =',
      after: '',
      correct: '$ans',
      wrong: numberWrongs(g, ans, 3, min: 0),
      speech: 'Tính: $a ${plus ? 'cộng' : 'trừ'} $b bằng mấy?',
    ),
  );
}

ExamItem _sizes(G g) {
  final (e, name, tall) = g.pick(const [
    ('🌳', 'cây', true),
    ('🏠', 'ngôi nhà', true),
    ('🦒', 'con hươu', true),
    ('🎈', 'quả bóng', false),
    ('🐘', 'con voi', false),
    ('🍉', 'quả dưa', false),
  ]);
  final most = g.r.nextBool();
  final word = tall ? (most ? 'cao nhất' : 'thấp nhất') : (most ? 'to nhất' : 'nhỏ nhất');
  final scales = tall ? ['1:1.6', '1:1.1', '1:0.7', '1:0.45'] : ['1.3', '0.95', '0.7', '0.5'];
  String tok(String sc) => tall ? 'st:$sc:$e' : 'sz:$sc:$e';
  final opts = g.shuffled(scales);
  final right = most ? scales.first : scales.last;
  return _toan(
    'so_sanh',
    ChoiceQuestion(prompt: 'Chọn $name $word', options: [for (final o in opts) tok(o)], answer: opts.indexOf(right), grid: true),
  );
}

ExamItem _sizeSequence(G g) {
  final e = g.pick(const ['⭐', '🍎', '🐟', '🌸', '🔵']);
  final down = g.r.nextBool();
  final steps = down ? ['1.4', '1.1', '0.85', '0.6'] : ['0.6', '0.85', '1.1', '1.4'];
  final next = down ? '0.4' : '1.7';
  final opts = g.shuffled([next, ...steps.take(2)]);
  return _td(
    'quy_luat',
    ChoiceQuestion(
      prompt: 'Hình tiếp theo là hình nào?',
      stimulus: [for (final x in steps) 'sz:$x:$e'].join(' '),
      options: [for (final o in opts) 'sz:$o:$e'],
      answer: opts.indexOf(next),
      grid: true,
      explain: down ? 'Các hình nhỏ dần.' : 'Các hình to dần.',
    ),
  );
}

const _vowels = ['a', 'ă', 'â', 'e', 'ê', 'i', 'o', 'ô', 'ơ', 'u', 'ư', 'y'];
const _consonants = ['b', 'c', 'd', 'đ', 'g', 'h', 'k', 'l', 'm', 'n', 'p', 'r', 's', 't', 'v', 'x'];

ExamItem _vowel(G g) {
  final findVowel = g.r.nextInt(3) > 0;
  final right = g.pick(findVowel ? _vowels : _consonants);
  final wrong = g.sample(findVowel ? _consonants : _vowels, 3);
  return _tv(
    'chu_so',
    choice(
      g,
      prompt: findVowel ? 'Chữ nào là nguyên âm?' : 'Chữ nào là phụ âm?',
      correct: right,
      wrong: wrong,
      grid: true,
      explain: 'Nguyên âm: a, ă, â, e, ê, i, o, ô, ơ, u, ư, y.',
    ),
  );
}

/// Syllables with all six tones: ngang, huyền, sắc, hỏi, ngã, nặng.
const _toneSets = [
  ['ma', 'mà', 'má', 'mả', 'mã', 'mạ'],
  ['ba', 'bà', 'bá', 'bả', 'bã', 'bạ'],
  ['me', 'mè', 'mé', 'mẻ', 'mẽ', 'mẹ'],
  ['co', 'cò', 'có', 'cỏ', 'cõ', 'cọ'],
  ['la', 'là', 'lá', 'lả', 'lã', 'lạ'],
  ['vo', 'vò', 'vó', 'vỏ', 'võ', 'vọ'],
];
const _toneNames = ['không có dấu', 'dấu huyền', 'dấu sắc', 'dấu hỏi', 'dấu ngã', 'dấu nặng'];

ExamItem _toneMark(G g) {
  final set = g.pick(_toneSets);
  final t = g.range(1, 5);
  final others = g.sample([for (var i = 0; i < 6; i++) if (i != t) i], 3);
  return _tv(
    'danh_van',
    choice(
      g,
      prompt: 'Tiếng nào có ${_toneNames[t]}?',
      correct: set[t],
      wrong: [for (final i in others) set[i]],
      grid: true,
    ),
  );
}

ExamItem _wordForPicture(G g) {
  final four = g.sample(_listenWords, 4);
  final pick = four.first;
  return _tv(
    'nghe_goi_ten',
    choice(
      g,
      prompt: 'Chọn từ đúng với hình',
      stimulus: pick.$1,
      correct: pick.$2,
      wrong: [for (final w in four.skip(1)) w.$2],
    ),
  );
}

/// Sentences with one word missing: (before, word, after, wrong words, picture).
const _gapSentences = [
  ('Mẹ đi', 'chợ', 'mua rau.', ['bơi', 'ngủ'], '🛒'),
  ('Bé', 'uống', 'sữa mỗi sáng.', ['đọc', 'trèo'], '🥛'),
  ('Con', 'mèo', 'kêu meo meo.', ['bò', 'gà'], '🐱'),
  ('Chú gà trống gáy', 'ò ó o', '.', ['ủn ỉn', 'gâu gâu'], '🐓'),
  ('Bé đội', 'mũ', 'khi đi nắng.', ['giày', 'bát'], '🧢'),
  ('Bầu trời có', 'mặt trăng', 'và sao.', ['cá vàng', 'bàn ghế'], '🌙'),
  ('Bé', 'tưới', 'cây cho cây xanh tốt.', ['ăn', 'đá'], '🌱'),
  ('Bố lái', 'xe', 'đưa bé đi học.', ['bút', 'cá'], '🚗'),
];

ExamItem _wordInSentence(G g) {
  final (before, word, after, wrong, pic) = g.pick(_gapSentences);
  return _tv(
    'cau',
    fill(g, prompt: 'Chọn từ điền vào chỗ trống', stimulus: pic, before: before, after: after, correct: word, wrong: wrong),
  );
}

/// What to do in a situation (đạo đức, kĩ năng sống).
const _mannersBank = [
  ('Gặp cô giáo ở cổng trường, bé làm gì?', 'Khoanh tay chào cô', ['Chạy đi chỗ khác', 'Không nói gì']),
  ('Bạn bị ngã, bé nên làm gì?', 'Đỡ bạn dậy và hỏi han', ['Cười bạn', 'Bỏ đi chơi']),
  ('Ăn xong kẹo, bé để vỏ kẹo ở đâu?', 'Bỏ vào thùng rác', ['Vứt xuống sàn', 'Nhét vào ghế']),
  ('Ông bà cho quà, bé nhận thế nào?', 'Nhận bằng hai tay và cảm ơn', ['Giật lấy', 'Nhận một tay rồi chạy']),
  ('Trong lớp, muốn phát biểu bé làm gì?', 'Giơ tay xin phép cô', ['Nói thật to', 'Đứng lên bàn']),
  ('Người lạ cho kẹo và rủ đi chơi, bé làm gì?', 'Không đi, báo bố mẹ hoặc cô', ['Đi theo luôn', 'Nhận kẹo rồi đi']),
  ('Chơi đồ chơi xong, bé làm gì?', 'Cất đồ chơi gọn gàng', ['Để bừa ra nhà', 'Vứt đi']),
];

ExamItem _manners(G g) {
  final (prompt, right, wrongs) = g.pick(_mannersBank);
  return _xh('tu_nhien', choice(g, prompt: prompt, correct: right, wrong: wrongs));
}

// ------------------------------------------------------------ Toán nâng cao

ExamItem _nc(String skill, Question q) => ExamItem(ExamSubject.toan, skill, q);

const _units = ['', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín'];

/// A number 0..99 in Vietnamese words: 21 "hai mươi mốt", 15 "mười lăm".
String numberWords(int n) {
  if (n == 0) return 'không';
  final t = n ~/ 10, u = n % 10;
  if (t == 0) return _units[u];
  final head = t == 1 ? 'mười' : '${_units[t]} mươi';
  if (u == 0) return head;
  final tail = switch (u) {
    1 => t == 1 ? 'một' : 'mốt',
    4 => t == 1 ? 'bốn' : 'tư',
    5 => 'lăm',
    _ => _units[u],
  };
  return '$head $tail';
}

ExamItem _tensOnes(G g) {
  final t = g.range(1, 9), u = g.range(0, 9);
  final n = t * 10 + u;
  String say(int a, int b) => '$a chục $b đơn vị';
  return _nc(
    'chu_so',
    choice(
      g,
      prompt: 'Số $n gồm mấy chục và mấy đơn vị?',
      stimulus: 'blocks:$t:$u',
      correct: say(t, u),
      wrong: [say(u, t), say(t, (u + 1) % 10), say((t % 9) + 1, u)],
    ),
  );
}

ExamItem _readNumber(G g) {
  final n = g.range(11, 99);
  final rev = (n % 10) * 10 + n ~/ 10;
  final toDigits = g.r.nextBool();
  return _nc(
    'chu_so',
    toDigits
        ? choice(
            g,
            prompt: 'Số "${numberWords(n)}" viết là số nào?',
            correct: '$n',
            wrong: [if (rev != n && rev >= 10) '$rev', '${n ~/ 10}0${n % 10}', '${n == 99 ? 98 : n + 1}'],
            grid: true,
          )
        : choice(
            g,
            prompt: 'Số $n đọc là gì?',
            correct: numberWords(n),
            wrong: [numberWords(n == 99 ? 98 : n + 1), if (rev != n && rev >= 10) numberWords(rev), numberWords(n == 11 ? 12 : n - 1)],
          ),
  );
}

ExamItem _roundTens(G g) {
  final t = g.range(1, 9) * 10;
  final wrong = g.sample([for (var i = 11; i < 100; i++) if (i % 10 != 0) i], 3);
  return _nc(
    'chu_so',
    choice(g, prompt: 'Số nào là số tròn chục?', correct: '$t', wrong: [for (final w in wrong) '$w'], grid: true, explain: 'Số tròn chục có chữ số 0 ở hàng đơn vị.'),
  );
}

ExamItem _trueFalse(G g) {
  final plus = g.r.nextBool();
  final a = g.range(10, 60), b = g.range(1, 9);
  final right = plus ? a + b : a - b;
  final ok = g.r.nextBool();
  final shown = ok ? right : right + g.pick([-10, -1, 1, 10]);
  return _nc(
    'tinh_toan',
    trueFalseQ(
      g,
      prompt: '$a ${plus ? '+' : '-'} $b = $shown. Đúng hay sai?',
      answer: ok,
      explain: '$a ${plus ? '+' : '-'} $b = $right',
    ),
  );
}

ExamItem _threeNumbers(G g) {
  final a = g.range(1, 30), b = g.range(1, 30);
  final c = a + b;
  return _nc(
    'tinh_toan',
    choice(
      g,
      prompt: 'Với ba số $a, $b, $c, phép tính nào đúng?',
      correct: g.pick(['$a + $b = $c', '$b + $a = $c', '$c - $a = $b', '$c - $b = $a']),
      wrong: ['$a + $c = $b', '$a - $b = $c', '$b - $c = $a'],
    ),
  );
}

const _stories100 = [
  ('Lan có {a} viên bi, An có {b} viên bi. Cả hai bạn có tất cả bao nhiêu viên bi?', true, 'viên bi'),
  ('Lớp em có {a} bạn nam và {b} bạn nữ. Lớp em có tất cả bao nhiêu bạn?', true, 'bạn'),
  ('Vườn nhà bà có {a} cây cam và {b} cây bưởi. Vườn có tất cả bao nhiêu cây?', true, 'cây'),
  ('Mẹ có {a} quả trứng, mẹ đã dùng {b} quả. Mẹ còn lại bao nhiêu quả trứng?', false, 'quả'),
  ('Trên cành có {a} con chim, {b} con bay đi. Trên cành còn lại bao nhiêu con chim?', false, 'con'),
  ('Sợi dây dài {a} cm, bé cắt đi {b} cm. Sợi dây còn lại dài bao nhiêu xăng-ti-mét?', false, 'cm'),
];

ExamItem _story100(G g) {
  final (text, plus, unit) = g.pick(_stories100);
  // No carrying: ones add up to at most 9 (or the ones of b are not more).
  final at = g.range(1, 6), bt = plus ? g.range(0, 8 - at) : g.range(0, at - 1);
  final au = g.range(plus ? 0 : 3, 9), bu = plus ? g.range(0, 9 - au) : g.range(0, au);
  final a = at * 10 + au, b = max(1, bt * 10 + bu);
  final ans = plus ? a + b : a - b;
  return _nc(
    'tinh_toan',
    choice(
      g,
      prompt: text.replaceAll('{a}', '$a').replaceAll('{b}', '$b'),
      correct: '$ans $unit',
      wrong: [for (final w in numberWrongs(g, ans, 2, min: 0, spread: 10)) '$w $unit', '${plus ? (a - b).abs() : a + b} $unit'],
      explain: '$a ${plus ? '+' : '-'} $b = $ans',
    ),
  );
}

ExamItem _lengthCm(G g) {
  final a = g.range(10, 19), b = g.range(1, 9);
  final plus = g.r.nextBool();
  final int ans = plus ? a + b : (a - b).abs();
  return _nc(
    'so_sanh',
    choice(
      g,
      prompt: plus
          ? 'Đoạn thẳng AB dài $a cm, đoạn BC dài $b cm. Cả hai đoạn dài bao nhiêu xăng-ti-mét?'
          : 'Bút chì dài ${max(a, b)} cm, tẩy dài ${min(a, b)} cm. Bút chì dài hơn tẩy bao nhiêu xăng-ti-mét?',
      correct: '$ans cm',
      wrong: [for (final w in numberWrongs(g, ans, 3, min: 1)) '$w cm'],
    ),
  );
}

ExamItem _weekPlus(G g) {
  final w = g.range(1, 2), d = g.range(1, 6);
  final ans = w * 7 + d;
  return _nc(
    'thoi_gian',
    choice(
      g,
      prompt: 'Bé được nghỉ $w tuần lễ và $d ngày. Bé được nghỉ tất cả bao nhiêu ngày?',
      correct: '$ans ngày',
      wrong: ['${w + d} ngày', '${w * 10 + d} ngày', '${ans + 1} ngày'],
      explain: '1 tuần lễ có 7 ngày: ${List.filled(w, '7').join(' + ')} + $d = $ans.',
    ),
  );
}

ExamItem _bedtime(G g) {
  final (h, what) = g.pick(const [(9, 'đi ngủ lúc 9 giờ tối'), (6, 'thức dậy lúc 6 giờ sáng'), (7, 'đi học lúc 7 giờ sáng'), (11, 'ăn trưa lúc 11 giờ')]);
  final short = g.r.nextBool();
  return _nc(
    'thoi_gian',
    choice(
      g,
      prompt: 'Bé $what. Khi đó kim ${short ? 'ngắn' : 'dài'} chỉ vào số mấy?',
      stimulus: 'clock:$h:0',
      correct: short ? '$h' : '12',
      wrong: short ? ['12', '${h + 1}', '${h - 1}'] : ['$h', '6', '3'],
      grid: true,
      explain: 'Giờ đúng: kim dài chỉ số 12, kim ngắn chỉ số giờ.',
    ),
  );
}

ExamItem _digitsMake(G g) {
  final ds = g.sample([1, 2, 3, 4, 5, 6, 7, 8, 9], 2);
  final big = g.r.nextBool();
  final hi = max(ds[0], ds[1]), lo = min(ds[0], ds[1]);
  final ans = big ? hi * 10 + lo : lo * 10 + hi;
  final other = big ? lo * 10 + hi : hi * 10 + lo;
  return _nc(
    'chu_so',
    choice(
      g,
      prompt: 'Từ hai chữ số $hi và $lo, viết được số có hai chữ số ${big ? 'lớn nhất' : 'bé nhất'} là số nào?',
      correct: '$ans',
      wrong: ['$other', '${hi + lo}', '${hi * 10 + hi}'],
      grid: true,
    ),
  );
}

/// Score out of 10 for [right] of [total].
int examScore(int right, int total) => total == 0 ? 0 : (right * 10 / total).round();

/// A few words for a score.
String examVerdict(int score) => switch (score) {
      10 => 'Xuất sắc! Bé đã sẵn sàng vào lớp 1!',
      >= 8 => 'Giỏi lắm! Bé làm rất tốt.',
      >= 5 => 'Khá đấy! Ôn thêm một chút nữa nhé.',
      _ => 'Cố lên! Mình cùng ôn lại các câu sai nhé.',
    };
