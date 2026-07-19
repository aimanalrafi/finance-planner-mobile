/// Budgeting-framework catalogue — mirrors the web app's
/// components/settings/frameworks.ts.
library;

class FrameworkDef {
  final String id;

  /// Short label shown in "Active Strategy: {label}" and card titles.
  final String label;
  final String desc;

  /// [needs, wants, savings] preset — null for custom (user-defined).
  final List<int>? pcts;
  final bool recommended;

  const FrameworkDef({
    required this.id,
    required this.label,
    required this.desc,
    this.pcts,
    this.recommended = false,
  });
}

const List<FrameworkDef> kFrameworks = [
  FrameworkDef(
    id: '50/30/20',
    label: '50/30/20',
    desc:
        'Balanced split across needs, wants and savings. A solid default for most households.',
    pcts: [50, 30, 20],
    recommended: true,
  ),
  FrameworkDef(
    id: '70/20/10',
    label: '70/20/10',
    desc:
        'A relaxed plan — more room for needs, with lighter wants and savings.',
    pcts: [70, 20, 10],
  ),
  FrameworkDef(
    id: 'zero',
    label: 'Zero-based',
    desc: 'Give every euro a job until nothing is left unassigned each month.',
    pcts: [50, 30, 20],
  ),
  FrameworkDef(
    id: 'pyf',
    label: 'Pay yourself first',
    desc: 'Savings come off the top, then you spend whatever remains.',
    pcts: [50, 30, 20],
  ),
  FrameworkDef(
    id: 'custom',
    label: 'Custom',
    desc: 'Set your own needs, wants and savings percentages.',
    pcts: null,
  ),
];

FrameworkDef frameworkDef(String id) =>
    kFrameworks.firstWhere((f) => f.id == id, orElse: () => kFrameworks.first);

/// Caption shown beneath the allocation bar on the settings framework card.
const Map<String, String> kFrameworkCaptions = {
  '50/30/20':
      'Automated allocation across your buckets based on the balanced standard for healthy finances.',
  '70/20/10':
      'A gentler allocation that leaves more headroom for everyday needs.',
  'zero': 'Every euro is assigned a role, so nothing drifts unplanned.',
  'pyf': 'Savings are secured first, then the rest of your money is put to work.',
  'custom': 'A bespoke allocation tuned to how your household actually spends.',
};

String frameworkCaption(String id) =>
    kFrameworkCaptions[id] ?? kFrameworkCaptions['50/30/20']!;

/// Investment types offered when a savings category is marked as investing.
const List<String> kInvestTypes = [
  'Stocks',
  'ETF',
  'Crypto',
  'Pension',
  'Bonds',
  'Real estate',
];
