import 'package:flutter/material.dart';

import 'data/content_pack.dart';
import 'data/curriculum.dart';
import 'screens/home_screen.dart';
import 'services/audio.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/cartoon.dart';
import 'widgets/play_timer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    Curriculum.current = await Curriculum.load();
  } catch (e) {
    debugPrint('Could not read the lesson plan JSON: $e');
  }
  try {
    final errors = <String>[];
    ContentPack.current = await ContentPack.load(errors: errors);
    for (final e in errors) {
      debugPrint('Lỗi trong data/content: $e');
    }
  } catch (e) {
    debugPrint('Could not read data/content: $e');
  }
  final state = await AppState.load();
  await Audio.instance.init();
  runApp(AppScope(state: state, child: const BeThongMinhApp()));
}

class BeThongMinhApp extends StatefulWidget {
  const BeThongMinhApp({super.key});

  @override
  State<BeThongMinhApp> createState() => _BeThongMinhAppState();
}

class _BeThongMinhAppState extends State<BeThongMinhApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// No music while the app is in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) Audio.instance.pauseMusic(true);
    if (s == AppLifecycleState.resumed) Audio.instance.pauseMusic(false);
  }

  @override
  Widget build(BuildContext context) => Listener(
        // Browsers only allow sound after the first tap.
        onPointerDown: (e) {
          lastTap = e.position;
          Audio.instance.unlock();
        },
        child: MaterialApp(
          title: 'Bé Thông Minh',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          navigatorKey: _navigator,
          // Daily play limit set by the parents (Góc phụ huynh).
          builder: (context, child) => PlayTimer(navigator: _navigator, child: child!),
          home: const HomeScreen(stageFirst: true),
        ),
      );
}
