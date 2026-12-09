import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  String get langCode => Localizations.localeOf(this).languageCode;
}
