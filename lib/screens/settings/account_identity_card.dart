import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Account Identity card: primary person tile (tap to edit names) plus the
/// Solo | Household switch. Switching to household without a second person
/// prompts for their name before committing the mode change.
class AccountIdentityCard extends StatelessWidget {
  final Settings settings;
  const AccountIdentityCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final p1 = settings.personName(1);
    return FHCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => _editNames(context),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: FH.navy,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.person,
                        color: FH.mintStrong, size: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p1.isEmpty ? 'Set your name' : p1,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Primary account',
                          style: TextStyle(fontSize: 14, color: FH.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: FH.faint, size: 24),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: FH.line),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(Icons.group, color: FH.emerald, size: 24),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Household Management',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(
                  width: 168,
                  child: FHSegmented<String>(
                    options: const [
                      ('solo', 'Solo'),
                      ('household', 'Household'),
                    ],
                    value: settings.mode,
                    onChanged: (v) => _changeMode(context, v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editNames(BuildContext context) {
    showFHSheet(
      context,
      title: 'Edit names',
      builder: (_) => _EditNamesSheet(settings: settings),
    );
  }

  Future<void> _changeMode(BuildContext context, String mode) async {
    if (mode == settings.mode) return;
    final hasP2 = settings.persons.any((p) => p.id == 2 && p.name.isNotEmpty);
    if (mode == 'household' && !hasP2) {
      showFHSheet(
        context,
        title: 'Add second person',
        builder: (_) => const _AddSecondPersonSheet(),
      );
      return;
    }
    final state = context.read<AppState>();
    try {
      await state.api.updateSettings({'mode': mode});
      await state.refresh();
    } catch (_) {
      /* a failed switch simply leaves the prior mode visible */
    }
  }
}

class _EditNamesSheet extends StatefulWidget {
  final Settings settings;
  const _EditNamesSheet({required this.settings});

  @override
  State<_EditNamesSheet> createState() => _EditNamesSheetState();
}

class _EditNamesSheetState extends State<_EditNamesSheet> {
  late final TextEditingController _name1 =
      TextEditingController(text: widget.settings.persons
          .where((p) => p.id == 1)
          .map((p) => p.name)
          .firstOrNull ??
          '');
  late final TextEditingController _name2 =
      TextEditingController(text: widget.settings.persons
          .where((p) => p.id == 2)
          .map((p) => p.name)
          .firstOrNull ??
          '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name1.dispose();
    _name2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name1.text.trim().isEmpty) {
      setState(() => _error = 'Primary name is required');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final persons = <Map<String, dynamic>>[
        {'id': 1, 'name': _name1.text.trim()},
      ];
      if (widget.settings.isHousehold) {
        persons.add({
          'id': 2,
          'name': _name2.text.trim().isEmpty ? 'Partner' : _name2.text.trim(),
        });
      }
      final state = context.read<AppState>();
      await state.api.updateSettings({'persons': persons});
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('PRIMARY NAME', style: FH.labelCaps),
        const SizedBox(height: 6),
        TextField(
          controller: _name1,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Your name'),
        ),
        if (widget.settings.isHousehold) ...[
          const SizedBox(height: 16),
          Text('SECOND PERSON', style: FH.labelCaps),
          const SizedBox(height: 6),
          TextField(
            controller: _name2,
            decoration: const InputDecoration(hintText: "Partner's name"),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          ErrorBanner(_error!),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}

class _AddSecondPersonSheet extends StatefulWidget {
  const _AddSecondPersonSheet();

  @override
  State<_AddSecondPersonSheet> createState() => _AddSecondPersonSheetState();
}

class _AddSecondPersonSheetState extends State<_AddSecondPersonSheet> {
  final _name = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a name for the second person');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      await state.api.updateSettings({
        'mode': 'household',
        'persons': [
          {'id': 2, 'name': _name.text.trim()},
        ],
      });
      await state.refresh();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not switch');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Who are you sharing with?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          autofocus: true,
          decoration: const InputDecoration(hintText: "Partner's name"),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          ErrorBanner(_error!),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _confirm,
          child: Text(_busy ? 'Saving…' : 'Add to household'),
        ),
      ],
    );
  }
}
