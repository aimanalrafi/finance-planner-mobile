import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/icon_map.dart';
import '../../core/months.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'icon_picker.dart';
import 'shared.dart';

/// Active instalments list + add/edit sheet.
class InstalmentsSection extends StatelessWidget {
  final List<Instalment> instalments;
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const InstalmentsSection({
    super.key,
    required this.instalments,
    required this.month,
    required this.categories,
    required this.settings,
  });

  void _openSheet(BuildContext context, Instalment? editing) {
    showFHSheet<void>(
      context,
      title: editing == null ? 'New instalment' : 'Edit instalment',
      builder: (ctx) => _InstalmentForm(
        editing: editing,
        month: month,
        categories: categories,
        settings: settings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final household = settings.isHousehold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Active Instalments',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            if (instalments.isNotEmpty)
              FHChip(
                '${instalments.length} payment${instalments.length == 1 ? '' : 's'} this month',
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (instalments.isEmpty)
          const Text('No instalments active this month.',
              style: TextStyle(fontSize: 13, color: FH.faint)),
        for (final i in instalments) ...[
          _InstalmentCard(
            instalment: i,
            household: household,
            settings: settings,
            onTap: () => _openSheet(context, i),
          ),
          const SizedBox(height: 12),
        ],
        GestureDetector(
          onTap: () => _openSheet(context, null),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: FH.dashedish,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, size: 18, color: FH.muted),
                SizedBox(width: 6),
                Text('Add instalment',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: FH.muted)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InstalmentCard extends StatelessWidget {
  final Instalment instalment;
  final bool household;
  final Settings settings;
  final VoidCallback onTap;
  const _InstalmentCard({
    required this.instalment,
    required this.household,
    required this.settings,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final i = instalment;
    final pips = i.months.clamp(0, 12);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(FH.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: FH.cardBox,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: FH.navy,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconFor(i.icon),
                  size: 22, color: FH.mintStrong),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(i.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 6),
                      Text('(Split ${i.months})',
                          style:
                              const TextStyle(fontSize: 12, color: FH.faint)),
                      if (household &&
                          settings.ownerLabel(i.ownerTag).isNotEmpty) ...[
                        const SizedBox(width: 6),
                        FHChip(settings.ownerLabel(i.ownerTag)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var d = 0; d < pips; d++)
                        Container(
                          margin: const EdgeInsets.only(right: 4),
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: d < i.paidCount ? FH.navy : FH.line,
                            shape: BoxShape.circle,
                          ),
                        ),
                      if (i.months > 12)
                        Text('${i.paidCount} of ${i.months}',
                            style: const TextStyle(
                                fontSize: 10, color: FH.faint)),
                      const SizedBox(width: 4),
                      if (i.endMonth.isNotEmpty)
                        Text('ends ${monthLabel(i.endMonth)}',
                            style: const TextStyle(
                                fontSize: 11, color: FH.faint)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(euro(i.monthly),
                style: FH.mono.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _InstalmentForm extends StatefulWidget {
  final Instalment? editing;
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const _InstalmentForm({
    required this.editing,
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<_InstalmentForm> createState() => _InstalmentFormState();
}

class _InstalmentFormState extends State<_InstalmentForm> {
  late final TextEditingController _name;
  late final TextEditingController _total;
  late String _icon;
  late int _months;
  late String _startMonth;
  late int _categoryId;
  late String? _owner;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _name = TextEditingController(text: e?.name ?? '');
    _total =
        TextEditingController(text: e != null ? e.total.toStringAsFixed(2).replaceAll('.', ',') : '');
    _icon = e?.icon ?? 'credit_card';
    _months = e?.months ?? 3;
    _startMonth = e?.startMonth ?? widget.month;
    _categoryId = e?.categoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : 0);
    _owner = e?.ownerTag ?? (widget.settings.isHousehold ? 'joint' : null);
  }

  @override
  void dispose() {
    _name.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final total = parseAmount(_total.text);
    if (_name.text.trim().isEmpty || total == null || total == 0 ||
        _categoryId == 0) {
      setState(() => _err = 'Enter a name, total and category.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final household = widget.settings.isHousehold;
    final body = {
      'name': _name.text.trim(),
      'icon': _icon,
      'category_id': _categoryId,
      'total': total,
      'months': _months,
      'start_month': _startMonth,
      'owner_tag': household ? _owner : null,
    };
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    try {
      if (widget.editing != null) {
        await state.api.updateInstalment(widget.editing!.id, body);
      } else {
        await state.api.addInstalment(body);
      }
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

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    try {
      await state.api.deleteInstalment(widget.editing!.id);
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
    final total = parseAmount(_total.text) ?? 0;
    final monthly = _months > 0 ? total / _months : 0;
    final household = widget.settings.isHousehold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetLabel('Name'),
        SheetTextField(
            controller: _name, hint: 'e.g. Tokyo Flights', autofocus: true),
        const SizedBox(height: 16),
        const SheetLabel('Total amount'),
        CurrencyField(
            controller: _total,
            large: true,
            onChanged: (_) => setState(() {})),
        const SizedBox(height: 16),
        const SheetLabel('Split over'),
        Row(
          children: [
            _StepButton(
                icon: Icons.remove,
                onTap: () =>
                    setState(() => _months = (_months - 1).clamp(1, 120))),
            Expanded(
              child: Column(
                children: [
                  Text('$_months months',
                      style: FH.mono.copyWith(
                          fontSize: 18, fontWeight: FontWeight.w600)),
                  Text('${euro(monthly)}/month',
                      style: FH.mono
                          .copyWith(fontSize: 12, color: FH.emeraldDeep)),
                ],
              ),
            ),
            _StepButton(
                icon: Icons.add,
                onTap: () =>
                    setState(() => _months = (_months + 1).clamp(1, 120))),
          ],
        ),
        const SizedBox(height: 16),
        const SheetLabel('Start month'),
        _MonthPicker(
          month: _startMonth,
          onChanged: (m) => setState(() => _startMonth = m),
        ),
        const SizedBox(height: 16),
        const SheetLabel('Category'),
        CategoryDropdown(
          categories: widget.categories,
          value: _categoryId,
          onChanged: (v) => setState(() => _categoryId = v),
        ),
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
        if (_err != null) ...[
          const SizedBox(height: 12),
          ErrorBanner(_err!),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            if (widget.editing != null) ...[
              _DeleteButton(onTap: _busy ? null : _delete),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy
                    ? 'Saving…'
                    : widget.editing != null
                        ? 'Save changes'
                        : 'Add instalment'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: FH.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: FH.muted),
          ),
        ),
      );
}

class _MonthPicker extends StatelessWidget {
  final String month;
  final ValueChanged<String> onChanged;
  const _MonthPicker({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(FH.radiusField),
          border: Border.all(color: FH.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => onChanged(addMonths(month, -1)),
              icon: const Icon(Icons.chevron_left, color: FH.muted),
            ),
            Text(monthLabel(month),
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600)),
            IconButton(
              onPressed: () => onChanged(addMonths(month, 1)),
              icon: const Icon(Icons.chevron_right, color: FH.muted),
            ),
          ],
        ),
      );
}

class _DeleteButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _DeleteButton({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: FH.errorLight,
        borderRadius: BorderRadius.circular(FH.radiusField),
        child: InkWell(
          borderRadius: BorderRadius.circular(FH.radiusField),
          onTap: onTap,
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.delete_outline, color: FH.error),
          ),
        ),
      );
}
