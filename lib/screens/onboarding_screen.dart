import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../data/profile.dart';
import '../models/game.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

/// Welcome steps for the parent on first launch: the child's name and
/// gender, age, interests, skills to train, and language/voice.
///
/// The age decides the levels and how hard questions are; interests decide
/// which pictures appear more often; skills decide what Practice suggests.
/// Gender only changes the avatar. Opened again from the profile to edit.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.editing = false});

  /// Opened from the profile: prefilled, no welcome page, closes when done.
  final bool editing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { welcome, child, age, interests, skills, voice, done }

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final List<_Step> _steps = [
    if (!widget.editing) _Step.welcome,
    _Step.child,
    _Step.age,
    _Step.interests,
    _Step.skills,
    _Step.voice,
    if (!widget.editing) _Step.done,
  ];
  int _i = 0;

  final _name = TextEditingController();
  Gender _gender = Gender.unset;
  AgeBand? _age;
  final Set<String> _interests = {};
  final Set<String> _skills = {};
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final s = AppScope.read(context);
    _name.text = s.childName ?? '';
    _gender = s.gender;
    _age = s.age;
    _interests.addAll(s.interests);
    _skills.addAll(s.skills);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  _Step get _step => _steps[_i];

  bool get _canGoOn => _step != _Step.age || _age != null;

  String get _shownName => _name.text.trim().isEmpty ? 'bé' : _name.text.trim();

  void _next() {
    FocusScope.of(context).unfocus();
    final s = AppScope.read(context);
    if (_i == _steps.length - 1) {
      // On first launch this swaps in the home screen.
      Audio.instance.stop();
      s.saveProfile(name: _name.text, gender: _gender, age: _age!, interests: _interests, skills: _skills);
      if (widget.editing) Navigator.of(context).pop();
      return;
    }
    setState(() => _i++);
    if (_step == _Step.done) {
      final n = _name.text.trim();
      Audio.instance.say(s.lang == Lang.en ? 'Hi ${n.isEmpty ? 'buddy' : n}! Let us play!' : 'Chào $_shownName! Cùng chơi nào!');
    }
  }

  void _back() {
    if (_i == 0) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _i--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBack = _i > 0 || widget.editing;
    final progress = (_i + 1) / _steps.length;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: showBack
                        ? IconButton(
                            key: const ValueKey('onbBack'),
                            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.greyDark, size: 28),
                            onPressed: _back,
                          )
                        : null,
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: progress),
                        duration: const Duration(milliseconds: 300),
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 14,
                          backgroundColor: AppColors.grey,
                          valueColor: const AlwaysStoppedAnimation(AppColors.green),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [MaxWidth(width: 560, child: _page(context))],
                  ),
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.grey, width: 2))),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: MaxWidth(
                width: 560,
                child: ChunkyButton(
                  key: const ValueKey('onbNext'),
                  label: switch (_step) {
                    _Step.welcome => 'Bắt đầu',
                    _Step.done => 'Vào chơi thôi!',
                    _ when widget.editing && _i == _steps.length - 1 => 'Lưu',
                    _Step.interests when _interests.isEmpty => 'Bỏ qua',
                    _Step.skills when _skills.isEmpty => 'Bỏ qua',
                    _ => 'Tiếp tục',
                  },
                  onPressed: _canGoOn ? _next : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context) => switch (_step) {
        _Step.welcome => _welcome(),
        _Step.child => _child(),
        _Step.age => _ageStep(),
        _Step.interests => _interestStep(),
        _Step.skills => _skillStep(),
        _Step.voice => _voiceStep(),
        _Step.done => _done(),
      };

  // ---------------------------------------------------------------- pages

  Widget _welcome() => const _Page(
        icon: '👋',
        title: 'Chào bố mẹ!',
        subtitle: 'Trả lời vài câu hỏi ngắn (khoảng 1 phút) để app chọn trò chơi và câu hỏi vừa sức với bé. '
            'Mọi thông tin chỉ lưu trên máy này.',
        children: [
          _Bullet('🎂', 'Tuổi của bé', 'mở đúng cấp độ và độ khó'),
          _Bullet('💛', 'Bé thích gì', 'câu hỏi dùng hình bé thích nhiều hơn'),
          _Bullet('🎯', 'Kỹ năng muốn rèn', 'gợi ý trò luyện tập phù hợp'),
          _Bullet('🔊', 'Ngôn ngữ và giọng đọc', 'tiếng Việt hoặc tiếng Anh'),
        ],
      );

  Widget _child() => _Page(
        icon: _gender.icon,
        title: 'Bé tên là gì?',
        subtitle: 'Bạn đồng hành sẽ gọi tên bé, và tên bé xuất hiện trong các câu đố.',
        children: [
          TextField(
            key: const ValueKey('onbName'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            maxLength: 20,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: 'Tên hoặc tên ở nhà (không bắt buộc)',
              filled: true,
              fillColor: const Color(0xFFF7F7F7),
              counterText: '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.grey, width: 2)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.grey, width: 2)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.blue, width: 2)),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Bé là', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final g in Gender.values) ...[
                if (g != Gender.values.first) const SizedBox(width: 10),
                Expanded(
                  child: OptionTile(
                    key: ValueKey('gender_${g.name}'),
                    state: _gender == g ? TileState.selected : TileState.idle,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                    onTap: () => setState(() => _gender = g),
                    child: Column(
                      children: [
                        Text(g.icon, style: const TextStyle(fontSize: 38)),
                        const SizedBox(height: 4),
                        Text(g.vi, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Chỉ dùng cho ảnh đại diện. Trò chơi không phân biệt bé trai hay bé gái.',
            style: TextStyle(fontSize: 13, color: AppColors.textLight),
          ),
        ],
      );

  Widget _ageStep() => _Page(
        icon: '🎂',
        title: '$_shownName mấy tuổi?',
        subtitle: 'App mở sẵn các cấp độ hợp với tuổi và chọn câu hỏi vừa sức. '
            'Bé vẫn chơi được các cấp dưới.',
        children: [
          for (final b in AgeBand.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OptionTile(
                key: ValueKey('age${b.id}'),
                state: _age?.id == b.id ? TileState.selected : TileState.idle,
                onTap: () => setState(() => _age = b),
                child: Row(
                  children: [
                    Text(b.icon, style: const TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.ages, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                          Text('${b.name} · Cấp ${b.firstLevel}–${b.lastLevel}',
                              style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

  Widget _interestStep() => _Page(
        icon: '💛',
        title: '$_shownName thích gì?',
        subtitle: 'Chọn bao nhiêu cũng được. Câu hỏi sẽ dùng hình bé thích nhiều hơn.',
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.45,
            children: [
              for (final it in Interest.all)
                OptionTile(
                  key: ValueKey('interest_${it.id}'),
                  state: _interests.contains(it.id) ? TileState.selected : TileState.idle,
                  padding: const EdgeInsets.all(8),
                  onTap: () => setState(() => _interests.contains(it.id) ? _interests.remove(it.id) : _interests.add(it.id)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(it.icon, style: const TextStyle(fontSize: 36)),
                        const SizedBox(height: 4),
                        Text(it.vi, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        Text(it.emoji.take(4).join(), style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _skillStep() => _Page(
        icon: '🎯',
        title: 'Bố mẹ muốn bé rèn thêm gì?',
        subtitle: 'Bé vẫn chơi đủ mọi loại trò. Các kỹ năng chọn ở đây được gợi ý trước ở tab Luyện tập.',
        children: [
          for (final k in SkillFocus.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OptionTile(
                key: ValueKey('skill_${k.id}'),
                state: _skills.contains(k.id) ? TileState.selected : TileState.idle,
                onTap: () => setState(() => _skills.contains(k.id) ? _skills.remove(k.id) : _skills.add(k.id)),
                child: Row(
                  children: [
                    Text(k.icon, style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(k.vi, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(k.note, style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Icon(
                      _skills.contains(k.id) ? Icons.check_circle_rounded : Icons.circle_outlined,
                      color: _skills.contains(k.id) ? AppColors.blue : AppColors.greyMid,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

  Widget _voiceStep() {
    final s = AppScope.of(context);
    final name = _shownName;
    return _Page(
      icon: '🔊',
      title: 'Ngôn ngữ & giọng đọc',
      subtitle: 'Câu hỏi được đọc to để bé chưa biết chữ vẫn chơi được. Đổi lại được trong Hồ sơ.',
      children: [
        Row(
          children: [
            for (final (l, flag, label) in [(Lang.vi, '🇻🇳', 'Tiếng Việt'), (Lang.en, '🇬🇧', 'English')]) ...[
              if (l == Lang.en) const SizedBox(width: 10),
              Expanded(
                child: OptionTile(
                  key: ValueKey('lang_${l.name}'),
                  state: s.lang == l ? TileState.selected : TileState.idle,
                  onTap: () => s.setLang(l),
                  child: Column(
                    children: [
                      Text(flag, style: const TextStyle(fontSize: 36)),
                      const SizedBox(height: 4),
                      Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          key: const ValueKey('voiceSwitch'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Đọc to câu hỏi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          value: s.voiceOn,
          activeThumbColor: AppColors.green,
          onChanged: s.setVoice,
        ),
        SwitchListTile(
          key: const ValueKey('cuteSwitch'),
          contentPadding: EdgeInsets.zero,
          title: const Text('🐣 Giọng bé con', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          subtitle: const Text('Giọng cao, dễ thương hơn'),
          value: s.cuteVoice,
          activeThumbColor: AppColors.green,
          onChanged: (v) {
            s.setCuteVoice(v);
            if (s.voiceOn) Audio.instance.say(s.lang == Lang.en ? 'Hi! Let us play!' : 'Chào $_shownName! Mình cùng chơi nhé!');
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Âm thanh hiệu ứng', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          value: s.sfxOn,
          activeThumbColor: AppColors.green,
          onChanged: s.setSfx,
        ),
        const SizedBox(height: 8),
        ChunkyButton(
          label: '▶ Nghe thử',
          outlined: true,
          color: AppColors.blue,
          onPressed: s.voiceOn
              ? () => Audio.instance.say(s.lang == Lang.en
                  ? 'Hi ${name == 'bé' ? 'buddy' : name}! How many apples are there?'
                  : 'Chào $name! Có mấy quả táo nhỉ?')
              : null,
        ),
        ListenableBuilder(
          listenable: Listenable.merge([Audio.instance.piper.status, Audio.instance.voicesChanged]),
          builder: (context, _) {
            final a = Audio.instance;
            final ok = a.usesServer || (s.lang == Lang.vi && a.piper.ready) || a.hasDeviceVoice(s.lang);
            if (ok || !s.voiceOn) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(12)),
              child: Text(
                a.piper.supported
                    ? 'Máy chưa có giọng đọc cho ngôn ngữ này. Sau khi vào app, tải giọng miễn phí ở tab Hồ sơ.'
                    : 'Trình duyệt này chưa có giọng đọc cho ngôn ngữ này. Hãy mở app bằng Microsoft Edge, hoặc dùng app trên điện thoại.',
                style: const TextStyle(fontSize: 13),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _done() {
    final s = AppScope.of(context);
    return _Page(
      icon: _gender.icon,
      title: 'Sẵn sàng rồi, $_shownName!',
      subtitle: 'App đã chuẩn bị các trò chơi cho bé ${_age?.ages ?? ''}. Bố mẹ sửa lại được bất cứ lúc nào trong tab Hồ sơ.',
      children: [
        if (_interests.isNotEmpty)
          _Bullet('💛', 'Bé thích', [for (final i in _interests) Interest.byId(i)!.vi].join(', ')),
        if (_skills.isNotEmpty)
          _Bullet('🎯', 'Rèn thêm', [for (final i in _skills) SkillFocus.byId(i)!.vi].join(', ')),
        _Bullet(s.lang == Lang.en ? '🇬🇧' : '🇻🇳', 'Ngôn ngữ', s.lang == Lang.en ? 'English' : 'Tiếng Việt'),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.icon, required this.title, required this.subtitle, required this.children});
  final String icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(icon, textAlign: TextAlign.center, style: const TextStyle(fontSize: 60)),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.textLight)),
          const SizedBox(height: 20),
          ...children,
        ],
      );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.icon, this.title, this.note);
  final String icon;
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.blueLight, borderRadius: BorderRadius.circular(14)),
              child: Text(icon, style: const TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$title\n', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  TextSpan(text: note, style: const TextStyle(fontSize: 14, color: AppColors.textLight)),
                ]),
              ),
            ),
          ],
        ),
      );
}
