import 'package:flutter/material.dart';

import '../data/levels.dart';
import '../models/game.dart';
import '../services/audio.dart';
import '../services/piper/piper.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart';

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
                  child: const Text('🧒', style: TextStyle(fontSize: 64)),
                ),
              ),
              const SizedBox(height: 12),
              const Center(child: Text('Nhà thông thái nhí', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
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
                  _Tile(icon: '⭐', value: '${s.totalStars}', label: 'Ngôi sao'),
                  _Tile(icon: '⚡', value: '${s.xp}', label: 'Tổng XP'),
                  _Tile(icon: '💎', value: '${s.gems}', label: 'Kim cương'),
                ],
              ),
              const SizedBox(height: 24),
              const _Title('Mục tiêu hôm nay'),
              _Box(
                child: Row(
                  children: [
                    const Text('🎯', style: TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Đạt ${AppState.dailyGoal} XP', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: ChunkyProgress(value: s.todayXp / AppState.dailyGoal, color: AppColors.yellow)),
                              const SizedBox(width: 10),
                              Text('${s.todayXp}/${AppState.dailyGoal}',
                                  style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const _Title('Tiến độ 12 cấp độ'),
              for (final l in allLevels)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Box(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: l.color,
                          child: Text('${l.level}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              ChunkyProgress(value: s.completed(l.id) / l.games.length, color: l.color, height: 12),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('⭐ ${l.games.fold<int>(0, (a, g) => a + s.starsOf(g.code))}/${l.games.length * 3}',
                            style: const TextStyle(color: AppColors.textLight, fontWeight: FontWeight.w700)),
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

class _AudioSettings extends StatelessWidget {
  const _AudioSettings({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final a = Audio.instance;
    return ValueListenableBuilder<PiperStatus>(
      valueListenable: a.piper.status,
      builder: (context, piper, _) => _build(context, a, piper),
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
          contentPadding: EdgeInsets.zero,
          value: state.sfxOn,
          onChanged: state.setSfx,
          title: const Text('🎵 Hiệu ứng âm thanh', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Tiếng “ting” khi đúng, ngôi sao, chúc mừng'),
        ),
        if (piper.state != PiperState.unsupported) _PiperCard(status: piper),
        if (missing)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(12)),
            child: Text(
              state.lang == Lang.vi
                  ? (piper.state == PiperState.unsupported
                      ? '⚠️ Trình duyệt này chưa có giọng tiếng Việt nên app sẽ không đọc. Hãy mở app bằng trình duyệt Microsoft Edge (có sẵn giọng Việt miễn phí), hoặc dùng app trên điện thoại.'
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
          '✅ Đã cài · đọc tiếng Việt không cần mạng'
        ),
      PiperState.downloading => (
          TextButton(onPressed: piper.cancelDownload, child: const Text('Hủy')),
          'Đang tải… ${(status.progress * 100).round()}%'
        ),
      PiperState.error => (
          TextButton(onPressed: () => piper.download(), child: const Text('Thử lại')),
          'Tải chưa được, kiểm tra mạng rồi thử lại'
        ),
      _ => (
          TextButton(
            onPressed: () async {
              await piper.download();
              if (piper.ready && Audio.instance.lang == Lang.vi) Audio.instance.say('Xin chào! Giọng đọc tiếng Việt đã sẵn sàng.');
            },
            child: const Text('Tải giọng'),
          ),
          'Miễn phí · tải 1 lần ($piperModelMb MB, nên dùng Wi-Fi) · sau đó không cần mạng'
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
          if (status.state == PiperState.downloading) ...[
            const SizedBox(height: 8),
            ChunkyProgress(value: status.progress, color: AppColors.blue, height: 10),
          ],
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
                  FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                  Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      );
}
