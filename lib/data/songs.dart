import 'dart:convert';

import 'package:flutter/services.dart';

/// Songs for the stage (assets/songs/songs.json, sung by tool/gen_songs.py).
/// The audio starts with one bar of count-in, then every note in order: the
/// same timing is worked out here so the karaoke words follow the singing.
class Song {
  Song({required this.id, required this.title, required this.credit, required this.icon, required this.lines, required this.total});

  final String id;
  final String title;
  final String credit;
  final String icon;
  final List<List<SongWord>> lines;

  /// Length of the whole song, ending bar included.
  final Duration total;

  String get asset => 'songs/$id.mp3';

  static Song parse(Map<String, dynamic> j) {
    final beat = 60 / (j['bpm'] as num);
    final bar = (j['bar'] as num).toDouble();
    var pos = bar;
    final lines = <List<SongWord>>[];
    for (final l in (j['lines'] as List).cast<String>()) {
      final words = <SongWord>[];
      for (final tok in l.split(' ').where((t) => t.isNotEmpty)) {
        final parts = tok.split(':');
        final beats = double.parse(parts.last);
        if (parts.first != '~') {
          words.add(SongWord(parts.sublist(0, parts.length - 2).join(':'), pos * beat, (pos + beats) * beat));
        }
        pos += beats;
      }
      lines.add(words);
    }
    return Song(
      id: j['id'] as String,
      title: j['title'] as String,
      credit: j['credit'] as String? ?? '',
      icon: j['icon'] as String? ?? '🎵',
      lines: lines,
      total: Duration(milliseconds: ((pos + bar) * beat * 1000).round()),
    );
  }

  static List<Song> parseAll(String json) =>
      [for (final s in (jsonDecode(json)['songs'] as List)) Song.parse(s as Map<String, dynamic>)];

  static List<Song>? _cache;
  static Future<List<Song>> load() async => _cache ??= parseAll(await rootBundle.loadString('assets/songs/songs.json'));

  /// Where the song is at [sec] seconds: the line shown and the word sung
  /// (-1 between words).
  ({int line, int word, bool singing}) at(double sec) {
    var line = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].isNotEmpty && sec >= lines[i].first.start - 0.4) line = i;
    }
    final ws = lines[line];
    var word = -1;
    var singing = false;
    for (var i = 0; i < ws.length; i++) {
      if (sec >= ws[i].start) word = i;
      if (sec >= ws[i].start && sec < ws[i].end - 0.05) singing = true;
    }
    return (line: line, word: word, singing: singing);
  }
}

class SongWord {
  const SongWord(this.text, this.start, this.end);
  final String text;

  /// Seconds from the start of the audio.
  final double start;
  final double end;
}
