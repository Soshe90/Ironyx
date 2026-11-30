import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/formatters/unit_formatters.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// A numeric range inside Arabic text reads low to high, left to right.
///
/// On its own "0.75–1.33" in a right-to-left line is laid out with the
/// first number on the right: to the eye it is "1.33–0.75", and "1–5 reps"
/// is "5–1" (seen on the phone, 2026-11-30). `UnitFormatters.ltrRanges`
/// wraps each range in a left-to-right isolate, U+2066 ... U+2069.
void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
  const String start = '\u2066';
  const String end = '\u2069';

  String arabic(String text) => UnitFormatters.ltrRanges(text, ar);

  test('a range in Arabic text is held left to right', () {
    expect(arabic('1–5 تكرارات'), '${start}1–5$end تكرارات');
    expect(
      arabic('النطاق المرجعي: 0.75–1.33'),
      'النطاق المرجعي: ${start}0.75–1.33$end',
    );
  });

  test('spaces around the dash stay inside the isolate', () {
    expect(arabic('0.75 – 1.33'), '${start}0.75 – 1.33$end');
  });

  test('every range in a sentence is wrapped, each on its own', () {
    expect(
      arabic('الدفع 0.75 – 1.33، العلوي 1.00 – 2.00'),
      'الدفع ${start}0.75 – 1.33$end، العلوي ${start}1.00 – 2.00$end',
    );
  });

  test('a hyphen and a minus sign count as the dash', () {
    expect(arabic('6-12'), '${start}6-12$end');
    expect(arabic('6−12'), '${start}6−12$end');
  });

  test('"13+" is held together too', () {
    expect(arabic('13+ تحمّل'), '${start}13+$end تحمّل');
  });

  test('text without a range comes back unchanged', () {
    for (final String text in <String>[
      '',
      '13 تكرارًا فأكثر',
      'ما فوق 1.33 يميل إلى الدفع',
      'Wi-Fi',
      'الدفع / السحب',
    ]) {
      expect(arabic(text), text);
    }
  });

  test('a range already inside an isolate is not wrapped twice', () {
    const String wrapped = '${start}1–5$end تكرارات';
    expect(arabic(wrapped), wrapped);
    expect(arabic(arabic('1–5 تكرارات')), wrapped);
  });

  test('English is returned byte for byte', () {
    for (final String text in <String>['1–5 reps', '0.75 – 1.33', '13+']) {
      expect(UnitFormatters.ltrRanges(text, en), text);
    }
  });

  group('the Arabic strings that hold a range', () {
    // As the app shows them: through ltrRanges. A new string with a range
    // has to be shown the same way; this lists the ones that are.
    final Map<String, String> shown = <String, String>{
      'draftRpeField': arabic(ar.draftRpeField),
      'progressReferenceBand': arabic(ar.progressReferenceBand('0.75', '1.33')),
      'progressRepRangeOneToFive': arabic(ar.progressRepRangeOneToFive),
      'progressRepRangeSixToTwelve': arabic(ar.progressRepRangeSixToTwelve),
      'explainerRepRangeFormula': arabic(ar.explainerRepRangeFormula),
      'explainerBalanceExample': arabic(ar.explainerBalanceExample),
    };

    // A number, a dash, a number, with nothing in between but spaces.
    final RegExp range = RegExp(r'\d\s*[–−-]\s*\d');

    /// [text] without what is inside a left-to-right isolate.
    String outside(String text) =>
        text.replaceAll(RegExp('$start[^$end]*$end'), '');

    for (final MapEntry<String, String> entry in shown.entries) {
      test('${entry.key} has a range, and none left bare', () {
        expect(range.hasMatch(entry.value), isTrue);
        expect(range.hasMatch(outside(entry.value)), isFalse);
        expect(
          start.allMatches(entry.value).length,
          end.allMatches(entry.value).length,
        );
      });
    }
  });
}
