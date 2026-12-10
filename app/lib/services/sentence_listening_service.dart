import 'dart:convert';

import 'package:flutter/services.dart';

import 'playlist_audio_controller.dart';

/// One learnable sentence, tied to the lesson level it came from.
class SentencePair {
  final String level;
  final String lesson;
  final String pt;
  final String en;

  const SentencePair({
    required this.level,
    required this.lesson,
    required this.pt,
    required this.en,
  });

  factory SentencePair.fromJson(Map<String, dynamic> json) => SentencePair(
    level: json['level'] ?? '',
    lesson: json['lesson'] ?? '',
    pt: json['pt'] ?? '',
    en: json['en'] ?? '',
  );
}

List<SentencePair> sentencesForLevel(List<SentencePair> all, String? level) =>
    level == null ? all : all.where((s) => s.level == level).toList();

class SentenceListeningRepository {
  static final SentenceListeningRepository instance =
      SentenceListeningRepository._();
  SentenceListeningRepository._();

  static const String assetPath = 'assets/listening/sentences.json';

  Future<List<SentencePair>>? _inflight;

  Future<List<SentencePair>> load() => _inflight ??= _parse();

  Future<List<SentencePair>> _parse() async {
    final raw = await rootBundle.loadString(assetPath);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final rows = (data['sentences'] as List? ?? const []);
    return [
      for (final row in rows)
        SentencePair.fromJson(row as Map<String, dynamic>),
    ];
  }
}

/// Tracks one sentence contributes to the playlist: English once, Portuguese
/// [repeats] times, English again half-way (when there is one) and at the end.
int sentencePatternLength(int repeats) {
  final n = repeats.clamp(1, 10);
  return 2 + n + (n > 1 ? 1 : 0);
}

/// The listening pattern the learner asked for: English once, Portuguese
/// [repeats] times, English again at the half-way point, then English once
/// more at the end.
List<PlaylistTrack> buildSentencePlaylist(
  List<SentencePair> sentences, {
  required int repeats,
}) {
  final n = repeats.clamp(1, 10);
  final mid = (n + 1) ~/ 2;
  return [
    for (final sentence in sentences) ...[
      PlaylistTrack.en(sentence.en),
      for (var i = 1; i <= n; i++) ...[
        PlaylistTrack.pt(sentence.pt),
        if (n > 1 && i == mid && i < n) PlaylistTrack.en(sentence.en),
      ],
      PlaylistTrack.en(sentence.en),
    ],
  ];
}
