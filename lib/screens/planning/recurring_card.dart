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
import 'shared.dart';

List<int> _prefillFor(String schedule, int currentMonthNum) {
  switch (schedule) {
    case 'quarterly':
      return [1, 4, 7, 10];
    case 'semester':
      return [4, 10];
    case 'annual':
      return [currentMonthNum];
    default:
      return [];
  }
}

/// Yearly & Recurring card: loads api.recurring() and lets the user add/edit.
class RecurringCard extends StatefulWidget {
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const RecurringCard({
    super.key,
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<RecurringCard> createState() => _RecurringCardState();
}

class _RecurringCardState extends State<RecurringCard> {
  List<Recurring> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await context.read<AppState>().api.recurring();
      if (mounted) {
        setState(() {
          _items = items;
          _loading = false;
        });
      }
    } on ApiException {
      if (mounted) {
        setState(() {
          _items = [];
          _loading = false;
        });
      }
    }
  }

  Future<void> _openSheet(Recurring? editing) async {
    await showFHSheet<void>(
      context,
      title: editing == null ? 'New recurring expense' : 'Edit recurring',
      builder: (ctx) => _RecurringForm(
        editing: editing,
        month: widget.month,
        categories: widget.categories,
        settings: widget.settings,
      ),
    );
    await _load();
    if (mounted) await context.read<AppState>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final household = widget.settings.isHousehold;
    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.event_repeat_outlined, size: 20, color: FH.navySoft),
              SizedBox(width: 8),
              Text('Yearly & Recurring',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Text('Loading…',
                style: TextStyle(fontSize: 13, color: FH.faint)),
          if (!_loading && _items.isEmpty)
            const Text('No recurring expenses yet.',
                style: TextStyle(fontSize: 13, color: FH.faint)),
          for (final r in _items)
            InkWell(
              onTap: () => _openSheet(r),
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: FH.line)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: FH.lav,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(iconFor(r.icon), size: 18, color: FH.navy),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(r.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                              ),
                              if (household &&
                                  widget.settings
                                      .ownerLabel(r.ownerTag)
                                      .isNotEmpty) ...[
                                const SizedBox(width: 6),
                                FHChip(widget.settings.ownerLabel(r.ownerTag)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              FHChip(
                                r.schedule[0].toUpperCase() +
                                    r.schedule.substring(1),
                                bg: FH.slateSurface,
                                fg: FH.muted,
                              ),
                              const SizedBox(width: 8),
                              for (var m = 0; m < 12; m++)
                                SizedBox(
                                  width: 12,
                                  child: Text(
                                    monthLetters[m],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: r.dueMonths.contains(m + 1)
                                          ? FH.navy
                                          : FH.line,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(euro(r.amount),
                        style: FH.mono.copyWith(fontSize: 14)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _openSheet(null),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(FH.radiusField),
                border: Border.all(
                    color: const Color(0xFFC5C6CF), width: 1.5),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, size: 18, color: FH.muted),
                  SizedBox(width: 6),
                  Text('Add recurring',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: FH.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringForm extends StatefulWidget {
  final Recurring? editing;
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const _RecurringForm({
    required this.editing,
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<_RecurringForm> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late String _schedule;
  late List<int> _dueMonths;
  late int _categoryId;
  late String? _owner;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _name = TextEditingController(text: e?.name ?? '');
    _amount = TextEditingController(
        text: e != null ? e.amount.toStringAsFixed(2).replaceAll('.', ',') : '');
    _schedule = e?.schedule ?? 'annual';
    _dueMonths =
        e?.dueMonths ?? _prefillFor('annual', monthNumber(widget.month));
    _categoryId = e?.categoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : 0);
    _owner = e?.ownerTag ?? (widget.settings.isHousehold ? 'joint' : null);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _pickSchedule(String s) {
    setState(() {
      _schedule = s;
      if (s != 'custom') _dueMonths = _prefillFor(s, monthNumber(widget.month));
    });
  }

  void _toggleMonth(int m) {
    setState(() {
      if (_dueMonths.contains(m)) {
        _dueMonths = _dueMonths.where((x) => x != m).toList();
      } else {
        _dueMonths = [..._dueMonths, m]..sort();
      }
    });
  }

  Future<void> _submit() async {
    final amount = parseAmount(_amount.text);
    if (_name.text.trim().isEmpty ||
        amount == null ||
        amount == 0 ||
        _categoryId == 0 ||
        _dueMonths.isEmpty) {
      setState(() =>
          _err = 'Enter a name, amount, category and at least one due month.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final household = widget.settings.isHousehold;
    final body = {
      'name': _name.text.trim(),
      'category_id': _categoryId,
      'amount': amount,
      'schedule': _schedule,
      'due_months': _dueMonths,
      'owner_tag': household ? _owner : null,
    };
    try {
      final api = context.read<AppState>().api;
      if (widget.editing != null) {
        await api.updateRecurring(widget.editing!.id, body);
      } else {
        await api.addRecurring(body);
      }
      if (mounted) Navigator.of(context).pop();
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
    try {
      await context.read<AppState>().api.deleteRecurring(widget.editing!.id);
      if (mounted) Navigator.of(context).pop();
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetLabel('Name'),
        SheetTextField(
            controller: _name, hint: 'e.g. Car Insurance', autofocus: true),
        const SizedBox(height: 16),
        const SheetLabel('Amount per occurrence'),
        CurrencyField(controller: _amount),
        const SizedBox(height: 16),
        const SheetLabel('Category'),
        CategoryDropdown(
          categories: widget.categories,
          value: _categoryId,
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: 16),
        const SheetLabel('Schedule'),
        FHSegmented<String>(
          value: _schedule,
          onChanged: _pickSchedule,
          options: const [
            ('annual', 'Annual'),
            ('quarterly', 'Quarterly'),
            ('semester', 'Semester'),
            ('custom', 'Custom'),
          ],
        ),
        const SizedBox(height: 16),
        const SheetLabel('Due months'),
        GridView.count(
          crossAxisCount: 6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (var i = 0; i < 12; i++)
              GestureDetector(
                onTap: () => _toggleMonth(i + 1),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _dueMonths.contains(i + 1)
                        ? FH.navy
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _dueMonths.contains(i + 1) ? FH.navy : FH.line,
                    ),
                  ),
                  child: Text(
                    monthLetters[i],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color:
                          _dueMonths.contains(i + 1) ? Colors.white : FH.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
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
              Material(
                color: FH.errorLight,
                borderRadius: BorderRadius.circular(FH.radiusField),
                child: InkWell(
                  borderRadius: BorderRadius.circular(FH.radiusField),
                  onTap: _busy ? null : _delete,
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(Icons.delete_outline, color: FH.error),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy
                    ? 'Saving…'
                    : widget.editing != null
                        ? 'Save changes'
                        : 'Add recurring'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
