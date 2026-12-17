/// Arabic display names for the seeded built-in programs and their days.
///
/// Kept out of the ARB files for the same reason as
/// `exercise_catalogue_ar.dart`: these are catalogue *data*, keyed by the
/// stable ids `ProgramSeeder` mints, not UI chrome — they change when the
/// seed changes rather than when the copy does.
///
/// Only the three built-in programs are here. A translation stands in for
/// the seeded English text alone ([kSeededProgramNames],
/// [kSeededProgramDayNames]), so a name the user typed is shown as typed,
/// also on a built-in program they have renamed.
library;

/// Program display name by `ProgramsTable.id`.
const Map<String, String> kProgramNamesAr = <String, String>{
  'builtin_full_body': 'الجسم بالكامل',
  'builtin_upper_lower': 'علوي / سفلي',
  'builtin_ppl': 'دفع / سحب / أرجل',
};

/// Day display name by `ProgramDay.templateId`.
const Map<String, String> kProgramDayNamesAr = <String, String>{
  'builtin_fb_a': 'التمرين أ',
  'builtin_fb_b': 'التمرين ب',
  'builtin_fb_c': 'التمرين ج',
  'builtin_ul_upper_a': 'علوي أ',
  'builtin_ul_lower_a': 'سفلي أ',
  'builtin_ul_upper_b': 'علوي ب',
  'builtin_ul_lower_b': 'سفلي ب',
  'builtin_ppl_push': 'يوم الدفع',
  'builtin_ppl_pull': 'يوم السحب',
  'builtin_ppl_legs': 'يوم الأرجل',
};

/// The English names the seeder stores, by the same keys.
const Map<String, String> kSeededProgramNames = <String, String>{
  'builtin_full_body': 'Full Body',
  'builtin_upper_lower': 'Upper / Lower',
  'builtin_ppl': 'Push / Pull / Legs',
};

/// The English day names the seeder stores, by `ProgramDay.templateId`. No
/// two are the same, which is what lets an edited built-in, whose days get
/// new template ids, still find its translations by name.
const Map<String, String> kSeededProgramDayNames = <String, String>{
  'builtin_fb_a': 'Workout A',
  'builtin_fb_b': 'Workout B',
  'builtin_fb_c': 'Workout C',
  'builtin_ul_upper_a': 'Upper A',
  'builtin_ul_lower_a': 'Lower A',
  'builtin_ul_upper_b': 'Upper B',
  'builtin_ul_lower_b': 'Lower B',
  'builtin_ppl_push': 'Push Day',
  'builtin_ppl_pull': 'Pull Day',
  'builtin_ppl_legs': 'Leg Day',
};
