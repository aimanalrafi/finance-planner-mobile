import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/models.dart';

/// Visual metadata for the three planning buckets — mirrors the web app's
/// BUCKETS array (needs=navy, wants=emerald, savings=amber).
class PlanBucketMeta {
  final String bucket;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color accent; // vertical accent bar + legend dot
  final Color barColor; // allocation-bar segment fill
  final Color chipBg; // tinted icon tile background
  final Color chipText; // tinted icon tile foreground
  final Color tone; // FHProgressBar colour

  const PlanBucketMeta({
    required this.bucket,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.barColor,
    required this.chipBg,
    required this.chipText,
    required this.tone,
  });
}

const List<PlanBucketMeta> planBuckets = [
  PlanBucketMeta(
    bucket: 'needs',
    name: 'Needs',
    subtitle: 'Essential living expenses',
    icon: Icons.home_outlined,
    accent: FH.navy,
    barColor: FH.navy,
    chipBg: FH.lav,
    chipText: FH.navy,
    tone: FH.navy,
  ),
  PlanBucketMeta(
    bucket: 'wants',
    name: 'Wants',
    subtitle: 'Lifestyle and leisure',
    icon: Icons.local_mall_outlined,
    accent: FH.emerald,
    barColor: FH.emerald,
    chipBg: FH.mint,
    chipText: FH.emeraldDeep,
    tone: FH.emerald,
  ),
  PlanBucketMeta(
    bucket: 'savings',
    name: 'Savings & Investments',
    subtitle: 'Future growth and security',
    icon: Icons.savings_outlined,
    accent: FH.amber,
    barColor: FH.amberSoft,
    chipBg: FH.cream,
    chipText: FH.amber,
    tone: FH.amber,
  ),
];

PlanBucketMeta bucketMetaFor(String bucket) =>
    planBuckets.firstWhere((m) => m.bucket == bucket,
        orElse: () => planBuckets.first);

/// Green when the live % is close to the target, amber when drifting, faint far.
Color proximityColor(double plannedPct, double target) {
  final diff = (plannedPct - target).abs();
  if (diff <= 2) return FH.emeraldDeep;
  if (diff <= 8) return FH.amber;
  return FH.faint;
}

/// Owner-tag options for household selectors; empty in solo mode.
List<(String, String)> ownerOptions(Settings? settings) {
  if (settings == null || !settings.isHousehold) return const [];
  return [
    ('joint', 'Joint'),
    ('p1', settings.personName(1)),
    ('p2', settings.personName(2)),
  ];
}

const List<String> monthLetters = [
  'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D',
];

/// Uppercase caption used above sheet fields (matches FH.labelCaps).
class SheetLabel extends StatelessWidget {
  final String text;
  const SheetLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text.toUpperCase(), style: FH.labelCaps),
      );
}

/// Plain rounded text field for sheet name inputs.
class SheetTextField extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final bool autofocus;
  const SheetTextField({
    super.key,
    required this.controller,
    this.hint,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        autofocus: autofocus,
        style: const TextStyle(fontSize: 15),
        decoration: InputDecoration(hintText: hint, fillColor: Colors.white),
      );
}

/// Pill segmented owner picker used across the planning sheets.
class OwnerSelector extends StatelessWidget {
  final List<(String, String)> options;
  final String? value;
  final ValueChanged<String> onChanged;
  const OwnerSelector({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final (tag, label) in options)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: tag == options.last.$1 ? 0 : 8),
                child: GestureDetector(
                  onTap: () => onChanged(tag),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == tag ? FH.navy : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: value == tag ? FH.navy : FH.line,
                      ),
                    ),
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: value == tag ? Colors.white : FH.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

/// Dropdown of categories for the sheets, styled like the FH inputs.
class CategoryDropdown extends StatelessWidget {
  final List<Category> categories;
  final int value;
  final ValueChanged<int> onChanged;
  const CategoryDropdown({
    super.key,
    required this.categories,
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
            isExpanded: true,
            value: categories.any((c) => c.id == value)
                ? value
                : (categories.isNotEmpty ? categories.first.id : null),
            items: [
              for (final c in categories)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      );
}

/// Amber "AUTO" chip for committed (non-editable) auto amounts.
class AutoChip extends StatelessWidget {
  const AutoChip({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: FH.cream,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Text(
          'AUTO',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: FH.amber,
          ),
        ),
      );
}
