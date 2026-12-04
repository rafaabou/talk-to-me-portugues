/// The English phrase that a translation or writing exercise asks the learner
/// to translate, e.g. `Traduza para o português: "I like music."` yields
/// `I like music.`.
///
/// The prompt text differs per interface language, so the phrase is always
/// read from the Portuguese prompt, where the course keeps the quoted source.
library;

final RegExp _doubleQuoted = RegExp('"([^"\\n]{2,120})"|“([^”\\n]{2,120})”');
final RegExp _singleQuoted = RegExp("'([^'\\n]{2,120})'|‘([^’\\n]{2,120})’");

String? exerciseEnglishSource(String prompt) {
  final match =
      _doubleQuoted.firstMatch(prompt) ?? _singleQuoted.firstMatch(prompt);
  if (match == null) return null;
  final text = (match.group(1) ?? match.group(2) ?? '').trim();
  // A blank marks a Portuguese template ("Eu quero ___ com você."), not an
  // English sentence to translate.
  if (text.contains('___')) return null;
  if (!RegExp('[A-Za-z]').hasMatch(text)) return null;
  return text;
}
