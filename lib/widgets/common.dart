import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// White rounded card matching the web app's `.card` style.
class FHCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool dashedStyle;
  const FHCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.dashedStyle = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: dashedStyle ? FH.dashedish : FH.cardBox,
        child: child,
      );
}

/// Rounded progress bar; turns red when value exceeds max.
class FHProgressBar extends StatelessWidget {
  final double value;
  final double max;
  final Color color;
  final double height;
  const FHProgressBar({
    super.key,
    required this.value,
    required this.max,
    this.color = FH.emerald,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    final over = max > 0 && value > max;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Container(color: FH.lav),
          AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            widthFactor: ratio,
            heightFactor: 1,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                color: over ? FH.error : color,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Pill segmented control (Solo | Household, etc.).
class FHSegmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const FHSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: FH.lav,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            for (final (v, label) in options)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: v == value ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: v == value
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 4,
                              )
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: v == value ? FH.ink : FH.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Euro amount field: mono font, trailing €, optional amber (surprise) accent.
class CurrencyField extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final bool amber;
  final bool large;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  const CurrencyField({
    super.key,
    required this.controller,
    this.hint,
    this.amber = false,
    this.large = false,
    this.autofocus = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}$')),
        ],
        textAlign: large ? TextAlign.center : TextAlign.start,
        style: FH.mono.copyWith(fontSize: large ? 30 : 16),
        decoration: InputDecoration(
          hintText: hint ?? '0,00',
          hintStyle: FH.mono.copyWith(
            color: FH.faint,
            fontSize: large ? 30 : 16,
          ),
          suffixText: '€',
          suffixStyle: FH.mono.copyWith(color: FH.faint, fontSize: large ? 24 : 16),
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(FH.radiusField),
            borderSide: BorderSide(color: amber ? FH.amberSoft : FH.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(FH.radiusField),
            borderSide: BorderSide(
              color: amber ? FH.amber : FH.navy,
              width: 1.5,
            ),
          ),
        ),
      );
}

/// Parses "12,50" / "12.50" into a double, null when empty/invalid.
double? parseAmount(String s) {
  final t = s.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  if (v == null || v < 0) return null;
  return (v * 100).roundToDouble() / 100;
}

/// Small colored tag pill ("JOINT", "TENTATIVE", "50% TARGET"...).
class FHChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const FHChip(this.label, {super.key, this.bg = FH.chip, this.fg = FH.chipInk});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: fg,
          ),
        ),
      );
}

/// Bottom sheet shell matching the web app's modal styling.
Future<T?> showFHSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: FH.navyDeep.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.4,
          builder: (ctx2, scroll) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, size: 20, color: FH.muted),
                      style: IconButton.styleFrom(backgroundColor: FH.slateSurface),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: FH.line),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Builder(builder: builder),
                ),
              ),
            ],
          ),
        ),
      ),
    );

/// Inline error banner.
class ErrorBanner extends StatelessWidget {
  final String message;
  const ErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: FH.errorLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          message,
          style: const TextStyle(fontSize: 13, color: FH.error),
        ),
      );
}
