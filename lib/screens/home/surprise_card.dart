import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../surprise/surprise_flow.dart';

/// Navy call-to-action prompting the surprise-expense flow.
class SurpriseCard extends StatelessWidget {
  const SurpriseCard({super.key});

  @override
  Widget build(BuildContext context) => Material(
        color: FH.navyDeep,
        borderRadius: BorderRadius.circular(FH.radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(FH.radiusCard),
          onTap: () => showSurpriseFlow(context),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: FH.mintStrong.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.swap_horiz,
                      size: 28, color: FH.mintStrong),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Something came up?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Log a surprise expense and see how it impacts your monthly '
                  'harmony in seconds.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ADJUST PLAN',
                      style: FH.labelCaps.copyWith(
                        color: FH.mintStrong,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(Icons.arrow_forward,
                        size: 22, color: FH.mintStrong),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
