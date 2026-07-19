import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'shared.dart';

String _todayIso() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Opens the "Log expense" sheet used by the planning FAB.
void showAddExpenseSheet(
  BuildContext context, {
  required String month,
  required List<CategoryMonth> categories,
  required Settings settings,
}) {
  showFHSheet<void>(
    context,
    title: 'Log expense',
    builder: (ctx) => _AddExpenseForm(
      month: month,
      categories: categories,
      settings: settings,
    ),
  );
}

class _AddExpenseForm extends StatefulWidget {
  final String month;
  final List<CategoryMonth> categories;
  final Settings settings;
  const _AddExpenseForm({
    required this.month,
    required this.categories,
    required this.settings,
  });

  @override
  State<_AddExpenseForm> createState() => _AddExpenseFormState();
}

class _AddExpenseFormState extends State<_AddExpenseForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  late int _categoryId;
  late String? _owner;
  String _date = _todayIso();
  bool _tentative = false;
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

  Future<void> _pickDate() async {
    final parts = _date.split('-');
    final initial = DateTime(
        int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}');
    }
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
        'spent_on': _date,
        'owner_tag': household ? _owner : null,
        'tentative': _tentative,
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
            controller: _name, hint: 'e.g. Grocery run', autofocus: true),
        const SizedBox(height: 16),
        const SheetLabel('Amount'),
        CurrencyField(controller: _amount, large: true),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SheetLabel('Category'),
                  CategoryDropdown(
                    categories: widget.categories,
                    value: _categoryId,
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SheetLabel('Date'),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(FH.radiusField),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(FH.radiusField),
                        border: Border.all(color: FH.line),
                      ),
                      child: Text(_date,
                          style: FH.mono.copyWith(fontSize: 14)),
                    ),
                  ),
                ],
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
        const SizedBox(height: 16),
        InkWell(
          onTap: () => setState(() => _tentative = !_tentative),
          borderRadius: BorderRadius.circular(FH.radiusField),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(FH.radiusField),
              border: Border.all(color: FH.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.help_outline, size: 18, color: FH.amber),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Tentative',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ),
                Switch(
                  value: _tentative,
                  activeTrackColor: FH.amber,
                  onChanged: (v) => setState(() => _tentative = v),
                ),
              ],
            ),
          ),
        ),
        if (_err != null) ...[
          const SizedBox(height: 12),
          ErrorBanner(_err!),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(backgroundColor: FH.emerald),
            child: Text(_busy
                ? 'Logging…'
                : _tentative
                    ? 'Add tentative expense'
                    : 'Log expense'),
          ),
        ),
      ],
    );
  }
}
