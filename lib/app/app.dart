import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/settings/data/settings_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../features/lock/lock_gate.dart';
import 'home_shell.dart';

class DaftarApp extends ConsumerWidget {
  const DaftarApp({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      // Above the navigator, so pushed pages are covered too.
      builder: (context, child) => LockGate(child: child!),
      home: HomeShell(initialIndex: initialTab),
    );
  }
}
