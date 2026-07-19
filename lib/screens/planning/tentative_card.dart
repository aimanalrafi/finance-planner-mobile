import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'shared.dart';

/// Tentative expenses card (dashed): confirm (→ tentative:false) or delete.
class TentativeCard extends StatefulWidget {
  final List<Expense> tentative;
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const TentativeCard({
    super.key,
    required this.tentative,
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<TentativeCard> createState() => _TentativeCardState();
}

class _TentativeCardState extends State<TentativeCard> {
  int? _busyId;
  String? _err;

  Future<void> _confirm(int id) async {
    setState(() {
      _busyId = id;
      _err = null;
    });
    final state = context.read<AppState>();
    try {
      await state.api.updateExpense(id, {'tentative': false});
      await state.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _remove(int id) async {
    setState(() {
      _busyId = id;
      _err = null;
    });
    final state = context.read<AppState>();
    try {
      await state.api.deleteExpense(id);
      await state.refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  void _add() {
    showFHSheet<void>(
      context,
      title: 'Add tentative expense',
      builder: (ctx) => _AddTentativeForm(
        month: widget.month,
        categories: widget.categories,
        settings: widget.settings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final household = widget.settings.isHousehold;
    return FHCard(
      dashedStyle: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.help_outline, size: 20, color: FH.amber),
              SizedBox(width: 8),
              Text('Tentative',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'These expenses are anticipated but not yet committed to this month’s plan.',
            style: TextStyle(fontSize: 13, color: FH.muted),
          ),
          const SizedBox(height: 12),
          if (widget.tentative.isEmpty)
            const Text('Nothing tentative right now.',
                style: TextStyle(fontSize: 13, color: FH.faint)),
          for (final t in widget.tentative)
            Container(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: FH.line)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  _CheckBox(
                    key: ValueKey('confirm-tentative-${t.id}'),
                    onTap: _busyId == t.id ? null : () => _confirm(t.id),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(t.name,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w500)),
                        if (household &&
                            widget.settings.ownerLabel(t.ownerTag).isNotEmpty)
                          FHChip(widget.settings.ownerLabel(t.ownerTag)),
                      ],
                    ),
                  ),
                  Text(euro(t.amount),
                      style: FH.mono.copyWith(fontSize: 14)),
                  IconButton(
                    onPressed: _busyId == t.id ? null : () => _remove(t.id),
                    icon:
                        const Icon(Icons.close, size: 18, color: FH.faint),
                    tooltip: 'Delete ${t.name}',
                  ),
                ],
              ),
            ),
          if (_err != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(_err!),
          ],
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _add,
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
                  Text('Add',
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

class _CheckBox extends StatelessWidget {
  final VoidCallback? onTap;
  const _CheckBox({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: FH.line, width: 2),
          ),
          child: const Icon(Icons.check, size: 14, color: Colors.transparent),
        ),
      );
}

class _AddTentativeForm extends StatefulWidget {
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const _AddTentativeForm({
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<_AddTentativeForm> createState() => _AddTentativeFormState();
}

class _AddTentativeFormState extends State<_AddTentativeForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  late int _categoryId;
  late String? _owner;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _categoryId =
        widget.categories.isNotEmpty ? widget.categories.first.id : 0;
    _owner = widget.settings.isHousehold ? 'joint' : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = parseAmount(_amount.text);
    if (_name.text.trim().isEmpty || amount == null || amount == 0 ||
        _categoryId == 0) {
      setState(() => _err = 'Enter a name, amount and category.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final household = widget.settings.isHousehold;
    final state = context.read<AppState>();
    final nav = Navigator.of(context);
    try {
      await state.api.addExpense({
        'month': widget.month,
        'category_id': _categoryId,
        'name': _name.text.trim(),
        'amount': amount,
        'owner_tag': household ? _owner : null,
        'tentative': true,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetLabel('Name'),
        SheetTextField(
            controller: _name, hint: 'e.g. Concert Tickets', autofocus: true),
        const SizedBox(height: 16),
        const SheetLabel('Amount'),
        CurrencyField(controller: _amount),
        const SizedBox(height: 16),
        const SheetLabel('Category'),
        CategoryDropdown(
          categories: widget.categories,
          value: _categoryId,
          onChanged: (v) => setState(() => _categoryId = v),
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
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Adding…' : 'Add tentative'),
          ),
        ),
      ],
    );
  }
}
