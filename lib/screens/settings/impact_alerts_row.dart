import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

/// Configuration row toggling the "Surprise exceeds X% of budget" alert.
/// Off writes surprise_alert_pct: 0, on writes 5; a −/+ stepper (1–50) shows
/// when enabled.
class ImpactAlertsRow extends StatefulWidget {
  final Settings settings;
  const ImpactAlertsRow({super.key, required this.settings});

  @override
  State<ImpactAlertsRow> createState() => _ImpactAlertsRowState();
}

class _ImpactAlertsRowState extends State<ImpactAlertsRow> {
  bool _busy = false;

  double get _pct => widget.settings.surpriseAlertPct;
  bool get _on => _pct > 0;

  Future<void> _put(double pct) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final state = context.read<AppState>();
      await state.api.updateSettings({'surprise_alert_pct': pct});
      await state.refresh();
    } catch (_) {
      /* silent — a failed toggle leaves the prior value visible */
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _step(int delta) {
    final next = (_pct + delta).clamp(1, 50).toDouble();
    if (next != _pct) _put(next);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.warning_amber_rounded,
                    size: 22, color: FH.amber),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Impact Alerts',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Notify when a 'Surprise' exceeds "
                      '${(_on ? _pct : 5).round()}% of monthly budget',
                      style: const TextStyle(fontSize: 14, color: FH.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: _on,
                onChanged: _busy ? null : (v) => _put(v ? 5 : 0),
                activeTrackColor: FH.emerald,
                inactiveTrackColor: FH.lav,
              ),
            ],
          ),
          if (_on) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(width: 34),
                Text('THRESHOLD', style: FH.labelCaps),
                const Spacer(),
                _stepButton(Icons.remove, () => _step(-1),
                    enabled: !_busy && _pct > 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${_pct.round()}%',
                    style: FH.mono.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                _stepButton(Icons.add, () => _step(1),
                    enabled: !_busy && _pct < 50),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap, {required bool enabled}) {
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: FH.slateSurface,
            shape: BoxShape.circle,
            border: Border.all(color: FH.line),
          ),
          child: Icon(icon, size: 18, color: FH.muted),
        ),
      ),
    );
  }
}
