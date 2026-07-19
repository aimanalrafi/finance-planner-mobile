import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/months.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';

const List<String> _abbr = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
];

/// Horizontal month scroller (JAN..DEC of the viewed year) with year chevrons
/// at each end. The selected month is a filled navy pill; tapping any chip
/// changes the viewed month and auto-scrolls it into view.
class MonthChips extends StatefulWidget {
  const MonthChips({super.key});

  @override
  State<MonthChips> createState() => _MonthChipsState();
}

class _MonthChipsState extends State<MonthChips> {
  final _scroll = ScrollController();
  final List<GlobalKey> _keys = List.generate(12, (_) => GlobalKey());
  String? _lastMonth;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _ensureVisible(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[index].currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final month = state.month;
    final year = yearOf(month);
    final selected = monthNumber(month); // 1-12

    if (month != _lastMonth) {
      _lastMonth = month;
      _ensureVisible(selected - 1);
    }

    String withMonth(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';

    return Row(
      children: [
        _YearChevron(
          icon: Icons.chevron_left,
          onTap: () => state.setMonth(withMonth(year - 1, selected)),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Row(
              children: [
                for (var i = 0; i < 12; i++)
                  Padding(
                    key: _keys[i],
                    padding: const EdgeInsets.only(right: 8),
                    child: _MonthChip(
                      label: _abbr[i],
                      active: i + 1 == selected,
                      onTap: () => state.setMonth(withMonth(year, i + 1)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        _YearChevron(
          icon: Icons.chevron_right,
          onTap: () => state.setMonth(withMonth(year + 1, selected)),
        ),
      ],
    );
  }
}

class _MonthChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _MonthChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: active ? FH.navyDeep : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: active ? Colors.white : FH.faint,
            ),
          ),
        ),
      );
}

class _YearChevron extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _YearChevron({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(icon, size: 20, color: FH.muted),
        ),
      );
}
