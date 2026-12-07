import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/currency.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../categories/presentation/categories_screen.dart';
import '../data/settings_repository.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          SectionHeader(l10n.language),
          Card(
            child: RadioGroup<String>(
              groupValue: s.languageCode,
              onChanged: (v) => ctrl.setLanguage(v!),
              child: Column(
                children: [
                  RadioListTile(value: 'ar', title: Text(l10n.arabic)),
                  RadioListTile(value: 'en', title: Text(l10n.english)),
                ],
              ),
            ),
          ),
          SectionHeader(l10n.defaultCurrency),
          Card(
            child: RadioGroup<AppCurrency>(
              groupValue: s.defaultCurrency,
              onChanged: (v) => ctrl.setDefaultCurrency(v!),
              child: Column(
                children: [
                  for (final c in AppCurrency.values)
                    RadioListTile(
                      value: c,
                      title: Text(currencyName(c, l10n)),
                      secondary: Text(currencySymbol(c, l10n), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ),
          SectionHeader(l10n.theme),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(l10n.themeSystem),
                  icon: const Icon(Icons.brightness_auto),
                ),
                ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight), icon: const Icon(Icons.light_mode)),
                ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark), icon: const Icon(Icons.dark_mode)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => ctrl.setThemeMode(v.first),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text(l10n.manageCategories),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CategoriesScreen())),
                ),
                ListTile(
                  enabled: false,
                  leading: const Icon(Icons.fingerprint),
                  title: Text(l10n.fingerprintLock),
                  trailing: Text(l10n.comingSoon),
                ),
                ListTile(
                  enabled: false,
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: Text(l10n.cloudSync),
                  trailing: Text(l10n.comingSoon),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Text('📒', style: TextStyle(fontSize: 26)),
              title: Text(l10n.about),
              subtitle: Text(l10n.aboutText),
            ),
          ),
        ],
      ),
    );
  }
}
