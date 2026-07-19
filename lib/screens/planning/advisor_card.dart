import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Navy-gradient advisor insight based on the month's unallocated amount.
class AdvisorCard extends StatefulWidget {
  final MonthBundle bundle;
  const AdvisorCard({super.key, required this.bundle});

  @override
  State<AdvisorCard> createState() => _AdvisorCardState();
}

class _AdvisorCardState extends State<AdvisorCard> {
  bool _busy = false;
  String? _err;

  CategoryMonth? get _target {
    final cats = widget.bundle.categories;
    for (final c in cats) {
      if (c.isBuffer) return c;
    }
    for (final c in cats) {
      if (c.bucket == 'savings') return c;
    }
    return null;
  }

  Future<void> _apply() async {
    final target = _target;
    if (target == null) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    final state = context.read<AppState>();
    try {
      await state.api.setPlans(
        widget.bundle.month,
        {target.id: target.planned + widget.bundle.unallocated},
      );
      await state.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unallocated = widget.bundle.unallocated;
    final savingsPct = widget.bundle.settings.savingsPct.round();
    final target = _target;

    Widget body;
    var canApply = false;
    if (unallocated.abs() < 0.01) {
      body = Text(
        'Every euro is allocated. Your plan is perfectly balanced against your '
        '$savingsPct% savings target — nicely done.',
        style: TextStyle(
            fontSize: 14, height: 1.5, color: Colors.white.withValues(alpha: 0.85)),
      );
    } else if (unallocated > 0) {
      canApply = target != null;
      body = Text.rich(
        TextSpan(
          style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.85)),
          children: [
            const TextSpan(text: 'Allocating your remaining '),
            TextSpan(
              text: euro(unallocated),
              style: FH.mono.copyWith(
                  color: FH.mintStrong, fontWeight: FontWeight.w600),
            ),
            if (target != null) ...[
              const TextSpan(text: ' to '),
              TextSpan(
                text: '‘${target.name}’',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              TextSpan(
                  text:
                      ' would strengthen your $savingsPct% savings target.'),
            ] else
              TextSpan(
                  text:
                      ' would strengthen your $savingsPct% savings target — add a savings category to apply it.'),
          ],
        ),
      );
    } else {
      body = Text.rich(
        TextSpan(
          style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.85)),
          children: [
            const TextSpan(text: 'You’ve over-allocated by '),
            TextSpan(
              text: euro(unallocated.abs()),
              style: FH.mono.copyWith(
                  color: FH.amberSoft, fontWeight: FontWeight.w600),
            ),
            const TextSpan(
                text:
                    '. Trim a category or two so your plan fits your income.'),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FH.radiusCard),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [FH.navy, FH.navyDeep],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb, size: 20, color: FH.mintStrong),
              const SizedBox(width: 8),
              Text('Advisor Insight',
                  style: FH.labelCaps.copyWith(color: FH.mintStrong)),
            ],
          ),
          const SizedBox(height: 8),
          body,
          if (canApply) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _apply,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: FH.navyDeep,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: Text(_busy ? 'Applying…' : 'Apply'),
            ),
          ],
          if (_err != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(_err!),
          ],
        ],
      ),
    );
  }
}
