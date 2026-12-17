import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// Wording that has to match what the code does, in both languages.
void main() {
  for (final Locale locale in AppLocalizations.supportedLocales) {
    group(locale.languageCode, () {
      final AppLocalizations l10n = lookupAppLocalizations(locale);

      test('the program-import error names the columns the importer reads', () {
        // The Arabic gave translated names, which the importer refuses.
        for (final String column in <String>['program', 'day', 'exercise']) {
          expect(l10n.programImportInvalidHeader, contains(column));
        }
      });

      test('a server fault never tells the user to run SQL', () {
        expect(l10n.backupErrorNotProvisioned, isNot(contains('SQL')));
        expect(l10n.backupErrorNotProvisioned, isNot(contains('Supabase')));
      });

      test('an estimated 1RM is always called an estimate (ADR)', () {
        final String word = locale.languageCode == 'ar' ? 'تقديري' : 'Est.';
        expect(l10n.progressMetricOneRm, contains(word));
        expect(l10n.dashboardEstOneRm, contains(word));
      });

      test('backup counts agree with their number', () {
        final bool arabic = locale.languageCode == 'ar';
        expect(l10n.dataTableWorkouts(1), arabic ? 'جلسة واحدة' : '1 workout');
        expect(l10n.dataTableWorkouts(3), arabic ? '3 جلسات' : '3 workouts');
      });
    });
  }
}
