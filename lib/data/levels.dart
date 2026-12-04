import '../models/game.dart';
import 'levels/level01.dart';
import 'levels/level02.dart';
import 'levels/level03.dart';
import 'levels/level04.dart';
import 'levels/level05.dart';
import 'levels/level06.dart';
import 'levels/level07.dart';
import 'levels/level08.dart';
import 'levels/level09.dart';
import 'levels/level10.dart';
import 'levels/level11.dart';
import 'levels/level12.dart';
import 'levels/level13.dart';
import 'levels/level14.dart';

/// 14 levels (10+ games each), from data/120_logic_language_games_3_6yo_v2.json.
final List<LevelDef> allLevels = [
  level01, level02, level03, level04, level05, level06,
  level07, level08, level09, level10, level11, level12,
  level13, level14,
];

Iterable<GameDef> get allGames => allLevels.expand((l) => l.games);
