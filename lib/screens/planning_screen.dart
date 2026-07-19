import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../core/months.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/month_switcher.dart';
import 'planning/add_expense_sheet.dart';
import 'planning/advisor_card.dart';
import 'planning/allocation_bar.dart';
import 'planning/bucket_section.dart';
import 'planning/income_card.dart';
import 'planning/instalments_section.dart';
import 'planning/recurring_card.dart';
import 'planning/shared.dart';
import 'planning/tentative_card.dart';

/// The Planning tab — the app's biggest screen. Owns the local plan draft so
/// in-progress edits survive a refresh (mirrors the web dirty-draft protection).
class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  /// Category id → edited planned value (only holds user edits).
  final Map<int, double> _draft = {};
  String? _lastMonth;

  bool _saving = false;
  bool _confirmed = false;
  bool _startBusy = false;
  String? _saveErr;

  AppState get _state => context.read<AppState>();

  List<MapEntry<int, double>> _changedEntries(MonthBundle bundle) => [
        for (final c in bundle.categories)
          if (_draft.containsKey(c.id) && _draft[c.id] != c.planned)
            MapEntry(c.id, _draft[c.id]!),
      ];

  void _onPlanChanged(int id, double value) {
    setState(() => _draft[id] = value);
  }

  Future<bool> _savePlan() async {
    final bundle = _state.bundle;
    if (bundle == null) return true;
    final changed = _changedEntries(bundle);
    if (changed.isEmpty) return true;
    setState(() {
      _saving = true;
      _saveErr = null;
    });
    try {
      await _state.api.setPlans(bundle.month, {
        for (final e in changed) e.key: e.value,
      });
      for (final e in changed) {
        _draft.remove(e.key);
      }
      await _state.refresh();
      return true;
    } on ApiException catch (e) {
      if (mounted) setState(() => _saveErr = e.message);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmPlan() async {
    final ok = await _savePlan();
    if (ok && mounted) {
      setState(() => _confirmed = true);
      Future.delayed(const Duration(milliseconds: 2200), () {
        if (mounted) setState(() => _confirmed = false);
      });
    }
  }

  Future<void> _startFromLast() async {
    final bundle = _state.bundle;
    if (bundle == null) return;
    setState(() {
      _startBusy = true;
      _saveErr = null;
    });
    try {
      await _state.api.copyPlan(addMonths(bundle.month, -1), bundle.month);
      await _state.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _saveErr = e.message);
    } finally {
      if (mounted) setState(() => _startBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bundle = state.bundle;

    // A month switch resets in-progress edits (matches the web behaviour).
    if (_lastMonth != state.month) {
      _lastMonth = state.month;
      _draft.clear();
    }

    if (state.loading && bundle == null) {
      return const Center(
        child: CircularProgressIndicator(color: FH.navy, strokeWidth: 3),
      );
    }
    if (bundle == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: ErrorBanner(state.error ?? 'Could not load this month.'),
      );
    }

    final settings = bundle.settings;
    final changed = _changedEntries(bundle);
    final dirty = changed.isNotEmpty;
    final isEmpty = bundle.totalIncome == 0 &&
        bundle.buckets.every((b) => b.planned == 0);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => state.refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              const MonthSwitcher(),
              const SizedBox(height: 16),
              Text('Monthly Sit-Down', style: FH.labelCaps),
              const SizedBox(height: 2),
              Text(
                'Planning ${monthName(bundle.month)}',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              if (bundle.closed) ...[
                const SizedBox(height: 16),
                _ClosedBanner(),
              ],
              const SizedBox(height: 16),
              IncomeCard(bundle: bundle),
              const SizedBox(height: 16),
              AllocationBar(bundle: bundle),
              if (isEmpty) ...[
                const SizedBox(height: 16),
                _StartFromLastCard(
                  month: bundle.month,
                  busy: _startBusy,
                  onTap: _startFromLast,
                ),
              ],
              const SizedBox(height: 16),
              for (final meta in planBuckets) ...[
                BucketSection(
                  meta: meta,
                  summary: bundle.buckets
                      .where((b) => b.bucket == meta.bucket)
                      .firstOrNull,
                  categories: bundle.categories
                      .where((c) => c.bucket == meta.bucket)
                      .toList(),
                  income: bundle.totalIncome,
                  settings: settings,
                  draft: _draft,
                  onPlanChanged: _onPlanChanged,
                ),
                const SizedBox(height: 16),
              ],
              if (_saveErr != null) ...[
                ErrorBanner(_saveErr!),
                const SizedBox(height: 16),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _confirmPlan,
                  style: FilledButton.styleFrom(
                    backgroundColor: _confirmed ? FH.emerald : FH.navyDeep,
                  ),
                  icon: Icon(_confirmed
                      ? Icons.check_circle
                      : Icons.check_circle_outline),
                  label: Text(_confirmed
                      ? 'Plan confirmed'
                      : 'Confirm ${monthName(bundle.month)} Plan'),
                ),
              ),
              const SizedBox(height: 24),
              InstalmentsSection(
                instalments: bundle.instalments,
                month: bundle.month,
                categories: bundle.categories,
                settings: settings,
              ),
              const SizedBox(height: 24),
              TentativeCard(
                tentative: bundle.tentative,
                month: bundle.month,
                categories: bundle.categories,
                settings: settings,
              ),
              const SizedBox(height: 16),
              RecurringCard(
                month: bundle.month,
                categories: bundle.categories,
                settings: settings,
              ),
              const SizedBox(height: 16),
              AdvisorCard(bundle: bundle),
            ],
          ),
        ),
        if (dirty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Center(
              child: _SavePlanPill(
                count: changed.length,
                busy: _saving,
                onTap: _savePlan,
              ),
            ),
          ),
        Positioned(
          right: 20,
          bottom: 24,
          child: FloatingActionButton(
            backgroundColor: FH.emerald,
            foregroundColor: Colors.white,
            onPressed: () => showAddExpenseSheet(
              context,
              month: bundle.month,
              categories: bundle.categories,
              settings: settings,
            ),
            tooltip: 'Log expense',
            child: const Icon(Icons.add, size: 28),
          ),
        ),
      ],
    );
  }
}

class _ClosedBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: FH.cream,
          borderRadius: BorderRadius.circular(FH.radiusField),
          border: Border.all(color: FH.amberSoft.withValues(alpha: 0.5)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: 18, color: FH.amber),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'This month is closed. You can still adjust the plan, but it’s been finalised.',
                style: TextStyle(fontSize: 13, color: FH.amber),
              ),
            ),
          ],
        ),
      );
}

class _StartFromLastCard extends StatelessWidget {
  final String month;
  final bool busy;
  final VoidCallback onTap;
  const _StartFromLastCard(
      {required this.month, required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: FH.dashedish,
        child: Column(
          children: [
            const Icon(Icons.content_copy_outlined,
                size: 28, color: FH.navySoft),
            const SizedBox(height: 8),
            const Text('Start from last month',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 4),
            Text(
              'Copy ${monthName(addMonths(month, -1))}’s plan and income into '
              '${monthName(month)} to get a head start.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: FH.muted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : onTap,
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 24)),
              child: Text(busy ? 'Copying…' : 'Copy last month'),
            ),
          ],
        ),
      );
}

class _SavePlanPill extends StatelessWidget {
  final int count;
  final bool busy;
  final VoidCallback onTap;
  const _SavePlanPill(
      {required this.count, required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: FH.navy,
        borderRadius: BorderRadius.circular(999),
        elevation: 6,
        shadowColor: FH.navy.withValues(alpha: 0.25),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.save_outlined, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  busy ? 'Saving…' : 'Save Plan ($count)',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );
}
