import 'package:url_launcher/url_launcher.dart';

import 'formatters.dart';

/// Digits only (Arabic-Indic digits converted), keeping a leading '+'.
String _digits(String phone) {
  final b = StringBuffer();
  for (final ch in phone.trim().split('')) {
    final d = localDigitValue(ch);
    if (d >= 0) b.write(d);
  }
  return b.toString();
}

/// International form for WhatsApp, assuming Iraq for local numbers:
/// 07701234567 → 9647701234567, 00964… → 964…
String whatsappNumber(String phone) {
  var d = _digits(phone);
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0') && d.length == 11) d = '964${d.substring(1)}';
  if (d.startsWith('7') && d.length == 10) d = '964$d';
  return d;
}

Future<bool> callPhone(String phone) =>
    launchUrl(Uri(scheme: 'tel', path: phone.trim().startsWith('+') ? '+${_digits(phone)}' : _digits(phone)));

Future<bool> openWhatsApp(String phone, {String? message}) => launchUrl(
  Uri.https('wa.me', '/${whatsappNumber(phone)}', message == null || message.isEmpty ? null : {'text': message}),
  mode: LaunchMode.externalApplication,
);
