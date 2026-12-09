import '../models/currency.dart';

/// Writes an amount in words, e.g. 250000 IQD → "مئتان وخمسون ألف دينار" /
/// "two hundred fifty thousand dinars". [minor] is in stored units (cents for
/// USD). Returns an empty string for zero.
String amountInWords(int minor, AppCurrency currency, String lang) {
  if (minor <= 0) return '';
  final whole = currency.decimals == 0 ? minor : minor ~/ 100;
  final cents = currency.decimals == 0 ? 0 : minor % 100;
  return lang == 'ar' ? _arAmount(whole, cents, currency) : _enAmount(whole, cents, currency);
}

// ---------------------------------------------------------------- Arabic

const _arOnes = ['', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية', 'تسعة'];
const _arTeens = [
  'عشرة',
  'أحد عشر',
  'اثنا عشر',
  'ثلاثة عشر',
  'أربعة عشر',
  'خمسة عشر',
  'ستة عشر',
  'سبعة عشر',
  'ثمانية عشر',
  'تسعة عشر',
];
const _arTens = ['', '', 'عشرون', 'ثلاثون', 'أربعون', 'خمسون', 'ستون', 'سبعون', 'ثمانون', 'تسعون'];
const _arHundreds = ['', 'مئة', 'مئتان', 'ثلاثمئة', 'أربعمئة', 'خمسمئة', 'ستمئة', 'سبعمئة', 'ثمانمئة', 'تسعمئة'];

/// Below 1000.
String _arBelow1000(int n) {
  final parts = <String>[];
  final h = n ~/ 100, r = n % 100;
  if (h > 0) parts.add(_arHundreds[h]);
  if (r >= 20) {
    final o = r % 10;
    parts.add(o == 0 ? _arTens[r ~/ 10] : '${_arOnes[o]} و${_arTens[r ~/ 10]}');
  } else if (r >= 10) {
    parts.add(_arTeens[r - 10]);
  } else if (r > 0) {
    parts.add(_arOnes[r]);
  }
  return parts.join(' و');
}

/// [one, two, 3–10, 11+]
const _arScales = [
  ['مليار', 'ملياران', 'مليارات', 'مليار'],
  ['مليون', 'مليونان', 'ملايين', 'مليون'],
  ['ألف', 'ألفان', 'آلاف', 'ألف'],
];

String _arNumber(int n) {
  if (n == 0) return 'صفر';
  final parts = <String>[];
  var rest = n;
  const sizes = [1000000000, 1000000, 1000];
  for (var i = 0; i < sizes.length; i++) {
    final count = rest ~/ sizes[i];
    rest %= sizes[i];
    if (count == 0) continue;
    final s = _arScales[i];
    if (count == 1) {
      parts.add(s[0]);
    } else if (count == 2) {
      parts.add(s[1]);
    } else if (count <= 10) {
      parts.add('${_arBelow1000(count)} ${s[2]}');
    } else {
      parts.add('${_arBelow1000(count)} ${s[3]}');
    }
  }
  if (rest > 0) parts.add(_arBelow1000(rest));
  return parts.join(' و');
}

String _arAmount(int whole, int cents, AppCurrency c) {
  final (one, two, many) = c == AppCurrency.usd ? ('دولار', 'دولاران', 'دولار') : ('دينار', 'ديناران', 'دينار');
  final parts = <String>[];
  if (whole == 1) {
    parts.add('$one واحد');
  } else if (whole == 2) {
    parts.add(two);
  } else if (whole > 0) {
    parts.add('${_arNumber(whole)} $many');
  }
  if (cents > 0) parts.add('${_arNumber(cents)} سنت');
  return parts.join(' و');
}

// ---------------------------------------------------------------- English

const _enOnes = [
  '',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];
const _enTens = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'];

String _enBelow1000(int n) {
  final parts = <String>[];
  if (n >= 100) parts.add('${_enOnes[n ~/ 100]} hundred');
  final r = n % 100;
  if (r >= 20) {
    parts.add(r % 10 == 0 ? _enTens[r ~/ 10] : '${_enTens[r ~/ 10]}-${_enOnes[r % 10]}');
  } else if (r > 0) {
    parts.add(_enOnes[r]);
  }
  return parts.join(' ');
}

String _enNumber(int n) {
  if (n == 0) return 'zero';
  final parts = <String>[];
  var rest = n;
  for (final (size, name) in [(1000000000, 'billion'), (1000000, 'million'), (1000, 'thousand')]) {
    final count = rest ~/ size;
    rest %= size;
    if (count > 0) parts.add('${_enBelow1000(count)} $name');
  }
  if (rest > 0) parts.add(_enBelow1000(rest));
  return parts.join(' ');
}

String _enAmount(int whole, int cents, AppCurrency c) {
  final unit = c == AppCurrency.usd ? 'dollar' : 'dinar';
  final parts = <String>[];
  if (whole > 0) parts.add('${_enNumber(whole)} $unit${whole == 1 ? '' : 's'}');
  if (cents > 0) parts.add('${_enNumber(cents)} cent${cents == 1 ? '' : 's'}');
  return parts.join(' and ');
}
