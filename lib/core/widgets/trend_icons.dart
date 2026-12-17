import 'package:flutter/material.dart';

/// Icons that picture a line rising or falling over time.
///
/// Material flips these in a right-to-left locale. The app's charts keep
/// time running left to right in Arabic, so a flipped icon said the opposite
/// of the chart and the words beside it: the one on a strength gain sloped
/// down, and the one on a drop sloped up.
final Set<IconData> _trendIcons = <IconData>{
  Icons.show_chart,
  Icons.trending_up,
  Icons.trending_up_rounded,
  Icons.trending_down,
  Icons.trending_down_rounded,
};

/// The `textDirection` to give an [Icon] drawing [icon]: left to right for a
/// trend icon, so that it never flips, and null (follow the locale) for any
/// other. Use it in a widget that takes its icon from the caller.
TextDirection? trendIconDirection(IconData? icon) =>
    _trendIcons.contains(icon) ? TextDirection.ltr : null;
