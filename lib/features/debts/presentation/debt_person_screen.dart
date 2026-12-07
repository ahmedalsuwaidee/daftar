import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/widgets/common.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/debt_providers.dart';
import '../data/debt_repository.dart';
import 'debt_entry_sheet.dart';
import 'debt_ui.dart';

class DebtPersonScreen extends ConsumerWidget {
  const DebtPersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final person = ref.watch(personProvider(personId)).value;
    final entries = ref.watch(personDebtsProvider(personId)).value ?? const <DebtRow>[];
    if (person == null) return const Scaffold();
    final balance = netBalance(entries);

    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.edit,
            onPressed: () => showPersonSheet(context, group: PersonGroup.debt, existing: person),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.deletePerson,
            onPressed: () async {
              if (await confirmDialog(context, message: l10n.deletePersonConfirm)) {
                await ref.read(peopleRepositoryProvider).delete(personId);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  InitialAvatar(person.name, size: 64),
                  if (person.phone != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      person.phone!,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(color: Theme.of(context).colorScheme.outline),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (balance.isEmpty)
                    Text(
                      '✅ ${l10n.settled}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.income),
                    ),
                  for (final e in balance.entries) ...[
                    Text(
                      e.value > 0 ? l10n.owesYou : l10n.youOwe,
                      style: TextStyle(color: Theme.of(context).colorScheme.outline),
                    ),
                    Text(
                      formatMoney(e.value.abs(), e.key, l10n),
                      key: Key('balance_${e.key.code}'),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: e.value > 0 ? AppColors.income : AppColors.expense,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3,
            children: [
              for (final t in DebtType.values)
                OutlinedButton(
                  key: Key('debt_${t.name}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: debtTypeColor(t),
                    side: BorderSide(color: debtTypeColor(t).withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => showDebtEntrySheet(context, person: person, type: t),
                  child: Text(
                    '${debtTypeEmoji(t)}  ${debtTypeLabel(t, l10n)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
            ],
          ),
          SectionHeader(l10n.history),
          if (entries.isEmpty) EmptyState(emoji: '📒', title: l10n.noEntries),
          for (final r in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(r.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) {
                  final repo = ref.read(debtRepositoryProvider);
                  repo.delete(r.id);
                  showUndoSnack(context, l10n.deleted, () => repo.restore(r));
                },
                child: Card(
                  child: ListTile(
                    leading: EmojiAvatar(emoji: debtTypeEmoji(r.type), color: debtTypeColor(r.type)),
                    title: Text(debtTypeLabel(r.type, l10n), style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([formatFullDate(r.date, context.langCode), ?r.note].join(' · ')),
                    trailing: Text(
                      formatMoney(r.amount, r.currency, l10n),
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: debtTypeColor(r.type)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
