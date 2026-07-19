import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';

const _bucketLabel = {'needs': 'Needs', 'wants': 'Wants', 'savings': 'Savings'};

/// Light amber used for the raised bands of the overflow stripe.
const _stripeLight = Color(0xFFFCD9A0);

/// Horizontal "Impact" gauge for a surprise expense.
///
/// - the filled portion (`before / planned`) is drawn in the bucket tone,
/// - the new expense's in-budget chunk is appended in solid amber,
/// - the overflow chunk is rendered as diagonal amber stripes extending past
///   the planned (100%) marker.
class ImpactGauge extends StatelessWidget {
  final String bucket;
  final double planned;
  final double before;
  final double after;
  final double overflow;
  final double amount;

  const ImpactGauge({
    super.key,
    required this.bucket,
    required this.planned,
    required this.before,
    required this.after,
    required this.overflow,
    required this.amount,
  });

  LinearGradient get _tone => switch (bucket) {
        'wants' => const LinearGradient(colors: [FH.emerald, FH.emeraldBright]),
        'savings' => const LinearGradient(colors: [FH.amber, FH.amberBright]),
        _ => const LinearGradient(colors: [FH.navyDeep, FH.navy]),
      };

  @override
  Widget build(BuildContext context) {
    final scaleMax = math.max(math.max(planned, after), 1.0);
    final beforeW = math.min(before, scaleMax);
    final solidW = math.max(0.0, math.min(after, planned) - before);
    final stripedW = overflow;
    final markerFrac = (planned / scaleMax).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              double px(double n) => (n / scaleMax * w).clamp(0.0, w);
              final bp = px(beforeW);
              final sp = math.min(px(solidW), w - bp);
              final tp = math.min(px(stripedW), w - bp - sp);
              final markerX = markerFrac * w;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 22,
                        color: FH.lav,
                        child: Row(
                          children: [
                            if (bp > 0)
                              Container(
                                width: bp,
                                decoration: BoxDecoration(gradient: _tone),
                              ),
                            if (sp > 0)
                              Container(width: sp, color: FH.amberBright),
                            if (tp > 0)
                              CustomPaint(
                                size: Size(tp, 22),
                                painter: const _StripesPainter(),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Planned (100%) marker line.
                  Positioned(
                    left: markerX - 0.5,
                    top: 15,
                    bottom: -3,
                    child: Container(
                      width: 1,
                      color: FH.navy.withValues(alpha: 0.7),
                    ),
                  ),
                  // Planned amount label above the marker.
                  Positioned(
                    left: markerX,
                    top: 0,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, 0),
                      child: Text(
                        euro(planned, decimals: 0),
                        style: FH.labelCaps.copyWith(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 12, color: FH.faint),
                children: [
                  const TextSpan(text: 'Now '),
                  TextSpan(
                    text: euro(before, decimals: 0),
                    style: FH.mono.copyWith(fontSize: 12, color: FH.ink),
                  ),
                ],
              ),
            ),
            Text(
              '+${euro(amount, decimals: 0)} surprise',
              style: FH.mono.copyWith(fontSize: 12, color: FH.error),
            ),
          ],
        ),
      ],
    );
  }
}

String bucketLabel(String bucket) => _bucketLabel[bucket] ?? bucket;

/// Paints diagonal (45°) amber stripes for the overflow segment.
class _StripesPainter extends CustomPainter {
  const _StripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = FH.amberBright);

    final stripe = Paint()..color = _stripeLight;
    const band = 6.0;
    final total = size.width + size.height;
    for (double x = -size.height; x < total; x += band * 2) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + band, 0)
        ..lineTo(x + band + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();
      canvas.drawPath(path, stripe);
    }
  }

  @override
  bool shouldRepaint(covariant _StripesPainter oldDelegate) => false;
}
