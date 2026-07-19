import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

const List<(String, String)> _actionOptions = [
  ('rollover', 'Roll over'),
  ('save', 'To savings'),
  ('ignore', 'Ignore'),
];

/// Month close-out flow. Collapsed it is an emerald-outline prompt; expanded it
/// lists unspent budget with a per-category action, then commits via
/// `closeMonth`. When the month is already closed it shows a mint banner with a
/// Reopen action.
class CloseOut extends StatefulWidget {
  final String month;
  final bool closed;
  const CloseOut({super.key, required this.month, required this.closed});

  @override
  State<CloseOut> createState() => _CloseOutState();
}

class _CloseOutState extends State<CloseOut> {
  bool _expanded = false;
  bool _loading = false;
  bool _submitting = false;
  List<UnspentItem>? _rows;
  final Map<int, String> _actions = {};
  String? _error;

  ApiClient get _api => context.read<AppState>().api;

  Future<void> _expand() async {
    setState(() {
      _expanded = true;
      _error = null;
    });
    if (_rows != null) return;
    setState(() => _loading = true);
    try {
      final info = await _api.closeInfo(widget.month);
      final list = info.unspent.where((r) => r.unspent > 0).toList();
      if (!mounted) return;
      setState(() {
        _rows = list;
        for (final r in list) {
          _actions[r.categoryId] = 'ignore';
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final rows = _rows;
    if (rows == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _api.closeMonth(widget.month, [
        for (final r in rows)
          (
            categoryId: r.categoryId,
            action: _actions[r.categoryId] ?? 'ignore',
            amount: r.unspent,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _expanded = false;
        _rows = null;
      });
      await context.read<AppState>().refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  Future<void> _reopen() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _api.reopenMonth(widget.month);
      if (!mounted) return;
      await context.read<AppState>().refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = monthName(widget.month);
    if (widget.closed) return _closedBanner(name);
    if (!_expanded) return _collapsedPrompt(name);
    return _expandedCard(name);
  }

  Widget _closedBanner(String name) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: FH.mint,
          borderRadius: BorderRadius.circular(FH.radiusCard),
          border: Border.all(color: FH.mintStrong.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, size: 20, color: FH.emerald),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$name closed',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: FH.emeraldDeep,
                ),
              ),
            ),
            TextButton(
              onPressed: _submitting ? null : _reopen,
              child: const Text(
                'Reopen',
                style: TextStyle(fontSize: 13, color: FH.faint),
              ),
            ),
          ],
        ),
      );

  Widget _collapsedPrompt(String name) => GestureDetector(
        onTap: _expand,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(FH.radiusCard),
            border: Border.all(color: FH.emerald),
          ),
          child: Row(
            children: [
              const Icon(Icons.event_available, size: 20, color: FH.emerald),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Close out $name',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: FH.emeraldDeep,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, size: 22, color: FH.emerald),
            ],
          ),
        ),
      );

  Widget _expandedCard(String name) {
    final rows = _rows;
    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Close out $name',
                  style:
                      const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _expanded = false),
                child: const Icon(Icons.expand_less, size: 22, color: FH.muted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Loading unspent budget…',
                  style: TextStyle(fontSize: 13, color: FH.muted),
                ),
              ),
            )
          else if (rows != null && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'No unspent budget to distribute.',
                style: TextStyle(fontSize: 13, color: FH.muted),
              ),
            )
          else if (rows != null)
            for (var i = 0; i < rows.length; i++) ...[
              _UnspentRow(
                item: rows[i],
                action: _actions[rows[i].categoryId] ?? 'ignore',
                onChanged: (v) =>
                    setState(() => _actions[rows[i].categoryId] = v),
              ),
              if (i != rows.length - 1) const SizedBox(height: 16),
            ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(_error!),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: (_submitting || _loading || rows == null) ? null : _submit,
            child: Text(_submitting ? 'Closing…' : 'Close Month'),
          ),
        ],
      ),
    );
  }
}

class _UnspentRow extends StatelessWidget {
  final UnspentItem item;
  final String action;
  final ValueChanged<String> onChanged;
  const _UnspentRow({
    required this.item,
    required this.action,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                euro(item.unspent, sign: true),
                style: FH.mono.copyWith(
                  fontWeight: FontWeight.w700,
                  color: FH.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FHSegmented<String>(
            options: _actionOptions,
            value: action,
            onChanged: onChanged,
          ),
        ],
      );
}
