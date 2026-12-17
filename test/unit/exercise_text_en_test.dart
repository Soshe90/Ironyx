import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the English exercise steps.
///
/// They come from free-exercise-db and are edited on the way into the seed
/// by `scripts/exercise_text_en.py`. Rebuilding the seed without those edits
/// would bring the old text back without anything else failing.
void main() {
  late Map<String, List<String>> steps;

  setUpAll(() {
    final Map<String, dynamic> seed = jsonDecode(
      File('assets/data/exercises_seed.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    steps = <String, List<String>>{
      for (final dynamic raw in seed['exercises'] as List<dynamic>)
        (raw as Map<String, dynamic>)['slug'] as String:
            (raw['instructions'] as List<dynamic>).cast<String>(),
    };
  });

  /// Every step matching [pattern], as "slug: step".
  List<String> matching(RegExp pattern) => <String>[
        for (final MapEntry<String, List<String>> e in steps.entries)
          for (final String step in e.value)
            if (pattern.hasMatch(step)) '${e.key}: $step',
      ];

  test('every exercise has steps, and none is blank', () {
    for (final MapEntry<String, List<String>> e in steps.entries) {
      expect(e.value, isNotEmpty, reason: e.key);
      expect(e.value.where((s) => s.trim().isEmpty), isEmpty, reason: e.key);
    }
  });

  test('no stock closer or announced starting position', () {
    expect(
      matching(
        RegExp(
          '(recommended|prescribed|desired|specified) (amount|number) of',
          caseSensitive: false,
        ),
      ),
      isEmpty,
    );
    expect(
      matching(RegExp('This (will be|is) (your|the) starting position')),
      isEmpty,
    );
  });

  test('no leftovers from the source', () {
    expect(matching(RegExp('<|>|as your breathe|arms length')), isEmpty);
    expect(matching(RegExp(r'stances? section|chapter')), isEmpty);
    expect(matching(RegExp(r'\s[.,]|\.\.|\s\d$')), isEmpty);
    // Each step ends like a sentence.
    expect(matching(RegExp(r'''[^.!?)"]$''')), isEmpty);
  });

  test('the knees may pass the toes (owner, 2026-11-30)', () {
    expect(
      matching(
        RegExp(
          '(not (allow|let) your knees?|performed incorrectly)',
          caseSensitive: false,
        ),
      ),
      isEmpty,
    );
    expect(
      steps['back-squat']!.join(' '),
      contains('fine if they travel slightly past your toes'),
    );
  });
}
