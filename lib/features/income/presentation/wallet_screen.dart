import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../savings/presentation/savings_tab.dart';
import 'salaries_tab.dart';

/// Salary & savings box.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navWallet),
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.payments_outlined),
                text: l10n.salaries,
                iconMargin: const EdgeInsets.only(bottom: 2),
              ),
              Tab(
                icon: const Icon(Icons.savings_outlined),
                text: l10n.savingsVault,
                iconMargin: const EdgeInsets.only(bottom: 2),
              ),
            ],
          ),
        ),
        body: const TabBarView(children: [SalariesTab(), SavingsTab()]),
      ),
    );
  }
}
