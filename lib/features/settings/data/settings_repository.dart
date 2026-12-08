import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';

/// Must be overridden in main() with a loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider not overridden'),
);

@immutable
class AppSettings {
  const AppSettings({
    this.languageCode = 'ar',
    this.defaultCurrency = AppCurrency.iqd,
    this.themeMode = ThemeMode.system,
    this.lockEnabled = false,
    this.font = AppFont.readex,
  });

  final String languageCode;
  final AppCurrency defaultCurrency;
  final ThemeMode themeMode;

  /// Ask for Face ID / fingerprint when the app opens.
  final bool lockEnabled;

  final AppFont font;

  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    String? languageCode,
    AppCurrency? defaultCurrency,
    ThemeMode? themeMode,
    bool? lockEnabled,
    AppFont? font,
  }) => AppSettings(
    languageCode: languageCode ?? this.languageCode,
    defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    themeMode: themeMode ?? this.themeMode,
    lockEnabled: lockEnabled ?? this.lockEnabled,
    font: font ?? this.font,
  );
}

class SettingsController extends Notifier<AppSettings> {
  static const _kLang = 'language';
  static const _kCurrency = 'default_currency';
  static const _kTheme = 'theme_mode';
  static const _kLock = 'lock_enabled';
  static const _kFont = 'font';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      languageCode: p.getString(_kLang) ?? 'ar',
      defaultCurrency: AppCurrency.fromCode(p.getString(_kCurrency)),
      themeMode: ThemeMode.values.firstWhere((m) => m.name == p.getString(_kTheme), orElse: () => ThemeMode.system),
      lockEnabled: p.getBool(_kLock) ?? false,
      font: AppFont.fromName(p.getString(_kFont)),
    );
  }

  Future<void> setLanguage(String code) async {
    state = state.copyWith(languageCode: code);
    await _prefs.setString(_kLang, code);
  }

  Future<void> setDefaultCurrency(AppCurrency c) async {
    state = state.copyWith(defaultCurrency: c);
    await _prefs.setString(_kCurrency, c.code);
  }

  Future<void> setFont(AppFont f) async {
    state = state.copyWith(font: f);
    await _prefs.setString(_kFont, f.name);
  }

  Future<void> setLockEnabled(bool v) async {
    state = state.copyWith(lockEnabled: v);
    await _prefs.setBool(_kLock, v);
  }

  Future<void> setThemeMode(ThemeMode m) async {
    state = state.copyWith(themeMode: m);
    await _prefs.setString(_kTheme, m.name);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
