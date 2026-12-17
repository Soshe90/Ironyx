/// Reference bands for the two training-balance ratios, in sets.
///
/// Shared by the balance card (which draws them) and the insights (which
/// speak up when a ratio leaves them), so the two can never disagree.
library;

/// Push against pull: within a third of each other either way (0.75 is
/// three sets to four, 1.33 four to three).
const double pushPullBandLow = 0.75;
const double pushPullBandHigh = 1.33;

/// Upper against lower.
///
/// Not the push/pull band: the upper body is two kinds of movement
/// (pushing and pulling) against one. At 1.0 the legs get as many sets as
/// the whole upper body, which is an upper/lower split; at 2.0 they get as
/// many as pushing or pulling alone, which is push/pull/legs. Both are
/// ordinary programmes, so the band runs between them. Below it the upper
/// body is behind, above it the legs are. Reasoned from how those splits
/// divide their sets, not measured.
const double upperLowerBandLow = 1;
const double upperLowerBandHigh = 2;

/// Fewest sets, across both sides of a ratio, before it is judged: by an
/// insight, and by the card, which called one push day "outside" the band.
///
/// About one ordinary session. Below it a single workout decides the
/// ratio: a push day logged alone would read as "more pushing than
/// pulling" when the pull day is simply tomorrow. Reasoned, not measured.
const int minBalanceInsightSets = 20;

/// Whether [ratio] is inside the band from [low] to [high], judged on the
/// ratio as the card prints it, to two decimals.
///
/// Compared raw, four sets to three (1.333…) was "outside" a band that
/// ends at 1.33, while the card showed "1.33" beside the words "outside
/// reference band".
bool inBalanceBand(double ratio, double low, double high) {
  final double shown = (ratio * 100).round() / 100;
  return shown >= low && shown <= high;
}
