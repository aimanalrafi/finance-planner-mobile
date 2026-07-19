import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../core/months.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'settings/framework_picker.dart';

const int _totalSteps = 4;

class _IncomeRow {
  final int key;
  int personId = 1;
  final TextEditingController name;
  final TextEditingController amount;
  _IncomeRow(this.key)
      : name = TextEditingController(),
        amount = TextEditingController();

  void dispose() {
    name.dispose();
    amount.dispose();
  }
}

/// First-run setup wizard: household, framework and starting income.
/// On finish it writes settings (onboarded: true), records income, then
/// refreshes — RootGate swaps to the tab shell automatically.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  String _mode = 'solo';
  final _name1 = TextEditingController();
  final _name2 = TextEditingController();

  FrameworkSelection _fw = const FrameworkSelection(
    framework: '50/30/20',
    needs: 50,
    wants: 30,
    savings: 20,
    valid: true,
  );

  final List<_IncomeRow> _rows = [_IncomeRow(1)];
  int _nextKey = 2;

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Prefill any names already stored on the account.
    final persons = context.read<AppState>().settings?.persons ?? const [];
    for (final p in persons) {
      if (p.id == 1) _name1.text = p.name;
      if (p.id == 2) _name2.text = p.name;
    }
  }

  @override
  void dispose() {
    _name1.dispose();
    _name2.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  String _personName(int id) {
    if (id == 1) {
      return _name1.text.trim().isEmpty ? 'Person 1' : _name1.text.trim();
    }
    return _name2.text.trim().isEmpty ? 'Person 2' : _name2.text.trim();
  }

  bool _canAdvance() {
    if (_step == 1) {
      if (_name1.text.trim().isEmpty) return false;
      if (_mode == 'household' && _name2.text.trim().isEmpty) return false;
    }
    if (_step == 2 && !_fw.valid) return false;
    return true;
  }

  void _next() {
    setState(() => _error = null);
    if (!_canAdvance()) {
      setState(() => _error = _step == 1
          ? 'Please enter the required name(s)'
          : 'Custom percentages must total 100%');
      return;
    }
    setState(() => _step = (_step + 1).clamp(0, _totalSteps - 1));
  }

  void _back() {
    setState(() {
      _error = null;
      _step = (_step - 1).clamp(0, _totalSteps - 1);
    });
  }

  void _addRow() {
    setState(() => _rows.add(_IncomeRow(_nextKey++)));
  }

  void _removeRow(int key) {
    if (_rows.length <= 1) return;
    setState(() {
      final r = _rows.firstWhere((row) => row.key == key);
      _rows.remove(r);
      r.dispose();
    });
  }

  Future<void> _finish({required bool skipIncome}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final persons = <Map<String, dynamic>>[
        {'id': 1, 'name': _name1.text.trim()},
      ];
      if (_mode == 'household') {
        persons.add({'id': 2, 'name': _name2.text.trim()});
      }
      final patch = <String, dynamic>{
        'mode': _mode,
        'persons': persons,
        'framework': _fw.framework,
        'onboarded': true,
      };
      if (_fw.framework == 'custom') {
        patch['needs_pct'] = _fw.needs;
        patch['wants_pct'] = _fw.wants;
        patch['savings_pct'] = _fw.savings;
      }
      final state = context.read<AppState>();
      await state.api.updateSettings(patch);

      if (!skipIncome) {
        final month = currentMonth();
        for (final r in _rows) {
          final amount = parseAmount(r.amount.text);
          if (r.name.text.trim().isEmpty || amount == null || amount <= 0) {
            continue;
          }
          await state.api.addIncome(
            month,
            _mode == 'household' ? r.personId : 1,
            r.name.text.trim(),
            amount,
          );
        }
      }
      await state.refresh();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong — try again';
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FH.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _dots(),
                  const SizedBox(height: 24),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _stepBody(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    ErrorBanner(_error!),
                  ],
                  const SizedBox(height: 16),
                  _actions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _totalSteps; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _step ? 24 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == _step
                  ? FH.navy
                  : i < _step
                      ? FH.navy.withValues(alpha: 0.4)
                      : FH.line,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return _welcome();
      case 1:
        return _household();
      case 2:
        return _framework();
      default:
        return _income();
    }
  }

  Widget _welcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: FH.navy,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.savings, color: FH.mintStrong, size: 40),
        ),
        const SizedBox(height: 24),
        const Text(
          'Plan your money with harmony',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'A calm, private space to plan every euro across your needs, '
          'wants and savings — and keep your household in balance.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: FH.muted, height: 1.5),
        ),
      ],
    );
  }

  Widget _household() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text("Who's planning?",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Just you, or a shared household?',
            style: TextStyle(fontSize: 15, color: FH.muted)),
        const SizedBox(height: 20),
        FHSegmented<String>(
          options: const [('solo', 'Solo'), ('household', 'Household')],
          value: _mode,
          onChanged: (v) => setState(() => _mode = v),
        ),
        const SizedBox(height: 20),
        Text('YOUR NAME', style: FH.labelCaps),
        const SizedBox(height: 6),
        TextField(
          controller: _name1,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'e.g. Alex'),
        ),
        if (_mode == 'household') ...[
          const SizedBox(height: 16),
          Text('SECOND PERSON', style: FH.labelCaps),
          const SizedBox(height: 6),
          TextField(
            controller: _name2,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'e.g. Sam'),
          ),
        ],
      ],
    );
  }

  Widget _framework() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Choose a framework',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('How should your income split across buckets?',
            style: TextStyle(fontSize: 15, color: FH.muted)),
        const SizedBox(height: 20),
        FrameworkPicker(
          initialFramework: _fw.framework,
          initialNeeds: _fw.needs,
          initialWants: _fw.wants,
          initialSavings: _fw.savings,
          onChanged: (s) => setState(() => _fw = s),
        ),
      ],
    );
  }

  Widget _income() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text("What's coming in this month?",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text(
          'Add your income sources. You can skip this and add them later.',
          style: TextStyle(fontSize: 15, color: FH.muted),
        ),
        const SizedBox(height: 20),
        for (final row in _rows) ...[
          _incomeRow(row),
          const SizedBox(height: 12),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addRow,
            style: TextButton.styleFrom(foregroundColor: FH.emeraldDeep),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add another source',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _incomeRow(_IncomeRow row) {
    return FHCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: row.name,
                  decoration:
                      const InputDecoration(hintText: 'Source (e.g. Salary)'),
                ),
              ),
              if (_rows.length > 1)
                IconButton(
                  onPressed: () => _removeRow(row.key),
                  icon: const Icon(Icons.close, size: 18, color: FH.faint),
                ),
            ],
          ),
          if (_mode == 'household') ...[
            const SizedBox(height: 10),
            FHSegmented<int>(
              options: [(1, _personName(1)), (2, _personName(2))],
              value: row.personId,
              onChanged: (v) => setState(() => row.personId = v),
            ),
          ],
          const SizedBox(height: 10),
          CurrencyField(controller: row.amount),
        ],
      ),
    );
  }

  Widget _actions() {
    final isLast = _step == _totalSteps - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLast)
          FilledButton(
            onPressed: _busy ? null : () => _finish(skipIncome: false),
            child: Text(_busy ? 'Setting up…' : 'Finish setup'),
          )
        else
          FilledButton(
            onPressed: _step == 0 ? () => setState(() => _step = 1) : _next,
            child: Text(_step == 0 ? 'Get Started' : 'Continue'),
          ),
        if (isLast)
          TextButton(
            onPressed: _busy ? null : () => _finish(skipIncome: true),
            child: const Text('Skip for now',
                style: TextStyle(fontSize: 14, color: FH.muted)),
          ),
        if (_step > 0)
          TextButton(
            onPressed: _busy ? null : _back,
            child: const Text('Back',
                style: TextStyle(fontSize: 14, color: FH.muted)),
          ),
      ],
    );
  }
}
