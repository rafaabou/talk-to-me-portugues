import 'package:flutter_test/flutter_test.dart';
import 'package:talk_to_me_portugues/models/speech_drills.dart';
import 'package:talk_to_me_portugues/services/speech_drill_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ReductionKit parses pairs and drops unusable entries', () {
    final kit = ReductionKit.fromJson({
      'reductions': [
        {
          'formal': 'Você está?',
          'casual': 'Cê tá?',
          'tags': ['você'],
          'explanation': {'pt': 'x', 'en': 'x', 'ar': 'x'},
        },
        {'formal': '', 'casual': 'só casual'},
        {'formal': 'só formal', 'casual': '  '},
      ],
    });
    expect(kit.reductions, hasLength(1));
    expect(kit.reductions.single.casual, 'Cê tá?');
    expect(kit.reductions.single.tags, ['você']);
  });

  test('the bundled connected-speech deck loads with usable content', () async {
    final kit = await SpeechDrillRepository.instance.load();
    expect(kit.reductions.length, greaterThanOrEqualTo(15));
    for (final r in kit.reductions) {
      expect(r.usable, isTrue, reason: r.formal);
      expect(r.explanation.tr('en').trim(), isNotEmpty, reason: r.formal);
      expect(r.casual.trim(), isNot(r.formal.trim()), reason: r.formal);
    }
  });

  test('FillerKit parses and the bundled fillers are complete', () async {
    final kit = FillerKit.fromJson({
      'fillers': [
        {'pt': 'né?', 'en': 'right?', 'ar': 'x', 'note': {}},
        {'pt': '  ', 'en': 'dropped'},
      ],
    });
    expect(kit.fillers, hasLength(1));

    final bundled = await SpeechDrillRepository.instance.loadFillers();
    expect(bundled.fillers.length, greaterThanOrEqualTo(8));
    for (final f in bundled.fillers) {
      expect(f.pt.trim(), isNotEmpty);
      expect(f.en.trim(), isNotEmpty);
      expect(f.note.tr('en').trim(), isNotEmpty, reason: f.pt);
    }
  });
}
