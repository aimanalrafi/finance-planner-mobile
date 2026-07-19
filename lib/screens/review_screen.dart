import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/months.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'review/bucket_breakdown.dart';
import 'review/close_out.dart';
import 'review/month_chips.dart';
import 'review/net_position_card.dart';
import 'review/surprise_list.dart';
import 'review/year_view.dart';
import 'review/zoom_to_year_card.dart';

/// The Review tab. Toggles between a MONTH performance view and a YEAR
/// overview; both hold their local state here.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _yearMode = false;
  int _yearForView = 0;
  final Map<int, List<YearMonthSummary>> _yearCache = {};

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (_yearMode) {
      return YearView(
        initialYear: _yearForView,
        api: state.api,
        cache: _yearCache,
        onBack: () => setState(() => _yearMode = false),
        onSelectMonth: (m) {
          state.setMonth(m);
          setState(() => _yearMode = false);
        },
      );
    }

    return _MonthView(
      onZoomToYear: () => setState(() {
        _yearForView = yearOf(state.month);
        _yearMode = true;
      }),
    );
  }
}

class _MonthView extends StatelessWidget {
  final VoidCallback onZoomToYear;
  const _MonthView({required this.onZoomToYear});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bundle = state.bundle;
    final showCloseOut = bundle != null &&
        (state.month.compareTo(currentMonth()) < 0 || bundle.closed);

    return RefreshIndicator(
      onRefresh: () => context.read<AppState>().refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          const MonthChips(),
          const SizedBox(height: 20),
          if (state.error != null) ...[
            ErrorBanner(state.error!),
            const SizedBox(height: 16),
          ],
          if (bundle == null && state.loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(
                child: CircularProgressIndicator(
                  color: FH.navy,
                  strokeWidth: 3,
                ),
              ),
            ),
          if (bundle != null) ...[
            NetPositionCard(bundle: bundle),
            const SizedBox(height: 24),
            BucketBreakdown(buckets: bundle.buckets),
            const SizedBox(height: 24),
            SurpriseList(bundle: bundle),
            if (showCloseOut) ...[
              const SizedBox(height: 24),
              CloseOut(month: state.month, closed: bundle.closed),
            ],
            const SizedBox(height: 24),
            ZoomToYearCard(onTap: onZoomToYear),
          ],
        ],
      ),
    );
  }
}
