import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/tables.dart';
import '../../../core/providers/selected_month.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/ios.dart';
import '../../investments/presentation/investment_sheet.dart';
import '../../investments/presentation/investments_tab.dart';
import '../../savings/presentation/savings_sheet.dart';
import '../../savings/presentation/savings_tab.dart';
import 'add_income_sheet.dart';
import 'salaries_tab.dart';

/// Salary & savings box, switched with a segmented control.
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
        tooltip: switch (_segment) {
          0 => l10n.addSalary,
          1 => l10n.deposit,
          _ => l10n.addInvestment,
        },
        onTap: () => switch (_segment) {
          0 => showIncomeSheet(context, month: ref.read(selectedMonthProvider)),
          1 => showSavingsSheet(context, SavingsType.deposit),
          _ => showInvestmentSheet(context),
        },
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
            SizedBox(
              width: double.infinity,
              child: Segmented<int>(
                value: _segment,
                items: {0: l10n.salaries, 1: l10n.savingsVault, 2: l10n.investments},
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
              child: switch (_segment) {
                0 => const SalariesTab(key: ValueKey('sal')),
                1 => const SavingsTab(key: ValueKey('sav')),
                _ => const InvestmentsTab(key: ValueKey('inv')),
              },
            ),
          ],
        ),
      ],
    );
  }
}
