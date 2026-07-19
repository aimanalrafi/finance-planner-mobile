import 'package:flutter/material.dart';

import '../../core/icon_map.dart';
import '../../core/theme.dart';

/// Grid picker over [pickableIcons] used when creating categories/instalments.
class IconPicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const IconPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 6,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final name in pickableIcons)
            GestureDetector(
              onTap: () => onChanged(name),
              child: Container(
                decoration: BoxDecoration(
                  color: name == value ? FH.navy : FH.slateSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: name == value ? FH.navy : FH.line,
                  ),
                ),
                child: Icon(
                  iconFor(name),
                  size: 22,
                  color: name == value ? FH.mintStrong : FH.muted,
                ),
              ),
            ),
        ],
      );
}
