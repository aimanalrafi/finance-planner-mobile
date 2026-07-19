import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Visual identity for each bucket (icon + solid chart color + label).
class BucketMeta {
  final IconData icon;
  final Color color;
  final String label;
  const BucketMeta(this.icon, this.color, this.label);
}

const Map<String, BucketMeta> kBucketMeta = {
  'needs': BucketMeta(Icons.home_rounded, FH.navy, 'Needs'),
  'wants': BucketMeta(Icons.shopping_bag_rounded, FH.emerald, 'Wants'),
  'savings': BucketMeta(Icons.savings_rounded, FH.amber, 'Savings'),
};

BucketMeta bucketMeta(String bucket) =>
    kBucketMeta[bucket] ?? const BucketMeta(Icons.category_outlined, FH.navy, '');

const List<String> kBucketOrder = ['needs', 'wants', 'savings'];

List<BucketSummary> sortBuckets(List<BucketSummary> buckets) {
  final copy = [...buckets];
  copy.sort(
    (a, b) => kBucketOrder.indexOf(a.bucket) - kBucketOrder.indexOf(b.bucket),
  );
  return copy;
}

/// The three semantic tones used by status/health chips.
enum BucketTone { stable, good, bad }

/// Builds an [FHChip] in the palette that matches [tone].
FHChip toneChip(String label, BucketTone tone) => switch (tone) {
      BucketTone.stable => FHChip(label, bg: FH.cream, fg: FH.amber),
      BucketTone.good => FHChip(label, bg: FH.mint, fg: FH.emeraldDeep),
      BucketTone.bad => FHChip(label, bg: FH.errorLight, fg: FH.error),
    };

/// Status chip for a bucket by actual vs planned.
/// Non-savings: >2% over = OVER (bad), under by >5% = UNDER (good), else STABLE.
/// Savings: over target is good, so the tones flip.
({String label, BucketTone tone}) bucketChip(
    String bucket, double planned, double actual) {
  final ratio =
      planned > 0 ? (actual - planned) / planned : (actual > 0 ? 1.0 : 0.0);
  final over = ratio > 0.02;
  final under = ratio < -0.05;
  if (bucket == 'savings') {
    if (over) return (label: 'OVER', tone: BucketTone.good);
    if (under) return (label: 'UNDER', tone: BucketTone.bad);
    return (label: 'STABLE', tone: BucketTone.stable);
  }
  if (over) return (label: 'OVER', tone: BucketTone.bad);
  if (under) return (label: 'UNDER', tone: BucketTone.good);
  return (label: 'STABLE', tone: BucketTone.stable);
}

/// Delta text color. Savings: over target good (positive = emerald).
/// Others: under budget good.
bool deltaIsGood(String bucket, double delta) =>
    bucket == 'savings' ? delta >= 0 : delta <= 0;

/// Overall month health from planned vs actual outflow.
({String label, BucketTone tone}) budgetHealth(double planned, double actual) {
  final overRatio =
      planned > 0 ? (actual - planned) / planned : (actual > 0 ? 1.0 : 0.0);
  if (overRatio <= 0) return (label: 'EXCELLENT', tone: BucketTone.good);
  if (overRatio <= 0.05) return (label: 'GOOD', tone: BucketTone.stable);
  return (label: 'STRAINED', tone: BucketTone.bad);
}

/// Proportional widths (0-100) for a needs/wants/savings mini bar.
List<({String bucket, double pct})> bucketProportions(
    List<BucketSummary> buckets) {
  var total = 0.0;
  for (final b in buckets) {
    if (b.actual > 0) total += b.actual;
  }
  return [
    for (final bucket in kBucketOrder)
      (
        bucket: bucket,
        pct: () {
          var actual = 0.0;
          for (final b in buckets) {
            if (b.bucket == bucket && b.actual > 0) actual = b.actual;
          }
          return total > 0 ? (actual / total) * 100 : 0.0;
        }(),
      ),
  ];
}

/// A horizontal dashed rule, used inside bucket cards and as the planned
/// tick behind the year bar chart.
class DashedDivider extends StatelessWidget {
  final Color color;
  final double dash;
  final double gap;
  const DashedDivider({
    super.key,
    this.color = FH.line,
    this.dash = 4,
    this.gap = 4,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 1,
        width: double.infinity,
        child: CustomPaint(
          painter: _DashedLinePainter(color: color, dash: dash, gap: gap),
        ),
      );
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dash;
  final double gap;
  const _DashedLinePainter({
    required this.color,
    required this.dash,
    required this.gap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset((x + dash).clamp(0, size.width), y),
          paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
