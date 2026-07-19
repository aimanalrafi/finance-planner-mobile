import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// How far through the month we are: day-of-month / days-in-month for the
/// current month, 100% for past months, 0% for future months.
int monthProgressPct(String month, {DateTime? now}) {
  final d = now ?? DateTime.now();
  final current = currentMonth(now: d);
  if (month.compareTo(current) < 0) return 100;
  if (month.compareTo(current) > 0) return 0;
  final daysInMonth = DateTime(d.year, d.month + 1, 0).day;
  return (d.day / daysInMonth * 100).round();
}

/// Total Income card: headline income, month progress, planned vs actual.
class IncomeCard extends StatelessWidget {
  final MonthBundle bundle;
  const IncomeCard({super.key, required this.bundle});

  @override
  Widget build(BuildContext context) {
    final progress = monthProgressPct(bundle.month);
    final planned = bundle.buckets.fold<double>(0, (s, b) => s + b.planned);
    final actual = bundle.buckets.fold<double>(0, (s, b) => s + b.actual);
    final unallocated = bundle.unallocated;

    return FHCard(
      padding: const EdgeInsets.all(24),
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
                    Text(
                      'Total Income • ${monthName(bundle.month).toUpperCase()}',
                      style: FH.labelCaps,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      euro(bundle.totalIncome),
                      style: FH.mono.copyWith(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (unallocated != 0) _UnallocatedChip(unallocated),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Month Progress',
                  style: TextStyle(fontSize: 14, color: FH.muted)),
              Text('$progress% Complete',
                  style: FH.mono.copyWith(fontSize: 14, color: FH.muted)),
            ],
          ),
          const SizedBox(height: 8),
          FHProgressBar(value: progress.toDouble(), max: 100, color: FH.navy),
          const SizedBox(height: 20),
          const Divider(height: 1, color: FH.line),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _Stat('Planned', euro(planned, decimals: 0))),
              Expanded(
                child: _Stat('Actual', euro(actual, decimals: 0),
                    color: FH.emerald),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnallocatedChip extends StatelessWidget {
  final double value;
  const _UnallocatedChip(this.value);

  @override
  Widget build(BuildContext context) {
    final positive = value > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: positive ? FH.mint : FH.errorLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? Icons.trending_up : Icons.trending_down,
            size: 14,
            color: positive ? FH.emeraldDeep : FH.error,
          ),
          const SizedBox(width: 4),
          Text(
            euro(value, sign: true, decimals: 0),
            style: FH.labelCaps.copyWith(
              color: positive ? FH.emeraldDeep : FH.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _Stat(this.label, this.value, {this.color});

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
              color: color ?? FH.ink,
            ),
          ),
        ],
      );
}
