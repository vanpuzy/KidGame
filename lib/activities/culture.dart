import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/question.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'activity.dart';

/// Văn hóa Việt: Tết Nguyên đán and Tết Trung thu quizzes (played in the
/// lesson screen) and "Đi chợ" (shopping with a list and paying).

const _banhChung = 'img:images/own/van_hoa/banh_chung.webp';
const _denOngSao = 'img:images/own/van_hoa/den_ong_sao.webp';
const _mamNguQua = 'images/own/van_hoa/mam_ngu_qua.webp';

/// Questions about Tết Nguyên đán (a lesson takes [count] of them at random).
List<Question> tetLesson(Random r, {int count = 8}) => (_tet()..shuffle(r)).take(count).toList();

/// Questions about Tết Trung thu.
List<Question> trungThuLesson(Random r, {int count = 8}) => (_trungThu()..shuffle(r)).take(count).toList();

List<Question> _tet() => [
      const ChoiceQuestion(
        prompt: 'Bánh nào mọi nhà thường gói vào dịp Tết Nguyên đán?',
        options: [_banhChung, '🥮', '🍕', '🍩'],
        answer: 0,
        grid: true,
        explain: 'Bánh chưng gói bằng lá dong, bên trong có gạo nếp, đỗ xanh và thịt.',
      ),
      const ChoiceQuestion(
        prompt: 'Ngày Tết, người lớn mừng tuổi trẻ em bằng gì?',
        options: ['🧧', '🎃', '🎄'],
        answer: 0,
        grid: true,
        explain: 'Bao lì xì màu đỏ, chúc bé một tuổi mới mau lớn, chăm ngoan.',
      ),
      const ChoiceQuestion(
        prompt: 'Ngày Tết ở miền Bắc, nhà nhà hay cắm cành hoa gì?',
        options: ['Hoa đào', 'Hoa hướng dương', 'Hoa xương rồng'],
        answer: 0,
        explain: 'Miền Bắc chơi hoa đào màu hồng, miền Nam chơi hoa mai màu vàng.',
      ),
      const ChoiceQuestion(
        prompt: 'Hoa mai ngày Tết ở miền Nam có màu gì?',
        options: ['Màu vàng', 'Màu tím', 'Màu đen'],
        answer: 0,
        explain: 'Hoa mai có năm cánh màu vàng tươi.',
      ),
      const ChoiceQuestion(
        prompt: 'Tết Nguyên đán vào mùa nào?',
        options: ['Mùa xuân', 'Mùa hè', 'Mùa thu'],
        answer: 0,
        explain: 'Tết đến là mùa xuân về, cây cối đâm chồi nảy lộc.',
      ),
      const ChoiceQuestion(
        prompt: 'Mâm ngũ quả ngày Tết thường có mấy loại quả?',
        stimulus: 'img:$_mamNguQua',
        options: ['5', '3', '10'],
        answer: 0,
        explain: '"Ngũ" nghĩa là năm: mâm ngũ quả có năm loại quả.',
      ),
      const SortQuestion(
        prompt: 'Xếp mỗi hình vào đúng ngày Tết',
        groups: ['Tết Nguyên đán', 'Tết Trung thu'],
        items: [
          [_banhChung, '🧧'],
          ['🥮', _denOngSao],
        ],
      ),
      const ArrangeQuestion(
        prompt: 'Xếp các việc gói bánh chưng theo đúng thứ tự',
        answer: ['Rửa lá dong', 'Xếp lá, cho gạo, đỗ, thịt', 'Gói và buộc lạt', 'Luộc bánh thật lâu'],
        separator: ' → ',
      ),
      const ChoiceQuestion(
        prompt: 'Đêm giao thừa, bầu trời có gì rực rỡ?',
        options: ['🎆', '🌈', '❄️'],
        answer: 0,
        grid: true,
        explain: 'Pháo hoa bắn lên lúc giao thừa để chào năm mới.',
      ),
      const ChoiceQuestion(
        prompt: 'Ngày Tết, bé chúc ông bà điều gì?',
        options: ['Ông bà sống lâu, mạnh khỏe', 'Ông bà cho con nhiều tiền', 'Không chúc gì cả'],
        answer: 0,
        explain: 'Bé chúc ông bà mạnh khỏe, sống lâu, rồi khoanh tay cảm ơn khi được mừng tuổi.',
      ),
      const ChoiceQuestion(
        prompt: 'Con vật nào KHÔNG có trong 12 con giáp?',
        options: ['🦒', '🐭', '🐯', '🐉'],
        answer: 0,
        grid: true,
        explain: 'Mười hai con giáp là chuột, trâu, hổ, mèo, rồng, rắn, ngựa, dê, khỉ, gà, chó, lợn.',
      ),
      const ChoiceQuestion(
        prompt: 'Trước Tết, cả nhà dọn dẹp nhà cửa để làm gì?',
        options: ['Đón năm mới sạch đẹp', 'Để chơi trốn tìm', 'Để cất đồ chơi đi'],
        answer: 0,
        explain: 'Nhà cửa sạch sẽ, gọn gàng để đón năm mới may mắn.',
      ),
      const ChoiceQuestion(
        prompt: 'Món nào thường có trong mâm cơm ngày Tết?',
        options: [_banhChung, '🍔', '🌭'],
        answer: 0,
        grid: true,
        explain: 'Ngày Tết có bánh chưng, giò, dưa hành, thịt đông…',
      ),
    ];

List<Question> _trungThu() => [
      const ChoiceQuestion(
        prompt: 'Tết Trung thu vào ngày nào?',
        options: ['Rằm tháng Tám âm lịch', 'Mùng một Tết', 'Ngày 1 tháng 6'],
        answer: 0,
        explain: 'Trung thu là ngày rằm (15) tháng Tám âm lịch, khi trăng tròn và sáng nhất.',
      ),
      const ChoiceQuestion(
        prompt: 'Đêm Trung thu, trăng như thế nào?',
        options: ['🌕', '🌙', '☀️'],
        answer: 0,
        grid: true,
        explain: 'Đêm rằm tháng Tám, trăng tròn và sáng nhất năm.',
      ),
      const ChoiceQuestion(
        prompt: 'Bánh nào ăn vào Tết Trung thu?',
        options: ['🥮', _banhChung, '🍔'],
        answer: 0,
        grid: true,
        explain: 'Bánh nướng, bánh dẻo là bánh Trung thu.',
      ),
      const ChoiceQuestion(
        prompt: 'Đèn nào có hình ngôi sao năm cánh, bé rước đêm Trung thu?',
        options: [_denOngSao, '💡', '🔦'],
        answer: 0,
        grid: true,
        explain: 'Đó là đèn ông sao.',
      ),
      const ChoiceQuestion(
        prompt: 'Đêm Trung thu, các bạn nhỏ thường làm gì?',
        options: ['Rước đèn, phá cỗ', 'Đắp người tuyết', 'Đi ngủ thật sớm'],
        answer: 0,
        explain: 'Các bạn rước đèn, xem múa lân rồi cùng nhau phá cỗ.',
      ),
      const ChoiceQuestion(
        prompt: 'Trong truyện cổ, chú Cuội ngồi dưới gốc cây gì trên cung trăng?',
        options: ['Cây đa', 'Cây dừa', 'Cây chuối'],
        answer: 0,
        explain: 'Chú Cuội ngồi gốc cây đa, cùng chị Hằng trên cung trăng.',
      ),
      const ChoiceQuestion(
        prompt: 'Đêm Trung thu có điệu múa gì vui nhộn, trống đánh tùng tùng?',
        options: ['Múa lân', 'Múa voi', 'Múa cá mập'],
        answer: 0,
        explain: 'Múa lân với tiếng trống rộn ràng.',
      ),
      const ChoiceQuestion(
        prompt: 'Trên bàn có mấy chiếc bánh trung thu?',
        stimulus: '🥮🥮🥮',
        options: ['3', '2', '4'],
        answer: 0,
        explain: 'Có 3 chiếc bánh.',
      ),
      const ChoiceQuestion(
        prompt: 'Hình nào đến tiếp theo?',
        stimulus: '🏮 ⭐ 🏮 ⭐ 🏮 ❓',
        options: ['⭐', '🏮', '🌕'],
        answer: 0,
        grid: true,
        explain: 'Đèn lồng và ngôi sao xen kẽ nhau.',
      ),
      const ChoiceQuestion(
        prompt: 'Quả nào hay được bày trên mâm cỗ Trung thu?',
        options: ['Quả bưởi', 'Quả ớt', 'Quả chanh'],
        answer: 0,
        explain: 'Mâm cỗ Trung thu có bưởi, hồng, na, bánh nướng, bánh dẻo.',
      ),
      const SortQuestion(
        prompt: 'Xếp mỗi hình vào đúng ngày Tết',
        groups: ['Tết Trung thu', 'Tết Nguyên đán'],
        items: [
          ['🥮', '🏮', '🌕'],
          [_banhChung, '🧧', '🎆'],
        ],
      ),
    ];

// ===================================================================== Đi chợ

/// Things at the market: (emoji, name, price in thousand đồng).
const marketGoods = [
  ('🥬', 'rau cải', 1),
  ('🥕', 'cà rốt', 2),
  ('🍅', 'cà chua', 2),
  ('🌽', 'bắp ngô', 1),
  ('🥔', 'khoai tây', 2),
  ('🧅', 'củ hành', 1),
  ('🥚', 'quả trứng', 1),
  ('🍌', 'nải chuối', 3),
  ('🍊', 'quả cam', 2),
  ('🍞', 'bánh mì', 2),
  ('🐟', 'con cá', 5),
  ('🦐', 'con tôm', 4),
];

/// Banknotes the child can pay with (thousand đồng).
const marketNotes = [1, 2, 5];

/// One trip: what mum asked for (indices into [marketGoods]).
List<int> shoppingList(Random r, int items) => (List.generate(marketGoods.length, (i) => i)..shuffle(r)).take(items).toList();

int priceOf(List<int> list) => list.fold(0, (a, i) => a + marketGoods[i].$3);

/// Fewest notes that make [total] (what a grown-up would give).
List<int> fewestNotes(int total) {
  final out = <int>[];
  var left = total;
  for (final n in marketNotes.reversed) {
    while (left >= n) {
      out.add(n);
      left -= n;
    }
  }
  return out;
}

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, this.random});
  final Random? random;

  /// Trips in one play.
  static const trips = 3;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

enum _Step { shop, pay }

class _MarketScreenState extends State<MarketScreen> {
  late final Random _r = widget.random ?? Random();
  int _trip = 0;
  _Step _step = _Step.shop;
  List<int> _list = [];
  final List<int> _basket = [];
  final List<int> _paid = [];
  int _mistakes = 0;
  int _payRight = 0;
  bool _firstPay = true;

  int get _items => (AppScope.read(context).ageId ?? 2) <= 1 ? 2 : 3;
  int get _total => priceOf(_list);
  int get _paidSum => _paid.fold(0, (a, b) => a + b);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _newTrip());
  }

  void _newTrip() {
    if (!mounted) return;
    setState(() {
      _list = shoppingList(_r, _items);
      _basket.clear();
      _paid.clear();
      _step = _Step.shop;
      _firstPay = true;
    });
    Audio.instance.say('Mẹ dặn bé đi chợ mua: ${_list.map((i) => marketGoods[i].$2).join(', ')}.');
  }

  void _pick(int i) {
    if (_step != _Step.shop) return;
    final (_, name, _) = marketGoods[i];
    if (_basket.contains(i)) return;
    if (!_list.contains(i)) {
      _mistakes++;
      Audio.instance.sfx('wrong');
      Audio.instance.say('Mẹ không dặn mua $name. Bé xem lại danh sách nhé');
      return;
    }
    Audio.instance.sfx('pop');
    setState(() => _basket.add(i));
    if (_basket.length == _list.length) {
      setState(() => _step = _Step.pay);
      Audio.instance.say('Đủ rồi! Tất cả hết $_total nghìn. Bé chọn tiền để trả nhé');
    } else {
      Audio.instance.say(name);
    }
  }

  void _addNote(int n) {
    Audio.instance.sfx('tap');
    setState(() => _paid.add(n));
  }

  void _removeNote(int k) {
    setState(() => _paid.removeAt(k));
  }

  Future<void> _pay() async {
    if (_paidSum == _total) {
      if (_firstPay) _payRight++;
      Audio.instance.sfx('correct');
      Audio.instance.say('Đúng rồi! Cô bán hàng cảm ơn bé');
      _trip++;
      if (_trip >= MarketScreen.trips) {
        await _finish();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 1400));
        _newTrip();
      }
      return;
    }
    _firstPay = false;
    _mistakes++;
    Audio.instance.sfx('wrong');
    Audio.instance.say(_paidSum < _total
        ? 'Chưa đủ tiền. Bé đưa $_paidSum nghìn, cần $_total nghìn'
        : 'Nhiều quá rồi. Bé đưa $_paidSum nghìn, chỉ cần $_total nghìn thôi');
  }

  Future<void> _finish() async {
    final s = AppScope.read(context);
    s.recordSkill('tinh_toan', _payRight, MarketScreen.trips);
    s.recordSkill('van_hoa', MarketScreen.trips, MarketScreen.trips);
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
    final again = await finishActivity(context, 'di_cho', icon: '🧺', message: 'Bé đi chợ giỏi quá!', stars: stars);
    if (!mounted) return;
    if (again) {
      _trip = 0;
      _mistakes = 0;
      _payRight = 0;
      _newTrip();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6E5),
      appBar: ActivityBar(
        title: '🧺 Đi chợ',
        onSpeak: () => Audio.instance.say(_step == _Step.shop
            ? 'Mẹ dặn mua: ${_list.map((i) => marketGoods[i].$2).join(', ')}'
            : 'Tất cả hết $_total nghìn'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            MaxWidth(
              width: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Chuyến ${min(_trip + 1, MarketScreen.trips)}/${MarketScreen.trips}',
                      textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  _note(),
                  const SizedBox(height: 12),
                  if (_step == _Step.shop) _stalls() else _payPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mum's list, with ticks for what is in the basket.
  Widget _note() => Container(
        key: const ValueKey('shoppingList'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFD59E), width: 2),
        ),
        child: Column(
          children: [
            const Text('📝 Mẹ dặn mua', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final i in _list)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _basket.contains(i) ? AppColors.greenLight : const Color(0xFFF7F7F7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_basket.contains(i) ? '✅' : ''}${marketGoods[i].$1} ${marketGoods[i].$2}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );

  Widget _stalls() => LayoutBuilder(
        builder: (context, c) {
          final cols = (c.maxWidth / 130).floor().clamp(3, 6);
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.9,
            children: [
              for (var i = 0; i < marketGoods.length; i++)
                OptionTile(
                  key: ValueKey('good_$i'),
                  padding: const EdgeInsets.all(4),
                  state: _basket.contains(i) ? TileState.correct : TileState.idle,
                  onTap: () => _pick(i),
                  child: FittedBox(
                    child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(marketGoods[i].$1, style: const TextStyle(fontSize: 40)),
                      Text(marketGoods[i].$2, style: const TextStyle(fontSize: 13)),
                      Text('${marketGoods[i].$3} nghìn',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.orangeDark)),
                    ],
                  ),
                  ),
                ),
            ],
          );
        },
      );

  Widget _payPanel() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '🧺 ${_list.map((i) => '${marketGoods[i].$1} ${marketGoods[i].$3}').join(' + ')} = $_total nghìn',
            key: const ValueKey('marketTotal'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const Text('Chạm tờ tiền để đưa cho cô bán hàng:', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final n in marketNotes) _Note(key: ValueKey('note_$n'), value: n, onTap: () => _addNote(n)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey, width: 2),
            ),
            child: Column(
              children: [
                Text('Bé đưa: $_paidSum nghìn', key: const ValueKey('marketPaid'), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var k = 0; k < _paid.length; k++) _Note(value: _paid[k], small: true, onTap: () => _removeNote(k)),
                  ],
                ),
                if (_paid.isNotEmpty)
                  const Text('Chạm tờ tiền ở đây để lấy lại', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ChunkyButton(key: const ValueKey('marketPay'), label: '💵 Trả tiền', onPressed: _paid.isEmpty ? null : _pay),
        ],
      );
}

/// A simple play banknote (not a copy of the real ones).
class _Note extends StatelessWidget {
  const _Note({super.key, required this.value, required this.onTap, this.small = false});
  final int value;
  final VoidCallback onTap;
  final bool small;

  static const _colors = {1: Color(0xFFB08968), 2: Color(0xFF8E9AAF), 5: Color(0xFF4D96FF)};

  @override
  Widget build(BuildContext context) {
    final c = _colors[value]!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: small ? 72 : 110,
        height: small ? 38 : 58,
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c, width: 3),
        ),
        alignment: Alignment.center,
        child: Text('$value nghìn', style: TextStyle(fontSize: small ? 13 : 18, fontWeight: FontWeight.w800, color: AppColors.text)),
      ),
    );
  }
}
