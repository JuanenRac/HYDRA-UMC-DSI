// A field that hides what is typed has an eye to show it and hide it again, and the two labels of the eye are worded in the eight languages.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every hidden field has its eye', () {
    final bare = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!RegExp(r'obscureText:\s*(?!false)').hasMatch(lines[i])) continue;
        final window = lines.sublist(i, i + 12 > lines.length ? lines.length : i + 12).join('\n');
        if (!window.contains('Icons.visibility')) bare.add('${file.path}:${i + 1}');
      }
    }
    expect(bare, isEmpty, reason: 'a hidden field without an eye');
  });

  test('the labels of the eye exist in the eight languages', () {
    final english = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    for (final lang in ['de', 'es', 'fr', 'it', 'ja', 'pt', 'zh']) {
      final table = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;
      for (final key in ['loginShowPassword', 'loginHidePassword']) {
        expect(table[key], isNotNull, reason: '$lang lacks $key');
        expect(table[key], isNot(english[key]), reason: '$lang leaves $key in English');
      }
    }
  });
}
