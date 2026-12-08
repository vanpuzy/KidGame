import 'dart:async';

import 'package:flutter/material.dart';

import '../screens/parent_screen.dart';
import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'buddy.dart';
import 'pressable.dart';

/// Counts play time while the app is in front, and when the parents' daily
/// limit is reached shows the break screen on top of everything.
class PlayTimer extends StatefulWidget {
  const PlayTimer({super.key, required this.navigator, required this.child});

  final GlobalKey<NavigatorState> navigator;
  final Widget child;

  /// How often time is added.
  static const tick = Duration(seconds: 10);

  @override
  State<PlayTimer> createState() => _PlayTimerState();
}

class _PlayTimerState extends State<PlayTimer> with WidgetsBindingObserver {
  Timer? _timer;
  bool _inFront = true;
  bool _onBreak = false;
  bool _warned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(PlayTimer.tick, (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _inFront = s == AppLifecycleState.resumed;
    if (_inFront) _check();
  }

  void _tick() {
    if (!mounted || !_inFront || _onBreak) return;
    final s = AppScope.read(context);
    if (!s.onboarded) return;
    s.addPlayTime(PlayTimer.tick.inSeconds);
    _check();
  }

  void _check() {
    if (!mounted) return;
    final s = AppScope.read(context);
    final left = s.secondsLeft;
    if (left == null || left > 120) _warned = false;
    if (left != null && left > 0 && left <= 120 && !_warned) {
      _warned = true;
      Audio.instance.say('Còn 2 phút nữa là đến giờ nghỉ rồi. ${s.callName} chơi nốt trò này nhé!');
    }
    if (s.timeUp && !_onBreak) _showBreak();
  }

  Future<void> _showBreak() async {
    final nav = widget.navigator.currentState;
    if (nav == null) return;
    _onBreak = true;
    Audio.instance.stop();
    await nav.push(PageRouteBuilder<void>(
      opaque: true,
      pageBuilder: (_, _, _) => const BreakScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
    _onBreak = false;
    _warned = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Bé nghỉ ngơi nhé": shown when today's play time is used up. Only a
/// parent (after the gate) can give more time.
class BreakScreen extends StatefulWidget {
  const BreakScreen({super.key});

  @override
  State<BreakScreen> createState() => _BreakScreenState();
}

class _BreakScreenState extends State<BreakScreen> {
  Timer? _watch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = AppScope.read(context);
      Audio.instance.say('Hôm nay ${s.callName} chơi đủ rồi. Mình cùng nghỉ cho mắt khỏe nhé! Hẹn gặp lại ngày mai!');
    });
    // A new day, or more time given elsewhere: back to the game.
    _watch = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && !AppScope.read(context).timeUp) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  Future<void> _parent() async {
    if (!await parentGate(context) || !mounted) return;
    final s = AppScope.read(context);
    final m = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Cho bé chơi thêm?', style: TextStyle(fontWeight: FontWeight.w800)),
        children: [
          for (final m in [5, 10, 20])
            SimpleDialogOption(
              key: ValueKey('more_$m'),
              onPressed: () => Navigator.pop(ctx, m),
              child: Text('Thêm $m phút hôm nay', style: const TextStyle(fontSize: 16)),
            ),
          SimpleDialogOption(
            key: const ValueKey('more_off'),
            onPressed: () => Navigator.pop(ctx, -1),
            child: const Text('Tắt giới hạn giờ chơi', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
    if (m == null || !mounted) return;
    m < 0 ? s.setDailyLimit(0) : s.addBonusMinutes(m);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ideas = ['🧸 Chơi đồ chơi', '📚 Đọc sách cùng bố mẹ', '🌳 Ra sân vận động', '💧 Uống một cốc nước'];
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFE8F6FF),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: MaxWidth(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🌙', style: TextStyle(fontSize: 54)),
                    Buddy(kind: BuddyKind.byName(s.buddy), size: 150, listenToVoice: false),
                    const SizedBox(height: 12),
                    Text(
                      'Hôm nay ${s.callName} chơi đủ rồi!',
                      key: const ValueKey('breakTitle'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text('Mình nghỉ cho mắt khỏe nhé. Hẹn gặp lại ngày mai!',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: AppColors.textLight)),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in ideas)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                            child: Text(i, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    ChunkyButton(
                      key: const ValueKey('breakParent'),
                      label: '👪 Dành cho bố mẹ',
                      outlined: true,
                      color: AppColors.blue,
                      onPressed: _parent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
