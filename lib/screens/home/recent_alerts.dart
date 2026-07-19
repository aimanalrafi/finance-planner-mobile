import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/months.dart';
import '../../core/icon_map.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

const List<String> _shortMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Month's expenses, newest first — surprise, tentative and on-track states.
class RecentAlerts extends StatefulWidget {
  final List<Expense> expenses;
  final List<CategoryMonth> categories;
  const RecentAlerts({
    super.key,
    required this.expenses,
    required this.categories,
  });

  @override
  State<RecentAlerts> createState() => _RecentAlertsState();
}

class _RecentAlertsState extends State<RecentAlerts> {
  bool _showAll = false;

  String _sortKey(Expense e) => e.spentOn ?? e.createdAt;

  String _subtitle(Expense e, String category) {
    final on = e.spentOn;
    if (on != null) {
      final parts = on.split('-');
      if (parts.length == 3) {
        final m = int.tryParse(parts[1]) ?? 1;
        final d = parts[2].padLeft(2, '0');
        return '${_shortMonths[(m - 1).clamp(0, 11)]} $d • $category';
      }
    }
    return '${shortMonthName(e.month)} • $category';
  }

  @override
  Widget build(BuildContext context) {
    final catById = {for (final c in widget.categories) c.id: c};
    final sorted = [...widget.expenses]..sort((a, b) {
        final cmp = _sortKey(b).compareTo(_sortKey(a));
        return cmp != 0 ? cmp : b.id - a.id;
      });
    final visible = _showAll ? sorted : sorted.take(4).toList();

    return FHCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Alerts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              if (sorted.length > 4)
                GestureDetector(
                  onTap: () => setState(() => _showAll = !_showAll),
                  child: Text(
                    _showAll ? 'SHOW LESS' : 'VIEW ALL',
                    style: FH.labelCaps.copyWith(color: FH.navy),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text('No expenses logged yet.',
                    style: TextStyle(fontSize: 14, color: FH.faint)),
              ),
            )
          else
            for (final e in visible)
              _AlertRow(
                expense: e,
                iconName: catById[e.categoryId]?.icon ?? 'category',
                subtitle: _subtitle(e, catById[e.categoryId]?.name ?? 'Uncategorized'),
              ),
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  final Expense expense;
  final String iconName;
  final String subtitle;
  const _AlertRow({
    required this.expense,
    required this.iconName,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final surprise = expense.surprise;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: surprise ? FH.cream : FH.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              surprise ? Icons.priority_high : iconFor(iconName),
              size: 22,
              color: surprise ? FH.amber : FH.emerald,
            ),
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
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: FH.faint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                euro(expense.amount),
                style: FH.mono.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: surprise ? FH.error : FH.ink,
                ),
              ),
              const SizedBox(height: 4),
              _trailingTag(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trailingTag() {
    if (expense.surprise) return const SizedBox.shrink();
    if (expense.tentative) {
      return const FHChip('TENTATIVE', bg: FH.cream, fg: FH.amber);
    }
    return Text('ON TRACK',
        style: FH.labelCaps.copyWith(color: FH.emerald, fontSize: 10));
  }
}
