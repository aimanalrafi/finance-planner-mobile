import '../../models/models.dart';

/// Harmony score: start at 100 and dock points for every bucket that spends
/// over its planned amount, proportional to how far over it went. Each bucket
/// can cost at most 30 points; the result is clamped to [0, 100].
///
/// Pure function — unit tested directly in test/screens/home_test.dart.
int computeHarmonyScore(List<BucketSummary> buckets) {
  double score = 100;
  for (final b in buckets) {
    if (b.planned > 0 && b.actual > b.planned) {
      final overspendRatio = (b.actual - b.planned) / b.planned;
      score -= (30 * overspendRatio).clamp(0, 30);
    }
  }
  return score.clamp(0, 100).round();
}

/// A calm one-line sentence keyed to the score band.
String harmonyMessage(int score) {
  if (score >= 95) return 'Beautiful balance — every bucket is in harmony.';
  if (score >= 85) return "You're on track and spending with intention.";
  if (score >= 70) return "A little off-key, but nothing you can't rebalance.";
  if (score >= 50) return 'Some buckets slipped over budget — time to adjust.';
  return "Spending is out of tune this month. Let's realign the plan.";
}
