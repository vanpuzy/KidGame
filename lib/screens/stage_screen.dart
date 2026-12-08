import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/songs.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/pressable.dart';
import '../widgets/scene.dart';

/// The stage: every friend the child has met dances and sings songs, with
/// the words lighting up karaoke-style. Behind them wait the hidden friends,
/// dark shapes until the child has won enough stars.
///
/// Shown when the app opens ([onEnter] then leads to the lessons) and from
/// the Explore tab.
class StageScreen extends StatefulWidget {
  const StageScreen({super.key, this.onEnter});

  /// Set on the opening screen: the "let's learn" button.
  final VoidCallback? onEnter;

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> with SingleTickerProviderStateMixin {
  List<Song> _songs = const [];
  int _index = 0;

  /// Playing, and where the song is (seconds), from a stopwatch kept in step
  /// with the player.
  bool _playing = false;
  bool _waitTap = false;
  double _base = 0;
  final Stopwatch _clock = Stopwatch();
  double _sec = 0;
  Timer? _sync;
  late final Ticker _ticker;
  final ValueNotifier<bool> _singing = ValueNotifier(false);

  Song? get _song => _songs.isEmpty ? null : _songs[_index];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _tick())..start();
    Song.load().then((s) {
      if (!mounted) return;
      setState(() => _songs = s);
      _play(0);
    }).catchError((Object _) {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sync?.cancel();
    _singing.dispose();
    Audio.instance.stopSong();
    Audio.instance.music('home');
    super.dispose();
  }

  Future<void> _play(int i) async {
    if (_songs.isEmpty) return;
    _sync?.cancel();
    setState(() {
      _index = i % _songs.length;
      _sec = 0;
      _base = 0;
      _playing = false;
    });
    final ok = await Audio.instance.playSong(_songs[_index].asset);
    if (!mounted) return;
    _clock
      ..reset()
      ..start();
    setState(() {
      _playing = ok;
      _waitTap = !ok;
    });
    if (!ok) {
      _clock.stop();
      return;
    }
    // Keep the words in step with the player; a song that never moves was
    // held back by the browser until a tap.
    var checks = 0;
    _sync = Timer.periodic(const Duration(milliseconds: 900), (_) async {
      final p = await Audio.instance.songPosition();
      if (!mounted || !_playing) return;
      checks++;
      if (p != null && p > Duration.zero) {
        _base = p.inMilliseconds / 1000;
        _clock
          ..reset()
          ..start();
      } else if (p != null && checks == 2) {
        setState(() {
          _playing = false;
          _waitTap = true;
        });
        _clock.stop();
      }
    });
  }

  void _tick() {
    final song = _song;
    if (song == null || !_playing) {
      if (_singing.value) _singing.value = false;
      return;
    }
    final sec = _base + _clock.elapsedMilliseconds / 1000;
    if (sec > song.total.inMilliseconds / 1000 + 0.6) {
      _play(_index + 1);
      return;
    }
    _singing.value = song.at(sec).singing;
    if ((sec - _sec).abs() > 0.04) setState(() => _sec = sec);
  }

  void _togglePause() {
    if (_waitTap || !_playing && _sec == 0) {
      _play(_index);
      return;
    }
    setState(() => _playing = !_playing);
    if (_playing) {
      _base = _sec;
      _clock
        ..reset()
        ..start();
    } else {
      _clock.stop();
    }
    Audio.instance.pauseSong(!_playing);
  }

  void _aboutSecret(BuddyKind k, AppState s) {
    final left = k.unlock - s.totalStars;
    Audio.instance.stopSong();
    setState(() => _playing = false);
    _clock.stop();
    Audio.instance.say('Bạn bí mật này đang chờ bé! Còn $left ngôi sao nữa là gặp được bạn ấy.');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final met = [for (final k in BuddyKind.values) if (s.buddyUnlocked(k)) k];
    final secret = [for (final k in BuddyKind.secret) if (!s.buddyUnlocked(k)) k];
    final next = s.nextBuddy;
    final song = _song;
    return Scaffold(
      body: CartoonScene(
        kind: SceneKind.sunset,
        child: SafeArea(
          child: Column(
            children: [
              // Title, stars and the way out.
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
                child: Row(
                  children: [
                    if (widget.onEnter == null)
                      IconButton(
                        tooltip: 'Quay lại',
                        icon: const Icon(Icons.close_rounded, size: 30, color: Colors.white),
                        onPressed: () => Navigator.of(context).maybePop(),
                      )
                    else
                      const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '🎤 Sân khấu của bé',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, shadows: [Shadow(blurRadius: 6, color: Color(0x66000000))]),
                      ),
                    ),
                    _Chip(key: const ValueKey('stageStars'), text: '⭐ ${s.totalStars}'),
                  ],
                ),
              ),
              // The hidden friends, waiting at the back of the stage.
              if (secret.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 92,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          shrinkWrap: true,
                          children: [
                            for (final k in secret)
                              GestureDetector(
                                key: ValueKey('secret_${k.name}'),
                                onTap: () => _aboutSecret(k, s),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Column(
                                    children: [
                                      Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Buddy(kind: k, size: 54, silhouette: true, listenToVoice: false),
                                          const Text('?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
                                        ],
                                      ),
                                      Text('🔒 ${k.unlock}⭐', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (next != null) _NextFriend(stars: s.totalStars, next: next),
                    ],
                  ),
                ),
              // The friends the child has met, dancing.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final perRow = met.length <= 6 ? met.length : (met.length / 2).ceil();
                    final rows = (met.length / perRow).ceil();
                    final size = min(min(140.0, c.maxWidth / (perRow + 0.4)), c.maxHeight / rows / 1.25);
                    return Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        runAlignment: WrapAlignment.center,
                        children: [
                          for (final k in met)
                            Buddy(
                              key: ValueKey('dancer_${k.name}'),
                              kind: k,
                              size: size,
                              party: true,
                              talking: _singing,
                              onTap: () {},
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (song != null) _lyrics(song),
              if (song != null) _songBar(song),
              if (widget.onEnter != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: ChunkyButton(
                      key: const ValueKey('stageEnter'),
                      label: 'Vào học thôi! 🚀',
                      onPressed: widget.onEnter,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lyrics(Song song) {
    final at = song.at(_sec);
    final line = song.lines[at.line];
    final nextLine = at.line + 1 < song.lines.length ? song.lines[at.line + 1] : null;
    final started = _sec >= (song.lines.first.isEmpty ? 0 : song.lines.first.first.start) - 0.4;
    return GestureDetector(
      onTap: _togglePause,
      child: Container(
        key: const ValueKey('stageLyrics'),
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 640),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.93),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))],
        ),
        child: _waitTap
            ? const Text('👆 Chạm vào đây để nghe các bạn hát nhé!',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.purpleDark))
            : Column(
                children: [
                  Text.rich(
                    TextSpan(children: [
                      for (var i = 0; i < line.length; i++)
                        TextSpan(
                          text: '${line[i].text} ',
                          style: TextStyle(
                            color: started && i <= at.word ? AppColors.pinkDark : AppColors.text,
                            fontSize: started && i == at.word ? 24 : 21,
                          ),
                        ),
                    ]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w900, height: 1.3),
                  ),
                  if (nextLine != null)
                    Text(
                      nextLine.map((w) => w.text).join(' '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.greyDark),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _songBar(Song song) => SizedBox(
        height: 58,
        child: Row(
          children: [
            const SizedBox(width: 12),
            Pressable3D(
              face: Colors.white,
              shadow: AppColors.purpleDark,
              padding: const EdgeInsets.all(8),
              onTap: _togglePause,
              child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, key: const ValueKey('stagePlay'), size: 30, color: AppColors.purpleDark),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 12, top: 6, bottom: 6),
                itemCount: _songs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final on = i == _index;
                  return GestureDetector(
                    key: ValueKey('song_${_songs[i].id}'),
                    onTap: () => _play(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? AppColors.purple : Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: on ? AppColors.purpleDark : Colors.white, width: 2),
                      ),
                      child: Text(
                        '${_songs[i].icon} ${_songs[i].title}',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: on ? Colors.white : AppColors.text),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(16)),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.yellowDark)),
      );
}

/// "Còn 7 ⭐ nữa để gặp bạn bí mật": a bar from the last friend to the next.
class _NextFriend extends StatelessWidget {
  const _NextFriend({required this.stars, required this.next});
  final int stars;
  final BuddyKind next;

  @override
  Widget build(BuildContext context) {
    final prev = BuddyKind.secret.where((k) => k.unlock < next.unlock).fold<int>(0, (m, k) => max(m, k.unlock));
    final k = ((stars - prev) / (next.unlock - prev)).clamp(0.0, 1.0);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.88), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(
              'Còn ${next.unlock - stars} ⭐ nữa để gặp bạn bí mật!',
              key: const ValueKey('stageNext'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: k, minHeight: 8, backgroundColor: AppColors.grey, color: AppColors.yellow),
            ),
          ],
        ),
      ),
    );
  }
}

/// "A new friend!": shown once for each hidden friend the child unlocks.
Future<void> showNewBuddies(BuildContext context, List<BuddyKind> ks) async {
  final s = AppScope.read(context);
  s.meetBuddies(ks);
  for (final k in ks) {
    if (!context.mounted) return;
    Audio.instance.sfx('chest');
    Audio.instance.say('Chúc mừng ${s.callName}! Bé có bạn mới: ${k.vi}!');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: ValueKey('newBuddy_${k.name}'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('🎉 Bạn mới!', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Buddy(kind: k, size: 140, party: true),
            const SizedBox(height: 8),
            Text(k.vi, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.purpleDark)),
            Text('Bé đã có ${k.unlock} ⭐ nên gặp được bạn ấy!', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ChunkyButton(
            key: const ValueKey('newBuddyPick'),
            label: 'Chọn làm bạn đồng hành',
            color: AppColors.purple,
            shadow: AppColors.purpleDark,
            onPressed: () {
              s.chooseBuddy(k.name);
              Navigator.of(ctx).pop();
            },
          ),
          TextButton(
            key: const ValueKey('newBuddyLater'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tuyệt quá!', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
