/// Month helpers operating on 'YYYY-MM' strings — mirrors the web app's lib/months.ts.
library;

final RegExp _monthRe = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

bool isValidMonth(String m) => _monthRe.hasMatch(m);

String currentMonth({DateTime? now}) {
  final d = now ?? DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

String addMonths(String month, int delta) {
  final parts = month.split('-');
  final y = int.parse(parts[0]);
  final m = int.parse(parts[1]);
  final total = y * 12 + (m - 1) + delta;
  final ny = total ~/ 12;
  final nm = (total % 12) + 1;
  return '$ny-${nm.toString().padLeft(2, '0')}';
}

/// b - a in months
int monthDiff(String a, String b) {
  final pa = a.split('-'), pb = b.split('-');
  return (int.parse(pb[0]) - int.parse(pa[0])) * 12 +
      (int.parse(pb[1]) - int.parse(pa[1]));
}

int monthNumber(String month) => int.parse(month.split('-')[1]);

int yearOf(String month) => int.parse(month.split('-')[0]);

const List<String> _names = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String monthName(String month) => _names[monthNumber(month) - 1];

String monthLabel(String month) => '${monthName(month)} ${yearOf(month)}';

String shortMonthName(String month) => _names[monthNumber(month) - 1].substring(0, 3);
