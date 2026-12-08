import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/ios.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/debt_providers.dart';
import 'debt_person_screen.dart';

enum _Filter { all, owedToMe, iOwe }

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider(PersonGroup.debt)).value ?? const <PersonRow>[];
    final balances = ref.watch(debtBalancesProvider);
    final totals = ref.watch(debtTotalsProvider);

    bool matches(PersonRow p) {
      final b = balances[p.id] ?? const {};
      return switch (_filter) {
        _Filter.all => true,
        _Filter.owedToMe => b.values.any((v) => v > 0),
        _Filter.iOwe => b.values.any((v) => v < 0),
      };
    }

    // People with open balances first.
    final visible = people.where(matches).toList()
      ..sort((a, b) {
        final ao = (balances[a.id]?.isNotEmpty ?? false) ? 0 : 1;
        final bo = (balances[b.id]?.isNotEmpty ?? false) ? 0 : 1;
        return ao != bo ? ao - bo : a.name.compareTo(b.name);
      });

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
            Row(
              children: [
                Expanded(
                  child: _TotalCard(
                    label: l10n.owedToMe,
                    icon: CupertinoIcons.arrow_down_left_circle_fill,
                    amounts: totals.owedToMe,
                    color: AppColors.income,
                  ),
                ),
                const SizedBox(width: 12),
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
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Segmented<_Filter>(
                value: _filter,
                items: {_Filter.all: l10n.all, _Filter.owedToMe: l10n.owedToMe, _Filter.iOwe: l10n.iOwe},
                onChanged: (f) => setState(() => _filter = f),
              ),
            ),
            const SizedBox(height: 16),
            if (people.isEmpty)
              AppCard(
                child: EmptyState(emoji: '🤝', title: l10n.noPeopleYet, subtitle: l10n.noDebtsHint),
              )
            else if (visible.isNotEmpty)
              InsetSection(
                children: [for (final p in visible) _PersonTile(person: p, balance: balances[p.id] ?? const {})],
              ),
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
    return AppCard(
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
              child: Text(
                formatMoney(amounts[c]!, c, l10n),
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: list.length > 1 ? 17 : 20),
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
    final positive = balance.values.any((v) => v > 0);
    final negative = balance.values.any((v) => v < 0);
    final status = balance.isEmpty
        ? l10n.settled
        : positive && !negative
        ? l10n.owesYou
        : negative && !positive
        ? l10n.youOwe
        : '${l10n.owesYou} / ${l10n.youOwe}';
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
                leading: InitialAvatar(person.name, size: 38),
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
            const Chevron(),
          ],
        ),
      ),
    );
  }
}
