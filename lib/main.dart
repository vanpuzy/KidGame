import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/audio.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
