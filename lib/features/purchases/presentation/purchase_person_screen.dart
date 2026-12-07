import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/money_math.dart';
import '../../../core/widgets/common.dart';
import '../../people/data/people_repository.dart';
import '../../people/presentation/person_sheet.dart';
import '../application/purchase_providers.dart';
import '../data/purchase_repository.dart';
import 'purchase_sheet.dart';

class PurchasePersonScreen extends ConsumerWidget {
  const PurchasePersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final person = ref.watch(personProvider(personId)).value;
    final items = ref.watch(personPurchasesProvider(personId)).value ?? const <PurchaseRow>[];
    if (person == null) return const Scaffold();
    final totals = sumByCurrency<PurchaseRow>(items, (r) => r.currency, (r) => r.amount);

    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.edit,
            onPressed: () => showPersonSheet(context, group: PersonGroup.purchase, existing: person),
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
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addPurchase'),
        heroTag: 'addPurchase',
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(l10n.addPurchase),
        onPressed: () => showPurchaseSheet(context, personId: personId),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  InitialAvatar(person.name, size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.purchasesCount(items.length),
                          style: TextStyle(color: Theme.of(context).colorScheme.outline),
                        ),
                        for (final e in totals.entries)
                          Text(
                            formatMoney(e.value, e.key, l10n),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(l10n.history),
          if (items.isEmpty) EmptyState(emoji: '🛒', title: l10n.noEntries),
          for (final r in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(r.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) {
                  final repo = ref.read(purchaseRepositoryProvider);
                  repo.delete(r.id);
                  showUndoSnack(context, l10n.deleted, () => repo.restore(r));
                },
                child: Card(
                  child: ListTile(
                    leading: const EmojiAvatar(emoji: '🛍️', color: Colors.purple),
                    title: Text(r.item, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([formatFullDate(r.date, context.langCode), ?r.note].join(' · ')),
                    trailing: Text(
                      formatMoney(r.amount, r.currency, l10n),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    onTap: () => showPurchaseSheet(context, personId: personId, existing: r),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
