import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import 'shared.dart';

/// "Remaining to Allocate" card: a stacked horizontal bar of bucket planned
/// shares with a dot legend and live % per bucket.
class AllocationBar extends StatelessWidget {
  final MonthBundle bundle;
  const AllocationBar({super.key, required this.bundle});

  @override
  Widget build(BuildContext context) {
    final income = bundle.totalIncome;
    final unallocated = bundle.unallocated;
    final over = unallocated < 0;
    final totalPlanned =
        bundle.buckets.fold<double>(0, (s, b) => s + b.planned);
    final pctLeft = income > 0 ? (unallocated / income) * 100 : 0.0;

    double frac(double v) =>
        income > 0 ? (v / income).clamp(0.0, 1.0) : 0.0;
    final remainder = income > 0 ? (unallocated / income).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: FH.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Remaining to Allocate',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: euro(unallocated), style: FH.mono),
                        const TextSpan(
                            text: ' of ',
                            style: TextStyle(color: FH.muted)),
                        TextSpan(text: euro(income), style: FH.mono),
                        const TextSpan(
                            text: ' total income',
                            style: TextStyle(color: FH.muted)),
                      ]),
                      style: const TextStyle(fontSize: 13, color: FH.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: over ? FH.errorLight : FH.mint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  over
                      ? '${pctLeft.abs().round()}% Over'
                      : '${pctLeft.round()}% Left',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: over ? FH.error : FH.emeraldDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (final meta in planBuckets)
                    Flexible(
                      flex: (frac(bundle
                                  .buckets
                                  .firstWhere((b) => b.bucket == meta.bucket,
                                      orElse: () => _zero(meta.bucket))
                                  .planned) *
                              1000)
                          .round(),
                      child: Container(color: meta.barColor),
                    ),
                  Flexible(
                    flex: (remainder * 1000).round(),
                    child: Container(color: FH.lav),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final meta in planBuckets)
                _LegendDot(
                  color: meta.accent,
                  label: meta.name,
                  pct: bundle.buckets
                      .firstWhere((b) => b.bucket == meta.bucket,
                          orElse: () => _zero(meta.bucket))
                      .plannedPctOfIncome,
                ),
              _LegendDot(
                color: FH.lav,
                border: true,
                label: 'Remaining',
                pct: income > 0
                    ? (unallocated.clamp(0, income) / income) * 100
                    : 0,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: euro(totalPlanned),
                  style: FH.mono.copyWith(fontSize: 11, color: FH.faint)),
              const TextSpan(text: ' planned across all buckets'),
            ]),
            style: const TextStyle(fontSize: 11, color: FH.faint),
          ),
        ],
      ),
    );
  }

  static BucketSummary _zero(String bucket) => BucketSummary(
        bucket: bucket,
        planned: 0,
        actual: 0,
        targetPct: 0,
        plannedPctOfIncome: 0,
        actualPctOfIncome: 0,
      );
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final bool border;
  final String label;
  final double pct;
  const _LegendDot({
    required this.color,
    required this.label,
    required this.pct,
    this.border = false,
  });

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: border ? Border.all(color: FH.line) : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(fontSize: 12, color: FH.muted)),
          const SizedBox(width: 4),
          Text('(${pct.round()}%)',
              style: FH.mono.copyWith(fontSize: 12, color: FH.faint)),
        ],
      );
}
