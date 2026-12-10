import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSwitch;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/emoji.dart';

import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../backup/backup_service.dart';
import '../../categories/presentation/categories_screen.dart';
import '../../lock/lock_service.dart';
import '../data/settings_repository.dart';

const kAppVersion = '1.1.0';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleLock(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = context.l10n;
    final lock = ref.read(lockServiceProvider);
    if (on) {
      if (!await lock.isAvailable()) {
        if (context.mounted) showInfoSnack(context, l10n.biometricUnavailable);
        return;
      }
      // Confirm it works before turning it on.
      if (!await lock.authenticate(l10n.unlockReason)) return;
    }
    await ref.read(settingsProvider.notifier).setLockEnabled(on);
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(backupServiceProvider).export();
    } catch (e) {
      if (context.mounted) showInfoSnack(context, '$e');
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final service = ref.read(backupServiceProvider);
    try {
      final json = await service.pick();
      if (json == null || !context.mounted) return;
      final ok = await confirmAlert(
        context,
        title: l10n.importBackup,
        message: l10n.importConfirm,
        confirmLabel: l10n.restore,
      );
      if (!ok) return;
      await service.restore(json);
      if (context.mounted) showInfoSnack(context, l10n.backupImported);
    } on InvalidBackupException {
      if (context.mounted) showInfoSnack(context, l10n.backupInvalid);
    } catch (e) {
      if (context.mounted) showInfoSnack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final p = context.palette;

    Widget check(bool on) => AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: const Duration(milliseconds: 150),
      child: Icon(CupertinoIcons.checkmark_alt, color: p.accent, size: 22),
    );

    return LargeTitlePage(
      title: l10n.settings,
      slivers: [
        PageBody(
          children: [
            InsetSection(
              header: l10n.language,
              children: [
                SectionRow(
                  key: const Key('lang_ar'),
                  title: l10n.arabic,
                  leading: const _Flag('ع'),
                  trailing: check(s.languageCode == 'ar'),
                  chevron: false,
                  onTap: () => ctrl.setLanguage('ar'),
                ),
                SectionRow(
                  key: const Key('lang_en'),
                  title: l10n.english,
                  leading: const _Flag('A'),
                  trailing: check(s.languageCode == 'en'),
                  chevron: false,
                  onTap: () => ctrl.setLanguage('en'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.defaultCurrency,
              children: [
                for (final c in AppCurrency.values)
                  SectionRow(
                    title: currencyName(c, l10n),
                    leading: _Flag(currencySymbol(c, l10n)),
                    trailing: check(s.defaultCurrency == c),
                    chevron: false,
                    onTap: () => ctrl.setDefaultCurrency(c),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.theme,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: Segmented<ThemeMode>(
                      value: s.themeMode,
                      items: {
                        ThemeMode.system: l10n.themeSystem,
                        ThemeMode.light: l10n.themeLight,
                        ThemeMode.dark: l10n.themeDark,
                      },
                      onChanged: ctrl.setThemeMode,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.fontLabel,
              children: [
                for (final f in AppFont.values)
                  Theme(
                    // Each row is shown in its own font.
                    data: Theme.of(context).copyWith(
                      textTheme: Theme.of(context).textTheme
                          .apply(fontFamily: f.family, fontFamilyFallback: kFontFallback),
                    ),
                    child: SectionRow(
                      key: Key('font_${f.name}'),
                      title: f.label,
                      subtitle: 'حصّالة · مصروف اليوم 12,000 د.ع',
                      chevron: false,
                      trailing: AnimatedOpacity(
                        opacity: s.font == f ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: Icon(CupertinoIcons.checkmark_alt, color: context.palette.accent),
                      ),
                      onTap: () => ctrl.setFont(f),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.general,
              children: [
                SectionRow(
                  icon: CupertinoIcons.square_grid_2x2_fill,
                  iconColor: AppColors.warning,
                  title: l10n.manageCategories,
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CategoriesScreen())),
                ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.security,
              children: [
                SectionRow(
                  icon: CupertinoIcons.lock_fill,
                  iconColor: AppColors.income,
                  title: l10n.appLock,
                  subtitle: l10n.appLockSubtitle,
                  trailing: CupertinoSwitch(
                    key: const Key('lockSwitch'),
                    value: s.lockEnabled,
                    activeTrackColor: AppColors.income,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      _toggleLock(context, ref, v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              header: l10n.backup,
              footer: l10n.backupFooter,
              children: [
                SectionRow(
                  key: const Key('exportBackup'),
                  icon: CupertinoIcons.square_arrow_up,
                  iconColor: p.accent,
                  title: l10n.exportBackup,
                  onTap: () => _export(context, ref),
                ),
                SectionRow(
                  key: const Key('importBackup'),
                  icon: CupertinoIcons.arrow_down_doc_fill,
                  iconColor: AppColors.savings,
                  title: l10n.importBackup,
                  onTap: () => _import(context, ref),
                ),
                SectionRow(
                  icon: CupertinoIcons.cloud_fill,
                  iconColor: AppColors.teal,
                  title: l10n.cloudSync,
                  value: l10n.comingSoon,
                ),
              ],
            ),
            const SizedBox(height: 24),
            InsetSection(
              children: [
                SectionRow(leading: const AppEmoji('📒', size: 28), title: l10n.about, subtitle: l10n.aboutText),
                SectionRow(
                  icon: CupertinoIcons.info_circle_fill,
                  iconColor: const Color(0xFF8E8E93),
                  title: l10n.version,
                  value: kAppVersion,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// Small grey rounded tile with a glyph (language / currency rows).
class _Flag extends StatelessWidget {
  const _Flag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: context.palette.fill, borderRadius: BorderRadius.circular(7)),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
  );
}
