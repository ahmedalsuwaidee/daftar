import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/ios.dart';
import 'investment_sheet.dart';
import 'investments_tab.dart';

/// Investments on their own page, opened from the wallet.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LargeTitlePage(
      title: l10n.investments,
      trailing: NavIconButton(
        key: const Key('investmentsAdd'),
        icon: CupertinoIcons.add,
        filled: true,
        tooltip: l10n.addInvestment,
        onTap: () => showInvestmentSheet(context),
      ),
      slivers: const [
        PageBody(children: [InvestmentsTab()]),
      ],
    );
  }
}
