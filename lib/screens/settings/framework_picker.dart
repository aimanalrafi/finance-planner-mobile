import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import 'frameworks.dart';
import 'stacked_bar.dart';

/// The current framework choice emitted by [FrameworkPicker].
class FrameworkSelection {
  final String framework;
  final int needs;
  final int wants;
  final int savings;

  /// False only for a custom split that does not total 100.
  final bool valid;

  const FrameworkSelection({
    required this.framework,
    required this.needs,
    required this.wants,
    required this.savings,
    required this.valid,
  });
}

/// Radio list of the five budgeting frameworks with mini stacked-bar previews.
/// Selecting "Custom" reveals three number fields with a live sum indicator.
/// Emits a [FrameworkSelection] on every change; the parent owns persistence.
class FrameworkPicker extends StatefulWidget {
  final String initialFramework;
  final int initialNeeds;
  final int initialWants;
  final int initialSavings;
  final ValueChanged<FrameworkSelection> onChanged;

  const FrameworkPicker({
    super.key,
    required this.initialFramework,
    required this.initialNeeds,
    required this.initialWants,
    required this.initialSavings,
    required this.onChanged,
  });

  @override
  State<FrameworkPicker> createState() => _FrameworkPickerState();
}

class _FrameworkPickerState extends State<FrameworkPicker> {
  late String _selected = widget.initialFramework;
  late final TextEditingController _needs =
      TextEditingController(text: '${widget.initialNeeds}');
  late final TextEditingController _wants =
      TextEditingController(text: '${widget.initialWants}');
  late final TextEditingController _savings =
      TextEditingController(text: '${widget.initialSavings}');

  @override
  void initState() {
    super.initState();
    // Emit the starting selection after the first frame so parents can seed state.
    WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
  }

  @override
  void dispose() {
    _needs.dispose();
    _wants.dispose();
    _savings.dispose();
    super.dispose();
  }

  int get _customTotal =>
      (int.tryParse(_needs.text) ?? 0) +
      (int.tryParse(_wants.text) ?? 0) +
      (int.tryParse(_savings.text) ?? 0);

  void _emit() {
    if (_selected == 'custom') {
      widget.onChanged(FrameworkSelection(
        framework: 'custom',
        needs: int.tryParse(_needs.text) ?? 0,
        wants: int.tryParse(_wants.text) ?? 0,
        savings: int.tryParse(_savings.text) ?? 0,
        valid: _customTotal == 100,
      ));
    } else {
      final p = frameworkDef(_selected).pcts ?? const [50, 30, 20];
      widget.onChanged(FrameworkSelection(
        framework: _selected,
        needs: p[0],
        wants: p[1],
        savings: p[2],
        valid: true,
      ));
    }
  }

  void _select(String id) {
    setState(() => _selected = id);
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final f in kFrameworks) ...[
          _FrameworkCardTile(
            def: f,
            active: _selected == f.id,
            onTap: () => _select(f.id),
          ),
          if (_selected == 'custom' && f.id == 'custom') ...[
            const SizedBox(height: 10),
            _CustomFields(
              needs: _needs,
              wants: _wants,
              savings: _savings,
              total: _customTotal,
              onChanged: () => setState(_emit),
            ),
          ],
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _FrameworkCardTile extends StatelessWidget {
  final FrameworkDef def;
  final bool active;
  final VoidCallback onTap;

  const _FrameworkCardTile({
    required this.def,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? FH.lav : Colors.white,
          borderRadius: BorderRadius.circular(FH.radiusCard),
          border: Border.all(
            color: active ? FH.navy : FH.line,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: active ? FH.navy : FH.line,
                  width: 2,
                ),
              ),
              child: active
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: FH.navy,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          def.label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (def.recommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: FH.mint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Recommended',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: FH.emeraldDeep,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    def.desc,
                    style: const TextStyle(fontSize: 13, color: FH.muted),
                  ),
                  if (def.pcts != null) ...[
                    const SizedBox(height: 10),
                    StackedBar(
                      needs: def.pcts![0].toDouble(),
                      wants: def.pcts![1].toDouble(),
                      savings: def.pcts![2].toDouble(),
                      height: 24,
                      compact: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomFields extends StatelessWidget {
  final TextEditingController needs;
  final TextEditingController wants;
  final TextEditingController savings;
  final int total;
  final VoidCallback onChanged;

  const _CustomFields({
    required this.needs,
    required this.wants,
    required this.savings,
    required this.total,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ok = total == 100;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FH.slateSurface,
        borderRadius: BorderRadius.circular(FH.radiusCard),
        border: Border.all(color: FH.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _pctField('Needs', needs, onChanged)),
              const SizedBox(width: 10),
              Expanded(child: _pctField('Wants', wants, onChanged)),
              const SizedBox(width: 10),
              Expanded(child: _pctField('Savings', savings, onChanged)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ok ? Icons.check_circle : Icons.error,
                size: 16,
                color: ok ? FH.emeraldDeep : FH.error,
              ),
              const SizedBox(width: 6),
              Text(
                ok ? 'Total: 100%' : 'Total: $total% — must equal 100%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: ok ? FH.emeraldDeep : FH.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pctField(
    String label,
    TextEditingController controller,
    VoidCallback onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: FH.labelCaps),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          style: FH.mono.copyWith(fontSize: 18),
          decoration: const InputDecoration(
            suffixText: '%',
            fillColor: Colors.white,
            hintText: '0',
          ),
        ),
      ],
    );
  }
}
