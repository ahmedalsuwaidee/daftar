import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/contact_buttons.dart';
import '../../../core/widgets/ios.dart';
import '../../../core/widgets/motion.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/debt_providers.dart';
import '../../purchases/presentation/purchases_screen.dart';
import 'debt_person_screen.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider(PersonGroup.debt)).value ?? const <PersonRow>[];
    final balances = ref.watch(debtBalancesProvider);
    final totals = ref.watch(debtTotalsProvider);

    int byName(PersonRow a, PersonRow b) => a.name.compareTo(b.name);
    final owedToMe = people.where((p) => (balances[p.id] ?? const {}).values.any((v) => v > 0)).toList()..sort(byName);
    final iOwe =
        people.where((p) => !owedToMe.contains(p) && (balances[p.id] ?? const {}).values.any((v) => v < 0)).toList()
          ..sort(byName);
    final settled = people.where((p) => (balances[p.id] ?? const {}).isEmpty).toList()..sort(byName);

    Widget section(String title, List<PersonRow> list, Color color) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 20, 6, 8),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text(
                '${list.length}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.secondaryLabel),
              ),
            ],
          ),
        ),
        InsetSection(
          children: [for (final p in list) _PersonTile(person: p, balance: balances[p.id] ?? const {})],
        ),
      ],
    );

    Future<void> addPerson() async {
      final p = await showPersonSheet(context, group: PersonGroup.debt);
      if (p != null && context.mounted) {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DebtPersonScreen(personId: p.id)));
      }
    }

    return LargeTitlePage(
      title: l10n.navDebts,
      trailing: NavIconButton(icon: CupertinoIcons.person_add, onTap: addPerson, tooltip: l10n.addPerson),
      bottomPadding: 96,
      floatingActionButton: FloatingPill(
        key: const Key('addDebtPerson'),
        icon: CupertinoIcons.person_add,
        label: l10n.addPerson,
        onTap: addPerson,
      ),
      slivers: [
        PageBody(
          children: [
            Container(
              decoration: cardDecoration(context, radius: 22),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _TotalCard(
                        label: l10n.owedToMe,
                        icon: CupertinoIcons.arrow_down_left_circle_fill,
                        amounts: totals.owedToMe,
                        color: AppColors.income,
                      ),
                    ),
                    VerticalDivider(width: 1, thickness: 0.6, color: context.palette.separator),
                    Expanded(
                      child: _TotalCard(
                        label: l10n.iOwe,
                        icon: CupertinoIcons.arrow_up_right_circle_fill,
                        amounts: totals.iOwe,
                        color: AppColors.expense,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            EntryCard(
              key: const Key('openPurchases'),
              emoji: '🛍️',
              color: AppColors.pink,
              title: l10n.navPurchases,
              subtitle: l10n.purchasesEntryHint,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PurchasesScreen())),
            ),
            if (people.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AppCard(
                  child: EmptyState(emoji: '🤝', title: l10n.noPeopleYet, subtitle: l10n.noDebtsHint),
                ),
              ),
            if (owedToMe.isNotEmpty) section(l10n.owedToMe, owedToMe, AppColors.income),
            if (iOwe.isNotEmpty) section(l10n.iOwe, iOwe, AppColors.expense),
            if (settled.isNotEmpty) section(l10n.settled, settled, context.palette.tertiaryLabel),
          ],
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.label, required this.icon, required this.amounts, required this.color});
  final String label;
  final IconData icon;
  final Map<AppCurrency, int> amounts;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = AppCurrency.values.where((c) => (amounts[c] ?? 0) != 0).toList();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label, style: t.bodyMedium?.copyWith(color: context.palette.secondaryLabel)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text(formatMoney(0, AppCurrency.iqd, l10n), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          for (final c in list)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: CountUp(
                value: amounts[c]!,
                builder: (context, v) => Text(
                  formatMoney(v, c, l10n),
                  style: t.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: list.length > 1 ? 17 : 21,
                    color: color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.balance});
  final PersonRow person;
  final Map<AppCurrency, int> balance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final phone = person.phone?.trim() ?? '';
    final positive = balance.values.any((v) => v > 0);
    final status = balance.isEmpty
        ? l10n.settled
        : positive
        ? l10n.owesYou
        : l10n.youOwe;
    return SwipeRow(
      id: person.id,
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DebtPersonScreen(personId: person.id))),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 8, 0),
        child: Row(
          children: [
            Expanded(
              child: RowContent(
                leading: InitialAvatar(person.name, size: 42),
                title: person.name,
                subtitle: status,
                trailing: balance.isEmpty
                    ? const Icon(CupertinoIcons.checkmark_seal_fill, color: AppColors.income)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final e in balance.entries)
                            MoneyText(
                              formatMoney(e.value.abs(), e.key, l10n),
                              color: e.value > 0 ? AppColors.income : AppColors.expense,
                            ),
                        ],
                      ),
              ),
            ),
            if (phone.isNotEmpty) ...[
              const SizedBox(width: 8),
              ContactIconButtons(phone: phone, id: person.id),
            ] else
              const Chevron(),
          ],
        ),
      ),
    );
  }
}
