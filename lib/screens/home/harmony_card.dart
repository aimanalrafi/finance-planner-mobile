import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import 'harmony.dart';

/// Impact gauge: the computed harmony score plus a calm one-line message.
class HarmonyCard extends StatelessWidget {
  final List<BucketSummary> buckets;
  const HarmonyCard({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final score = computeHarmonyScore(buckets);
    final message = harmonyMessage(score);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FH.radiusCard),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            FH.emeraldDeep.withValues(alpha: 0.06),
            FH.mintStrong.withValues(alpha: 0.18),
          ],
        ),
        border: Border.all(color: FH.line),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Harmony Score',
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w700, color: FH.ink),
              ),
              const SizedBox(width: 8),
              Text(
                '$score%',
                style: FH.mono.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: FH.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: FH.muted),
          ),
        ],
      ),
    );
  }
}
