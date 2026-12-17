import 'package:intl/intl.dart';

import '../l10n/l10n_extension.dart';

/// Weight unit for display only.
///
/// ADR-1: storage is always kilograms. Conversion happens here and nowhere
/// else. A pound value must never reach the database.
enum WeightUnit {
  kg('kg', 1),
  lb('lb', 2.2046226218);

  const WeightUnit(this.label, this.perKilogram);

  final String label;
  final double perKilogram;
}

abstract final class UnitFormatters {
  static final NumberFormat _weight = NumberFormat('#,##0.##');
  static final NumberFormat _volume = NumberFormat('#,##0');
  static final NumberFormat _plain = NumberFormat('0.##');
  static final NumberFormat _rate = NumberFormat('#,##0.0');
  static final NumberFormat _oneDecimal = NumberFormat('#,##0.0');
  static final NumberFormat _ratio = NumberFormat('0.00');
  static final NumberFormat _bodyWeight = NumberFormat('#,##0.#');

  /// Editable representation of a number: no grouping separators, so the
  /// result can be parsed straight back out of a text field. `_weight`'s
  /// thousands separator would not survive a `double.tryParse` round trip.
  static String plain(double value) => _plain.format(value);

  /// A unitless figure to one decimal: an effort score, sessions a week,
  /// a body-fat percentage, a BMI.
  ///
  /// These were `toStringAsFixed(1)` at each call site. Formatting them
  /// here gives every number on a screen one source, so a later change
  /// (local digits, a decimal comma) is made once.
  static String oneDecimal(double value) => _oneDecimal.format(value);

  /// A ratio to two decimals, such as push:pull or a lift per body weight.
  static String ratio(double value) => _ratio.format(value);

  /// A body weight, to at most one decimal in the display unit.
  ///
  /// [weight] keeps two decimals, which is right for a bar loaded to the
  /// gram but not for a scale reading: 94 kg converted read "207.23 lb", a
  /// precision no bathroom scale has (seen on the phone). One decimal is
  /// what scales show, in either unit.
  static String bodyWeight(
    double kg,
    WeightUnit unit,
    AppLocalizations l10n, {
    bool withUnit = true,
  }) {
    final String n = _bodyWeight.format(fromKg(kg, unit));
    return withUnit ? _measure(n, unit, l10n) : n;
  }

  /// Converts from stored kilograms into the display unit.
  static double fromKg(double kg, WeightUnit unit) => kg * unit.perKilogram;

  /// Converts a user-entered value back into kilograms for storage.
  static double toKg(double value, WeightUnit unit) => value / unit.perKilogram;

  static String weight(
    double kg,
    WeightUnit unit,
    AppLocalizations l10n, {
    bool withUnit = true,
  }) {
    final String n = _weight.format(fromKg(kg, unit));
    return withUnit ? _measure(n, unit, l10n) : n;
  }

  /// A derived, approximate weight — an estimated 1RM above all.
  ///
  /// Rounded to whole units on purpose: Epley is a rough model, so
  /// rendering "138.83 kg" claims a precision the number does not have.
  static String estimate(
    double kg,
    WeightUnit unit,
    AppLocalizations l10n, {
    bool withUnit = true,
  }) {
    final String n = _volume.format(fromKg(kg, unit));
    return withUnit ? _measure(n, unit, l10n) : n;
  }

  /// A rate of change in weight, e.g. an estimated 1RM's monthly trend.
  ///
  /// One decimal: a fitted slope is an estimate of an estimate, so
  /// "11.84 kg" overstates it, while whole units would flatten a real
  /// +0.4 kg/month into "0 kg".
  ///
  /// [signed] writes a "+" before a rise. It goes inside the left-to-right
  /// isolate, as the minus does: added outside, it landed at the far end in
  /// Arabic, "5.5 kg+".
  static String weightRate(
    double kg,
    WeightUnit unit,
    AppLocalizations l10n, {
    bool signed = false,
  }) {
    final String n = _rate.format(fromKg(kg, unit));
    return _measure(signed && kg > 0 ? '+$n' : n, unit, l10n);
  }

  static String volume(
    double kg,
    WeightUnit unit,
    AppLocalizations l10n, {
    bool withUnit = true,
  }) {
    final String n = _volume.format(fromKg(kg, unit));
    return withUnit ? _measure(n, unit, l10n) : n;
  }

  /// One logged set, "60 kg × 8", held together as a single unit.
  ///
  /// The spaces are non-breaking so a wrapped line never strands "× 8" from
  /// its weight, and in a right-to-left locale the whole expression is one
  /// left-to-right isolate — otherwise the bidi algorithm reorders the
  /// numbers around the Latin unit and "60 kg × 8" renders as "60 8 × kg".
  static String setLine(
    double kg,
    int reps,
    WeightUnit unit,
    AppLocalizations l10n,
  ) {
    const String nbsp = '\u00A0';
    final String line =
        '${_weight.format(fromKg(kg, unit))}$nbsp${unit.label}$nbsp×$nbsp$reps';
    return _isolateForRtl(line, l10n);
  }

  /// What one set held: "60 kg × 8", "8 reps" without a weight, "01:00" for
  /// a timed set, "10 kg × 01:00" for a weighted one, "—" for an empty set.
  ///
  /// [setLine] alone wrote a plank as "0 kg × 0" and a pull-up as
  /// "0 kg × 8". No spaces that could break, as there.
  static String setWork({
    required double kg,
    required int reps,
    required int? durationSeconds,
    required WeightUnit unit,
    required AppLocalizations l10n,
  }) {
    const String nbsp = '\u00A0';
    if (reps == 0 && (durationSeconds ?? 0) > 0) {
      final String time = duration(Duration(seconds: durationSeconds!));
      return kg == 0
          ? time
          : _isolateForRtl(
              '${_weight.format(fromKg(kg, unit))}$nbsp${unit.label}'
              '$nbsp×$nbsp$time',
              l10n,
            );
    }
    if (kg != 0) return setLine(kg, reps, unit, l10n);
    return reps == 0 ? '—' : l10n.setRepsOnly(reps).replaceAll(' ', nbsp);
  }

  /// "60 kg". Units stay Latin in every locale (see `unitCentimetres` in
  /// the ARB files), so inside right-to-left text the value is wrapped in a
  /// left-to-right isolate: without it, Arabic renders "0 kg" as "kg 0".
  /// Left-to-right locales get the plain string, byte for byte.
  static String _measure(String n, WeightUnit unit, AppLocalizations l10n) =>
      // No break between the two in Arabic: "kg" could be left alone on the
      // next line, where right to left it no longer reads as the unit.
      Bidi.isRtlLanguage(l10n.localeName)
          ? _isolateForRtl('$n\u00A0${unit.label}', l10n)
          : '$n ${unit.label}';

  static String _isolateForRtl(String text, AppLocalizations l10n) =>
      Bidi.isRtlLanguage(l10n.localeName) ? '\u2066$text\u2069' : text;

  /// A number, a dash, a number ("1–5", "0.75 – 1.33"), or a number and a
  /// plus ("13+").
  static final RegExp _numericRange = RegExp(
    r'\d[\d.,]*\s*[–−-]\s*\d[\d.,]*|\d[\d.,]*\+',
  );

  /// [text] with every numeric range in it held left to right.
  ///
  /// Arabic runs right to left, and a bare "0.75–1.33" inside it is laid
  /// out with the first number on the right: to the eye it is "1.33–0.75",
  /// and "1–5 reps" is "5–1" (seen on the phone, 2026-11-30). A range is
  /// read low to high, left to right, in Arabic as well, like the charts
  /// and [setLine], so each one is wrapped in a left-to-right isolate.
  ///
  /// Done here, where the string is shown, and not in the ARB file: the
  /// generated Dart would hold the isolates as raw, invisible characters,
  /// which the analyzer refuses in source. Left-to-right locales get
  /// [text] back unchanged, as does text with no range in it. A range that
  /// is already inside an isolate is left alone.
  static String ltrRanges(String text, AppLocalizations l10n) {
    if (!Bidi.isRtlLanguage(l10n.localeName)) return text;
    return text.replaceAllMapped(_numericRange, (Match m) {
      final bool wrapped = m.start > 0 &&
          text[m.start - 1] == '\u2066' &&
          m.end < text.length &&
          text[m.end] == '\u2069';
      return wrapped ? m[0]! : '\u2066${m[0]}\u2069';
    });
  }

  /// `1:05:03` or `05:03`. Used by the timer and session durations.
  static String duration(Duration d) {
    final int hours = d.inHours;
    final String mm = (d.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  /// Formats a live countdown by rounding up to the next whole second.
  ///
  /// A wall-clock timer can have 3.9 seconds remaining between ticks. Using
  /// [duration] would display `00:03` even though the user still has almost
  /// four seconds; rounding up keeps the countdown and its cue at 3, 2, 1.
  static String durationRoundedUp(Duration d) {
    final int seconds = d.isNegative ? 0 : (d.inMilliseconds + 999) ~/ 1000;
    return duration(Duration(seconds: seconds));
  }

  /// Whole seconds remaining in a live countdown, rounded up at sub-second
  /// boundaries. Negative durations are already complete.
  static int secondsRoundedUp(Duration d) =>
      d.isNegative ? 0 : (d.inMilliseconds + 999) ~/ 1000;

  /// Compact duration for summaries: `48m`, `1h 12m` (Arabic `48 د`,
  /// `1 س 12 د`). The abbreviations come from the ARB files; Latin `m`/`h`
  /// inside Arabic text read as untranslated, unlike the kg/lb units, which
  /// are deliberately Latin everywhere.
  static String durationShort(Duration d, AppLocalizations l10n) {
    final int hours = d.inHours;
    final int minutes = d.inMinutes % 60;
    if (hours == 0) {
      return l10n.durationShortMinutes(d.inMinutes);
    }
    return minutes == 0
        ? l10n.durationShortHours(hours)
        : l10n.durationShortHoursMinutes(hours, minutes);
  }
}
