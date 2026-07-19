import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class _BucketStyle {
  final String label;
  final IconData icon;
  final Color tone;
  const _BucketStyle(this.label, this.icon, this.tone);
}

const Map<String, _BucketStyle> _styles = {
  'needs': _BucketStyle('Needs', Icons.foundation, FH.navy),
  'wants': _BucketStyle('Wants', Icons.storefront_outlined, FH.emerald),
  'savings': _BucketStyle('Savings', Icons.savings_outlined, FH.amber),
};

/// One bucket summary card: actual vs planned with a tone-coloured bar.
class BucketCard extends StatelessWidget {
  final BucketSummary bucket;
  const BucketCard({super.key, required this.bucket});

  @override
  Widget build(BuildContext context) {
    final style = _styles[bucket.bucket] ??
        const _BucketStyle('Bucket', Icons.category_outlined, FH.navy);
    final over = bucket.actual > bucket.planned;

    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: FH.lav,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(style.icon, size: 22, color: style.tone),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  style.label,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              FHChip('${bucket.targetPct.round()}% TARGET'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  euro(bucket.actual, decimals: 0),
                  style: FH.mono.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
              Text(
                'of ${euro(bucket.planned, decimals: 0)}',
                style: const TextStyle(fontSize: 14, color: FH.faint),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FHProgressBar(
            value: bucket.actual,
            max: bucket.planned,
            color: style.tone,
            height: 6,
          ),
          if (over) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    size: 14, color: FH.error),
                const SizedBox(width: 4),
                Text(
                  '${euro(bucket.actual - bucket.planned, decimals: 0)} over budget',
                  style: FH.labelCaps.copyWith(color: FH.error),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
