import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/features/library/domain/exercise_catalogue_ar.dart';
import 'package:ironyx/features/library/domain/exercise_catalogue_l10n.dart';

/// Mistakes found by the exercise review of 2026-12-17, kept from coming
/// back when the catalogue is rebuilt or an Arabic file is rewritten.
void main() {
  final exercises = ((jsonDecode(
    File('assets/data/exercises_seed.json').readAsStringSync(),
  ) as Map<String, dynamic>)['exercises'] as List)
      .cast<Map<String, dynamic>>();
  final bySlug = {for (final e in exercises) e['slug'] as String: e};

  List<String> english(String slug) =>
      (bySlug[slug]!['instructions'] as List).cast<String>();
  List<String> arabic(String slug) => kExerciseInstructionsAr[slug]!;

  /// Every step that matches [pattern], as "slug: step".
  List<String> stepsWith(RegExp pattern, List<String> Function(String) steps) =>
      [
        for (final slug in bySlug.keys)
          for (final step in steps(slug))
            if (pattern.hasMatch(step)) '$slug: $step',
      ];

  test('no English step keeps a mistake the review corrected', () {
    expect(
      stepsWith(
        RegExp(
          r'wrist wraps|than to come up|amount of calories|'
          r'hyperextend the lower back|stances described|staring position|'
          r'\b(\w+) \1\b',
        ),
        english,
      ),
      isEmpty,
    );
  });

  test('lifting the bar off the rack is never written as lowering it', () {
    expect(
      stepsWith(RegExp('(أنزل البار|[أو]?أنزله) عن (الحامل|الحوامل)'), arabic),
      isEmpty,
    );
  });

  test('straps for the grip are lifting straps, not wrist wraps', () {
    expect(
      stepsWith(RegExp('(أحزمة|أربطة) (الرسغ|المعصم)'), arabic),
      isEmpty,
    );
  });

  test('exercises done one side at a time say to switch sides', () {
    const slugs = [
      'one-arm-lat-pulldown',
      'kneeling-single-arm-high-pulley-row',
      'turkish-get-up',
      'kettlebell-arnold-press',
      'external-rotation-with-band',
      'kettlebell-one-legged-deadlift',
      'single-leg-glute-bridge',
      'hip-extension-with-bands',
      'platform-hamstring-slides',
      'smith-machine-pistol-squat',
      'split-squat-with-dumbbells',
      'one-arm-long-bar-row',
    ];
    for (final slug in slugs) {
      expect(english(slug).last, contains('switch '), reason: slug);
      expect(arabic(slug).last, contains('بدّل'), reason: slug);
    }
  });

  test('the corrected steps keep their safety point in both languages', () {
    // Step number, then what each language has to say in it.
    const points = <String, (int, String, String)>{
      'turkish-get-up': (2, 'sitting up', 'تجلس'),
      'hang-clean': (3, 'catch it on the front', 'استقبله على مقدمة كتفيك'),
      'power-clean': (5, 'hold it until you catch', 'احبس النفَس حتى تستقبل'),
      'cable-crunch': (3, 'without arching', 'دون أن تقوّس'),
      'suspended-row': (2, 'shoulder blades together', 'اضمم لوحَي الكتفين'),
      'seated-barbell-wrist-curl': (1, 'palms facing up', 'الكفّان للأعلى'),
      'single-leg-dumbbell-calf-raise': (1, "can't roll", 'لا يتدحرج'),
      'chair-squat': (1, 'Smith machine', 'جهاز سميث'),
      'parallel-bar-dip': (4, "don't go as deep", 'فقلّل عمق النزول'),
      'barbell-guillotine-bench-press': (1, 'spotter', 'مراقب'),
      'box-jump': (3, 'Step down one foot', 'انزل بقدم بعد الأخرى'),
    };
    points.forEach((slug, point) {
      final (step, en, ar) = point;
      expect(english(slug)[step - 1], contains(en), reason: slug);
      expect(arabic(slug)[step - 1], contains(ar), reason: slug);
    });
  });

  test('the calf raise never asks for a dumbbell that rolls', () {
    const slug = 'single-leg-dumbbell-calf-raise';
    final en = english(slug).join(' ').replaceFirst("can't roll", '');
    final ar = arabic(slug).join(' ').replaceFirst('لا يتدحرج', '');
    expect(en, isNot(contains('roll')));
    expect(ar, isNot(matches(RegExp('دحرج'))));
  });

  test('breathing goes in on the way down and out on the way up', () {
    const steps = <String, (int, int)>{
      'decline-dumbbell-bench-press': (4, 5),
      'dumbbell-romanian-deadlift': (3, 4),
      'back-extension': (4, 5),
      'reverse-crunch': (4, 3),
      'russian-twist': (4, 3),
    };
    final breatheIn = RegExp(r'inhal|breath(e|ing) in', caseSensitive: false);
    final breatheOut = RegExp(r'exhal|breath(e|ing) out', caseSensitive: false);
    steps.forEach((slug, pair) {
      final lowering = english(slug)[pair.$1 - 1];
      final lifting = english(slug)[pair.$2 - 1];
      expect(lowering, breathes(breatheIn, breatheOut), reason: slug);
      expect(lifting, breathes(breatheOut, breatheIn), reason: slug);
    });
  });

  test('no two exercises share an Arabic name', () {
    final seen = <String, String>{};
    kExerciseNamesAr.forEach((slug, name) {
      expect(seen[name], isNull, reason: '$slug and ${seen[name]}: $name');
      seen[name] = slug;
    });
  });

  test('the bodyweight flag and the bodyweight equipment agree', () {
    for (final exercise in exercises) {
      final equipment = (exercise['equipment'] as List)
          .map((e) => (e as Map<String, dynamic>)['equipmentId']);
      expect(
        exercise['isBodyweight'],
        equipment.contains('bodyweight'),
        reason: exercise['slug'] as String,
      );
    }
  });
}

/// Has [wanted] and not [unwanted].
Matcher breathes(RegExp wanted, RegExp unwanted) =>
    allOf(matches(wanted), isNot(matches(unwanted)));
