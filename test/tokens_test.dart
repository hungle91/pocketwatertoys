import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('colours, font sizes and durations are written only in tokens.dart', () {
    final raw = RegExp(
      r'0x[0-9a-fA-F]{8}\b|\bColor\.from|\bColors\.|\bfontSize:|\bDuration\(',
    );
    final found = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.endsWith('theme/tokens.dart'))
          for (final (i, line) in f.readAsLinesSync().indexed)
            if (raw.hasMatch(line)) '${f.path}:${i + 1}: ${line.trim()}',
    ];
    expect(found, isEmpty);
  });
}
