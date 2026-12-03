import 'dart:math';
import 'content_index.dart';

/// One noun-gender question: is [pt] masculine or feminine?
class GenderPrompt {
  final String pt;
  final String meaning;
  final bool feminine;

  const GenderPrompt({
    required this.pt,
    required this.meaning,
    required this.feminine,
  });

  String get answer => feminine ? 'feminine' : 'masculine';
}

/// Derives gender questions from the article already stored in the vocabulary
/// ("o livro" → masculine, "a casa" → feminine). Pure and offline: no new
/// content is invented, the article is the ground truth.
List<GenderPrompt> buildGenderPrompts(
  List<IndexVocab> vocab, {
  required String lang,
  int count = 10,
  Random? random,
}) {
  final rng = random ?? Random();
  final pool = <GenderPrompt>[];
  final seen = <String>{};
  for (final v in vocab) {
    final pt = v.text.pt.trim();
    final lower = pt.toLowerCase();
    final feminine = lower.startsWith('a ');
    final masculine = lower.startsWith('o ');
    if (!feminine && !masculine) continue;
    final noun = pt.substring(2).trim();
    if (noun.isEmpty || noun.length > 30) continue;
    if (!seen.add(lower)) continue;
    pool.add(
      GenderPrompt(
        pt: noun,
        meaning: v.text.tr(lang).trim(),
        feminine: feminine,
      ),
    );
  }
  pool.shuffle(rng);
  // Balance the drill so it is not guessable by always answering one gender.
  final fem = pool.where((p) => p.feminine).take(count ~/ 2).toList();
  final masc = pool.where((p) => !p.feminine).take(count ~/ 2).toList();
  final picked = [...fem, ...masc]..shuffle(rng);
  return picked;
}
