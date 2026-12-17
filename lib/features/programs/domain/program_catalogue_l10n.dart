import 'package:flutter/widgets.dart';

import '../../../core/database/daos/program_dao.dart';
import '../../../core/database/tables/programs.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/services/program_seeder.dart'
    show builtInProgramDescription;
import '../../library/domain/exercise_catalogue_ar.dart';
import 'program_catalogue_ar.dart';

/// Localized display copy for a program row.
///
/// Mirrors `ExerciseL10n` in `exercise_catalogue_l10n.dart`: translate at
/// the point of display, never the stored row, so a re-seed can't clobber
/// a translation and a user's own program keeps the words they typed.
extension ProgramL10n on Program {
  String displayName(BuildContext context) => shownName(context.l10n);

  /// The name in the app's language while it is the seeded one; a name the
  /// user typed, as typed.
  ///
  /// It was looked up by id alone, so a built-in program renamed in Arabic
  /// went on showing its old name.
  String shownName(AppLocalizations l10n) =>
      _isArabic(l10n) && name == kSeededProgramNames[id]
          ? kProgramNamesAr[id] ?? name
          : name;

  String? localizedDescription(BuildContext context, int dayCount) =>
      shownDescription(context.l10n, dayCount);

  /// The seeded description ("Full body · 3 days/week") composed again from
  /// [splitType] and [dayCount] through the ARB: the DB only holds the
  /// English one, with the days it was seeded with.
  ///
  /// Anything else is the user's own text and is returned as it is, also on
  /// a built-in program they have edited.
  String? shownDescription(AppLocalizations l10n, int dayCount) {
    final String? splitLabel = switch (splitType) {
      'fullBody' => l10n.programSplitFullBody,
      'upperLower' => l10n.programSplitUpperLower,
      'ppl' => l10n.programSplitPpl,
      _ => null,
    };
    final bool isSeeded = <int>[for (int n = 1; n <= 7; n++) n].any(
      (int n) => description == builtInProgramDescription(splitType ?? '', n),
    );
    if (splitLabel == null || !isSeeded) return description;
    return '$splitLabel · ${l10n.programWeeklyFrequency(dayCount)}';
  }
}

/// Localized display copy for one day within a program.
extension ProgramDayL10n on ProgramDay {
  String displayDayName(BuildContext context) => shownDayName(context.l10n);

  /// As [ProgramL10n.shownName], for a day of a built-in program. Found by
  /// name, since saving an edit gives every day a new [templateId]: all its
  /// days turned English after changing one set.
  String shownDayName(AppLocalizations l10n) {
    if (!_isArabic(l10n) || !kProgramNamesAr.containsKey(programId)) {
      return dayName;
    }
    for (final MapEntry<String, String> seeded
        in kSeededProgramDayNames.entries) {
      if (seeded.value == dayName) return kProgramDayNamesAr[seeded.key]!;
    }
    return dayName;
  }
}

bool _isArabic(AppLocalizations l10n) => l10n.localeName == 'ar';

/// Localized display copy for one exercise row within a program day.
///
/// Reuses the exercise catalogue's own translation table — a program's
/// exercises are catalogue exercises, the same ones the library page shows,
/// so they carry the same Arabic names rather than a program-specific copy.
extension ProgramDayExerciseL10n on ProgramDayExercise {
  String displayName(BuildContext context) =>
      _lookup(context, kExerciseNamesAr, exerciseSlug) ?? exerciseName;
}

/// The Arabic name for [key], or null in any other language.
String? _lookup(BuildContext context, Map<String, String> table, String key) {
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return null;
  }
  return table[key];
}
