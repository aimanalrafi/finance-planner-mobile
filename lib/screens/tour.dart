import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import 'surprise/surprise_flow.dart';

/// The startup help tour — a 5-slide wizard shown the first time a user lands
/// in the app (see the web app's components/tour/HelpTour.tsx). Presented as a
/// modal bottom sheet with animated mini-mockups that replay on slide change.
Future<void> showHelpTour(BuildContext context) async {
  // Capture the provider BEFORE opening the sheet: sheet contexts sit above
  // the provider, so reads from inside the modal would fail.
  final state = context.read<AppState>();

  final trySurprise = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    barrierColor: FH.navyDeep.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _TourSheet(state: state),
    ),
  );

  // On ANY close (skip / finish / barrier): record that the tour has been seen.
  if (state.settings?.tourSeen == false) {
    try {
      await state.api.updateSettings({'tour_seen': true});
      await state.refresh();
    } catch (_) {
      // Non-critical — swallow failures silently.
    }
  }

  if (trySurprise == true && context.mounted) {
    await showSurpriseFlow(context);
  }
}

/* ---------- animation helpers ---------- */

/// A sub-animation covering [b]..[e] of the parent controller's timeline.
Animation<double> _seg(AnimationController c, double b, double e,
        [Curve curve = Curves.easeOutCubic]) =>
    CurvedAnimation(
      parent: c,
      curve: Interval(b.clamp(0.0, 1.0), e.clamp(0.0, 1.0), curve: curve),
    );

/// Pop-in: fade + slight scale-up + upward drift. Mirrors web `tour-pop`.
Widget _pop(Animation<double> a, Widget child) => AnimatedBuilder(
      animation: a,
      builder: (_, _) => Opacity(
        opacity: a.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - a.value)),
          child: Transform.scale(scale: 0.85 + 0.15 * a.value, child: child),
        ),
      ),
      child: child,
    );

/// Simple fade-in. Mirrors web `tour-fade`.
Widget _fade(Animation<double> a, Widget child) => AnimatedBuilder(
      animation: a,
      builder: (_, _) => Opacity(opacity: a.value.clamp(0.0, 1.0), child: child),
      child: child,
    );

/* ---------- the lavender stage that hosts each mockup ---------- */

/// A rounded, lavender-tinted stage (~200 tall). Owns an [AnimationController]
/// that plays forward once on build; keying it by slide index re-triggers the
/// animation whenever the slide changes.
class _Stage extends StatefulWidget {
  final Duration duration;
  final Widget Function(BuildContext, AnimationController) builder;
  const _Stage({required this.duration, required this.builder});

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        height: 200,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: FH.lav,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: FH.line),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: widget.builder(context, _c),
          ),
        ),
      );
}

/* ---------- reusable mini-mockup pieces ---------- */

Widget _miniCard({required Widget child, bool dashed = false}) => Container(
      width: 260,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: dashed ? Colors.white : FH.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dashed ? const Color(0xFFC5C6CF) : FH.line,
          width: dashed ? 1.5 : 1,
        ),
        boxShadow: dashed ? null : FH.cardShadow,
      ),
      child: child,
    );

Widget _iconTile(IconData icon, Color bg, Color fg,
        {double size = 32, double radius = 10}) =>
    Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: size * 0.5, color: fg),
    );

/* ---------- slide 1: buckets ---------- */

Widget _bucketsVisual(int needs, int wants, int savings) => _Stage(
      duration: const Duration(milliseconds: 1800),
      builder: (ctx, c) {
        final grow = _seg(c, 0, 0.39);
        final chips = <(IconData, String, Color, Color)>[
          (Icons.home_outlined, 'Needs', FH.navy, Colors.white),
          (Icons.storefront_outlined, 'Wants', FH.emerald, Colors.white),
          (Icons.savings_outlined, 'Savings', FH.amberSoft, FH.navyDeep),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: grow,
              builder: (_, _) => Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.diagonal3Values(grow.value, 1, 1),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    width: 220,
                    height: 30,
                    child: Row(children: [
                      _barSeg(needs, FH.navy, '$needs%', Colors.white),
                      _barSeg(wants, FH.emerald, '$wants%', Colors.white),
                      _barSeg(savings, FH.amberSoft, '$savings%', FH.navyDeep),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _pop(
                    _seg(c, (0.5 + i * 0.18) / 1.8, (0.5 + i * 0.18 + 0.45) / 1.8),
                    _bucketChip(chips[i].$1, chips[i].$2, chips[i].$3, chips[i].$4),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            _fade(
              _seg(c, 1.2 / 1.8, 1.0, Curves.ease),
              Text(
                'LIVE PERCENTAGES, ALWAYS VISIBLE',
                style: FH.labelCaps.copyWith(fontSize: 10, letterSpacing: 0.8),
              ),
            ),
          ],
        );
      },
    );

Widget _barSeg(int flex, Color bg, String label, Color fg) => Expanded(
      flex: flex,
      child: Container(
        color: bg,
        alignment: Alignment.center,
        child: Text(
          label,
          overflow: TextOverflow.clip,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
        ),
      ),
    );

Widget _bucketChip(IconData icon, String label, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );

/* ---------- slide 2: planning ---------- */

Widget _planningVisual() => _Stage(
      duration: const Duration(milliseconds: 1600),
      builder: (ctx, c) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pop(
            _seg(c, 0, 0.28),
            _miniCard(
              child: Row(children: [
                _iconTile(Icons.shopping_cart_outlined, FH.lav, FH.navy),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Groceries',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ),
                Text('550 €', style: FH.mono.copyWith(fontSize: 14)),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          _pop(
            _seg(c, 0.16, 0.44),
            _miniCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    _iconTile(Icons.flight_outlined, FH.mint, FH.emeraldDeep),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Tokyo Flights',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    const _MiniChip('Split 4', bg: FH.chip, fg: FH.chipInk),
                  ]),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 42),
                    child: Row(children: [
                      for (var i = 0; i < 4; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        _pop(
                          _seg(c, (0.6 + i * 0.15) / 1.6,
                              (0.6 + i * 0.15 + 0.45) / 1.6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i < 2 ? FH.navy : FH.line,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text('340 €/mo auto',
                            overflow: TextOverflow.clip,
                            style:
                                FH.mono.copyWith(fontSize: 12, color: FH.muted)),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _fade(
            _seg(c, 0.625, 1.0, Curves.ease),
            _miniCard(
              dashed: true,
              child: Row(children: [
                const Icon(Icons.pending_outlined, size: 15, color: FH.amber),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Concert Tickets · tentative',
                      style: TextStyle(fontSize: 12, color: FH.muted)),
                ),
                Text('85 €', style: FH.mono.copyWith(fontSize: 12)),
              ]),
            ),
          ),
        ],
      ),
    );

/* ---------- slide 3: surprise ---------- */

Widget _surpriseVisual() => _Stage(
      duration: const Duration(milliseconds: 2600),
      builder: (ctx, c) {
        final fill1 = _seg(c, 0, 0.346, Curves.easeOut);
        final fill2 = _seg(c, 0.338, 0.615, Curves.easeOut);
        final fill3 = _seg(c, 0.577, 0.769, Curves.easeOut);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 240,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('NEEDS BUCKET',
                          style: FH.labelCaps.copyWith(fontSize: 10)),
                      Text('IMPACT', style: FH.labelCaps.copyWith(fontSize: 10)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: FH.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AnimatedBuilder(
                      animation: c,
                      builder: (_, _) => Row(children: [
                        Container(width: 234 * 0.58 * fill1.value, color: FH.navy),
                        Container(
                            width: 234 * 0.30 * fill2.value, color: FH.amberBright),
                        SizedBox(
                          width: 234 * 0.12 * fill3.value,
                          child: CustomPaint(painter: _StripePainter()),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('1.708 €',
                          style: FH.mono.copyWith(fontSize: 11, color: FH.muted)),
                      Text('+185 € surprise',
                          style: FH.mono.copyWith(
                              fontSize: 11,
                              color: FH.error,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _pop(
              _seg(c, 0.577, 0.75),
              _miniCard(
                child: Row(children: [
                  _iconTile(Icons.check, FH.emerald, Colors.white,
                      size: 20, radius: 6),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 12, color: FH.ink),
                        children: [
                          const TextSpan(text: 'Take '),
                          TextSpan(
                              text: '150 €',
                              style: FH.mono.copyWith(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                          const TextSpan(text: ' from '),
                          const TextSpan(
                              text: 'Emergency Buffer',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            _fade(
              _seg(c, 0.769, 1.0, Curves.ease),
              Text('YOU DECIDE — THE PLAN UPDATES ITSELF',
                  style: FH.labelCaps.copyWith(fontSize: 10, letterSpacing: 0.8)),
            ),
          ],
        );
      },
    );

/* ---------- slide 4: review ---------- */

Widget _reviewVisual() => _Stage(
      duration: const Duration(milliseconds: 1650),
      builder: (ctx, c) {
        const bars = [62, 78, 55, 90, 70, 84];
        const labels = ['J', 'F', 'M', 'A', 'M', 'J'];
        final chips = <(String, Color, Color)>[
          ('−190 € UNDER', FH.mint, FH.emeraldDeep),
          ('1 SURPRISE', FH.cream, FH.amber),
          ('✓ CLOSED', FH.chip, FH.chipInk),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 96,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _growY(
                          _seg(c, (i * 0.12) / 1.65, (i * 0.12 + 0.6) / 1.65),
                          Container(
                            width: 22,
                            height: 76 * bars[i] / 100,
                            decoration: BoxDecoration(
                              color: i == 3
                                  ? FH.error.withValues(alpha: 0.8)
                                  : FH.emerald,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(labels[i],
                            style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: FH.faint)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _pop(
                    _seg(c, (0.9 + i * 0.15) / 1.65, (0.9 + i * 0.15 + 0.45) / 1.65),
                    _MiniChip(chips[i].$1, bg: chips[i].$2, fg: chips[i].$3),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );

Widget _growY(Animation<double> a, Widget child) => AnimatedBuilder(
      animation: a,
      builder: (_, _) => Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.diagonal3Values(1, a.value, 1),
        child: child,
      ),
      child: child,
    );

/* ---------- slide 5: ready ---------- */

Widget _readyVisual() => _Stage(
      duration: const Duration(milliseconds: 900),
      builder: (ctx, c) {
        final rows = <(IconData, String, String)>[
          (Icons.home_outlined, 'Home', 'Track this month live'),
          (Icons.calendar_month_outlined, 'Planning', 'The monthly sit-down'),
          (Icons.analytics_outlined, 'Review', 'History & year view'),
          (Icons.settings_outlined, 'Settings', 'Framework & categories'),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _pop(
                _seg(c, (i * 0.15) / 0.9, (i * 0.15 + 0.45) / 0.9),
                Container(
                  width: 260,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: FH.line),
                  ),
                  child: Row(children: [
                    _iconTile(rows[i].$1, FH.mint, FH.emeraldDeep, radius: 999),
                    const SizedBox(width: 12),
                    Text(rows[i].$2,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(rows[i].$3,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: FH.muted)),
                    ),
                  ]),
                ),
              ),
            ],
          ],
        );
      },
    );

/* ---------- small shared widgets ---------- */

class _MiniChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _MiniChip(this.label, {required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
        ),
      );
}

class _StripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFF59E0B));
    final stripe = Paint()..color = const Color(0xFFFDE68A);
    for (double x = -size.height; x < size.width; x += 12) {
      canvas.drawPath(
        Path()
          ..moveTo(x, size.height)
          ..lineTo(x + size.height, 0)
          ..lineTo(x + size.height + 6, 0)
          ..lineTo(x + 6, size.height)
          ..close(),
        stripe,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/* ---------- the wizard shell ---------- */

class _Slide {
  final Widget visual;
  final String title;
  final String body;
  const _Slide({required this.visual, required this.title, required this.body});
}

class _TourSheet extends StatefulWidget {
  final AppState state;
  const _TourSheet({required this.state});

  @override
  State<_TourSheet> createState() => _TourSheetState();
}

class _TourSheetState extends State<_TourSheet> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final settings = widget.state.settings;
    final needs = (settings?.needsPct ?? 50).round();
    final wants = (settings?.wantsPct ?? 30).round();
    final savings = (settings?.savingsPct ?? 20).round();
    final framework = settings?.framework ?? '50/30/20';

    final slides = <_Slide>[
      _Slide(
        visual: _bucketsVisual(needs, wants, savings),
        title: 'Every euro has a bucket',
        body:
            'Your money flows into Needs, Wants and Savings — the $framework '
            'framework you picked. The app shows live percentages so you always '
            'know where you stand.',
      ),
      _Slide(
        visual: _planningVisual(),
        title: 'Plan a month in minutes',
        body:
            'Set budgets per category in the Planning tab. Big purchases split '
            'into monthly instalments automatically, yearly bills land in the '
            'right months, and unsure expenses stay “tentative” until you commit.',
      ),
      _Slide(
        visual: _surpriseVisual(),
        title: 'Surprises don’t break the plan',
        body:
            'Something came up? Log it from Home and see exactly how it hits your '
            'budget — then accept a suggestion for where the money comes from. '
            'One tap, plan rebalanced.',
      ),
      _Slide(
        visual: _reviewVisual(),
        title: 'Zoom out anytime',
        body:
            'The Review tab keeps your whole history: planned vs actual for any '
            'month, a full-year view, and a month close-out that turns leftover '
            'budget into savings.',
      ),
      _Slide(
        visual: _readyVisual(),
        title: 'You’re ready',
        body:
            'That’s the whole system — four tabs, one calm overview of your money.',
      ),
    ];

    final slide = slides[_step];
    final last = _step == slides.length - 1;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var i = 0; i < slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(right: 6),
                    width: i == _step ? 24 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _step ? FH.navy : FH.line,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Skip',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: FH.faint)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KeyedSubtree(key: ValueKey(_step), child: slide.visual),
                    const SizedBox(height: 20),
                    Text(
                      slide.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: FH.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 72),
                      child: Text(
                        slide.body,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: FH.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buttons(last),
          ],
        ),
      ),
    );
  }

  Widget _buttons(bool last) {
    if (last) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: FH.emerald),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.swap_horiz, size: 20),
              label: const Text('Try the surprise flow'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Start exploring'),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        if (_step > 0) ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: FH.ink,
              side: const BorderSide(color: FH.line),
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FH.radiusField),
              ),
            ),
            onPressed: () => setState(() => _step--),
            child: const Text('Back'),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FilledButton(
            onPressed: () => setState(() => _step++),
            child: const Text('Next'),
          ),
        ),
      ],
    );
  }
}
