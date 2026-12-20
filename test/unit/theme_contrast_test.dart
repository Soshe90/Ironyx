import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/theme/app_colors.dart';
import 'package:ironyx/core/theme/app_theme.dart';

/// The contrast of the text and background colour pairs the app draws, in
/// both themes, computed from the colours themselves (WCAG 2 relative
/// luminance). Exact, unlike `textContrastGuideline`, which samples pixels
/// of the rendered test font and misread Arabic glyphs on Linux
/// (3.11:1 for a pair whose real contrast is 9.00:1).
///
/// 4.5:1 is WCAG AA for ordinary text; every pair here carries text below
/// the large-text size.
void main() {
  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    final ColorScheme s = theme.colorScheme;
    final Color selected = Color.alphaBlend(
      s.primary.withValues(alpha: AppColors.selectedTintAlpha),
      s.surfaceContainerHigh,
    );
    final Color today = Color.alphaBlend(
      s.primary.withValues(alpha: AppColors.selectedTintAlpha),
      s.surface,
    );
    final Map<String, (Color, Color)> pairs = <String, (Color, Color)>{
      'text on the page': (s.onSurface, s.surface),
      'secondary text on the page': (s.onSurfaceVariant, s.surface),
      'secondary text on a card (light)': (
        s.onSurfaceVariant,
        s.surfaceContainerLowest
      ),
      'secondary text on a card (dark)': (
        s.onSurfaceVariant,
        s.surfaceContainerLow
      ),
      'an unselected pill': (s.onSurfaceVariant, s.surfaceContainerHigh),
      'a selected pill': (s.primary, selected),
      "today's date tile": (s.primary, today),
      'a link or text button on the page': (s.primary, s.surface),
      'text on a filled button': (s.onPrimary, s.primary),
      'text on a primary container': (s.onPrimaryContainer, s.primaryContainer),
      'an error on the page': (s.error, s.surface),
    };
    for (final MapEntry<String, (Color, Color)> pair in pairs.entries) {
      test('$name: ${pair.key} is readable', () {
        expect(
          _contrast(pair.value.$1, pair.value.$2),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  }
}

double _contrast(Color a, Color b) {
  final double x = _luminance(a), y = _luminance(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}
