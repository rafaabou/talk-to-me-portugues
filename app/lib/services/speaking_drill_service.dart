import 'dart:math';
import 'content_index.dart';

/// One shadowing prompt: repeat [pt] aloud and get a pronunciation score.
class ShadowPrompt {
  final String pt;
  final String meaning;

  const ShadowPrompt({required this.pt, required this.meaning});
}

/// Picks short dialogue lines that make good repeat-aloud material.
///
/// Pure so the drill is testable without the mic or widgets. Very long lines
/// are skipped: shadowing works best in one breath.
List<ShadowPrompt> buildShadowingPrompts(
  List<IndexDialogue> dialogue, {
  required String lang,
  int count = 12,
  Random? random,
}) {
  final rng = random ?? Random();
  final pool =
      dialogue.where((d) {
          final pt = d.text.pt.trim();
          return pt.isNotEmpty && pt.length <= 60 && pt.split(' ').length >= 2;
        }).toList()
        ..shuffle(rng);
  final prompts = <ShadowPrompt>[];
  final seen = <String>{};
  for (final d in pool) {
    final pt = d.text.pt.trim();
    if (!seen.add(pt)) continue;
    prompts.add(ShadowPrompt(pt: pt, meaning: d.text.tr(lang).trim()));
    if (prompts.length >= count) break;
  }
  return prompts;
}

/// How many speaking seconds an attempt is worth.
///
/// Wall-clock duration is capped so an idle mic left open does not inflate the
/// daily goal, and floored so a quick correct line still counts.
int speakingSecondsFor(Duration elapsed) => elapsed.inSeconds.clamp(1, 60);
