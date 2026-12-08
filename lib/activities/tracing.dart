import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../services/audio.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'activity.dart';

/// Tracing: follow a dotted line with a finger, from the green dot.
/// Lines, digits, every letter (capital and small, in book order and as a
/// whole alphabet), tone marks and shapes. A shape counts as traced when
/// the finger has passed close to almost all of it without wandering off.
class TraceSet {
  const TraceSet({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.minAge,
    required this.color,
    required this.items,
  });

  final String id;
  final String icon;
  final String title;
  final String description;
  final int minAge;
  final Color color;
  final List<TraceItem> items;
}

/// One shape to trace: strokes drawn on a 100×100 grid, in order.
class TraceItem {
  TraceItem(this.label, this.speech, this.strokes);
  final String label;
  final String speech;
  final List<List<Offset>> strokes;
}

// ------------------------------------------------------------ stroke helpers

List<Offset> _line(List<double> xy) => [for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1])];

/// Points on an elliptical arc; angles in degrees, 0 = right, 90 = down
/// (screen coordinates). Goes backwards when [to] < [from].
List<Offset> _arc(double cx, double cy, double rx, double ry, double from, double to) {
  final n = max(8, ((to - from).abs() / 6).round());
  return [
    for (var i = 0; i <= n; i++)
      Offset(cx + rx * cos((from + (to - from) * i / n) * pi / 180), cy + ry * sin((from + (to - from) * i / n) * pi / 180)),
  ];
}

List<Offset> _join(List<List<Offset>> parts) => [for (final p in parts) ...p];

final _lines = <TraceItem>[
  TraceItem('|', 'nét sổ thẳng', [
    _line([50, 12, 50, 88]),
  ]),
  TraceItem('─', 'nét ngang', [
    _line([12, 50, 88, 50]),
  ]),
  TraceItem('╱', 'nét xiên', [
    _line([20, 85, 80, 15]),
  ]),
  TraceItem('⋀', 'nét núi', [
    _line([10, 80, 30, 25, 50, 80, 70, 25, 90, 80]),
  ]),
  TraceItem('∿', 'nét sóng', [
    [for (var x = 8.0; x <= 92; x += 2) Offset(x, 50 - 22 * sin((x - 8) / 84 * 2 * pi))],
  ]),
  TraceItem('◯', 'nét tròn', [_arc(50, 50, 34, 34, 270, -90)]),
  TraceItem('🌀', 'nét xoắn ốc', [
    [
      for (var a = 0.0; a <= 3 * 360; a += 8)
        Offset(50 + (4 + a / 1080 * 34) * cos(a * pi / 180), 50 + (4 + a / 1080 * 34) * sin(a * pi / 180)),
    ],
  ]),
];

final _digits = <TraceItem>[
  TraceItem('0', 'số không', [_arc(50, 50, 24, 38, 270, -90)]),
  TraceItem('1', 'số một', [
    _line([36, 28, 54, 12, 54, 88]),
  ]),
  TraceItem('2', 'số hai', [
    _join([
      _arc(50, 32, 22, 20, 190, 380),
      _line([26, 88, 76, 88]),
    ]),
  ]),
  TraceItem('3', 'số ba', [
    _join([_arc(50, 31, 20, 19, 200, 450), _arc(50, 69, 22, 19, 270, 520)]),
  ]),
  TraceItem('4', 'số bốn', [
    _line([62, 88, 62, 12, 22, 64, 80, 64]),
  ]),
  TraceItem('5', 'số năm', [
    _join([
      _line([72, 12, 34, 12, 32, 48]),
      _arc(50, 64, 22, 22, 220, 500),
    ]),
  ]),
  TraceItem('6', 'số sáu', [
    _join([
      _line([64, 12, 31, 58]),
      _arc(50, 64, 20, 21, 197, 557),
    ]),
  ]),
  TraceItem('7', 'số bảy', [
    _line([25, 14, 75, 14, 42, 88]),
  ]),
  TraceItem('8', 'số tám', [
    _join([_arc(50, 31, 17, 17, 90, 450), _arc(50, 68, 20, 20, 270, 630)]),
  ]),
  TraceItem('9', 'số chín', [
    _join([
      _arc(50, 34, 20, 20, 0, 360),
      _line([70, 34, 66, 88]),
    ]),
  ]),
];

final _letters = <TraceItem>[
  TraceItem('O', 'chữ o', [_arc(50, 50, 30, 38, 270, -90)]),
  TraceItem('C', 'chữ c', [_arc(52, 50, 30, 38, -40, -320)]),
  TraceItem('L', 'chữ e-lờ', [
    _line([32, 12, 32, 88, 74, 88]),
  ]),
  TraceItem('I', 'chữ i', [
    _line([50, 12, 50, 88]),
  ]),
  TraceItem('T', 'chữ tê', [
    _line([20, 14, 80, 14]),
    _line([50, 14, 50, 88]),
  ]),
  TraceItem('V', 'chữ vê', [
    _line([20, 12, 50, 88, 80, 12]),
  ]),
  TraceItem('U', 'chữ u', [
    _join([
      _line([26, 12, 26, 60]),
      _arc(50, 60, 24, 28, 180, 0),
      _line([74, 60, 74, 12]),
    ]),
  ]),
  TraceItem('H', 'chữ hát', [
    _line([28, 12, 28, 88]),
    _line([72, 12, 72, 88]),
    _line([28, 50, 72, 50]),
  ]),
  TraceItem('A', 'chữ a', [
    _line([18, 88, 50, 12, 82, 88]),
    _line([32, 60, 68, 60]),
  ]),
  TraceItem('E', 'chữ e', [
    _line([72, 12, 30, 12, 30, 88, 72, 88]),
    _line([30, 50, 64, 50]),
  ]),
  TraceItem('M', 'chữ em-mờ', [
    _line([16, 88, 16, 12, 50, 62, 84, 12, 84, 88]),
  ]),
  TraceItem('S', 'chữ ét-xì', [
    _join([_arc(50, 31, 22, 19, -20, -270), _arc(50, 69, 24, 19, -90, 160)]),
  ]),
];

/// The other capital letters of the Vietnamese alphabet. Letters with a hat,
/// a breve or a horn are drawn a little lower to leave room for the mark.
final _letters2 = <TraceItem>[
  TraceItem('B', 'chữ bê', [
    _line([30, 12, 30, 88]),
    _join([_line([30, 12, 50, 12]), _arc(50, 31, 19, 19, 270, 450), _line([50, 50, 30, 50])]),
    _join([_line([30, 50, 52, 50]), _arc(52, 69, 19, 19, 270, 450), _line([52, 88, 30, 88])]),
  ]),
  TraceItem('D', 'chữ dê', [
    _line([28, 12, 28, 88]),
    _join([_line([28, 12, 44, 12]), _arc(44, 50, 28, 38, 270, 450), _line([44, 88, 28, 88])]),
  ]),
  TraceItem('Đ', 'chữ đê', [
    _line([30, 12, 30, 88]),
    _join([_line([30, 12, 46, 12]), _arc(46, 50, 28, 38, 270, 450), _line([46, 88, 30, 88])]),
    _line([16, 50, 44, 50]),
  ]),
  TraceItem('G', 'chữ giê', [
    _join([_arc(52, 50, 30, 38, -40, -360), _line([82, 50, 58, 50])]),
  ]),
  TraceItem('K', 'chữ ca', [
    _line([28, 12, 28, 88]),
    _line([76, 12, 28, 58]),
    _line([44, 44, 78, 88]),
  ]),
  TraceItem('N', 'chữ en-nờ', [
    _line([24, 88, 24, 12, 76, 88, 76, 12]),
  ]),
  TraceItem('P', 'chữ pê', [
    _line([30, 12, 30, 88]),
    _join([_line([30, 12, 52, 12]), _arc(52, 32, 20, 20, 270, 450), _line([52, 52, 30, 52])]),
  ]),
  TraceItem('Q', 'chữ quy', [
    _arc(50, 48, 30, 36, 270, -90),
    _line([58, 70, 84, 94]),
  ]),
  TraceItem('R', 'chữ e-rờ', [
    _line([30, 12, 30, 88]),
    _join([_line([30, 12, 52, 12]), _arc(52, 32, 20, 20, 270, 450), _line([52, 52, 30, 52])]),
    _line([48, 52, 76, 88]),
  ]),
  TraceItem('X', 'chữ ích-xì', [
    _line([22, 12, 78, 88]),
    _line([78, 12, 22, 88]),
  ]),
  TraceItem('Y', 'chữ i dài', [
    _line([22, 12, 50, 50]),
    _line([78, 12, 50, 50, 50, 88]),
  ]),
  TraceItem('Ă', 'chữ á', [
    _line([20, 90, 50, 30, 80, 90]),
    _line([32, 70, 68, 70]),
    _arc(50, 12, 12, 8, 180, 0),
  ]),
  TraceItem('Â', 'chữ ớ', [
    _line([20, 90, 50, 30, 80, 90]),
    _line([32, 70, 68, 70]),
    _line([38, 22, 50, 10, 62, 22]),
  ]),
  TraceItem('Ê', 'chữ ê', [
    _line([72, 32, 30, 32, 30, 90, 72, 90]),
    _line([30, 61, 64, 61]),
    _line([38, 22, 50, 10, 62, 22]),
  ]),
  TraceItem('Ô', 'chữ ô', [
    _arc(50, 61, 28, 29, 270, -90),
    _line([38, 22, 50, 10, 62, 22]),
  ]),
  TraceItem('Ơ', 'chữ ơ', [
    _arc(46, 52, 28, 36, 270, -90),
    _line([66, 27, 82, 14]),
  ]),
  TraceItem('Ư', 'chữ ư', [
    _join([_line([24, 14, 24, 60]), _arc(48, 60, 24, 28, 180, 0), _line([72, 60, 72, 14])]),
    _line([72, 18, 86, 8]),
  ]),
];

// Lower-case letters: x-height 44–80, tall strokes from 12, tails to 98.
List<Offset> _ring(double cx) => _arc(cx, 62, 18, 18, -30, -360);
List<Offset> _hump(double x, double w) => _join([_arc(x + w, 60, w, 16, 180, 360), _line([x + 2 * w, 60, x + 2 * w, 80])]);
List<Offset> get _hat => _line([38, 36, 50, 26, 62, 36]);

final _lower = <TraceItem>[
  TraceItem('o', 'âm o', [_arc(50, 62, 18, 18, 270, -90)]),
  TraceItem('ô', 'âm ô', [_arc(50, 62, 18, 18, 270, -90), _hat]),
  TraceItem('ơ', 'âm ơ', [
    _arc(48, 62, 18, 18, 270, -90),
    _line([62, 50, 74, 40]),
  ]),
  TraceItem('a', 'âm a', [
    _ring(48),
    _line([66, 44, 66, 80]),
  ]),
  TraceItem('ă', 'âm á', [
    _ring(48),
    _line([66, 44, 66, 80]),
    _arc(50, 28, 10, 7, 180, 0),
  ]),
  TraceItem('â', 'âm ớ', [
    _ring(48),
    _line([66, 44, 66, 80]),
    _hat,
  ]),
  TraceItem('c', 'âm cờ', [_arc(52, 62, 18, 18, -40, -320)]),
  TraceItem('e', 'âm e', [
    _join([_line([32, 62, 68, 62]), _arc(50, 62, 18, 18, 0, -320)]),
  ]),
  TraceItem('ê', 'âm ê', [
    _join([_line([32, 62, 68, 62]), _arc(50, 62, 18, 18, 0, -320)]),
    _hat,
  ]),
  TraceItem('i', 'âm i', [
    _line([50, 44, 50, 80]),
    _line([50, 26, 50, 32]),
  ]),
  TraceItem('t', 'âm tờ', [
    _join([_line([48, 20, 48, 72]), _arc(56, 72, 8, 8, 180, 90)]),
    _line([36, 44, 64, 44]),
  ]),
  TraceItem('l', 'âm lờ', [
    _line([50, 12, 50, 80]),
  ]),
  TraceItem('b', 'âm bờ', [
    _line([34, 12, 34, 80]),
    _arc(52, 62, 18, 18, 180, 540),
  ]),
  TraceItem('d', 'âm dờ', [
    _ring(48),
    _line([66, 12, 66, 80]),
  ]),
  TraceItem('đ', 'âm đờ', [
    _ring(48),
    _line([66, 12, 66, 80]),
    _line([54, 26, 80, 26]),
  ]),
  TraceItem('h', 'âm hờ', [
    _line([32, 12, 32, 80]),
    _hump(32, 18),
  ]),
  TraceItem('k', 'âm ca', [
    _line([32, 12, 32, 80]),
    _line([66, 44, 34, 64, 68, 80]),
  ]),
  TraceItem('n', 'âm nờ', [
    _line([32, 44, 32, 80]),
    _hump(32, 18),
  ]),
  TraceItem('m', 'âm mờ', [
    _line([20, 44, 20, 80]),
    _join([_arc(34, 58, 14, 14, 180, 360), _line([48, 58, 48, 80])]),
    _join([_arc(62, 58, 14, 14, 180, 360), _line([76, 58, 76, 80])]),
  ]),
  TraceItem('u', 'âm u', [
    _join([_line([32, 44, 32, 64]), _arc(50, 64, 18, 16, 180, 0)]),
    _line([68, 44, 68, 80]),
  ]),
  TraceItem('ư', 'âm ư', [
    _join([_line([32, 44, 32, 64]), _arc(50, 64, 18, 16, 180, 0)]),
    _line([68, 44, 68, 80]),
    _line([68, 46, 80, 36]),
  ]),
  TraceItem('v', 'âm vờ', [
    _line([30, 44, 50, 80, 70, 44]),
  ]),
  TraceItem('x', 'âm xờ', [
    _line([32, 44, 68, 80]),
    _line([68, 44, 32, 80]),
  ]),
  TraceItem('r', 'âm rờ', [
    _line([38, 44, 38, 80]),
    _arc(54, 60, 16, 14, 180, 310),
  ]),
  TraceItem('s', 'âm sờ', [
    _join([_arc(50, 53, 15, 9, -20, -270), _arc(50, 71, 17, 9, -90, 160)]),
  ]),
  TraceItem('p', 'âm pờ', [
    _line([34, 44, 34, 98]),
    _arc(52, 62, 18, 18, 180, 540),
  ]),
  TraceItem('q', 'âm quờ', [
    _ring(48),
    _line([66, 44, 66, 98]),
  ]),
  TraceItem('g', 'âm gờ', [
    _ring(48),
    _join([_line([66, 44, 66, 86]), _arc(50, 86, 16, 11, 0, 160)]),
  ]),
  TraceItem('y', 'âm i dài', [
    _line([30, 44, 50, 78]),
    _line([70, 44, 42, 98]),
  ]),
];

/// F, J, W, Z: not in the Vietnamese alphabet, but met in names, signs and
/// English. Capital then small letter.
final _latin = <TraceItem>[
  TraceItem('F', 'chữ ép', [
    _line([72, 12, 30, 12, 30, 88]),
    _line([30, 50, 64, 50]),
  ]),
  TraceItem('f', 'chữ ép thường', [
    _join([_arc(58, 24, 10, 10, -20, -180), _line([48, 24, 48, 80])]),
    _line([36, 44, 62, 44]),
  ]),
  TraceItem('J', 'chữ gi', [
    _join([_line([62, 12, 62, 66]), _arc(44, 66, 18, 22, 0, 160)]),
  ]),
  TraceItem('j', 'chữ gi thường', [
    _join([_line([56, 44, 56, 88]), _arc(44, 88, 12, 9, 0, 160)]),
    _line([56, 26, 56, 32]),
  ]),
  TraceItem('W', 'chữ vê kép', [
    _line([12, 12, 30, 88, 50, 36, 70, 88, 88, 12]),
  ]),
  TraceItem('w', 'chữ vê kép thường', [
    _line([20, 44, 34, 80, 50, 52, 66, 80, 80, 44]),
  ]),
  TraceItem('Z', 'chữ dét', [
    _line([22, 12, 78, 12, 22, 88, 78, 88]),
  ]),
  TraceItem('z', 'chữ dét thường', [
    _line([32, 44, 68, 44, 32, 80, 68, 80]),
  ]),
];

/// The five tone marks, drawn big: sắc and huyền slant, hỏi is a hook,
/// ngã a wave, nặng a dot (traced as a tiny circle).
final _tones = <TraceItem>[
  TraceItem('´', 'dấu sắc', [
    _line([62, 22, 38, 78]),
  ]),
  TraceItem('`', 'dấu huyền', [
    _line([38, 22, 62, 78]),
  ]),
  TraceItem('ˀ', 'dấu hỏi', [
    _join([_arc(50, 36, 16, 14, 200, 450), _line([50, 50, 50, 78])]),
  ]),
  TraceItem('~', 'dấu ngã', [
    [for (var x = 18.0; x <= 82; x += 2) Offset(x, 50 - 14 * sin((x - 18) / 64 * 2 * pi))],
  ]),
  TraceItem('.', 'dấu nặng', [_arc(50, 50, 7, 7, 270, -90)]),
];

/// The Vietnamese alphabet, in the order of the grade-1 book.
const vietAlphabet = [
  'A', 'Ă', 'Â', 'B', 'C', 'D', 'Đ', 'E', 'Ê', 'G', 'H', 'I', 'K', 'L', 'M', //
  'N', 'O', 'Ô', 'Ơ', 'P', 'Q', 'R', 'S', 'T', 'U', 'Ư', 'V', 'X', 'Y',
];

List<TraceItem> _inOrder(List<TraceItem> pool, Iterable<String> labels) =>
    [for (final l in labels) pool.firstWhere((i) => i.label == l)];

final _abcUpper = _inOrder([..._letters, ..._letters2], vietAlphabet);
final _abcLower = _inOrder(_lower, vietAlphabet.map((l) => l.toLowerCase()));

/// Simple shapes, traced as one closed line each.
List<Offset> _closedStar() => [
  for (var i = 0; i <= 10; i++)
    Offset(50 + (i.isEven ? 40 : 17) * cos(-pi / 2 + i * pi / 5), 54 + (i.isEven ? 40 : 17) * sin(-pi / 2 + i * pi / 5)),
];

final _shapes = <TraceItem>[
  TraceItem('🟦', 'hình vuông', [
    _line([20, 20, 80, 20, 80, 80, 20, 80, 20, 20]),
  ]),
  TraceItem('🔺', 'hình tam giác', [
    _line([50, 14, 86, 82, 14, 82, 50, 14]),
  ]),
  TraceItem('🔷', 'hình thoi', [
    _line([50, 10, 82, 50, 50, 90, 18, 50, 50, 10]),
  ]),
  TraceItem('📺', 'hình chữ nhật', [
    _line([10, 28, 90, 28, 90, 72, 10, 72, 10, 28]),
  ]),
  TraceItem('⭐', 'ngôi sao', [_closedStar()]),
  TraceItem('❤️', 'trái tim', [
    [
      for (var t = 0.0; t <= 2 * pi + 0.001; t += pi / 40)
        Offset(50 + 2.4 * 16 * pow(sin(t), 3), 48 - 2.4 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))),
    ],
  ]),
  TraceItem('🌙', 'mặt trăng khuyết', [
    _join([_arc(50, 50, 36, 36, -60, -300), _arc(86, 50, 36, 36, 120, 240)]),
  ]),
];

final traceSets = <TraceSet>[
  TraceSet(
    id: 'lines',
    icon: '✏️',
    title: 'Tập tô nét',
    description: 'Nét thẳng, xiên, sóng, tròn: luyện tay trước khi viết.',
    minAge: 3,
    color: AppColors.orange,
    items: _lines,
  ),
  TraceSet(
    id: 'digits',
    icon: '🔢',
    title: 'Tô chữ số',
    description: 'Tô theo nét chấm các số từ 0 đến 9.',
    minAge: 4,
    color: AppColors.blue,
    items: _digits,
  ),
  TraceSet(
    id: 'letters',
    icon: '🔤',
    title: 'Tô chữ cái',
    description: 'Tô chữ in hoa O, C, L, T, A, M… theo đúng thứ tự nét.',
    minAge: 5,
    color: AppColors.purple,
    items: _letters,
  ),
  TraceSet(
    id: 'letters2',
    icon: '🅱️',
    title: 'Tô chữ hoa (tiếp)',
    description: 'B, D, Đ, G, K… và Ă, Â, Ê, Ô, Ơ, Ư: đủ bảng chữ cái.',
    minAge: 5,
    color: AppColors.pink,
    items: _letters2,
  ),
  TraceSet(
    id: 'lower',
    icon: '📝',
    title: 'Tô chữ thường',
    description: 'Tô o, a, b, c… như chữ trong sách Tiếng Việt lớp 1.',
    minAge: 5,
    color: AppColors.green,
    items: _lower,
  ),
  TraceSet(
    id: 'abc_upper',
    icon: '🔠',
    title: 'Bảng chữ hoa A→Y',
    description: 'Tô lần lượt đủ 29 chữ in hoa, đúng thứ tự bảng chữ cái.',
    minAge: 5,
    color: AppColors.blue,
    items: _abcUpper,
  ),
  TraceSet(
    id: 'abc_lower',
    icon: '🔡',
    title: 'Bảng chữ thường a→y',
    description: 'Tô lần lượt đủ 29 chữ thường: a, ă, â, b, c… đến y.',
    minAge: 5,
    color: AppColors.orange,
    items: _abcLower,
  ),
  TraceSet(
    id: 'tones',
    icon: '🎵',
    title: 'Tô dấu thanh',
    description: 'Dấu sắc, huyền, hỏi, ngã, nặng: viết dấu cho đúng.',
    minAge: 5,
    color: AppColors.purple,
    items: _tones,
  ),
  TraceSet(
    id: 'latin',
    icon: '🔤',
    title: 'Chữ F, J, W, Z',
    description: 'Bốn chữ hay gặp trong tên riêng và tiếng Anh, hoa và thường.',
    minAge: 6,
    color: AppColors.pink,
    items: _latin,
  ),
  TraceSet(
    id: 'shapes',
    icon: '🔷',
    title: 'Tô hình',
    description: 'Hình vuông, tam giác, ngôi sao, trái tim.',
    minAge: 3,
    color: AppColors.yellow,
    items: _shapes,
  ),
];

// ------------------------------------------------------------ screen

class TracingScreen extends StatefulWidget {
  const TracingScreen({super.key, required this.set});
  final TraceSet set;

  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  int _index = 0;

  /// Guide points per stroke, about 2 units apart, and whether each is covered.
  late List<List<Offset>> _guide;
  late List<List<bool>> _hit;

  /// Child's ink, in grid units.
  final List<List<Offset>> _ink = [];
  int _offGuide = 0;
  int _inkPoints = 0;
  bool _won = false;

  /// Where the canvas square sits in the widget.
  Rect _square = Rect.zero;

  TraceItem get _item => widget.set.items[_index];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _guide = [for (final s in _item.strokes) _resample(s, 2)];
    _hit = [for (final g in _guide) List.filled(g.length, false)];
    _ink.clear();
    _offGuide = 0;
    _inkPoints = 0;
    _won = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  void _speak() => Audio.instance.say(traceIntro(_item));

  static List<Offset> _resample(List<Offset> pts, double step) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final out = <Offset>[];
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d <= m.length; d += step) {
        out.add(m.getTangentForOffset(d)!.position);
      }
      out.add(m.getTangentForOffset(m.length)!.position);
    }
    return out;
  }

  Offset _toGrid(Offset local) => (local - _square.topLeft) / _square.width * 100;

  void _addPoint(Offset local) {
    if (_won) return;
    final p = _toGrid(local);
    _ink.last.add(p);
    _inkPoints++;
    var near = false;
    for (var s = 0; s < _guide.length; s++) {
      for (var i = 0; i < _guide[s].length; i++) {
        final d = (_guide[s][i] - p).distance;
        if (d < 8) _hit[s][i] = true;
        if (d < 13) near = true;
      }
    }
    if (!near) _offGuide++;
    setState(() {});
  }

  double get _progress {
    var n = 0, total = 0;
    for (final h in _hit) {
      total += h.length;
      n += h.where((b) => b).length;
    }
    return total == 0 ? 0 : n / total;
  }

  Future<void> _end() async {
    if (_won || _ink.isEmpty) return;
    // Scribbling over the whole board is not tracing.
    if (_inkPoints > 20 && _offGuide / _inkPoints > 0.35) {
      Audio.instance.say('Mình đi theo đường chấm nhé!');
      setState(_load);
      return;
    }
    if (_progress < 0.92) return;
    _won = true;
    Audio.instance.sfx('correct');
    final name = AppScope.read(context).callName;
    final last = _index == widget.set.items.length - 1;
    if (!last) {
      Audio.instance.say(_index.isEven ? 'Giỏi quá!' : 'Đúng rồi, $name!');
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() {
        _index++;
        _load();
      });
      return;
    }
    final again = await finishActivity(
      context,
      'trace_${widget.set.id}',
      icon: widget.set.icon,
      message: '$name tô hết rồi, khéo tay quá!',
    );
    if (!mounted) return;
    if (again) {
      setState(() {
        _index = 0;
        _load();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: ActivityBar(
        title: '${set.icon} ${set.title}',
        onSpeak: _speak,
        actions: [
          IconButton(
            tooltip: 'Tô lại',
            icon: const Icon(Icons.refresh_rounded, size: 28),
            color: AppColors.text,
            onPressed: () => setState(_load),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Which shape of the set: tap to jump.
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                itemCount: set.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => setState(() {
                    _index = i;
                    _load();
                  }),
                  child: Container(
                    width: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == _index ? set.color : (i < _index ? AppColors.greenLight : const Color(0xFFF7F7F7)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: i == _index ? set.color : AppColors.grey, width: 2),
                    ),
                    child: Text(
                      set.items[i].label,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: i == _index ? Colors.white : AppColors.text),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 10,
                  backgroundColor: AppColors.grey,
                  valueColor: AlwaysStoppedAnimation(set.color),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final side = min(c.maxWidth, c.maxHeight);
                    _square = Rect.fromLTWH((c.maxWidth - side) / 2, (c.maxHeight - side) / 2, side, side);
                    return GestureDetector(
                      key: const ValueKey('traceCanvas'),
                      onPanStart: (d) {
                        _ink.add([]);
                        _addPoint(d.localPosition);
                      },
                      onPanUpdate: (d) => _addPoint(d.localPosition),
                      onPanEnd: (_) => _end(),
                      child: CustomPaint(
                        size: c.biggest,
                        painter: _TracePainter(square: _square, guide: _guide, hit: _hit, ink: _ink, color: set.color, won: _won),
                      ),
                    );
                  },
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Đặt ngón tay vào chấm xanh rồi kéo theo đường chấm',
                style: TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({required this.square, required this.guide, required this.hit, required this.ink, required this.color, required this.won});
  final Rect square;
  final List<List<Offset>> guide;
  final List<List<bool>> hit;
  final List<List<Offset>> ink;
  final Color color;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(square, const Radius.circular(24)), Paint()..color = const Color(0xFFF9F9F9));
    canvas
      ..save()
      ..translate(square.left, square.top)
      ..scale(square.width / 100);

    // Wide pale road under the dots.
    final road = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = won ? AppColors.greenLight : const Color(0xFFEDEDED);
    for (final g in guide) {
      final p = Path()..addPolygon(g, false);
      canvas.drawPath(p, road);
    }
    // Dots: grey, coloured once traced.
    for (var s = 0; s < guide.length; s++) {
      for (var i = 0; i < guide[s].length; i += 2) {
        canvas.drawCircle(guide[s][i], 1.3, Paint()..color = hit[s][i] ? color : AppColors.greyDark);
      }
    }
    // Child's ink.
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.85);
    for (final stroke in ink) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 2.5, Paint()..color = pen.color);
      } else if (stroke.length > 1) {
        canvas.drawPath(Path()..addPolygon(stroke, false), pen);
      }
    }
    // Start of each stroke: numbered green dot, and an arrow showing the way.
    for (var s = 0; s < guide.length; s++) {
      final g = guide[s];
      final a = g.first;
      if (g.length > 3) {
        final dir = g[3] - g[0];
        final u = dir / dir.distance;
        final tip = a + u * 12;
        final arrow = Paint()
          ..color = AppColors.green
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(a + u * 7, tip, arrow);
        final side = Offset(-u.dy, u.dx);
        canvas
          ..drawLine(tip, tip - u * 3 + side * 2.4, arrow)
          ..drawLine(tip, tip - u * 3 - side * 2.4, arrow);
      }
      canvas.drawCircle(a, 5, Paint()..color = AppColors.green);
      final tp = TextPainter(
        text: TextSpan(
          text: '${s + 1}',
          style: const TextStyle(fontFamily: 'Nunito', fontSize: 6, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, a - Offset(tp.width / 2, tp.height / 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TracePainter old) => true;
}

/// What the buddy says for each shape to trace.
String traceIntro(TraceItem item) => 'Tô ${item.speech}. Bắt đầu từ chấm xanh nhé!';
