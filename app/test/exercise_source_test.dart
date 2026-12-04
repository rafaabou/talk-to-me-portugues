import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/services/audio_service.dart';
import 'package:talk_to_me_portugues/services/exercise_source.dart';

void main() {
  test('reads the quoted English source of a prompt', () {
    expect(
      exerciseEnglishSource('Traduza para o português: "I like music."'),
      'I like music.',
    );
    expect(
      exerciseEnglishSource('Escreva em português: “The movie was good.”'),
      'The movie was good.',
    );
    expect(exerciseEnglishSource("Traduza: 'to sleep'"), 'to sleep');
  });

  test('ignores blanks and prompts without a quoted source', () {
    expect(exerciseEnglishSource('Complete: "Eu quero ___ com você."'), isNull);
    expect(exerciseEnglishSource('Reordene as palavras'), isNull);
  });

  test('every translation source has a bundled English clip', () {
    final dir = Directory('assets/course/levels');
    final files =
        dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList();
    expect(files, isNotEmpty);

    final missing = <String>[];
    var checked = 0;
    for (final file in files) {
      final lesson =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      for (final raw in (lesson['exercises'] as List? ?? const [])) {
        final exercise = raw as Map<String, dynamic>;
        final type = exercise['type'];
        if (type != 'translation' && type != 'writing') continue;
        final prompt = exercise['prompt'];
        if (prompt is! Map<String, dynamic>) continue;
        final source = exerciseEnglishSource(prompt['pt'] as String? ?? '');
        if (source == null) continue;
        checked++;
        final key = AudioService.audioKey(source, 'en');
        if (!File('assets/audio/$key').existsSync()) missing.add(source);
      }
    }

    expect(checked, greaterThan(100));
    expect(missing, isEmpty);
  });
}
