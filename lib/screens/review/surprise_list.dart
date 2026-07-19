import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// The "Surprise Expenses" section: cream cards for the month's surprise
/// expenses, or a quiet reassurance card when there are none.
class SurpriseList extends StatelessWidget {
  final MonthBundle bundle;
  const SurpriseList({super.key, required this.bundle});

  @override
  Widget build(BuildContext context) {
    final surprises =
        bundle.expenses.where((e) => e.surprise && !e.tentative).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Surprise Expenses',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (surprises.isEmpty)
          FHCard(
            dashedStyle: true,
            padding: const EdgeInsets.all(24),
            child: const Center(
              child: Text(
                'No surprises this month 🎉',
                style: TextStyle(fontSize: 14, color: FH.muted),
              ),
            ),
          )
        else
          for (var i = 0; i < surprises.length; i++) ...[
            _SurpriseRow(bundle: bundle, expense: surprises[i]),
            if (i != surprises.length - 1) const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _SurpriseRow extends StatelessWidget {
  final MonthBundle bundle;
  final Expense expense;
  const _SurpriseRow({required this.bundle, required this.expense});

  String _subtitle() {
    final cat = bundle.category(expense.categoryId);
    final catName = cat?.name ?? 'Uncategorized';
    final spentOn = expense.spentOn;
    if (spentOn != null && spentOn.contains('-')) {
      final day = int.tryParse(spentOn.split('-').last);
      if (day != null) return '${monthName(bundle.month)} $day • $catName';
    }
    return catName;
  }

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: FH.cream,
          borderRadius: BorderRadius.circular(FH.radiusCard),
          border: Border.all(color: FH.amberSoft.withValues(alpha: 0.3)),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -12,
              bottom: -22,
              child: Icon(
                Icons.warning_rounded,
                size: 110,
                color: FH.amber.withValues(alpha: 0.10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: FH.amberSoft.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.build, size: 20, color: FH.amber),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: FH.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _subtitle(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: FH.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    euro(expense.amount),
                    style: FH.mono.copyWith(
                      fontWeight: FontWeight.w700,
                      color: FH.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
