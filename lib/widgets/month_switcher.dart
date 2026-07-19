import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/months.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    Widget arrow(IconData icon, int delta) => Material(
          color: Colors.white,
          shape: const CircleBorder(side: BorderSide(color: FH.line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => state.setMonth(addMonths(state.month, delta)),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(icon, size: 22, color: FH.muted),
            ),
          ),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        arrow(Icons.chevron_left, -1),
        Text(
          monthLabel(state.month),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        arrow(Icons.chevron_right, 1),
      ],
    );
  }
}
