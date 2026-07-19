import 'package:intl/intl.dart';

final NumberFormat _euro2 = NumberFormat.currency(locale: 'de_DE', symbol: '€');
final NumberFormat _euro0 =
    NumberFormat.currency(locale: 'de_DE', symbol: '€', decimalDigits: 0);

/// Formats like the web app: de-DE style ("5.420,00 €").
String euro(num n, {bool sign = false, int decimals = 2}) {
  final f = decimals == 0 ? _euro0 : _euro2;
  final s = f.format(n);
  return sign && n > 0 ? '+$s' : s;
}

String pct(num n) => '${n.round()}%';
