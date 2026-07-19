import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'review_helpers.dart';

/// Headline card: signed net position plus total inflow / outflow columns.
class NetPositionCard extends StatelessWidget {
  final MonthBundle bundle;
  const NetPositionCard({super.key, required this.bundle});

  @override
  Widget build(BuildContext context) {
    final inflow = bundle.totalIncome;
    // savings-bucket actuals count as outflow here (they leave the pool)
    final outflow = bundle.buckets.fold<double>(0, (s, b) => s + b.actual);
    final planned = bundle.buckets.fold<double>(0, (s, b) => s + b.planned);
    final net = inflow - outflow;
    final health = budgetHealth(planned, outflow);

    return FHCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('NET POSITION', style: FH.labelCaps),
              const Spacer(),
              Flexible(
                child: toneChip('BUDGET HEALTH: ${health.label}', health.tone),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            euro(net, sign: true),
            style: FH.mono.copyWith(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: net >= 0 ? FH.ink : FH.error,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 20),
            padding: const EdgeInsets.only(top: 20),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: FH.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _Column(
                    label: 'TOTAL INFLOW',
                    value: euro(inflow),
                    color: FH.emerald,
                  ),
                ),
                Expanded(
                  child: _Column(
                    label: 'TOTAL OUTFLOW',
                    value: euro(outflow),
                    color: FH.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Column extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Column({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FH.labelCaps),
          const SizedBox(height: 4),
          Text(
            value,
            style: FH.mono.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      );
}
