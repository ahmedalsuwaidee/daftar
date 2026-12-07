import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDebts)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addDebtPerson'),
        heroTag: 'addDebtPerson',
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l10n.addPerson),
        onPressed: () async {
          final p = await showPersonSheet(context, group: PersonGroup.debt);
          if (p != null && context.mounted) {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DebtPersonScreen(personId: p.id)));
          }
        },
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: _TotalCard(label: l10n.owedToMe, emoji: '📥', amounts: totals.owedToMe, color: AppColors.income),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TotalCard(label: l10n.iOwe, emoji: '📤', amounts: totals.iOwe, color: AppColors.expense),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<_Filter>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: _Filter.all, label: Text(l10n.all)),
              ButtonSegment(value: _Filter.owedToMe, label: Text(l10n.owedToMe)),
              ButtonSegment(value: _Filter.iOwe, label: Text(l10n.iOwe)),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(height: 12),
          if (people.isEmpty) EmptyState(emoji: '🤝', title: l10n.noPeopleYet, subtitle: l10n.noDebtsHint),
          for (final p in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PersonTile(person: p, balance: balances[p.id] ?? const {}),
            ),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.label, required this.emoji, required this.amounts, required this.color});
  final String label;
  final String emoji;
  final Map<AppCurrency, int> amounts;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = AppCurrency.values.where((c) => (amounts[c] ?? 0) != 0).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$emoji $label',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text(
              formatMoney(0, AppCurrency.iqd, l10n),
              style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800),
            ),
          for (final c in list)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                formatMoney(amounts[c]!, c, l10n),
                style: TextStyle(color: color, fontSize: list.length > 1 ? 17 : 20, fontWeight: FontWeight.w800),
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
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 6, 16, 6),
        leading: InitialAvatar(person.name),
        title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(status),
        trailing: balance.isEmpty
            ? const Icon(Icons.check_circle, color: AppColors.income)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final e in balance.entries)
                    Text(
                      formatMoney(e.value.abs(), e.key, l10n),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: e.value > 0 ? AppColors.income : AppColors.expense,
                      ),
                    ),
                ],
              ),
        onTap: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DebtPersonScreen(personId: person.id))),
      ),
    );
  }
}
