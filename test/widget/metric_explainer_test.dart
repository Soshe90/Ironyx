import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/widgets/metric_explainer.dart';
import 'package:ironyx/core/widgets/section_header.dart';
import 'package:ironyx/l10n/app_localizations.dart';

import '../helpers/pump_app.dart';

const MetricExplainer _explainer = MetricExplainer(
  title: 'Estimated 1RM',
  summary: 'The heaviest weight you could lift once.',
  formula: '1RM = weight × (1 + reps ÷ 30)',
  example: '80 kg × 8 reps → 101 kg',
  points: <String>['Only sets of 1–12 reps are used.'],
  caveat: 'An estimate, not a target.',
);

/// Mirrors the shape of the shipped Arabic string: Latin `1RM`, an `=`, then
/// Arabic words interleaved with neutral operators. That mix is what the bidi
/// algorithm reorders if the formula is rendered as one paragraph.
const MetricExplainer _arabicExplainer = MetricExplainer(
  title: 'الحد الأقصى',
  summary: 'أثقل وزن يمكنك رفعه مرة واحدة.',
  formula: '1RM = الوزن × (1 + التكرارات ÷ 30)',
  example: '80 kg × 8 تكرارات ← 101 kg',
);

void main() {
  group('MetricExplainer', () {
    testWidgets('SectionHeader shows no info button without an explainer',
        (tester) async {
      await pumpWidgetUnderTest(tester, const SectionHeader(title: 'Volume'));

      expect(find.byType(MetricInfoButton), findsNothing);
    });

    testWidgets('tapping the info button opens the sheet', (tester) async {
      await pumpWidgetUnderTest(
        tester,
        const SectionHeader(title: 'Estimated 1RM', explainer: _explainer),
      );

      // Nothing is on screen until asked for — the header stays uncluttered.
      expect(find.text(_explainer.summary), findsNothing);

      await tester.tap(find.byType(MetricInfoButton));
      await tester.pumpAndSettle();

      expect(find.text(_explainer.summary), findsOneWidget);
      expect(find.text(_explainer.points.single), findsOneWidget);
      expect(find.text(_explainer.caveat!), findsOneWidget);
      // The formula and example are split into one Text per token, so assert
      // on the tokens rather than the whole string.
      expect(find.text('1RM'), findsOneWidget);
      expect(find.text('weight'), findsOneWidget);
      expect(find.text('101'), findsOneWidget);
    });

    testWidgets('the dismiss button closes the sheet', (tester) async {
      await pumpWidgetUnderTest(
        tester,
        const SectionHeader(title: 'Estimated 1RM', explainer: _explainer),
      );

      await tester.tap(find.byType(MetricInfoButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(find.text(_explainer.summary), findsNothing);
    });

    testWidgets('omits the formula card for metrics without a formula',
        (tester) async {
      await pumpWidgetUnderTest(
        tester,
        const SectionHeader(
          title: 'Consistency',
          explainer: MetricExplainer(
            title: 'Consistency',
            summary: 'Whether you are showing up.',
          ),
        ),
      );

      await tester.tap(find.byType(MetricInfoButton));
      await tester.pumpAndSettle();

      expect(find.text('Whether you are showing up.'), findsOneWidget);
      // No formula, so no "How to read it" heading either — an empty section
      // label with nothing under it reads as a rendering bug.
      expect(find.text('How to read it'), findsNothing);
    });

    testWidgets('reads the formula right to left under an RTL locale',
        (tester) async {
      await pumpWidgetUnderTest(
        tester,
        const SectionHeader(
          title: 'الحد الأقصى',
          explainer: _arabicExplainer,
        ),
        locale: const Locale('ar'),
      );
      await tester.tap(find.byType(MetricInfoButton));
      await tester.pumpAndSettle();

      // One paragraph per line, in the locale's direction. It used to be
      // forced left to right token by token, which kept the tokens in
      // written order but read them the wrong way round: two-word Arabic
      // phrases came out with their words swapped, and each "←" pointed
      // away from the result (seen on the phone, 2026-11-30).
      final Finder formula = find.byWidgetPredicate(
        (Widget w) => w is Text && (w.data ?? '').contains('1RM'),
      );
      expect(formula, findsOneWidget);
      expect(Directionality.of(tester.element(formula)), TextDirection.rtl);

      // Where each piece lands. The first thing written, 1RM, starts the
      // line at the right; the weight comes after it, to its left; the
      // example's "80 kg × 8" keeps its own left-to-right order, and the
      // result it leads to is at the far left, where its arrow points.
      final RenderParagraph paragraph =
          tester.renderObject<RenderParagraph>(formula);
      final String text = tester.widget<Text>(formula).data!;
      TextBox boxOf(String part) => paragraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: text.indexOf(part),
              extentOffset: text.indexOf(part) + part.length,
            ),
          )
          .first;

      /// Whether [later] is read after [earlier] in a right-to-left
      /// paragraph: on a lower line, or on the same line further left.
      /// (The line wraps on a phone-width sheet.)
      bool readAfter(String later, String earlier) {
        final TextBox l = boxOf(later);
        final TextBox e = boxOf(earlier);
        if (l.top > e.top + 1) return true;
        return (l.top - e.top).abs() <= 1 && l.left < e.left;
      }

      expect(readAfter('=', '1RM'), isTrue);
      expect(readAfter('الوزن', '='), isTrue);
      expect(readAfter('التكرارات', 'الوزن'), isTrue);
      expect(readAfter('30', 'التكرارات'), isTrue);

      final Finder example = find.byWidgetPredicate(
        (Widget w) => w is Text && (w.data ?? '').contains('101'),
      );
      final RenderParagraph exampleParagraph =
          tester.renderObject<RenderParagraph>(example);
      final String exampleText = tester.widget<Text>(example).data!;
      TextBox exampleBox(String part) => exampleParagraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: exampleText.indexOf(part),
              extentOffset: exampleText.indexOf(part) + part.length,
            ),
          )
          .first;
      // "80 kg × 8" keeps its own order, left to right...
      expect(
        exampleBox('80 kg').left,
        lessThan(exampleBox('× 8').left),
      );
      // ...and the line reads right to left: the sets, then the word for
      // reps, then the arrow, then the result at the far left, which is
      // where the "←" points.
      expect(
        exampleBox('× 8').left,
        greaterThan(exampleBox('تكرارات').left),
      );
      expect(
        exampleBox('تكرارات').left,
        greaterThan(exampleBox('←').left),
      );
      expect(exampleBox('←').left, greaterThan(exampleBox('101').left));
    });

    test('rtlFormulaLine holds Latin and number runs left to right', () {
      final AppLocalizations ar = lookupAppLocalizations(const Locale('ar'));
      const String a = '\u2066';
      const String b = '\u2069';
      String line(String s) => rtlFormulaLine(s, ar);

      // Every Arabic formula and example the app ships, as laid out.
      expect(
        line(ar.explainerOneRmFormula),
        '${a}1RM$b = الوزن × (1 + التكرارات ÷ 30)',
      );
      expect(
        line(ar.explainerOneRmExample),
        '${a}80 kg × 8$b تكرارات ← ${a}101 kg$b',
      );
      expect(
        line(ar.explainerRelativeStrengthFormula),
        'القوة النسبية = ${a}1RM$b ÷ وزن الجسم',
      );
      expect(
        line(ar.explainerRelativeStrengthExample),
        '${a}101 kg ÷ 80 kg$b ← 1.26 ×',
      );
      expect(
        line(ar.explainerVolumeFormula),
        ar.explainerVolumeFormula,
      );
      expect(
        line(ar.explainerVolumeExample),
        '${a}80 kg × 8 + 80 kg × 6$b ← ${a}1,120 kg$b',
      );
      expect(line(ar.explainerRpeFormula), ar.explainerRpeFormula);
      expect(
        line(ar.explainerRepRangeFormula),
        '${a}1–5$b قوة · ${a}6–12$b تضخيم · ${a}13+$b تحمّل',
      );
      expect(
        line(ar.explainerBalanceFormula),
        ar.explainerBalanceFormula,
      );
      expect(
        line(ar.explainerBalanceExample),
        'النطاقات المرجعية: الدفع / السحب ${a}0.75 – 1.33$b، '
        'العلوي / السفلي ${a}1.00 – 2.00$b',
      );
    });
  });
}
