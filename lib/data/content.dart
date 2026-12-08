import '../models/game.dart';
import 'content_pack.dart';

/// Bilingual names for every emoji used in the games. Used for question
/// text and for reading a picture aloud when the child taps it.
const _names = <(String, String, String)>[
  // fruits
  ('🍎', 'quả táo', 'apple'), ('🍌', 'quả chuối', 'banana'), ('🍇', 'chùm nho', 'grapes'),
  ('🍉', 'quả dưa hấu', 'watermelon'), ('🍓', 'quả dâu tây', 'strawberry'),
  ('🍍', 'quả dứa', 'pineapple'), ('🍊', 'quả cam', 'orange'), ('🍒', 'quả anh đào', 'cherries'),
  ('🍐', 'quả lê', 'pear'), ('🥭', 'quả xoài', 'mango'), ('🍋', 'quả chanh', 'lemon'),
  ('🥥', 'quả dừa', 'coconut'),
  // vegetables
  ('🥕', 'củ cà rốt', 'carrot'), ('🥦', 'súp lơ xanh', 'broccoli'), ('🌽', 'bắp ngô', 'corn'),
  ('🥔', 'củ khoai tây', 'potato'), ('🍆', 'quả cà tím', 'eggplant'), ('🥒', 'quả dưa chuột', 'cucumber'),
  ('🧅', 'củ hành', 'onion'), ('🥬', 'rau cải', 'lettuce'), ('🍅', 'quả cà chua', 'tomato'),
  ('🌶️', 'quả ớt', 'chili'),
  // food
  ('🍕', 'bánh pizza', 'pizza'), ('🍔', 'bánh hamburger', 'burger'), ('🍟', 'khoai tây chiên', 'fries'),
  ('🌭', 'xúc xích', 'hot dog'), ('🍜', 'bát mì', 'noodles'), ('🍰', 'bánh ngọt', 'cake'),
  ('🍩', 'bánh vòng', 'donut'), ('🍦', 'cây kem', 'ice cream'), ('🍪', 'bánh quy', 'cookie'),
  ('🍬', 'cái kẹo', 'candy'), ('🍞', 'bánh mì', 'bread'), ('🥛', 'cốc sữa', 'glass of milk'),
  ('🍯', 'hũ mật ong', 'honey'), ('🦴', 'khúc xương', 'bone'), ('🌿', 'bó cỏ', 'grass'),
  ('🧀', 'miếng phô mai', 'cheese'), ('🍲', 'nồi canh nóng', 'hot soup'), ('☕', 'cốc trà nóng', 'hot tea'),
  ('🧊', 'viên đá lạnh', 'ice cube'), ('🧂', 'lọ muối', 'salt'),
  // water animals
  ('🐟', 'con cá', 'fish'), ('🐬', 'cá heo', 'dolphin'), ('🐙', 'bạch tuộc', 'octopus'),
  ('🦀', 'con cua', 'crab'), ('🐳', 'cá voi', 'whale'), ('🦈', 'cá mập', 'shark'),
  ('🐠', 'cá cảnh', 'tropical fish'), ('🦑', 'con mực', 'squid'), ('🐢', 'con rùa', 'turtle'),
  // farm / pets
  ('🐶', 'con chó', 'dog'), ('🐱', 'con mèo', 'cat'), ('🐔', 'con gà', 'chicken'),
  ('🐷', 'con lợn', 'pig'), ('🐮', 'con bò', 'cow'), ('🐰', 'con thỏ', 'rabbit'),
  ('🐐', 'con dê', 'goat'), ('🦆', 'con vịt', 'duck'), ('🐴', 'con ngựa', 'horse'),
  ('🐓', 'gà trống', 'rooster'), ('🐣', 'gà con mới nở', 'hatching chick'), ('🐥', 'gà con', 'chick'),
  ('🐑', 'con cừu', 'sheep'), ('🐭', 'con chuột', 'mouse'),
  // wild
  ('🦁', 'sư tử', 'lion'), ('🐯', 'con hổ', 'tiger'), ('🐘', 'con voi', 'elephant'),
  ('🦒', 'hươu cao cổ', 'giraffe'), ('🦓', 'ngựa vằn', 'zebra'), ('🐻', 'con gấu', 'bear'),
  ('🐒', 'con khỉ', 'monkey'), ('🦊', 'con cáo', 'fox'), ('🐊', 'cá sấu', 'crocodile'),
  ('🐍', 'con rắn', 'snake'), ('🐼', 'gấu trúc', 'panda'), ('🐨', 'gấu túi', 'koala'),
  // small creatures
  ('🐝', 'con ong', 'bee'), ('🦋', 'con bướm', 'butterfly'), ('🐞', 'bọ rùa', 'ladybug'),
  ('🐜', 'con kiến', 'ant'), ('🦗', 'con dế', 'cricket'), ('🐛', 'con sâu', 'caterpillar'),
  ('🐌', 'ốc sên', 'snail'), ('🕷️', 'con nhện', 'spider'), ('🐸', 'con ếch', 'frog'),
  // birds
  ('🐦', 'con chim', 'bird'), ('🦅', 'đại bàng', 'eagle'), ('🦜', 'con vẹt', 'parrot'),
  ('🐧', 'chim cánh cụt', 'penguin'), ('🦉', 'cú mèo', 'owl'), ('🦢', 'thiên nga', 'swan'),
  // vehicles
  ('🚗', 'ô tô', 'car'), ('🚌', 'xe buýt', 'bus'), ('🚲', 'xe đạp', 'bicycle'),
  ('✈️', 'máy bay', 'airplane'), ('🚂', 'tàu hỏa', 'train'), ('🚢', 'tàu thủy', 'ship'),
  ('🛵', 'xe máy', 'scooter'), ('🚁', 'trực thăng', 'helicopter'), ('🚒', 'xe cứu hỏa', 'fire truck'),
  ('⛵', 'thuyền buồm', 'sailboat'), ('🚀', 'tên lửa', 'rocket'),
  // clothes
  ('👕', 'áo phông', 'T-shirt'), ('👖', 'quần dài', 'jeans'), ('👗', 'cái váy', 'dress'),
  ('🧥', 'áo khoác', 'coat'), ('🧦', 'đôi tất', 'socks'), ('🧢', 'mũ lưỡi trai', 'cap'),
  ('👟', 'đôi giày', 'shoes'), ('🎩', 'cái mũ', 'hat'), ('🧣', 'khăn quàng', 'scarf'),
  ('🧤', 'găng tay', 'gloves'), ('🩳', 'quần đùi', 'shorts'), ('🩴', 'đôi dép', 'flip-flops'),
  ('👙', 'đồ bơi', 'swimsuit'),
  // school
  ('✏️', 'bút chì', 'pencil'), ('📏', 'thước kẻ', 'ruler'), ('📚', 'quyển sách', 'books'),
  ('🖍️', 'bút sáp màu', 'crayon'), ('🎒', 'cặp sách', 'backpack'), ('✂️', 'cái kéo', 'scissors'),
  ('📐', 'ê ke', 'set square'), ('📘', 'quyển vở', 'notebook'),
  // music
  ('🎹', 'đàn piano', 'piano'), ('🎸', 'đàn ghi-ta', 'guitar'), ('🥁', 'cái trống', 'drum'),
  ('🎺', 'cái kèn', 'trumpet'), ('🎻', 'đàn vi-ô-lông', 'violin'),
  // flowers & nature
  ('🌹', 'hoa hồng', 'rose'), ('🌻', 'hoa hướng dương', 'sunflower'), ('🌷', 'hoa tulip', 'tulip'),
  ('🌼', 'hoa cúc', 'daisy'), ('🌸', 'bông hoa', 'flower'),
  ('☀️', 'mặt trời', 'sun'), ('🌙', 'mặt trăng', 'moon'), ('⭐', 'ngôi sao', 'star'),
  ('🌳', 'cái cây', 'tree'), ('🌈', 'cầu vồng', 'rainbow'), ('☁️', 'đám mây', 'cloud'),
  ('🔥', 'ngọn lửa', 'fire'), ('💧', 'giọt nước', 'water drop'), ('❄️', 'bông tuyết', 'snowflake'),
  ('⛄', 'người tuyết', 'snowman'), ('🍃', 'chiếc lá', 'leaf'), ('🌧️', 'trời mưa', 'rain'),
  ('⚡', 'tia chớp', 'lightning'), ('🌊', 'sóng biển', 'sea wave'), ('🪨', 'hòn đá', 'rock'),
  // things
  ('🏠', 'ngôi nhà', 'house'), ('⚽', 'quả bóng', 'ball'), ('🔑', 'chìa khóa', 'key'),
  ('🔒', 'ổ khóa', 'lock'), ('☂️', 'cái ô', 'umbrella'), ('🥄', 'cái thìa', 'spoon'),
  ('🪑', 'cái ghế', 'chair'), ('🧸', 'gấu bông', 'teddy bear'), ('🎈', 'bóng bay', 'balloon'),
  ('🪥', 'bàn chải đánh răng', 'toothbrush'), ('🧴', 'tuýp kem đánh răng', 'toothpaste'),
  ('⏰', 'đồng hồ', 'clock'), ('📺', 'ti vi', 'TV'), ('🔨', 'cái búa', 'hammer'),
  ('🪙', 'đồng xu', 'coin'), ('🕯️', 'cây nến', 'candle'), ('🛏️', 'cái giường', 'bed'),
  ('🧱', 'viên gạch', 'brick'), ('🍳', 'cái chảo', 'frying pan'), ('🩺', 'ống nghe', 'stethoscope'),
  ('🎨', 'bảng màu', 'paint palette'), ('🌾', 'bó lúa', 'rice plant'), ('📢', 'cái loa', 'loudspeaker'),
  ('🔪', 'con dao', 'knife'), ('🪁', 'con diều', 'kite'), ('🕶️', 'kính râm', 'sunglasses'),
  ('🏖️', 'bãi biển', 'beach'), ('💡', 'bóng đèn', 'light bulb'), ('🚪', 'cái cửa', 'door'),
  ('🪺', 'tổ chim', 'nest'), ('🍽️', 'cái đĩa', 'plate'), ('🧺', 'cái giỏ', 'basket'),
  ('🎁', 'hộp quà', 'gift'), ('📦', 'cái hộp', 'box'), ('💍', 'chiếc nhẫn', 'ring'),
  ('🤴', 'hoàng tử', 'prince'), ('🥚', 'quả trứng', 'egg'), ('🍼', 'bình sữa', 'baby bottle'),
  ('🏀', 'bóng rổ', 'basketball'), ('🎯', 'bảng phi tiêu', 'target'), ('🌍', 'trái đất', 'earth'),
  ('🌕', 'trăng tròn', 'full moon'), ('🍴', 'dĩa và dao', 'fork and knife'), ('🤖', 'rô-bốt', 'robot'),
  ('🧽', 'miếng bọt biển', 'sponge'), ('🥤', 'cái cốc', 'cup'), ('🏫', 'trường học', 'school'),
  ('😴', 'đi ngủ', 'sleeping'), ('👶', 'em bé', 'baby'), ('🧒', 'trẻ em', 'child'),
  ('🧑', 'người lớn', 'adult'), ('👴', 'người già', 'old man'), ('🚩', 'lá cờ', 'flag'),
  ('👂', 'cái tai', 'ear'), ('🦶', 'bàn chân', 'foot'), ('✋', 'bàn tay', 'hand'),
  // colours / shapes
  ('🔴', 'hình tròn đỏ', 'red circle'), ('🔵', 'hình tròn xanh', 'blue circle'),
  ('🟡', 'hình tròn vàng', 'yellow circle'), ('🟢', 'hình tròn xanh lá', 'green circle'),
  ('🟣', 'hình tròn tím', 'purple circle'), ('🟥', 'hình vuông đỏ', 'red square'),
  ('🟦', 'hình vuông xanh', 'blue square'), ('🟩', 'hình vuông xanh lá', 'green square'),
  ('🟨', 'hình vuông vàng', 'yellow square'), ('🔺', 'hình tam giác', 'triangle'),
  ('❤️', 'trái tim', 'heart'), ('💙', 'trái tim xanh', 'blue heart'), ('💚', 'trái tim xanh lá', 'green heart'),
  ('💛', 'trái tim vàng', 'yellow heart'), ('📕', 'sách đỏ', 'red book'), ('📗', 'sách xanh lá', 'green book'),
  ('📙', 'sách cam', 'orange book'),
  ('🌵', 'cây xương rồng', 'cactus'), ('🍄', 'cây nấm', 'mushroom'), ('🌲', 'cây thông', 'pine tree'),
  ('🎄', 'cây thông Noel', 'Christmas tree'), ('⛺', 'cái lều', 'tent'), ('🦩', 'chim hồng hạc', 'flamingo'),
  ('🥖', 'bánh mì dài', 'baguette'), ('🐆', 'con báo', 'leopard'), ('🐄', 'bò sữa', 'dairy cow'),
  ('🖼️', 'bức tranh', 'picture'), ('🪴', 'chậu cây', 'potted plant'), ('🌺', 'hoa dâm bụt', 'hibiscus'),
  ('🎠', 'đu quay', 'carousel'), ('🐿️', 'con sóc', 'squirrel'), ('🚃', 'toa tàu', 'train car'),
  ('😀', 'vui', 'happy'), ('😢', 'buồn', 'sad'), ('😠', 'tức giận', 'angry'), ('😨', 'sợ hãi', 'scared'), ('🍕', 'bánh pizza', 'pizza'),
  ('⬆️', 'mũi tên lên', 'up arrow'), ('➡️', 'mũi tên sang phải', 'right arrow'),
  ('⬇️', 'mũi tên xuống', 'down arrow'), ('⬅️', 'mũi tên sang trái', 'left arrow'),
  // Văn hóa Việt (activities/culture.dart)
  ('🧧', 'bao lì xì', 'red envelope'), ('🏮', 'đèn lồng', 'lantern'), ('🥮', 'bánh trung thu', 'mooncake'),
  ('🎆', 'pháo hoa', 'fireworks'), ('🎃', 'quả bí ngô', 'pumpkin'), ('🔦', 'đèn pin', 'flashlight'),
  ('🦐', 'con tôm', 'shrimp'), ('🍗', 'đùi gà', 'chicken leg'),
];

final Map<String, (String, String)> emojiNames = {
  for (final (e, vi, en) in _names) e: (vi, en),
};

/// Name of an emoji in the current language ('' if unknown).
String nameOf(G g, String emoji) => nameIn(g.lang, emoji);

/// Names in data/content/media.json win over the built-in ones.
String nameIn(Lang lang, String emoji) {
  final m = ContentPack.current?.media[emoji];
  final custom = lang == Lang.en ? m?.en : m?.vi;
  if (custom != null) return custom;
  final n = emojiNames[emoji];
  if (n == null) return '';
  return lang == Lang.en ? n.$2 : n.$1;
}

class Cat {
  const Cat(this.vi, this.en, this.askVi, this.askEn, this.group, this.items);
  final String vi;
  final String en;
  final String askVi;
  final String askEn;
  final String group;
  final List<String> items;
  String name(G g) => g.en ? en : vi;
  String ask(G g) => g.en ? askEn : askVi;

  /// Its pictures, so G can tell which categories a child likes.
  @override
  String toString() => items.join();
}

const cats = [
  Cat('trái cây', 'fruits', 'Hình nào là một loại quả?', 'Which one is a fruit?', 'food',
      ['🍎', '🍌', '🍇', '🍉', '🍓', '🍍', '🍊', '🍒', '🍐', '🥭']),
  Cat('rau củ', 'vegetables', 'Hình nào là rau củ?', 'Which one is a vegetable?', 'food',
      ['🥕', '🥦', '🌽', '🥔', '🍆', '🥒', '🧅', '🥬']),
  Cat('món ăn', 'food', 'Hình nào là món ăn?', 'Which one is food?', 'food',
      ['🍕', '🍔', '🍟', '🌭', '🍜', '🍰', '🍩', '🍦']),
  Cat('con vật dưới nước', 'sea animals', 'Con vật nào sống dưới nước?', 'Which animal lives in the water?', 'animal',
      ['🐟', '🐬', '🐙', '🦀', '🐳', '🦈', '🐠', '🦑']),
  Cat('vật nuôi', 'farm animals', 'Con vật nào là vật nuôi?', 'Which one is a farm animal?', 'animal',
      ['🐶', '🐱', '🐔', '🐷', '🐮', '🐰', '🐐', '🐑']),
  Cat('thú rừng', 'wild animals', 'Con vật nào sống trong rừng?', 'Which animal lives in the wild?', 'animal',
      ['🦁', '🐯', '🐘', '🦒', '🦓', '🐻', '🐒', '🦊']),
  Cat('côn trùng', 'insects', 'Hình nào là côn trùng?', 'Which one is an insect?', 'animal',
      ['🐝', '🦋', '🐞', '🐜', '🦗']),
  Cat('xe cộ', 'vehicles', 'Hình nào là phương tiện giao thông?', 'Which one is a vehicle?', 'thing',
      ['🚗', '🚌', '🚲', '✈️', '🚂', '🚢', '🛵', '🚁']),
  Cat('quần áo', 'clothes', 'Hình nào là quần áo?', 'Which one is clothing?', 'thing',
      ['👕', '👖', '👗', '🧥', '🧦', '🧢', '👟']),
  Cat('đồ dùng học tập', 'school things', 'Hình nào là đồ dùng học tập?', 'Which one do we use at school?', 'thing',
      ['✏️', '📏', '📚', '🖍️', '🎒', '✂️', '📐']),
  Cat('nhạc cụ', 'instruments', 'Hình nào là nhạc cụ?', 'Which one is a musical instrument?', 'thing',
      ['🎹', '🎸', '🥁', '🎺', '🎻']),
  Cat('loài hoa', 'flowers', 'Hình nào là bông hoa?', 'Which one is a flower?', 'nature',
      ['🌹', '🌻', '🌷', '🌼', '🌸']),
];

Cat otherCat(G g, Cat c, {bool sameGroupOk = false}) => g.pick(
      cats.where((o) => o != c && (sameGroupOk || o.group != c.group)).toList(),
    );

/// Simple nouns with a one-word spelling in each language.
class Word {
  const Word(this.emoji, this.vi, this.en, {this.spellVi, this.spellEn});
  final String emoji;
  final String vi;
  final String en;
  final String? spellVi;
  final String? spellEn;
  String name(G g) => g.en ? en : vi;
  String? spell(G g) => g.en ? spellEn : spellVi;

  @override
  String toString() => emoji;
}

const words = [
  Word('🐱', 'con mèo', 'cat', spellVi: 'mèo', spellEn: 'cat'),
  Word('🐶', 'con chó', 'dog', spellVi: 'chó', spellEn: 'dog'),
  Word('🐘', 'con voi', 'elephant', spellVi: 'voi'),
  Word('🐟', 'con cá', 'fish', spellVi: 'cá', spellEn: 'fish'),
  Word('🐔', 'con gà', 'hen', spellVi: 'gà', spellEn: 'hen'),
  Word('🦆', 'con vịt', 'duck', spellVi: 'vịt', spellEn: 'duck'),
  Word('🐮', 'con bò', 'cow', spellVi: 'bò', spellEn: 'cow'),
  Word('🐝', 'con ong', 'bee', spellVi: 'ong', spellEn: 'bee'),
  Word('🦋', 'con bướm', 'butterfly', spellVi: 'bướm'),
  Word('🐸', 'con ếch', 'frog', spellVi: 'ếch', spellEn: 'frog'),
  Word('🐒', 'con khỉ', 'monkey', spellVi: 'khỉ'),
  Word('🐯', 'con hổ', 'tiger', spellVi: 'hổ'),
  Word('🐰', 'con thỏ', 'rabbit', spellVi: 'thỏ'),
  Word('🐢', 'con rùa', 'turtle', spellVi: 'rùa'),
  Word('🐴', 'con ngựa', 'horse', spellVi: 'ngựa'),
  Word('🐻', 'con gấu', 'bear', spellVi: 'gấu', spellEn: 'bear'),
  Word('🦀', 'con cua', 'crab', spellVi: 'cua', spellEn: 'crab'),
  Word('🐷', 'con lợn', 'pig', spellVi: 'lợn', spellEn: 'pig'),
  Word('🦊', 'con cáo', 'fox', spellVi: 'cáo', spellEn: 'fox'),
  Word('🍎', 'quả táo', 'apple', spellVi: 'táo'),
  Word('🍌', 'quả chuối', 'banana', spellVi: 'chuối'),
  Word('🍇', 'chùm nho', 'grapes', spellVi: 'nho'),
  Word('🍊', 'quả cam', 'orange', spellVi: 'cam'),
  Word('🥭', 'quả xoài', 'mango', spellVi: 'xoài'),
  Word('🍍', 'quả dứa', 'pineapple', spellVi: 'dứa'),
  Word('🍋', 'quả chanh', 'lemon', spellVi: 'chanh'),
  Word('📚', 'quyển sách', 'book', spellVi: 'sách', spellEn: 'book'),
  Word('✏️', 'bút chì', 'pencil', spellVi: 'bút'),
  Word('🪑', 'cái ghế', 'chair', spellVi: 'ghế'),
  Word('🏠', 'ngôi nhà', 'house', spellVi: 'nhà'),
  Word('⚽', 'quả bóng', 'ball', spellVi: 'bóng', spellEn: 'ball'),
  Word('✂️', 'cái kéo', 'scissors', spellVi: 'kéo'),
  Word('🥄', 'cái thìa', 'spoon', spellVi: 'thìa'),
  Word('🎩', 'cái mũ', 'hat', spellVi: 'mũ', spellEn: 'hat'),
  Word('🚗', 'ô tô', 'car', spellEn: 'car'),
  Word('🚌', 'xe buýt', 'bus', spellEn: 'bus'),
  Word('☀️', 'mặt trời', 'sun', spellEn: 'sun'),
  Word('⭐', 'ngôi sao', 'star', spellVi: 'sao', spellEn: 'star'),
  Word('🌳', 'cái cây', 'tree', spellVi: 'cây', spellEn: 'tree'),
  Word('🌸', 'bông hoa', 'flower', spellVi: 'hoa'),
  Word('☁️', 'đám mây', 'cloud', spellVi: 'mây'),
  Word('🥚', 'quả trứng', 'egg', spellVi: 'trứng', spellEn: 'egg'),
  Word('🔑', 'chìa khóa', 'key', spellEn: 'key'),
  Word('📦', 'cái hộp', 'box', spellVi: 'hộp', spellEn: 'box'),
  Word('🌙', 'mặt trăng', 'moon', spellVi: 'trăng', spellEn: 'moon'),
];

const viAlphabet = [
  'a', 'ă', 'â', 'b', 'c', 'd', 'đ', 'e', 'ê', 'g', 'h', 'i', 'k', 'l', 'm',
  'n', 'o', 'ô', 'ơ', 'p', 'q', 'r', 's', 't', 'u', 'ư', 'v', 'x', 'y',
];
const enAlphabet = [
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm',
  'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z',
];
List<String> alphabet(G g) => g.en ? enAlphabet : viAlphabet;

const _viOnsets = ['ngh', 'ch', 'gh', 'gi', 'kh', 'ng', 'nh', 'ph', 'qu', 'th', 'tr'];

/// First "chữ" of a word: Vietnamese digraphs count as one sound.
String onset(G g, String word) {
  final w = word.toLowerCase();
  if (!g.en) {
    for (final o in _viOnsets) {
      if (w.startsWith(o)) return o;
    }
  }
  return w.substring(0, 1);
}

const people = ['An', 'Bình', 'Cường', 'Lan', 'Mai', 'Hoa', 'Nam', 'Tú', 'Minh', 'Hùng'];
const peopleEn = ['Anna', 'Ben', 'Cody', 'Lily', 'Mia', 'Noah', 'Sam', 'Tom', 'Emma', 'Leo'];
/// Names for story questions ("Lan có 3 quả táo..."), with the child's own
/// name first when the parent gave it.
List<String> names(G g) {
  final base = g.en ? peopleEn : people;
  final me = g.childName;
  if (me == null || me.isEmpty || base.contains(me)) return base;
  return [me, ...base.take(base.length - 1)];
}

const viDays = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];
const enDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
