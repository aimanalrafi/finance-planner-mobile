import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Shown when there's no income and no plans yet — points to the Planning tab.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) => FHCard(
        dashedStyle: true,
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: FH.lav,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.calendar_month,
                  size: 28, color: FH.navy),
            ),
            const SizedBox(height: 16),
            const Text(
              "Let's build your plan",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'Add your income and plan your buckets from the Planning tab to '
              'start tracking your monthly harmony.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: FH.muted),
            ),
          ],
        ),
      );
}
