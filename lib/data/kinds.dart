import '../models/game.dart';
import '../models/question.dart';
import 'ages.dart';
import 'content_pack.dart';
import 'levels.dart';

/// Kind of question (Tìm bóng, Mê cung, Đếm...): every game belongs to one
/// kind, and a question from data/content/ can name its own with "loai".
class QuestionKind {
  const QuestionKind(this.id, this.name, this.icon, this.games);

  /// Value of "loai" in the question files.
  final String id;
  final String name;
  final String icon;

  /// Game codes of this kind.
  final List<String> games;

  static QuestionKind? byId(String? id) {
    for (final k in allKinds) {
      if (k.id == id) return k;
    }
    return null;
  }

  static QuestionKind ofGame(String code) => allKinds.firstWhere((k) => k.games.contains(code));

  /// Kind id of a game, or null for a game in no kind.
  static String? idOfGame(String code) {
    for (final k in allKinds) {
      if (k.games.contains(code)) return k.id;
    }
    return null;
  }

  /// Skills of the free-play activities (not question kinds), for reports.
  static const extraSkills = {
    'van_hoa': ('Văn hóa Việt', '🏮'),
    'dan_gian': ('Trò chơi dân gian', '🎲'),
    'sang_tao': ('Sáng tạo', '🎨'),
  };

  /// Name and icon of any skill id (question kind or extra skill).
  static (String, String)? skillName(String id) {
    final k = byId(id);
    if (k != null) return (k.name, k.icon);
    return extraSkills[id];
  }
}

const allKinds = [
  QuestionKind('mau_hinh', 'Màu sắc & hình khối', '🔺', ['L1_G15', 'L1_G16', 'L2_G15', 'L2_G16', 'L1_G02', 'L1_G05', 'L13_G07']),
  QuestionKind('khac_biet', 'Tìm điểm khác biệt', '🔍', ['L2_G18', 'L2_G01']),
  QuestionKind('theo_mau', 'Sắp xếp theo mẫu', '📋', ['L1_G17', 'L9_G11']),
  QuestionKind('tu_nhien', 'Tự nhiên & xã hội', '🌿', ['L14_G01', 'L14_G02', 'L14_G03', 'L14_G04', 'L14_G05', 'L14_G06', 'L14_G11']),
  QuestionKind('thoi_gian', 'Thời gian & lịch', '📅', ['L11_G08', 'L13_G08', 'L13_G11']),
  QuestionKind('nghe_goi_ten', 'Nghe & gọi tên', '🎧', ['L1_G12', 'L3_G12', 'L1_G01', 'L3_G01', 'L5_G01']),
  QuestionKind('quan_sat', 'Quan sát, tìm hình khác', '👀', ['L1_G11', 'L2_G12', 'L1_G08', 'L1_G10', 'L2_G04', 'L2_G06', 'L3_G08']),
  QuestionKind('tim_bong', 'Tìm bóng', '🌑', ['L1_G14', 'L2_G14', 'L1_G03']),
  QuestionKind('ghep_hinh', 'Ghép hình', '🧩', ['L2_G11', 'L9_G13', 'L1_G04', 'L2_G03', 'L2_G10', 'L3_G09']),
  QuestionKind('phan_loai', 'Phân loại & ghép đôi', '🗂️', ['L1_G09', 'L2_G05', 'L2_G09', 'L4_G02', 'L4_G09']),
  QuestionKind('so_sanh', 'So sánh', '⚖️',
      ['L1_G06', 'L1_G07', 'L6_G04', 'L6_G05', 'L6_G06', 'L6_G10', 'L9_G03', 'L9_G04', 'L10_G06', 'L11_G02', 'L11_G06', 'L12_G04', 'L13_G05', 'L13_G06']),
  QuestionKind('khong_gian', 'Không gian & phương hướng', '🧭', ['L2_G13', 'L2_G08', 'L7_G07', 'L9_G08', 'L9_G09']),
  QuestionKind('me_cung', 'Mê cung', '🌀', ['L9_G14', 'L2_G07', 'L4_G07', 'L12_G06']),
  QuestionKind('tri_nho', 'Trí nhớ', '🃏', ['L1_G13', 'L3_G11', 'L3_G10']),
  QuestionKind('sudoku', 'Sudoku', '🔲', ['L2_G17', 'L9_G12', 'L9_G07', 'L12_G08']),
  QuestionKind('quy_luat', 'Quy luật', '🔁',
      ['L4_G06', 'L7_G01', 'L7_G02', 'L7_G03', 'L7_G04', 'L7_G05', 'L7_G06', 'L7_G08', 'L7_G09', 'L7_G10', 'L11_G04', 'L12_G02']),
  QuestionKind('dem', 'Đếm', '🔢', ['L2_G02', 'L4_G10', 'L6_G01', 'L6_G02', 'L6_G03', 'L6_G07', 'L6_G08', 'L6_G09', 'L11_G03', 'L11_G07', 'L13_G09']),
  QuestionKind('chu_so', 'Chữ cái & chữ số', '🔤', ['L3_G02', 'L3_G03', 'L3_G04', 'L3_G05', 'L3_G07', 'L4_G01', 'L4_G03', 'L4_G08']),
  QuestionKind('danh_van', 'Đánh vần & từ', '📖', ['L5_G02', 'L5_G03', 'L5_G04', 'L5_G05', 'L5_G06', 'L5_G07', 'L5_G08', 'L5_G09', 'L5_G10', 'L14_G07', 'L14_G10']),
  QuestionKind('cau', 'Từ & câu', '💬',
      ['L8_G01', 'L8_G02', 'L8_G03', 'L8_G04', 'L8_G05', 'L8_G06', 'L8_G07', 'L8_G08', 'L8_G09', 'L8_G10', 'L12_G09', 'L14_G08', 'L14_G09']),
  QuestionKind('tinh_toan', 'Tính toán', '➕', [
    'L10_G01', 'L10_G02', 'L10_G03', 'L10_G04', 'L10_G05', 'L10_G07', 'L10_G08', 'L10_G09', 'L10_G10', //
    'L11_G01', 'L11_G05', 'L11_G09', 'L13_G01', 'L13_G02', 'L13_G03', 'L13_G04', 'L13_G10', 'L12_G01', 'L12_G05', 'L12_G07',
  ]),
  QuestionKind('suy_luan', 'Suy luận & đố mẹo', '🧠', ['L9_G01', 'L9_G02', 'L9_G05', 'L9_G06', 'L9_G10', 'L12_G10']),
  QuestionKind('to_mau', 'Tô màu & nối điểm', '🎨', ['L3_G06', 'L4_G04', 'L4_G05', 'L11_G10', 'L12_G03']),
];

/// Games of [kind] a child of [age] may get (all of them without an age).
List<GameDef> gamesOfKind(QuestionKind kind, AgeBand? age) => [
      for (final l in allLevels)
        if (age == null || l.level <= age.lastLevel)
          for (final g in l.games)
            if (kind.games.contains(g.code)) g,
    ];

/// Book questions tagged with [kind] that sit in games of another kind
/// (e.g. "Hình nào quay ngược chiều?" in a quan_sat game, tagged khong_gian).
List<CustomQuestion> taggedQuestions(QuestionKind kind, Lang lang, AgeBand? age) {
  final pack = ContentPack.current;
  if (pack == null) return const [];
  final maxLevel = age?.lastLevel ?? 99;
  return [
    for (final e in pack.games.entries)
      if (!kind.games.contains(e.key) && (int.tryParse(e.key.substring(1, e.key.indexOf('_'))) ?? 99) <= maxLevel)
        for (final q in e.value.forLang(lang))
          if (q.kind == kind.id && (age?.allows(q.difficulty) ?? true)) q,
  ];
}

/// How many book questions a kind has for this age (shown on the menu).
/// Counted from the content index, without loading the questions.
int bookQuestionCount(QuestionKind kind, Lang lang, AgeBand? age) {
  final pack = ContentPack.current;
  if (pack == null) return 0;
  bool fits(int? d) => age?.allows(d) ?? true;
  final maxLevel = age?.lastLevel ?? 99;
  final own = {for (final g in gamesOfKind(kind, age)) g.code};
  var n = 0;
  for (final code in {...pack.index.keys, ...pack.games.keys}) {
    final ix = pack.index[code] ?? GameIndex.of(pack.games[code]!, const []);
    if (own.contains(code)) {
      if (ix.mode == ContentMode.generated) continue;
      n += ix.count(lang, (k, d) => (k == null || k == kind.id) && fits(d));
    } else if (!kind.games.contains(code) && _levelOf(code) <= maxLevel) {
      n += ix.count(lang, (k, d) => k == kind.id && fits(d));
    }
  }
  return n;
}

int _levelOf(String code) => int.tryParse(code.substring(1, code.indexOf('_'))) ?? 99;

/// Loads the book questions a lesson of [kind] may use (once; web fetches
/// them from the server only now).
Future<void> loadKind(QuestionKind kind, AgeBand? age) async {
  final pack = ContentPack.current;
  if (pack == null) return;
  final maxLevel = age?.lastLevel ?? 99;
  await pack.ensure([
    for (final g in gamesOfKind(kind, age)) g.code,
    for (final code in pack.codesTagged(kind.id))
      if (_levelOf(code) <= maxLevel) code,
  ]);
}

/// Loads the book questions of these games (once).
Future<void> loadGames(Iterable<GameDef> games) async => ContentPack.current?.ensure([for (final g in games) g.code]);

/// A lesson of one kind: questions from its games (generated and book ones)
/// plus book questions tagged with it elsewhere.
List<Question> buildKindLesson(QuestionKind kind, G g, {int count = 8}) {
  final games = gamesOfKind(kind, g.age);
  final tagged = taggedQuestions(kind, g.lang, g.age);
  final makers = <GameMaker>[
    for (final x in games) customMaker(x),
    if (tagged.isNotEmpty)
      for (var i = 0; i < (games.length ~/ 2).clamp(1, 4); i++) (G g) => g.pick(tagged).build(g.r),
  ];
  if (makers.isEmpty) return const [];
  return uniqueQuestions(makers, g, count);
}
