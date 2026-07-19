import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'review_helpers.dart';

/// The YEAR mode of the Review screen: a year stepper, a year-to-date strip,
/// a per-month table and a pure-Flutter actual-vs-planned bar chart.
/// Fetched summaries are cached per year in [cache], which is owned by the
/// parent so the cache survives switching back and forth to month mode.
class YearView extends StatefulWidget {
  final int initialYear;
  final ApiClient api;
  final Map<int, List<YearMonthSummary>> cache;
  final VoidCallback onBack;
  final ValueChanged<String> onSelectMonth;

  const YearView({
    super.key,
    required this.initialYear,
    required this.api,
    required this.cache,
    required this.onBack,
    required this.onSelectMonth,
  });

  @override
  State<YearView> createState() => _YearViewState();
}

class _YearViewState extends State<YearView> {
  late int _year;
  List<YearMonthSummary>? _data;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
    _load();
  }

  Future<void> _load({bool force = false}) async {
    final cached = widget.cache[_year];
    if (cached != null && !force) {
      setState(() => _data = cached);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.yearSummary(_year);
      widget.cache[_year] = data;
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not reach the server';
        _loading = false;
      });
    }
  }

  void _step(int delta) {
    setState(() {
      _year += delta;
      _data = widget.cache[_year];
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final totalIncome = data?.fold<double>(0, (s, m) => s + m.income) ?? 0;
    final totalSpent = data?.fold<double>(0, (s, m) => s + m.actual) ?? 0;
    final net = totalIncome - totalSpent;

    return RefreshIndicator(
      onRefresh: () => _load(force: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          _header(),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'INCOME YTD',
                  value: totalIncome,
                  color: FH.emerald,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'SPENT YTD',
                  value: totalSpent,
                  color: FH.ink,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'NET YTD',
                  value: net,
                  color: net >= 0 ? FH.emerald : FH.error,
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(_error!),
          ],
          if (_loading && data == null) ...[
            const SizedBox(height: 24),
            Center(
              child: Text(
                'Loading $_year…',
                style: const TextStyle(fontSize: 13, color: FH.muted),
              ),
            ),
          ],
          if (data != null) ...[
            const SizedBox(height: 16),
            _monthTable(data),
            const SizedBox(height: 16),
            _barChart(data),
            const SizedBox(height: 16),
            _legend(),
          ],
        ],
      ),
    );
  }

  Widget _header() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: widget.onBack,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: FH.line),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_view_month, size: 18, color: FH.muted),
                  SizedBox(width: 4),
                  Text(
                    'Month',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: FH.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              _RoundIconButton(
                icon: Icons.chevron_left,
                onTap: () => _step(-1),
              ),
              SizedBox(
                width: 60,
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: FH.mono.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _RoundIconButton(
                icon: Icons.chevron_right,
                onTap: () => _step(1),
              ),
            ],
          ),
        ],
      );

  Widget _monthTable(List<YearMonthSummary> data) => FHCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FH.radiusCard),
          child: Column(
            children: [
              for (var i = 0; i < data.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: FH.line),
                YearMonthRow(
                  summary: data[i],
                  onTap: () => widget.onSelectMonth(data[i].month),
                ),
              ],
            ],
          ),
        ),
      );

  Widget _barChart(List<YearMonthSummary> data) {
    var maxActual = 1.0;
    for (final m in data) {
      maxActual = math.max(maxActual, math.max(m.actual, m.planned));
    }
    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Actual vs Planned', style: FH.labelCaps),
          const SizedBox(height: 16),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final m in data)
                  YearBarColumn(
                    summary: m,
                    maxValue: maxActual,
                    onTap: () => widget.onSelectMonth(m.month),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final b in kBucketOrder) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: bucketMeta(b).color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              bucketMeta(b).label,
              style: const TextStyle(fontSize: 12, color: FH.muted),
            ),
            if (b != kBucketOrder.last) const SizedBox(width: 16),
          ],
        ],
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => FHCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: FH.labelCaps.copyWith(fontSize: 10),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                euro(value, decimals: 0),
                style: FH.mono.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
}

/// One tappable row in the year month table.
class YearMonthRow extends StatelessWidget {
  final YearMonthSummary summary;
  final VoidCallback onTap;
  const YearMonthRow({
    super.key,
    required this.summary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final over = summary.actual > summary.planned;
    final hasData = summary.actual > 0 || summary.planned > 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 60,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      shortMonthName(summary.month),
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: FH.muted,
                      ),
                    ),
                  ),
                  if (summary.closed) ...[
                    const SizedBox(width: 4),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: FH.emerald,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'P ${euro(summary.planned, decimals: 0)}',
                        style: FH.mono.copyWith(fontSize: 12, color: FH.faint),
                      ),
                      const Spacer(),
                      Text(
                        'A ${euro(summary.actual, decimals: 0)}',
                        style: FH.mono.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: !hasData
                              ? FH.faint
                              : over
                                  ? FH.error
                                  : FH.emerald,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _MiniBar(buckets: summary.buckets),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBar extends StatelessWidget {
  final List<BucketSummary> buckets;
  const _MiniBar({required this.buckets});

  @override
  Widget build(BuildContext context) {
    final parts = bucketProportions(buckets);
    final hasData = parts.any((p) => p.pct > 0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        child: hasData
            ? LayoutBuilder(
                builder: (context, c) => Row(
                  children: [
                    for (final p in parts)
                      if (p.pct > 0)
                        Container(
                          width: c.maxWidth * p.pct / 100,
                          color: bucketMeta(p.bucket).color,
                        ),
                  ],
                ),
              )
            : Container(color: FH.lav),
      ),
    );
  }
}

/// One column of the pure-Flutter actual-vs-planned bar chart.
class YearBarColumn extends StatelessWidget {
  final YearMonthSummary summary;
  final double maxValue;
  final VoidCallback onTap;
  const YearBarColumn({
    super.key,
    required this.summary,
    required this.maxValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final over = summary.actual > summary.planned;
    final hasData = summary.actual > 0;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final barH = hasData
                        ? math.max(summary.actual / maxValue * c.maxHeight, 3.0)
                        : 3.0;
                    final planBottom = summary.planned > 0
                        ? summary.planned / maxValue * c.maxHeight
                        : null;
                    return Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        if (planBottom != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: planBottom.clamp(0.0, c.maxHeight),
                            child: DashedDivider(
                              color: FH.navySoft.withValues(alpha: 0.4),
                            ),
                          ),
                        Container(
                          width: double.infinity,
                          height: barH,
                          decoration: BoxDecoration(
                            color: !hasData
                                ? FH.lav
                                : over
                                    ? FH.error
                                    : FH.emerald,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              shortMonthName(summary.month).substring(0, 1),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: FH.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: FH.line),
          ),
          child: Icon(icon, size: 20, color: FH.muted),
        ),
      );
}
