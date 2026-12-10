import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/tables.dart';
import '../../../core/providers/selected_month.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../investments/presentation/investments_screen.dart';
import '../../savings/presentation/savings_sheet.dart';
import '../../savings/presentation/savings_tab.dart';
import 'add_income_sheet.dart';
import 'salaries_tab.dart';

/// Salary & savings box, switched with a segmented control; investments
/// open on their own page from the card at the top.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final salaries = _segment == 0;
    return LargeTitlePage(
      title: l10n.navWallet,
      trailing: NavIconButton(
        key: const Key('walletAdd'),
        icon: CupertinoIcons.add,
        filled: true,
        tooltip: salaries ? l10n.addSalary : l10n.deposit,
        onTap: () => salaries
            ? showIncomeSheet(context, month: ref.read(selectedMonthProvider))
            : showSavingsSheet(context, SavingsType.deposit),
      ),
      bottomPadding: salaries ? 96 : 32,
      floatingActionButton: salaries
          ? FloatingPill(
              key: const Key('addSalaryFab'),
              icon: CupertinoIcons.add,
              label: l10n.addSalary,
              onTap: () => showIncomeSheet(context, month: ref.read(selectedMonthProvider)),
            )
          : null,
      slivers: [
        PageBody(
          children: [
            EntryCard(
              key: const Key('openInvestments'),
              emoji: '🥇',
              color: AppColors.invest,
              title: l10n.investments,
              subtitle: l10n.investmentsEntryHint,
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InvestmentsScreen())),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Segmented<int>(
                value: _segment,
                items: {0: l10n.salaries, 1: l10n.savingsVault},
                onChanged: (v) => setState(() => _segment = v),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previous.map((w) => Offstage(child: w)),
                  ?current,
                ],
              ),
              child: salaries ? const SalariesTab(key: ValueKey('sal')) : const SavingsTab(key: ValueKey('sav')),
            ),
          ],
        ),
      ],
    );
  }
}
