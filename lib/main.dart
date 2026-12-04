import 'package:flutter/material.dart';

import 'data/content_pack.dart';
import 'data/curriculum.dart';
import 'screens/home_screen.dart';
import 'services/audio.dart';
import 'state/app_state.dart';
import 'theme.dart';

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

class BeThongMinhApp extends StatelessWidget {
  const BeThongMinhApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Bé Thông Minh',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeScreen(),
      );
}
