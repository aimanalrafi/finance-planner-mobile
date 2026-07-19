import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'review_helpers.dart';

/// The "Bucket Breakdown" section: one card per bucket with planned/actual
/// figures and a signed delta.
class BucketBreakdown extends StatelessWidget {
  final List<BucketSummary> buckets;
  const BucketBreakdown({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final ordered = sortBuckets(buckets);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Bucket Breakdown',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (final b in ordered) ...[
          _BucketCard(b: b),
          if (b != ordered.last) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _BucketCard extends StatelessWidget {
  final BucketSummary b;
  const _BucketCard({required this.b});

  @override
  Widget build(BuildContext context) {
    final meta = bucketMeta(b.bucket);
    final chip = bucketChip(b.bucket, b.planned, b.actual);
    final isSavings = b.bucket == 'savings';
    final delta = b.actual - b.planned;
    final good = deltaIsGood(b.bucket, delta);

    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: FH.lav,
                  shape: BoxShape.circle,
                ),
                child: Icon(meta.icon, size: 20, color: FH.ink),
              ),
              const Spacer(),
              toneChip(chip.label, chip.tone),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            meta.label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _Line(
            label: isSavings ? 'Target' : 'Planned',
            value: euro(b.planned),
            valueColor: FH.muted,
          ),
          const SizedBox(height: 6),
          _Line(
            label: 'Actual',
            value: euro(b.actual),
            bold: true,
            valueColor: FH.ink,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: DashedDivider(),
          ),
          Row(
            children: [
              const Text('DELTA', style: FH.labelCaps),
              const Spacer(),
              Text(
                euro(delta, sign: true),
                style: FH.mono.copyWith(
                  fontWeight: FontWeight.w700,
                  color: good ? FH.emerald : FH.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color valueColor;
  const _Line({
    required this.label,
    required this.value,
    required this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: FH.muted)),
          const Spacer(),
          Text(
            value,
            style: FH.mono.copyWith(
              fontSize: 14,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor,
            ),
          ),
        ],
      );
}
