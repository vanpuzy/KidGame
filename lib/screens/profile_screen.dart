import 'package:flutter/material.dart';

import '../data/curriculum.dart';
import '../data/levels.dart';
import '../models/game.dart';
import '../models/quests.dart';
import '../services/audio.dart';
import '../services/piper/piper.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart';
import '../data/profile.dart';
import 'onboarding_screen.dart';
import 'parent_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 110,
                  height: 110,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.blueLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.blueBorder, width: 4),
                  ),
                  child: Text(s.avatar, style: const TextStyle(fontSize: 64)),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(s.childName ?? 'Nhà thông thái nhí', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 16),
              OptionTile(
                key: const ValueKey('changeAge'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OnboardingScreen(editing: true))),
                child: Row(
                  children: [
                    Text(s.age?.icon ?? '👶', style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.age == null ? 'Chọn tuổi của bé' : 'Bé ${s.age!.ages} · ${s.age!.name}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          if (s.interests.isNotEmpty)
                            Text(
                              'Thích: ${[for (final i in s.interests) Interest.byId(i)?.icon ?? ''].join(' ')}',
                              style: const TextStyle(fontSize: 13, color: AppColors.textLight, fontWeight: FontWeight.w600),
                            ),
                          if (s.skills.isNotEmpty)
                            Text(
                              'Rèn thêm: ${[for (final i in s.skills) SkillFocus.byId(i)?.vi ?? ''].join(', ')}',
                              style: const TextStyle(fontSize: 13, color: AppColors.textLight, fontWeight: FontWeight.w600),
                            ),
                          const Text('Chạm để sửa thông tin của bé', style: TextStyle(fontSize: 13, color: AppColors.textLight)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.blue, size: 30),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ChunkyButton(
                key: const ValueKey('openParentCorner'),
                label: '🔒 Góc phụ huynh',
                color: AppColors.orange,
                shadow: AppColors.orangeDark,
                onPressed: () => openParentCorner(context),
              ),
              const SizedBox(height: 4),
              const Text(
                'Báo cáo tuần, lộ trình lớp 1, giới hạn giờ chơi',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textLight),
              ),
              const SizedBox(height: 24),
              const _Title('Bạn đồng hành'),
              const _BuddyPicker(),
              const SizedBox(height: 24),
              const _Title('Âm thanh & ngôn ngữ'),
              _Box(child: _AudioSettings(state: s)),
              const SizedBox(height: 24),
              const _Title('Thống kê'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.9,
                children: [
                  _Tile(icon: '🔥', value: '${s.streak}', label: 'Ngày liên tiếp'),
                  _Tile(icon: '🏅', value: '${s.bestStreak}', label: 'Chuỗi dài nhất'),
                  _Tile(icon: '⭐', value: '${s.totalStars}', label: 'Ngôi sao'),
                  _Tile(icon: '⚡', value: '${s.xp}', label: 'Tổng XP'),
                  _Tile(icon: '💎', value: '${s.gems}', label: 'Kim cương'),
                  _Tile(icon: '🏆', value: '${s.perfectLessons}', label: 'Lần đạt 3 sao'),
                ],
              ),
              const SizedBox(height: 24),
              const _Title('Thành tích'),
              for (final a in achievements)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Achievement(a: a, value: _achievementValue(s, a)),
                ),
              const SizedBox(height: 14),
              _Title('Tiến độ ${allLevels.length} cấp độ'),
              for (final l in allLevels)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Box(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: l.color,
                          child: Text(
                            '${l.level}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              ChunkyProgress(value: s.completed(l.id) / l.games.length, color: l.color, height: 12),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '⭐ ${l.games.fold<int>(0, (a, g) => a + s.starsOf(g.code))}/${l.games.length * 3}',
                          style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              ChunkyButton(
                label: 'Học lại từ đầu',
                outlined: true,
                color: AppColors.red,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: Colors.white,
                      title: const Text('Xóa toàn bộ tiến độ?'),
                      content: const Text('XP, sao, kim cương và các trò đã chơi sẽ về 0.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Xóa', style: TextStyle(color: AppColors.red)),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) s.reset();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

int _achievementValue(AppState s, Achievement a) => switch (a.stat) {
  AchievementStat.streak => s.bestStreak,
  AchievementStat.xp => s.xp,
  AchievementStat.stars => s.totalStars,
  AchievementStat.perfect => s.perfectLessons,
  AchievementStat.levels => allLevels.where((l) => s.completed(l.id) >= l.games.length).length,
};

/// The cartoon friend who reads the questions and plays along.
class _BuddyPicker extends StatelessWidget {
  const _BuddyPicker();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final k in BuddyKind.values)
          if (!s.buddyUnlocked(k))
            // A hidden friend: only its shape, and the stars it needs.
            GestureDetector(
              key: ValueKey('buddy_${k.name}'),
              onTap: () => Audio.instance.say(
                s.lang == Lang.en
                    ? 'A secret friend! ${k.unlock - s.totalStars} more stars to meet them.'
                    : 'Bạn bí mật! Còn ${k.unlock - s.totalStars} ngôi sao nữa là gặp được bạn ấy.',
              ),
              child: Container(
                width: 104,
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F1F8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.grey, width: 3),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Buddy(kind: k, size: 80, silhouette: true, listenToVoice: false),
                        const Text(
                          '?',
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                      ],
                    ),
                    Text(
                      '🔒 ${k.unlock} ⭐',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textLight),
                    ),
                  ],
                ),
              ),
            )
          else
            GestureDetector(
              key: ValueKey('buddy_${k.name}'),
              onTap: () {
                s.chooseBuddy(k.name);
                Audio.instance.say(s.lang == Lang.en ? 'Hi! I am ${k.en}!' : 'Chào ${s.callName}! Mình là ${k.vi}!');
              },
              child: Container(
                width: 104,
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                decoration: BoxDecoration(
                  color: s.buddy == k.name ? AppColors.blueLight : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: s.buddy == k.name ? AppColors.blue : AppColors.grey, width: 3),
                ),
                child: Column(
                  children: [
                    // A new key when chosen, so the buddy waves hello.
                    Buddy(
                      key: ValueKey('${k.name}_${s.buddy == k.name}'),
                      kind: k,
                      size: 80,
                      wave: s.buddy == k.name,
                      mood: s.buddy == k.name ? BuddyMood.happy : BuddyMood.idle,
                      listenToVoice: s.buddy == k.name,
                    ),
                    Text(
                      k.vi,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: s.buddy == k.name ? AppColors.blueDark : AppColors.text),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _Achievement extends StatelessWidget {
  const _Achievement({required this.a, required this.value});
  final Achievement a;
  final int value;

  @override
  Widget build(BuildContext context) {
    final lv = a.level(value);
    final next = a.next(value);
    final prev = lv == 0 ? 0 : a.tiers[lv - 1];
    final color = [AppColors.greyDark, AppColors.orange, AppColors.purple, AppColors.yellow][lv];
    return _Box(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: lv == 0 ? 0.15 : 0.25),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: lv == 0 ? 0.4 : 1,
                  child: Text(a.icon, style: const TextStyle(fontSize: 26)),
                ),
                Text(
                  'Cấp $lv',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text(
                  next == null ? 'Đã đạt cấp cao nhất!' : 'Đạt $next ${a.unit}',
                  style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600),
                ),
                if (next != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChunkyProgress(value: (value - prev) / (next - prev), color: AppColors.yellow, height: 12),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$value/$next',
                        style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioSettings extends StatelessWidget {
  const _AudioSettings({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final a = Audio.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([a.piper.status, a.voicesChanged]),
      builder: (context, _) => _build(context, a, a.piper.status.value),
    );
  }

  Widget _build(BuildContext context, Audio a, PiperStatus piper) {
    final piperReady = state.lang == Lang.vi && piper.state == PiperState.ready;
    final missing = !a.usesServer && !piperReady && !a.hasDeviceVoice(state.lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Ngôn ngữ câu hỏi & giọng đọc', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (l, label) in [(Lang.vi, '🇻🇳 Tiếng Việt'), (Lang.en, '🇬🇧 English')]) ...[
              if (l == Lang.en) const SizedBox(width: 10),
              Expanded(
                child: OptionTile(
                  state: state.lang == l ? TileState.selected : TileState.idle,
                  onTap: () {
                    state.setLang(l);
                    a.say(l == Lang.en ? 'Hello! Let us play and learn!' : 'Xin chào! Cùng chơi và học nào!');
                  },
                  child: Center(child: Text(label, style: const TextStyle(fontSize: 16))),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        const Text('Đổi ngôn ngữ sẽ áp dụng từ trò chơi tiếp theo.', style: TextStyle(color: AppColors.textLight, fontSize: 13)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: state.voiceOn,
          onChanged: state.setVoice,
          title: const Text('🔊 Đọc câu hỏi cho bé', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Tự đọc mỗi câu hỏi, đọc tên hình khi bé chạm vào'),
        ),
        SwitchListTile(
          key: const ValueKey('cuteVoice'),
          contentPadding: EdgeInsets.zero,
          value: state.cuteVoice,
          onChanged: (v) {
            state.setCuteVoice(v);
            Audio.instance.say(state.lang == Lang.en ? 'Hi ${state.callName}! Let us play!' : 'Chào ${state.callName}! Mình cùng chơi nhé!');
          },
          title: const Text('🐣 Giọng bé con', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Giọng cao và trong hơn, nghe dễ thương. Tắt để nghe giọng người lớn.'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: state.sfxOn,
          onChanged: state.setSfx,
          title: const Text('🎵 Hiệu ứng âm thanh', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Tiếng “ting” khi đúng, ngôi sao, chúc mừng. Tắt thì cả nhạc nền cũng tắt.'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: state.musicOn,
          onChanged: state.sfxOn ? state.setMusic : null,
          title: const Text('🎶 Nhạc nền', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Nhạc vui nhẹ nhàng, tự nhỏ lại khi bạn nhân vật đọc câu hỏi'),
        ),
        if (piper.state != PiperState.unsupported) _PiperCard(status: piper),
        _ServerCard(state: state),
        if (missing)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(12)),
            child: Text(
              state.lang == Lang.vi
                  ? (piper.state == PiperState.unsupported
                        ? '⚠️ Trình duyệt này chưa có giọng tiếng Việt nên app sẽ không đọc. Hãy mở app bằng trình duyệt Microsoft Edge (có sẵn giọng Việt miễn phí), hoặc dùng app trên điện thoại.'
                              '${Uri.base.host == 'localhost' ? '\n\nĐang chạy thử trên máy tính? Bật máy chủ giọng Piper (miễn phí): mở thư mục server, chạy “dart run bin/server.dart”, rồi tải lại trang.' : ''}'
                        : '⚠️ Máy chưa có giọng tiếng Việt. Bấm “Tải giọng” ở trên (miễn phí) để bé nghe được câu hỏi.')
                  : '⚠️ This device may not have an English voice installed.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ChunkyButton(
          label: 'Nghe thử',
          color: AppColors.blue,
          shadow: AppColors.blueDark,
          onPressed: () async {
            await a.refreshVoices();
            a.say(state.lang == Lang.en ? 'Which animal says meow?' : 'Con vật nào kêu meo meo?');
          },
        ),
      ],
    );
  }
}

/// Download / remove the free offline Vietnamese voice.
class _PiperCard extends StatelessWidget {
  const _PiperCard({required this.status});
  final PiperStatus status;

  @override
  Widget build(BuildContext context) {
    final piper = Audio.instance.piper;
    final (Widget action, String sub) = switch (status.state) {
      PiperState.ready => (
        TextButton(
          onPressed: () => piper.remove(),
          child: const Text('Xóa', style: TextStyle(color: AppColors.textLight)),
        ),
        '✅ Đã cài · đọc tiếng Việt không cần mạng',
      ),
      PiperState.downloading => (TextButton(onPressed: piper.cancelDownload, child: const Text('Hủy')), 'Đang tải… ${(status.progress * 100).round()}%'),
      PiperState.error => (TextButton(onPressed: () => piper.download(), child: const Text('Thử lại')), 'Tải chưa được, kiểm tra mạng rồi thử lại'),
      _ => (
        TextButton(
          onPressed: () async {
            await piper.download();
            if (piper.ready && Audio.instance.lang == Lang.vi) Audio.instance.say('Xin chào! Giọng đọc tiếng Việt đã sẵn sàng.');
          },
          child: const Text('Tải giọng'),
        ),
        'Miễn phí · tải 1 lần ($piperModelMb MB, nên dùng Wi-Fi) · sau đó không cần mạng',
      ),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.blueBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('🗣️', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Giọng đọc tiếng Việt chuẩn', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.textLight)),
                  ],
                ),
              ),
              action,
            ],
          ),
          if (status.state == PiperState.downloading) ...[const SizedBox(height: 8), ChunkyProgress(value: status.progress, color: AppColors.blue, height: 10)],
          const SizedBox(height: 6),
          const Text(
            'Giọng Piper “vais1000” (dữ liệu VAIS-1000, giấy phép CC BY 4.0), chạy bằng sherpa-onnx.',
            style: TextStyle(fontSize: 11, color: AppColors.textLight),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.grey, width: 2),
    ),
    child: child,
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.value, required this.label});
  final String icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.grey, width: 2),
    ),
    child: Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textLight, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Home voice server (server/README.md): status, and an address box for the
/// phone app on the home Wi-Fi.
class _ServerCard extends StatefulWidget {
  const _ServerCard({required this.state});
  final AppState state;

  @override
  State<_ServerCard> createState() => _ServerCardState();
}

class _ServerCardState extends State<_ServerCard> {
  late final _ctrl = TextEditingController(text: widget.state.serverAddress);
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() => _busy = true);
    await widget.state.setServerAddress(_ctrl.text);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = Audio.instance;
    final names = {'vieneu': 'VieNeu (giọng tự nhiên)', 'piper': 'Piper', 'google': 'Google'};
    final langs = [if (a.serverReads(Lang.vi)) 'tiếng Việt', if (a.serverReads(Lang.en)) 'tiếng Anh'];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('🏠 Máy chủ giọng trong nhà', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            a.usesServer
                ? '✅ Đang dùng ${names[a.serverEngine] ?? a.serverEngine} tại ${a.server} · đọc ${langs.join(', ')}'
                : 'Chưa kết nối. Bật máy chủ trên máy tính (xem server/README.md), rồi nhập địa chỉ hiện trên màn hình máy chủ.',
            style: const TextStyle(fontSize: 13, color: AppColors.textLight),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('serverField'),
                  controller: _ctrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(isDense: true, hintText: 'Ví dụ 192.168.1.10', border: OutlineInputBorder()),
                  onSubmitted: (_) => _connect(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(key: const ValueKey('serverConnect'), onPressed: _busy ? null : _connect, child: Text(_busy ? '…' : 'Kết nối')),
            ],
          ),
        ],
      ),
    );
  }
}
