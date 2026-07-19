import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/month_switcher.dart';
import 'home/bucket_card.dart';
import 'home/empty_state.dart';
import 'home/harmony_card.dart';
import 'home/income_card.dart';
import 'home/recent_alerts.dart';
import 'home/surprise_card.dart';

const List<String> _bucketOrder = ['needs', 'wants', 'savings'];

/// The HOME tab: income headline, surprise CTA, buckets, harmony and alerts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bundle = state.bundle;

    return RefreshIndicator(
      color: FH.navy,
      onRefresh: () => context.read<AppState>().refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          const MonthSwitcher(),
          const SizedBox(height: 16),
          if (state.error != null) ...[
            ErrorBanner(state.error!),
            const SizedBox(height: 16),
          ],
          if (bundle == null)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(
                child: CircularProgressIndicator(color: FH.navy, strokeWidth: 3),
              ),
            )
          else
            ..._content(bundle.buckets.isEmpty
                ? 0.0
                : bundle.buckets.fold<double>(0, (s, b) => s + b.planned),
                state),
        ],
      ),
    );
  }

  List<Widget> _content(double plannedTotal, AppState state) {
    final bundle = state.bundle!;
    final isEmpty = bundle.totalIncome == 0 && plannedTotal == 0;
    if (isEmpty) return const [EmptyState()];

    final buckets = [
      for (final name in _bucketOrder)
        ...bundle.buckets.where((b) => b.bucket == name),
    ];

    return [
      IncomeCard(bundle: bundle),
      const SizedBox(height: 16),
      const SurpriseCard(),
      const SizedBox(height: 16),
      for (final b in buckets) ...[
        BucketCard(bucket: b),
        const SizedBox(height: 16),
      ],
      HarmonyCard(buckets: bundle.buckets),
      const SizedBox(height: 16),
      RecentAlerts(expenses: bundle.expenses, categories: bundle.categories),
    ];
  }
}
