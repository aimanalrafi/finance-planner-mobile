import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'shared.dart';

/// Total income card with an expandable editor for income sources.
class IncomeCard extends StatefulWidget {
  final MonthBundle bundle;
  const IncomeCard({super.key, required this.bundle});

  @override
  State<IncomeCard> createState() => _IncomeCardState();
}

class _IncomeCardState extends State<IncomeCard> {
  bool _open = false;
  bool _busy = false;
  String? _err;

  final _name = TextEditingController();
  final _amount = TextEditingController();
  int _person = 1;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _refresh() => context.read<AppState>().refresh();

  Future<void> _add() async {
    final settings = widget.bundle.settings;
    final household = settings.isHousehold;
    final amount = parseAmount(_amount.text);
    if (_name.text.trim().isEmpty || amount == null || amount == 0) {
      setState(() => _err = 'Enter a name and amount.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await context.read<AppState>().api.addIncome(
            widget.bundle.month,
            household ? _person : 1,
            _name.text.trim(),
            amount,
          );
      _name.clear();
      _amount.clear();
      await _refresh();
    } on ApiException catch (e) {
      setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(int id) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await context.read<AppState>().api.deleteIncome(id);
      await _refresh();
    } on ApiException catch (e) {
      setState(() => _err = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bundle = widget.bundle;
    final settings = bundle.settings;
    final household = settings.isHousehold;

    return FHCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Income', style: FH.labelCaps),
                    const SizedBox(height: 4),
                    Text(
                      euro(bundle.totalIncome),
                      style: FH.mono.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: FH.emeraldDeep,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: FH.slateSurface,
                shape: const CircleBorder(side: BorderSide(color: FH.line)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _open = !_open),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      _open ? Icons.expand_less : Icons.edit_outlined,
                      size: 20,
                      color: FH.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (household) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in settings.persons)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: FH.lav,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_outline,
                            size: 14, color: FH.navySoft),
                        const SizedBox(width: 6),
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: FH.chipInk,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          euro(bundle.incomeByPerson[p.id] ?? 0, decimals: 0),
                          style: FH.mono.copyWith(fontSize: 12, color: FH.navy),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          if (_open) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: FH.line),
            const SizedBox(height: 12),
            if (bundle.incomes.isEmpty)
              Text('No income sources yet.',
                  style: const TextStyle(fontSize: 13, color: FH.faint)),
            for (final inc in bundle.incomes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            inc.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          if (household)
                            Text(
                              settings.personName(inc.personId),
                              style: const TextStyle(
                                  fontSize: 11, color: FH.faint),
                            ),
                        ],
                      ),
                    ),
                    Text(euro(inc.amount),
                        style: FH.mono.copyWith(fontSize: 14)),
                    IconButton(
                      onPressed: _busy ? null : () => _delete(inc.id),
                      icon: const Icon(Icons.close, size: 18, color: FH.faint),
                      tooltip: 'Delete ${inc.name}',
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FH.slateSurface,
                borderRadius: BorderRadius.circular(FH.radiusField),
              ),
              child: Column(
                children: [
                  SheetTextField(
                    controller: _name,
                    hint: 'Source name (e.g. Salary)',
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: CurrencyField(controller: _amount)),
                      if (household) ...[
                        const SizedBox(width: 8),
                        _PersonSelect(
                          persons: settings.persons,
                          value: _person,
                          onChanged: (v) => setState(() => _person = v),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _add,
                      child: const Text('+ Add income source'),
                    ),
                  ),
                ],
              ),
            ),
            if (_err != null) ...[
              const SizedBox(height: 10),
              ErrorBanner(_err!),
            ],
          ],
        ],
      ),
    );
  }
}

class _PersonSelect extends StatelessWidget {
  final List<Person> persons;
  final int value;
  final ValueChanged<int> onChanged;
  const _PersonSelect({
    required this.persons,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(FH.radiusField),
          border: Border.all(color: FH.line),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            items: [
              for (final p in persons)
                DropdownMenuItem(value: p.id, child: Text(p.name)),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      );
}
