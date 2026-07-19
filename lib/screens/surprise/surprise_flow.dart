import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/icon_map.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'impact_gauge.dart';

const _bucketOrder = ['needs', 'wants', 'savings'];

/// Opens the 3-step "surprise expense" wizard in a full-height sheet.
///
/// The sheet route sits above the [AppState] provider, so we capture the
/// state from the outer [context] and hand it to the wizard directly.
Future<void> showSurpriseFlow(BuildContext context) async {
  final state = context.read<AppState>();
  await showFHSheet<void>(
    context,
    title: 'Something came up?',
    builder: (ctx) => _SurpriseWizard(state: state),
  );
}

/// FHChip tinted for a bucket tone (Needs=navy, Wants=emerald, Savings=amber).
FHChip _bucketChip(String bucket) => switch (bucket) {
      'wants' => FHChip(bucketLabel(bucket), bg: FH.mint, fg: FH.emeraldDeep),
      'savings' => FHChip(bucketLabel(bucket), bg: FH.cream, fg: FH.amber),
      _ => FHChip(bucketLabel(bucket)),
    };

/// A single "where should it come from?" suggestion row's editable state.
class _Take {
  final int categoryId;
  final double remaining;
  final TextEditingController controller;
  bool checked;
  _Take({
    required this.categoryId,
    required this.remaining,
    required this.controller,
    required this.checked,
  });
}

class _SurpriseWizard extends StatefulWidget {
  final AppState state;
  const _SurpriseWizard({required this.state});

  @override
  State<_SurpriseWizard> createState() => _SurpriseWizardState();
}

class _SurpriseWizardState extends State<_SurpriseWizard> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();

  int _step = 1;
  int? _categoryId;
  String? _ownerTag;
  SurprisePreview? _preview;
  List<_Take> _rows = [];
  String _summary = '';
  bool _busy = false;
  String? _err;

  AppState get _state => widget.state;
  Settings? get _settings => _state.settings;
  bool get _household => _settings?.isHousehold ?? false;

  List<CategoryMonth> get _categories =>
      (_state.bundle?.categories ?? []).where((c) => !c.archived).toList();

  double get _amount => parseAmount(_amountCtrl.text) ?? 0;

  bool get _step1Valid =>
      _nameCtrl.text.trim().isNotEmpty && _amount > 0 && _categoryId != null;

  double get _covered {
    var sum = 0.0;
    for (final r in _rows) {
      if (r.checked) sum += parseAmount(r.controller.text) ?? 0;
    }
    return sum;
  }

  bool get _fullyCovered =>
      _preview != null && _covered + 1e-6 >= _preview!.amount;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  // Pre-check suggestions top-down until their cumulative take covers the
  // amount, mirroring the web app's initial selection.
  void _initRows(SurprisePreview p) {
    var acc = 0.0;
    final list = <_Take>[];
    for (final s in p.suggestions) {
      final checked = acc < p.amount && s.take > 0;
      if (checked) acc += s.take;
      list.add(_Take(
        categoryId: s.categoryId,
        remaining: s.remaining,
        controller: TextEditingController(text: s.take > 0 ? _fmtTake(s.take) : ''),
        checked: checked,
      ));
    }
    _rows = list;
  }

  Future<void> _seeImpact() async {
    if (!_step1Valid) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final p =
          await _state.api.surprisePreview(_state.month, _categoryId!, _amount);
      _initRows(p);
      if (!mounted) return;
      setState(() {
        _preview = p;
        _step = 2;
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _busy = false;
      });
    }
  }

  void _onTakeChanged(_Take row, String v) {
    final n = parseAmount(v);
    if (n != null && n > row.remaining) {
      final clamped = _fmtTake(row.remaining);
      row.controller.value = TextEditingValue(
        text: clamped,
        selection: TextSelection.collapsed(offset: clamped.length),
      );
    }
    setState(() {});
  }

  Future<void> _apply({required bool withMoves}) async {
    final p = _preview;
    if (p == null || _categoryId == null) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    final moves = <({int fromCategoryId, double amount})>[
      if (withMoves)
        for (final r in _rows)
          if (r.checked && (parseAmount(r.controller.text) ?? 0) > 0)
            (fromCategoryId: r.categoryId, amount: parseAmount(r.controller.text)!),
    ];
    try {
      await _state.api.surpriseApply(
        month: _state.month,
        name: _nameCtrl.text.trim(),
        categoryId: _categoryId!,
        amount: _amount,
        ownerTag: _household ? _ownerTag : null,
        moves: moves,
      );
      final catName = _state.bundle?.category(_categoryId!)?.name ?? 'the category';
      final moveText = moves.isEmpty
          ? ''
          : '; moved ${moves.map((m) => '${euro(m.amount, decimals: 0)} from '
              '${_state.bundle?.category(m.fromCategoryId)?.name ?? ''}').join(', ')}';
      if (!mounted) return;
      setState(() {
        _summary = 'Logged ${euro(_amount)} to $catName$moveText';
        _step = 3;
        _busy = false;
      });
      // refresh immediately so a barrier/X dismissal still shows fresh data
      unawaited(_state.refresh());
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    await _state.refresh();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_err != null) ...[
            ErrorBanner(_err!),
            const SizedBox(height: 16),
          ],
          switch (_step) {
            1 => _buildStep1(),
            2 => _buildStep2(),
            _ => _buildStep3(),
          },
        ],
      );

  // ---- Step 1: log it ---------------------------------------------------

  Widget _buildStep1() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _caption('What happened?'),
          const SizedBox(height: 6),
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'e.g. Car repair, Vet visit',
            ),
          ),
          const SizedBox(height: 20),
          _caption('How much?'),
          const SizedBox(height: 6),
          CurrencyField(
            controller: _amountCtrl,
            amber: true,
            large: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          _caption('Which category?'),
          const SizedBox(height: 8),
          if (_categories.isEmpty)
            const Text('No categories yet.',
                style: TextStyle(color: FH.muted, fontSize: 14))
          else
            for (final b in _bucketOrder) _categoryGroup(b),
          if (_household) ...[
            const SizedBox(height: 20),
            _caption("Whose is it?"),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final tag in const ['p1', 'p2', 'joint'])
                  _pill(
                    label: _settings!.ownerLabel(tag),
                    active: _ownerTag == tag,
                    onTap: () => setState(
                        () => _ownerTag = _ownerTag == tag ? null : tag),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _step1Valid && !_busy ? _seeImpact : null,
            child: Text(_busy ? 'Calculating…' : 'See Impact'),
          ),
        ],
      );

  Widget _categoryGroup(String bucket) {
    final items = _categories.where((c) => c.bucket == bucket).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bucketLabel(bucket),
            style: const TextStyle(
                fontSize: 12, color: FH.faint, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in items)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _pill(
                      label: c.name,
                      active: c.id == _categoryId,
                      icon: iconFor(c.icon),
                      onTap: () => setState(() => _categoryId = c.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String label,
    required bool active,
    required VoidCallback onTap,
    IconData? icon,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? FH.navy : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? FH.navy : FH.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon,
                    size: 18, color: active ? Colors.white : FH.muted),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: active ? Colors.white : FH.ink,
                ),
              ),
            ],
          ),
        ),
      );

  // ---- Step 2: impact ---------------------------------------------------

  Widget _buildStep2() {
    final p = _preview!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: FH.cardBox,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _caption('${bucketLabel(p.bucket)} budget'),
                  _bucketChip(p.bucket),
                ],
              ),
              const SizedBox(height: 18),
              ImpactGauge(
                bucket: p.bucket,
                planned: p.bucketPlanned,
                before: p.bucketActualBefore,
                after: p.bucketActualAfter,
                overflow: p.overflow,
                amount: p.amount,
              ),
              const SizedBox(height: 16),
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 14, color: FH.ink),
                  children: [
                    TextSpan(text: 'This pushes ${bucketLabel(p.bucket)} to '),
                    TextSpan(
                      text: euro(p.bucketActualAfter),
                      style: FH.mono.copyWith(fontSize: 14),
                    ),
                    const TextSpan(text: ' of '),
                    TextSpan(
                      text: euro(p.bucketPlanned),
                      style: FH.mono.copyWith(fontSize: 14),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              if (p.overflow > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: FH.errorLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_rounded,
                          size: 16, color: FH.error),
                      const SizedBox(width: 6),
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(fontSize: 13, color: FH.error),
                          children: [
                            TextSpan(
                              text: euro(p.overflow, decimals: 0),
                              style: FH.mono
                                  .copyWith(fontSize: 13, color: FH.error),
                            ),
                            const TextSpan(text: ' over budget'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _caption('Where should it come from?'),
        const SizedBox(height: 8),
        if (p.suggestions.isEmpty)
          const Text(
            'No categories with spare room. You can still log it.',
            style: TextStyle(color: FH.muted, fontSize: 14),
          )
        else ...[
          for (var i = 0; i < p.suggestions.length; i++)
            _suggestionRow(p.suggestions[i], _rows[i]),
          const SizedBox(height: 6),
          Text(
            'Covered ${euro(_covered)} of ${euro(p.amount)}',
            style: FH.mono.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _fullyCovered ? FH.emerald : FH.amber,
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : () => _apply(withMoves: true),
          child: Text(_busy ? 'Adjusting…' : 'Confirm & Adjust Plan'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _busy ? null : () => _apply(withMoves: false),
          style: TextButton.styleFrom(
            foregroundColor: FH.muted,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Text('Skip — just log it',
              style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _suggestionRow(SurpriseSuggestion s, _Take row) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: row.checked ? FH.lav : Colors.white,
          borderRadius: BorderRadius.circular(FH.radiusField),
          border: Border.all(color: row.checked ? FH.navy : FH.line),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => row.checked = !row.checked),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: row.checked ? FH.navy : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: row.checked ? FH.navy : FH.line),
                ),
                child: Icon(Icons.check,
                    size: 16,
                    color: row.checked ? Colors.white : Colors.transparent),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => row.checked = !row.checked),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            s.categoryName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w500, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _bucketChip(s.bucket),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 12, color: FH.faint),
                        children: [
                          TextSpan(
                            text: euro(s.remaining, decimals: 0),
                            style: FH.mono
                                .copyWith(fontSize: 12, color: FH.faint),
                          ),
                          const TextSpan(text: ' available'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (row.checked) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 100,
                child: CurrencyField(
                  key: ValueKey('take-${s.categoryId}'),
                  controller: row.controller,
                  onChanged: (v) => _onTakeChanged(row, v),
                ),
              ),
            ],
          ],
        ),
      );

  // ---- Step 3: done -----------------------------------------------------

  Widget _buildStep3() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: FH.mint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 34, color: FH.emerald),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Plan updated',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            _summary,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: FH.muted),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _finish,
            child: const Text('Done'),
          ),
        ],
      );

  Widget _caption(String text) => Text(text, style: FH.labelCaps);
}

/// Formats a take amount without noisy trailing zeros (150 → "150", 12.5 →
/// "12,50"), matching the CurrencyField input formatter.
String _fmtTake(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v.toStringAsFixed(2).replaceAll('.', ',');
}
