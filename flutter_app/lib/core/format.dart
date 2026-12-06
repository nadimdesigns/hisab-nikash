// Number, currency and date formatting for a Bangla-first UI: Bengali digits everywhere a person reads.

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

String toBengaliDigits(String s) => s.replaceAllMapped(RegExp(r'[0-9]'), (m) => _bnDigits[int.parse(m[0]!)]);

/// Groups the integer part the Bangladeshi way (১,২৩,৪৫,৬৭৮).
String _group(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

String _decimal(double n, int maxFraction) {
  final fixed = n.abs().toStringAsFixed(maxFraction);
  final dot = fixed.indexOf('.');
  var intPart = dot < 0 ? fixed : fixed.substring(0, dot);
  var frac = dot < 0 ? '' : fixed.substring(dot + 1);
  frac = frac.replaceFirst(RegExp(r'0+$'), '');
  final out = frac.isEmpty ? _group(intPart) : '${_group(intPart)}.$frac';
  return toBengaliDigits(out);
}

/// A bare number in Bengali digits: quantities, counts.
String bnNumber(num n, [int maxFraction = 2]) => (n < 0 ? '-' : '') + _decimal(n.toDouble(), maxFraction);

/// ৳১,২৩,৪৫৬ (rounded up to a whole taka, like the web app).
String currency(num n) {
  final v = n.toDouble();
  final c = v < 0 ? -(v.abs().ceil()) : v.ceil();
  return '${c < 0 ? '-' : ''}৳${_decimal(c.abs().toDouble(), 0)}';
}

/// Shortens at লাখ and above; thousands stay in full.
String currencyCompact(num n) {
  final v = n.toDouble();
  final c = v < 0 ? -(v.abs().ceil()) : v.ceil();
  final abs = c.abs();
  if (abs < 100000) return currency(c);
  final sign = c < 0 ? '-' : '';
  String fmt(double x, String suffix) => '$sign৳${_decimal((x * 10).ceilToDouble() / 10, 1)} $suffix';
  if (abs >= 10000000) return fmt(abs / 10000000, 'কোটি');
  return fmt(abs / 100000, 'লাখ');
}

const _monthsLong = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
const _monthsShort = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];

DateTime? parseDate(String s) => DateTime.tryParse(s)?.toLocal();

/// "নভেম্বর ৩০, ২০২৬" style dates. Patterns: long ('MMMM d, yyyy'), short ('MMM d'), 'MMM d, yyyy', 'd MMM', 'MMM yy', 'time'.
String formatDate(DateTime d, [String pattern = 'd MMM yyyy']) {
  final l = d.toLocal();
  String out;
  switch (pattern) {
    case 'MMMM d, yyyy':
      out = '${_monthsLong[l.month - 1]} ${l.day}, ${l.year}';
    case 'MMM d, yyyy':
      out = '${_monthsShort[l.month - 1]} ${l.day}, ${l.year}';
    case 'MMM d':
      out = '${_monthsShort[l.month - 1]} ${l.day}';
    case 'd MMM':
      out = '${l.day} ${_monthsShort[l.month - 1]}';
    case 'MMM yy':
      out = '${_monthsShort[l.month - 1]} ${(l.year % 100).toString().padLeft(2, '0')}';
    case 'time':
      final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
      out = '${h.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')} ${l.hour < 12 ? 'পূর্বাহ্ন' : 'অপরাহ্ন'}';
    default:
      out = '${l.day} ${_monthsShort[l.month - 1]} ${l.year}';
  }
  return toBengaliDigits(out);
}

int daysUntil(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return 99999;
  return (d.difference(DateTime.now()).inMilliseconds / 86400000).ceil();
}
