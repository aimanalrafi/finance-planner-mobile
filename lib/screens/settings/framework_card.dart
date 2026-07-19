import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'framework_picker.dart';
import 'frameworks.dart';
import 'stacked_bar.dart';

/// Settings card: active budgeting strategy, its allocation bar and a
/// "Change" action that opens the framework chooser sheet.
class FrameworkCard extends StatelessWidget {
  final Settings settings;
  const FrameworkCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final def = frameworkDef(settings.framework);
    return FHCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.pie_chart_outline, size: 24, color: FH.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Active Strategy: ${def.label}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _openSheet(context),
                style: TextButton.styleFrom(
                  foregroundColor: FH.emeraldDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Change',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StackedBar(
            needs: settings.needsPct,
            wants: settings.wantsPct,
            savings: settings.savingsPct,
          ),
          const SizedBox(height: 16),
          Text(
            frameworkCaption(settings.framework),
            style: const TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: FH.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showFHSheet(
      context,
      title: 'Budgeting framework',
      builder: (_) => _FrameworkSheet(settings: settings),
    );
  }
}

class _FrameworkSheet extends StatefulWidget {
  final Settings settings;
  const _FrameworkSheet({required this.settings});

  @override
  State<_FrameworkSheet> createState() => _FrameworkSheetState();
}

class _FrameworkSheetState extends State<_FrameworkSheet> {
  late FrameworkSelection _sel = FrameworkSelection(
    framework: widget.settings.framework,
    needs: widget.settings.needsPct.round(),
    wants: widget.settings.wantsPct.round(),
    savings: widget.settings.savingsPct.round(),
    valid: true,
  );
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final patch = <String, dynamic>{'framework': _sel.framework};
      if (_sel.framework == 'custom') {
        patch['needs_pct'] = _sel.needs;
        patch['wants_pct'] = _sel.wants;
        patch['savings_pct'] = _sel.savings;
      }
      final state = context.read<AppState>();
      await state.api.updateSettings(patch);
      await state.refresh();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not save');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saveDisabled =
        _busy || (_sel.framework == 'custom' && !_sel.valid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FrameworkPicker(
          initialFramework: widget.settings.framework,
          initialNeeds: widget.settings.needsPct.round(),
          initialWants: widget.settings.wantsPct.round(),
          initialSavings: widget.settings.savingsPct.round(),
          onChanged: (s) => setState(() => _sel = s),
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          ErrorBanner(_error!),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: saveDisabled ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save strategy'),
        ),
      ],
    );
  }
}
