import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final shortcuts =
      File('android/app/src/main/res/xml/shortcuts.xml').readAsStringSync();

  test('launcher shortcuts cover flashcards, sprint and culture', () {
    expect(shortcuts, contains('OPEN_FLASHCARDS'));
    expect(shortcuts, contains('OPEN_SPEED_ROUND'));
    expect(shortcuts, contains('OPEN_CULTURE'));
  });

  test('shortcut metadata declares the app shortcuts resource', () {
    expect(manifest, contains('android.app.shortcuts'));
    expect(manifest, contains('@xml/shortcuts'));
  });

  test('the offline invariant holds around the shortcut additions', () {
    final permissionLines =
        manifest
            .split('\n')
            .where((line) => line.contains('uses-permission'))
            .toList();
    final networkLine = permissionLines.firstWhere(
      (line) =>
          line.contains('INTERNET') || line.contains('ACCESS_NETWORK_STATE'),
    );
    expect(networkLine, contains('tools:node="remove"'));
    expect(
      manifest,
      isNot(contains('android.permission.INTERNET tools:node="true"')),
    );
  });
}
