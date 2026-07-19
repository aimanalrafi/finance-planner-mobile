import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Navy call-to-action that switches the Review screen into year mode.
class ZoomToYearCard extends StatelessWidget {
  final VoidCallback onTap;
  const ZoomToYearCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: FH.navyDeep,
            borderRadius: BorderRadius.circular(FH.radiusCard),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: FH.mintStrong.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.zoom_in, size: 24, color: FH.mintStrong),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Zoom to Year View',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Analyze 12-month performance & patterns',
                      style: TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward, size: 22, color: FH.mintStrong),
            ],
          ),
        ),
      );
}
