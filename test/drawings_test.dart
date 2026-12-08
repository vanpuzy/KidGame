// Checks the hand-drawn coloring pictures and tracing shapes.
//
// To look at them: $env:DRAWINGS_PNG='<folder>'; flutter test test/drawings_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kid/activities/coloring.dart';
import 'package:game_kid/activities/tracing.dart';

void main() {
  test('every coloring area can be tapped somewhere', () {
    for (final p in coloringPictures) {
      for (var i = 0; i < p.regions.length; i++) {
        var hits = 0;
        for (var y = 0.5; y < 100; y += 1) {
          for (var x = 0.5; x < 100; x += 1) {
            final pt = Offset(x, y);
            if (!p.regions[i].contains(pt)) continue;
            if (p.regions.skip(i + 1).any((r) => r.contains(pt))) continue;
            hits++;
          }
        }
        // At least a small patch a finger can reach (about 3×3 units).
        expect(hits, greaterThanOrEqualTo(9), reason: '${p.id} area $i');
      }
    }
  });

  test('picture ids are unique and names short', () {
    expect(coloringPictures.map((p) => p.id).toSet().length, coloringPictures.length);
    for (final p in coloringPictures) {
      expect(p.vi.length, lessThanOrEqualTo(14), reason: p.id);
    }
  });

  test('tracing strokes stay on the grid', () {
    for (final s in traceSets) {
      expect(s.items, isNotEmpty, reason: s.id);
      for (final item in s.items) {
        for (final stroke in item.strokes) {
          expect(stroke.length, greaterThanOrEqualTo(2), reason: '${s.id} ${item.label}');
          for (final o in stroke) {
            expect(o.dx >= 0 && o.dx <= 100 && o.dy >= 0 && o.dy <= 100, isTrue, reason: '${s.id} ${item.label} $o');
          }
        }
      }
    }
  });

  final out = Platform.environment['DRAWINGS_PNG'] ?? '';
  testWidgets('render drawings to PNG', skip: out.isEmpty, (tester) async {
    Future<void> shoot(String name, Widget w) async {
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: RepaintBoundary(key: key, child: w)),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage();
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await shoot('coloring', const ColoringScreen());
    for (final s in traceSets) {
      await shoot('trace_${s.id}', Wrap(
        children: [
          for (final item in s.items)
            Container(
              width: 140,
              height: 140,
              margin: const EdgeInsets.all(4),
              color: const Color(0xFFF4F4F4),
              child: CustomPaint(painter: _Strokes(item)),
            ),
        ],
      ));
    }
    await tester.pump(const Duration(seconds: 20));
  });
}

class _Strokes extends CustomPainter {
  _Strokes(this.item);
  final TraceItem item;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final colors = [Colors.blue, Colors.red, Colors.green, Colors.purple];
    for (var i = 0; i < item.strokes.length; i++) {
      final s = item.strokes[i];
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final o in s.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = colors[i % colors.length]);
      canvas.drawCircle(s.first, 3, Paint()..color = Colors.black);
    }
  }

  @override
  bool shouldRepaint(_Strokes old) => false;
}
