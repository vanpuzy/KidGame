// What the parent tells the app about the child on first launch (besides
// the age group, see ages.dart).

/// Only used to personalise: avatar and how the buddy greets the child.
/// It never changes which games or pictures the child gets; interests do.
enum Gender {
  boy('👦', 'Bé trai', 'Boy'),
  girl('👧', 'Bé gái', 'Girl'),
  unset('🧒', 'Không muốn nói', 'Prefer not to say');

  const Gender(this.icon, this.vi, this.en);
  final String icon;
  final String vi;
  final String en;

  static Gender byName(String? n) => values.where((g) => g.name == n).firstOrNull ?? unset;
}

/// Something the child likes. Questions then use these pictures more often.
class Interest {
  const Interest(this.id, this.icon, this.vi, this.en, this.emoji);
  final String id;
  final String icon;
  final String vi;
  final String en;

  /// Pictures shown more often for this interest.
  final List<String> emoji;

  static const all = [
    Interest('animals', '🐶', 'Con vật', 'Animals', [
      '🐶', '🐱', '🐔', '🐷', '🐮', '🐰', '🐐', '🦆', '🐴', '🐓', '🐥', '🐑', '🐭', //
      '🦁', '🐯', '🐘', '🦒', '🦓', '🐻', '🐒', '🦊', '🐊', '🐍', '🐼', '🐨',
      '🐟', '🐬', '🐙', '🦀', '🐳', '🦈', '🐠', '🦑', '🐢', '🐸',
      '🐦', '🦅', '🦜', '🐧', '🦉', '🦢',
    ]),
    Interest('bugs', '🦋', 'Côn trùng nhỏ', 'Little bugs', ['🐝', '🦋', '🐞', '🐜', '🦗', '🐛', '🐌', '🕷️']),
    Interest('vehicles', '🚗', 'Xe cộ', 'Vehicles', ['🚗', '🚌', '🚲', '✈️', '🚂', '🚢', '🛵', '🚁', '🚒', '⛵', '🚀']),
    Interest('food', '🍓', 'Trái cây & món ngon', 'Fruit & food', [
      '🍎', '🍌', '🍇', '🍉', '🍓', '🍍', '🍊', '🍒', '🍐', '🥭', '🍋', '🥥', //
      '🥕', '🥦', '🌽', '🍅', '🍕', '🍔', '🍜', '🍰', '🍩', '🍦', '🍪', '🍬', '🍞',
    ]),
    Interest('nature', '🌸', 'Hoa lá & thời tiết', 'Flowers & weather', [
      '🌹', '🌻', '🌷', '🌼', '🌸', '🌳', '🍃', '🌈', '☁️', '🌧️', '❄️', '⛄', '⚡', '🌊',
    ]),
    Interest('space', '🚀', 'Bầu trời & vũ trụ', 'Sky & space', ['🚀', '⭐', '🌙', '☀️', '🌈', '☁️', '✈️']),
    Interest('music', '🎸', 'Âm nhạc', 'Music', ['🎹', '🎸', '🥁', '🎺', '🎻']),
    Interest('toys', '🧸', 'Đồ chơi & trường lớp', 'Toys & school', [
      '⚽', '🧸', '🎈', '🎒', '✏️', '🖍️', '📚', '✂️', '📏',
    ]),
  ];

  static Interest? byId(String id) => all.where((i) => i.id == id).firstOrNull;
}

/// A skill the parent wants to train more. The Practice tab suggests games
/// of these kinds first (ids from kinds.dart).
class SkillFocus {
  const SkillFocus(this.id, this.icon, this.vi, this.note, this.kinds);
  final String id;
  final String icon;
  final String vi;
  final String note;
  final List<String> kinds;

  static const all = [
    SkillFocus('math', '🔢', 'Toán & con số', 'Đếm, so sánh, cộng trừ', ['dem', 'so_sanh', 'tinh_toan', 'sudoku']),
    SkillFocus('language', '🔤', 'Ngôn ngữ', 'Chữ cái, đánh vần, từ và câu', ['chu_so', 'danh_van', 'cau', 'nghe_goi_ten']),
    SkillFocus('logic', '🧠', 'Tư duy logic', 'Quy luật, suy luận, mê cung', ['quy_luat', 'suy_luan', 'me_cung', 'theo_mau', 'phan_loai']),
    SkillFocus('observe', '👀', 'Quan sát & trí nhớ', 'Tìm điểm khác, tìm bóng, ghép hình', [
      'quan_sat', 'khac_biet', 'tim_bong', 'ghep_hinh', 'tri_nho', 'mau_hinh', 'khong_gian',
    ]),
    SkillFocus('world', '🌿', 'Thế giới quanh bé', 'Tự nhiên, thời gian, tô màu', ['tu_nhien', 'thoi_gian', 'to_mau']),
  ];

  static SkillFocus? byId(String id) => all.where((s) => s.id == id).firstOrNull;
}

/// Pictures to show more often, from the interests.
Set<String> likedFor(Iterable<String> interestIds) => {
      for (final id in interestIds) ...?Interest.byId(id)?.emoji,
    };
