import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Rounded pill split into needs / wants / savings segments sized by percentage.
/// Needs = navy, Wants = emerald, Savings = amberSoft (per the bucket tone contract).
class StackedBar extends StatelessWidget {
  final double needs;
  final double wants;
  final double savings;
  final double height;
  final bool compact;

  const StackedBar({
    super.key,
    required this.needs,
    required this.wants,
    required this.savings,
    this.height = 44,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = needs + wants + savings;
    final t = total <= 0 ? 1.0 : total;
    final segs = <(double, String, Color, Color)>[
      (needs, 'NEEDS', FH.navy, Colors.white),
      (wants, 'WANTS', FH.emerald, Colors.white),
      (savings, 'SAVINGS', FH.amberSoft, FH.navyDeep),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (final (pct, label, bg, fg) in segs)
              if (pct > 0)
                Expanded(
                  flex: (pct / t * 1000).round().clamp(1, 1000000),
                  child: Container(
                    color: bg,
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          compact ? '${pct.round()}%' : '${pct.round()}% $label',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: compact ? 10 : 12,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
