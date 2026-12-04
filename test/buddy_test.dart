import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/services/audio.dart';
import 'package:game_kid/widgets/buddy.dart';

void main() {
  testWidgets('every buddy draws in every mood and while talking', (tester) async {
    final talk = ValueNotifier(false);
    final mood = ValueNotifier(BuddyMood.idle);
    await tester.pumpWidget(MaterialApp(
      home: ValueListenableBuilder(
        valueListenable: mood,
        builder: (_, m, __) => Wrap(children: [
          for (final k in BuddyKind.values) Buddy(kind: k, size: 90, mood: m, dance: 1, talking: talk, onTap: () {}),
        ]),
      ),
    ));
    for (final m in [BuddyMood.happy, BuddyMood.sad, BuddyMood.idle]) {
      talk.value = !talk.value;
      mood.value = m;
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 900));
    }
    await tester.tap(find.byType(Buddy).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the speech bubble types out text with emoji safely', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SpeechBubble(text: 'Tìm 🎈 🧸 đang trốn 👨‍👩‍👧'))));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('with the voice off the buddy still talks for a while, then stops', (tester) async {
    final a = Audio.instance..voiceOn = false;
    await a.say('Bé hãy đếm xem có mấy quả táo nhé');
    expect(a.speaking.value, isTrue);
    await tester.pump(const Duration(seconds: 15));
    expect(a.speaking.value, isFalse);
    a.voiceOn = true;
  });
}
