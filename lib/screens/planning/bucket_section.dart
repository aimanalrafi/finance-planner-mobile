import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/icon_map.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'icon_picker.dart';
import 'shared.dart';

/// One collapsible bucket card (Needs / Wants / Savings & Investments).
class BucketSection extends StatefulWidget {
  final PlanBucketMeta meta;
  final BucketSummary? summary;
  final List<CategoryMonth> categories;
  final double income;
  final Settings settings;
  final Map<int, double> draft;
  final void Function(int id, double value) onPlanChanged;
  const BucketSection({
    super.key,
    required this.meta,
    required this.summary,
    required this.categories,
    required this.income,
    required this.settings,
    required this.draft,
    required this.onPlanChanged,
  });

  @override
  State<BucketSection> createState() => _BucketSectionState();
}

class _BucketSectionState extends State<BucketSection> {
  bool _open = true;

  double _plannedOf(CategoryMonth c) => widget.draft[c.id] ?? c.planned;

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    final income = widget.income;
    final bucketTotal = widget.categories
        .fold<double>(0, (s, c) => s + _plannedOf(c) + c.autoPlanned);
    final livePct = income > 0 ? (bucketTotal / income) * 100 : 0.0;
    final target = widget.summary?.targetPct ?? 0;

    return Container(
      width: double.infinity,
      decoration: FH.cardBox,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 40,
                    decoration: BoxDecoration(
                      color: meta.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: meta.chipBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(meta.icon, size: 22, color: meta.chipText),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(meta.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                        Text(meta.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: FH.faint)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(euro(bucketTotal),
                          style: FH.mono
                              .copyWith(fontWeight: FontWeight.w600)),
                      Text(
                        '${livePct.round()}% of income',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: proximityColor(livePct.toDouble(),
                              target.toDouble()),
                        ),
                      ),
                    ],
                  ),
                  Icon(_open ? Icons.expand_less : Icons.expand_more,
                      color: FH.muted),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('Target ${target.round()}%',
                        style: FH.labelCaps),
                  ),
                  if (widget.categories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('No categories yet.',
                          style: TextStyle(fontSize: 13, color: FH.faint)),
                    ),
                  for (final c in widget.categories)
                    _CategoryRow(
                      cat: c,
                      meta: meta,
                      settings: widget.settings,
                      plannedValue: _plannedOf(c),
                      onEdit: () => _editPlan(c),
                    ),
                  const SizedBox(height: 12),
                  _DashedButton(
                    icon: Icons.add,
                    label: 'Add Category',
                    onTap: _addCategory,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _editPlan(CategoryMonth c) async {
    await showFHSheet<void>(
      context,
      title: 'Plan for ${c.name}',
      builder: (ctx) => _PlanEditForm(
        initial: _plannedOf(c),
        onSave: (v) {
          widget.onPlanChanged(c.id, v);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  Future<void> _addCategory() async {
    await showFHSheet<void>(
      context,
      title: 'New ${widget.meta.name} category',
      builder: (ctx) => _AddCategoryForm(
        bucket: widget.meta.bucket,
        settings: widget.settings,
      ),
    );
  }
}

/// Small edit sheet for a category's planned amount; owns its own controller.
class _PlanEditForm extends StatefulWidget {
  final double initial;
  final ValueChanged<double> onSave;
  const _PlanEditForm({required this.initial, required this.onSave});

  @override
  State<_PlanEditForm> createState() => _PlanEditFormState();
}

class _PlanEditFormState extends State<_PlanEditForm> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: widget.initial.toStringAsFixed(2).replaceAll('.', ','));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetLabel('Planned amount'),
          CurrencyField(controller: _controller, large: true, autofocus: true),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () =>
                  widget.onSave(parseAmount(_controller.text) ?? 0),
              child: const Text('Save'),
            ),
          ),
        ],
      );
}

class _CategoryRow extends StatelessWidget {
  final CategoryMonth cat;
  final PlanBucketMeta meta;
  final Settings settings;
  final double plannedValue;
  final VoidCallback onEdit;
  const _CategoryRow({
    required this.cat,
    required this.meta,
    required this.settings,
    required this.plannedValue,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final household = settings.isHousehold;
    final total = plannedValue + cat.autoPlanned;
    final hasAuto =
        cat.instalmentItems.isNotEmpty || cat.recurringItems.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: FH.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: meta.chipBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  cat.isBuffer ? Icons.shield_outlined : iconFor(cat.icon),
                  size: 18,
                  color: meta.chipText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(cat.name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    if (household && settings.ownerLabel(cat.ownerTag).isNotEmpty)
                      FHChip(settings.ownerLabel(cat.ownerTag)),
                    if (cat.isBuffer)
                      const FHChip('BUFFER', bg: FH.lav, fg: FH.navy),
                    if (cat.investType != null && cat.investType!.isNotEmpty)
                      FHChip(cat.investType!, bg: FH.cream, fg: FH.amber),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                key: ValueKey('plan-${cat.id}'),
                onTap: onEdit,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    euro(plannedValue),
                    style: FH.mono.copyWith(
                        fontWeight: FontWeight.w600, color: FH.navy),
                  ),
                ),
              ),
            ],
          ),
          if (hasAuto) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: Column(
                children: [
                  for (final it in cat.instalmentItems)
                    _AutoRow(
                      icon: Icons.credit_card_outlined,
                      name: it.name,
                      trailing: '${euro(it.amount)}/mo',
                    ),
                  for (final it in cat.recurringItems)
                    _AutoRow(
                      icon: Icons.event_repeat_outlined,
                      name: it.name,
                      trailing: euro(it.amount),
                    ),
                ],
              ),
            ),
          ],
          if (cat.actual > 0 || total > 0) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FHProgressBar(
                      value: cat.actual,
                      max: total,
                      color: meta.tone,
                      height: 5),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${euro(cat.actual)} spent',
                          style: FH.mono
                              .copyWith(fontSize: 10, color: FH.faint)),
                      Text('of ${euro(total)}',
                          style: FH.mono
                              .copyWith(fontSize: 10, color: FH.faint)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AutoRow extends StatelessWidget {
  final IconData icon;
  final String name;
  final String trailing;
  const _AutoRow(
      {required this.icon, required this.name, required this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(icon, size: 15, color: FH.faint),
            const SizedBox(width: 6),
            Expanded(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: FH.muted)),
            ),
            const AutoChip(),
            const SizedBox(width: 8),
            Text(trailing,
                style: FH.mono.copyWith(fontSize: 12, color: FH.faint)),
          ],
        ),
      );
}

class _DashedButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _DashedButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: FH.dashedish,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: FH.muted),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: FH.muted)),
            ],
          ),
        ),
      );
}

/// Add-category form body (lives inside a bottom sheet).
class _AddCategoryForm extends StatefulWidget {
  final String bucket;
  final Settings settings;
  const _AddCategoryForm({required this.bucket, required this.settings});

  @override
  State<_AddCategoryForm> createState() => _AddCategoryFormState();
}

class _AddCategoryFormState extends State<_AddCategoryForm> {
  final _name = TextEditingController();
  final _investType = TextEditingController();
  String _icon = 'home';
  String _owner = 'joint';
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _investType.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _err = 'Enter a category name.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final household = widget.settings.isHousehold;
    final isSavings = widget.bucket == 'savings';
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    try {
      await state.api.addCategory({
        'bucket': widget.bucket,
        'name': _name.text.trim(),
        'icon': _icon,
        'owner_tag': household ? _owner : null,
        'invest_type':
            isSavings && _investType.text.trim().isNotEmpty
                ? _investType.text.trim()
                : null,
      });
      nav.pop();
      await state.refresh();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _err = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final household = widget.settings.isHousehold;
    final isSavings = widget.bucket == 'savings';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetLabel('Name'),
        SheetTextField(
            controller: _name, hint: 'e.g. Groceries', autofocus: true),
        const SizedBox(height: 16),
        const SheetLabel('Icon'),
        IconPicker(value: _icon, onChanged: (v) => setState(() => _icon = v)),
        if (household) ...[
          const SizedBox(height: 16),
          const SheetLabel('Owner'),
          OwnerSelector(
            options: ownerOptions(widget.settings),
            value: _owner,
            onChanged: (v) => setState(() => _owner = v),
          ),
        ],
        if (isSavings) ...[
          const SizedBox(height: 16),
          const SheetLabel('Investment type (optional)'),
          SheetTextField(
              controller: _investType, hint: 'e.g. ETF, Emergency, Pension'),
        ],
        if (_err != null) ...[
          const SizedBox(height: 12),
          ErrorBanner(_err!),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Adding…' : 'Add category'),
          ),
        ),
      ],
    );
  }
}
